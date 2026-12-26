#!/usr/bin/env bash

# CLI Vulnerable machines searcher
#
# @description: This tool is a CLI adaptation of https://htbmachines.github.io/
# allowing you to search solved machines by S4vitar
#
# @author: LazyBean
# @version 0.5.3
# @dependencies: curl, biome, awk, grep, sed, sha256sum, tput

stop_program() {
	printf '\n\nExiting program...\n\n' >&2
	tput cnorm

}

on_sigint() {
	stop_program
	exit 130 # 128 + signal number (2)
}

on_sigterm() {
	stop_program
	exit 143 # 128 + signal number (15)
}

# Traps SIGINT (signal 2) and executes the previously defined on_sigint function.
# This signal is commonly triggered by the `ctrl + c` shortcut or by the command
# `kill -INT PID`
trap on_sigint INT
trap on_sigterm TERM

set -o pipefail
shopt -s dotglob # Include hidden files in globs

declare -r SCRIPT_NAME=${0##*/} \
	MAIN_URL='https://htbmachines.github.io/bundle.js'

declare -r FILE='bundle.js' \
	FILE_FMT='bundle_fmt.js' \
	FILE_TMP='bundle.js.tmp'

# Color only if stdout and stderr are terminals, NO_COLOR is unset or empty, and
# TERM isn't "dumb"
if [[ -t 1 && -t 2 && -z ${NO_COLOR:-} && ${TERM:-} != dumb ]]; then
	declare -r RED=$'\e[1;31m' \
		GREEN=$'\e[1;32m' \
		YELLOW=$'\e[1;33m' \
		BLUE=$'\e[1;34m' \
		PURPLE=$'\e[1;35m' \
		TURQUOISE=$'\e[1;36m' \
		GRAY=$'\e[1;37m' \
		DARK_GRAY=$'\e[1;90m' \
		LIGHT_RED=$'\e[1;91m' \
		LIGHT_GREEN=$'\e[1;92m' \
		LIGHT_YELLOW=$'\e[1;93m' \
		LIGHT_BLUE=$'\e[1;94m' \
		PINK=$'\e[1;95m' \
		LIGHT_CYAN=$'\e[1;96m' \
		WHITE=$'\e[1;97m' \
		ORANGE=$'\e[1;38;5;208m' \
		END=$'\e[0m'
else
	# shellcheck disable=SC2034
	declare -r RED='' GREEN='' YELLOW='' BLUE='' PURPLE='' TURQUOISE='' GRAY='' \
		DARK_GRAY='' LIGHT_RED='' LIGHT_GREEN='' LIGHT_YELLOW='' \
		LIGHT_BLUE='' PINK='' LIGHT_CYAN='' WHITE='' ORANGE='' END=''
fi

OPTERR=0

# Color functions

# Usage: printfc COLOR TEXT...
printfc() {
	local color="$1"
	shift

	printf '%s%s%s\n' "$color" "$*" "$END"
}

# Default messages
ok() { printfc "$GREEN" '[ OK ]' "$@"; }
info() { printfc "$BLUE" '[INFO]' "$@"; }
warn() { printfc "$YELLOW" '[WARN]' "$@" >&2; }
error() { printfc "$RED" '[FAIL]' "$@" >&2; }

# Usage: print_option SHORT LONG ARGUMENT DESCRIPTION
print_option() {
	printf '  %s%s%s, %s%-14s%s%s%-12s%s%s\n' \
		"$BLUE" "$1" "$END" \
		"$BLUE" "$2" "$END" \
		"$LIGHT_GREEN" "$3" "$END" \
		"$4"
}

usage() {
	printfc "$PURPLE" 'Usage:'
	printf '  %s %s[OPTION]%s\n' "$SCRIPT_NAME" "$LIGHT_GREEN" "$END"
	printf '  %s %s[FILTERS]...%s\n\n' "$SCRIPT_NAME" "$LIGHT_GREEN" "$END"

	printfc "$PURPLE" 'Options:'
	print_option -h --help '' 'Show this help and exit'
	print_option -u --update '' 'Download or update required files'
	echo
	print_option -m --machine MACHINE 'Search by the machine name'
	print_option -i --ip IP 'Search by the machine IP address'
	echo
	print_option -I --get-ip MACHINE "Get the machine's IP"
	print_option -y --youtube MACHINE "Get the machine's YouTube link"
	echo

	printfc "$PURPLE" 'Filters (can be combined; machines must match all of them):'
	print_option -d --difficulty DIFFICULTY 'Filter machines by difficulty'
	print_option -o --os OS 'Filter machines by OS'
	print_option -s --skill SKILL 'Filter machines by skill'
}

search_machine_on_file() {
	if [ $# -lt 1 ]; then
		return
	fi

	local machine="$1" match

	match="$(awk "/name: \"$machine\"/,/resuelta:/" "$FILE_FMT" \
		| grep -vE "(id|sku|resuelta):" \
		| tr -d '",' \
		| sed 's/^ *//')"

	if [ -z "$match" ]; then
		error "Machine $machine not found"
		exit 1
	fi

	echo "$match"
}

search_machine_on_str() {
	if [ $# -ne 2 ]; then
		return
	fi

	local machine="$1" str="$2" match

	match="$(awk "/name: \"$machine\"/,/resuelta:/" <<< "$str" \
		| grep -vE "(id|sku|resuelta):" \
		| tr -d '",' \
		| sed 's/^ *//')"

	if [ -z "$match" ]; then
		error "Machine $machine not found"
		exit 1
	fi

	echo "$match"
}

search_machine_by_ip() {
	local ip="$1" str machine
	str=$(grep "ip: \"$ip\"" -B 7 -A 10 $FILE_FMT)

	if [ -z "$str" ]; then
		error "No machine matches the IP $ip"
		exit 1
	fi

	machine="$(grep -m 1 "name: " <<< "$str" \
		| sed -E 's/^\s*name: "(.*)",/\1/')"

	search_machine_on_str "$machine" "$str"
}

get_x_from_machine() {
	local machine="$1" x="$2" match value

	match=$(search_machine_on_file "$machine") || exit
	value=$(grep "^$x:" <<< "$match" | sed "s/^$x:\s*//")

	if [ -z "$value" ]; then
		error "There's no field $x for machine $machine"
		exit 1
	fi

	echo "$value"
}

fail_update() {
	error "$@"
	tput cnorm
	exit 1
}

update_files() {
	tput civis

	if [ ! -f "$FILE" ]; then
		info "Downloading required files..."
		curl -sf "$MAIN_URL" -o "$FILE" \
			|| fail_update "Files couldn't be downloaded"
		info "All files have been downloaded!"

	else
		info "Checking for updates..."
		curl -sf "$MAIN_URL" -o "$FILE_TMP" \
			|| fail_update "Updates couldn't be downloaded"

		# When using
		declare -r FILE_HASH="$(sha256sum < $FILE)" \
			FILE_TMP_HASH="$(sha256sum < $FILE_TMP)"

		if [ "$FILE_HASH" == "$FILE_TMP_HASH" ]; then
			info "Files already updated!"
		else
			info "Files updated succesfully!"
		fi
	fi

	biome format --stdin-file-path="$FILE" < "$FILE" > "$FILE_FMT" 2> /dev/null \
		|| error 'File could not be formatted'

	tput cnorm
}

get_machines_with_x() {
	local x="$1" str match

	if [ -z "$x" ]; then
		return
	fi

	str="$(grep "\"$x\"" -B 10 -A 10 $FILE_FMT)"

	match="$(grep 'name:' <<< "$str" \
		| tr -d '",' \
		| sed -E 's/^ *name:\s*(.*)/\1/')"

	if [ -z "$match" ]; then
		error "No machines found with the property $x"
	fi

	echo "$match"
}

filter_machines() {
	local difficulty="$1" os="$2" skill="$3" \
		match_difficulty match_os match_skill

	match_difficulty="$(get_machines_with_x "$difficulty")"
	match_os="$(get_machines_with_x "$os")"
	match_skill="$(get_machines_with_x "$skill")"

	if [ -z "$match_difficulty$match_os$match_skill" ]; then
		error 'No matches found with applied filters'
	fi

	sort -u <<< "$match_difficulty$match_os$match_skill" \
		| column
}

machine_opt() {
	local arg="$1" machine

	machine="$(search_machine_on_file "$arg")"

	if [ "$machine" ]; then
		info "Showing info about the machine: $arg"
		echo -e "\n$machine"
	fi
}

ip_opt() {
	local arg="$1" machine

	machine="$(search_machine_by_ip "$arg")"

	if [ "$machine" ]; then
		info "Showing info about the machine: $arg"
		echo -e "\n$machine"
	fi
}

get_x_opt() {
	local arg1="$1" arg2="$2" x

	x="$(get_x_from_machine "$OPTARG" "$arg2")"

	if [ -z "$x" ]; then
		exit 1
	fi

	# echo "$arg1" "$arg2" "$x"

	case "$arg2" in
		ip)
			info "The IP address for the machine $arg1 is:"
			echo
			printfc "$LIGHT_GREEN" "$x"
			;;
		youtube)
			info "The YouTube video link for the machine $arg1 is:"
			echo
			printfc "$LIGHT_GREEN" "$x"
			;;
	esac

}

declare difficulty os skill

# Leading ':' enables silent error reporting; '-:' catches long options
while getopts ":m:hui:I:y:d:o:s:-:" arg; do
	case $arg in
		m) machine_opt "$OPTARG" ;;
		i) ip_opt "$OPTARG" ;;
		h) usage ;;
		u) update_files ;;
		I) get_x_opt "$OPTARG" "ip" ;;
		y) get_x_opt "$OPTARG" "youtube" ;;
		d)
			difficulty="$OPTARG"; continue
			;;
		o)
			os="$OPTARG"; continue
			;;
		s)
			skill="$OPTARG"; continue
			;;
		-)
			opt=${OPTARG%%=*} # name without "=value"
			case $opt in
				help) usage ;;
				update) update_files ;;
				machine | ip | get-ip | youtube | difficulty | os | skill)
					if [[ $OPTARG == *=* ]]; then
						val=${OPTARG#*=} # --ip=VALUE
					else
						val=${!OPTIND-} # --ip VALUE
						((OPTIND++))
					fi

					if [[ -z $val ]]; then
						error "--$opt requires an argument"
						usage >&2
						exit 1
					fi

					case $opt in
						machine) machine_opt "$val" ;;
						ip) ip_opt "$val" ;;

						get-ip) get_x_opt "$val" "ip" ;;
						youtube) get_x_opt "$val" "youtube" ;;

						difficulty)
							difficulty="$val"; continue
							;;
						os)
							os="$val"; continue
							;;
						skill)
							skill="$val"; continue
							;;
					esac

					;;
				*)
					error "unknown option --$opt"
					usage >&2
					exit 1
					;;
			esac
			;;
		:)
			error "-$OPTARG requires at least one argument"
			usage >&2
			exit 1
			;;
		*)
			error "unknown option -$OPTARG"
			usage >&2
			exit 1
			;;
	esac

	exit # Keep the status of the command that ran
done

if [ -n "$difficulty$os$skill" ]; then
	filter_machines "$difficulty" "$os" "$skill"
	exit
fi

# Only reached when no option was given
usage >&2
exit 1
