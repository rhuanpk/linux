#!/bin/bash

readonly script="$(basename "$0")"
readonly version='3.0.1'

usage() {
cat << EOF
$script v$version

DESCRIPTION
	Create a \`.m3u8' playlist file with the past file and folders.

	The first argument is the name of playlist (with the \`.m3u8' extension) file as you desire.

	The second (and the next) argument is the path of a music file directly or folder that contain music files in some depth.

	The music folders and files must be relative to where playlist file location 'll be.
	So, it's recommended that you stay in the same path where the playlist file 'll be created.
	Let's assume the following structure:
		~/Music/
		├── Evanescence/
		│   ├── Sanctuary/
		│   │   ├── Afterlife.mp3
		│   │   └── Rapture.mp3
		│   └── Synthesis/
		│       ├── Imaginary.mp3
		│       ├── Imperfection.mp3
		│       ├── Lacrymosa.mp3
		│       ├── Lithium.mp3
		│       └── Overture.mp3
		└── Linkin Park/
		    ├── By Myself.mp3
		    ├── Carousel.mp3
		    ├── Crawling.mp3
		    ├── Forgotten.mp3
		    ├── High Voltage.mp3
		    ├── In the End.mp3
		    ├── Opening.mp3
		    ├── Papercut.mp3
		    └── Part of Me.mp3

	1. Go to folder where playlist file 'll be stored:
		cd ~/Music/
	2. Create the playlist in current directory and pass the musics relatively:
		$script rock.m3u8 Evanescence/ 'Linkin Park/Carousel.mp3' 'Linkin Park/In the End.mp3'

	If using pipe or redirect prefer put each path per line.
	If passing all paths in one line, avoid escape spaces with single quotes, uses backslashes.

USAGE
	$script <playlist> <music>[ ...]
EOF
}

processing() {
	music="${1:?need a music to print process}"
	echo "$script: processing ${music@Q}"
}

skipping() {
	music="${1:?need a music to print process}"
	echo "$script: skipping ${music@Q}"
}

seconds() {
	duration="${1:?need duration to get times}"
	[[ ! "$duration" =~ ^([[:digit:]]+:?){3}$ ]] && { echo -1; return 1; }

	hours="$(cut -d: -f1 <<< "$duration")"
	minutes="$(cut -d: -f2 <<< "$duration")"
	seconds="$(cut -d: -f3 <<< "$duration")"

	bc <<< "($hours*(60^2))+($minutes*60)+$seconds"
}

infos() {
	music="${1:?need a music path to get infos}"
	title="$(exiftool -t -S -Title "$music")"
	duration="$(exiftool -t -S -Duration "$music" | cut -d' ' -f1)"
	seconds="$(seconds "$duration")"
	echo "title=${title@Q}; duration=${duration@Q}; seconds=${seconds@Q}"
}

extinf() {
	music="${1:?need a music to build extinf}"
	seconds="${2:?need a music seconds to build extinf}"
	title="${3:?need a music title to build extinf}"
	cat <<- EOF

		$playlist_info:$seconds,$title
		$music
	EOF
}

append() {
	music="${1:?need a music path to append}"
	eval "$(infos "$music")"

	extinf "$music" "$seconds" "$title" >> "$playlist_path"
}

affend() {
	music="${1:?need a music path to affend}"
	line="${2:?need a playlist line to affend}"
	eval "$(infos "$music")"

	sed -i "${line}r"<(extinf "$music" "$seconds" "$title") "$playlist_path"
}

pather() {
	paths="${1:?need a path to build musics}"
	while read music; do
		musics+=("$music")
	done < <(find "$paths" -type f -name \*.mp3)
}

while getopts 'vh' option; do
	case "$option" in
		v) echo "$version"; exit 0;;
		h) usage; exit 1;;
		*) exit 2;;
	esac
done
shift $((OPTIND-1))

readonly playlist_header='#EXTM3U'
readonly playlist_info='#EXTINF'
readonly playlist_path="${1:?need a m3u8 file path to manipulate}"
shift 1

if [[ ! "$playlist_path" =~ \.m3u8$ ]]; then
	echo "$script: first argument appers not be a m3u8 file path"
	exit 1
fi

if [ -f "$playlist_path" ]; then
	cat <<- EOF
		$script: ${playlist_path@Q} already exists
		$script: 1) merge news
		$script: 2) replace it
	EOF
	read -p "$script: choose: " < /dev/tty

	case "$REPLY" in
		1) flag_merge='true';;
		2) flag_replace='true';;
		*) echo "$script: wrong option"; exit 1;;
	esac
fi

if [[ -t '0' && "$#" -gt '0' ]]; then
	for item; do
		pather "$item"
	done
else
	while read -rt 1 item; do
		if [ -e "$item" ]; then
			pather "$item"
		else
			read -a items <<< "$item"
			for music in "${items[@]}"; do
				pather "$music"
			done
		fi
	done < '/dev/stdin'
fi

if "${flag_merge:-false}"; then
	for music in "${musics[@]}"; do
		if grep -qF "$music" "$playlist_path"; then
			skipping "$music"
			continue
		fi

		processing "$music"
		music_dirname="$(dirname "$music")"
		playlist_line="$(grep -nF "$music_dirname/" "$playlist_path" | tail -1 | cut -d: -f1)"

		if [[ "$music_dirname" = '.' || -z "$playlist_line" ]]; then
			append "$music"
		else
			affend "$music" "$playlist_line"
		fi
	done
else
	echo "$playlist_header" > "$playlist_path"
	for music in "${musics[@]}"; do
		processing "$music"
		append "$music"
	done
fi
