#!/bin/bash

# exiftool -m -q -if 'not $Picture' -p '$filename' ~/Music/**/*.mp3

readonly version='1.0.0'
readonly script="$(basename "$0")"

usage() {
cat << EOF
$script v$version

DESCRIPTION
	Fixes the cover image of musics that doesn't have this metadata.

	Find out all \`*.mp3' files inside the path of first argument.
	From the founded files, check if it has the cover image metadata.
	If the files doesn't have the metadata, search for this one in any another (MP3) file in the same folder.
	If founded the cover image metadata in any other file, use this to place into the file that it is missing.

	So, it recommended that the music files are separeted by albums.
	Generally the cover image of musics are the same for all musics of a album.

USAGE
	$script [<options>] <path>

OPTIONS
	-v: Prints the version and exit

	-h: Prints this usage and exit
EOF
}

setup() {
	mkdir -pv "$backup_directory"
	> "$log_file"
}

message() {
	local action="${1:?need a action to message}"
	local music="${2:?need a music to $action}"
	tee -a "$log_file" <<< "$script: $action ${music@Q}"
}

while getopts 'vh' option; do
	case "$option" in
		v) echo "$version"; exit 0;;
		h) usage; exit 1;;
		*) exit 2;;
	esac
done
shift $((OPTIND-1))

readonly backup_directory="/tmp/${script%.sh}_$(date '+%y%m%d-%H%M%S')"
readonly log_file="$backup_directory.log"

setup

[ -p '/dev/stdin' ] \
	&& path_musics="$(< /dev/stdin)" \
	|| path_musics="${1:?need a path of musics to fix covers}"

while read music; do
	message 'processing' "$music"
	music_basename="$(basename "$music")"
	music_dirname="$(dirname "$music")"
	missing="$(exiftool -m -q -if 'not $Picture' -p '$filename' "$music")"

	if [ "$missing" = "$music_basename" ]; then
		message 'backuping' "$music"
		install -vD $(stat -c '-m %a -g %g -o %u' "$music") \
			-t "$backup_directory/$(dirname "${music#$path_musics}")/" "$music" 2>&1 \
		| tee -a "$log_file"

		for source in "$music_dirname/"*.mp3; do
			message 'sourcing' "$source"
			source_basename="$(basename "$source")"
			source_dirname="$(dirname "$source")"
			having="$(exiftool -m -q -if '$Picture' -p '$filename' "$source")"

			if [ "$having" = "$source_basename" ]; then
				{
					message 'extracting' "$source"
					eyeD3 -Q --write-images "$source_dirname/" "$source"
				} && {
					message 'writing' "$music"
					eyeD3 -Q --add-image "$source_dirname/"FRONT_COVER.jpg:FRONT_COVER "$music"
				} && \
					rm -fv "$source_dirname/"FRONT_COVER.jpg 2>&1 | tee -a "$log_file"
				break
			fi
		done
	fi
done < <(find "$path_musics" -type f -name \*.mp3)
