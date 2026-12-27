#!/bin/bash

file=$(mktemp /tmp/file-XXXXXXXXXX.txt)
hifens='-----'

separete() {
	printf '|%.0s\n' {0..2}
}
stdins() {
	# stdin is a named pipe
	if [ -p '/dev/stdin' ]; then
		#echo "VALUE: $(< /dev/stdin)"
		#echo "VALUE: $(cat -)"
		read; cat <<- EOF
			$hifens PIPE $hifens
			FILE: $(readlink -f /dev/stdin)
			VALUE: $REPLY
		EOF
	# file descriptor 0 is open
	elif [ -t '0' ]; then
		# has command line arguments
		if [ "$#" -gt '0' ]; then
			first="$1"
			second="$2"
			third="$3"
			cat <<- EOF
				$hifens ARGUMENTS $hifens
				FIRST: $first
				SECOND: $second
				THIRD: $third
				ALL: $@
			EOF
			echo 'FOR:'
			#for arg in "$@"; do
			for arg; do
				echo "- $arg"
			done
		# has data in stdin
		else
			#read; cat <<- EOF
			#	$hifens STDIN $hifens
			#	VALUE: $REPLY
			#EOF
			echo "$hifens STDIN $hifens"
			while read; do
				echo "- $REPLY"
			done < '/dev/stdin'
		fi
	# has data in stdin
	else
		#read; cat <<- EOF
		#	$hifens STDIN $hifens
		#	VALUE: $REPLY
		#EOF
		echo "$hifens STDIN $hifens"
		while read; do
			echo "- $REPLY"
		done < '/dev/stdin'
	fi
}

echo $'a\nb\nc d' > "$file"

#echo '> command: stdins'
#stdins
#separete
echo "> command: stdins a b 'c d'"
stdins a b 'c d'
separete
echo "> command: stdins <<< \"a b 'c d'\""
stdins <<< "a b 'c d'"
separete
echo "> command: echo \"a b 'c d'\" | stdins"
echo "a b 'c d'" | stdins
separete
echo "> command: stdins < file.txt"
stdins < "$file"
separete
echo "> command: cat file.txt | stdins"
cat "$file" | stdins

rm -f "$file"
