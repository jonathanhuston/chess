#!/bin/sh
# Tests of the command line: the options, the help text, and what happens
# when an option is wrong. Runs the real programs from source with gcon.
#
#	tests/cli_test.sh
#
# Prints PASS or FAIL lines; the exit status is 1 if anything failed.

cd "$(dirname "$0")/.." || exit 2

failed=0
out=$(mktemp)
err=$(mktemp)
trap 'rm -f "$out" "$err"' EXIT

# run PROGRAM INPUT ARGS...: runs it with INPUT on standard input and leaves
# its output in $out, its error output in $err and its exit status in $status
run() {
	program=$1
	input=$2
	shift 2
	printf "$input" | gcon run "$program.icn" "$@" > "$out" 2> "$err"
	status=$?
}

check() {
	if [ "$2" = yes ]; then
		echo "PASS  $1"
	else
		echo "FAIL  $1"
		failed=$((failed + 1))
	fi
}

has() { grep -q -e "$1" "$2"; }
firstmove() { grep -m1 -E '^1\. [a-h]' "$out" | sed -e 's/^1\. \.* *//'; }

# --- help ---

run chess '' -h
check "-h exits with status 0" "$([ $status = 0 ] && echo yes)"
check "-h shows a usage line naming the program" "$(has '^usage: chess ' "$out" && echo yes)"
for option in '-b, --black' '-g, --gui' '-m, --marks' '-c N, --selfplay N' '-d N, --depth N' '-h, --help'; do
	check "-h describes $option" "$(has "$option" "$out" && echo yes)"
done
check "-h gives the default depth" "$(has 'default is 5' "$out" && echo yes)"
check "-h explains how to enter a move" "$(has 'e2e4' "$out" && echo yes)"
help=$(cat "$out")

run chess '' --help
check "--help prints the same as -h" "$([ "$(cat "$out")" = "$help" ] && echo yes)"

run chess '' -b -h
check "-h after another option still shows the help" "$(has '^usage: chess ' "$out" && echo yes)"

run chessless '' -h
check "chessless -h names chessless" "$(has '^usage: chessless ' "$out" && echo yes)"

# --- depth ---
# One ply deep the brain develops a knight; five plies deep it opens e2e4.

run chess 'draw\n' -b
check "by default the computer searches five plies (opens e2e4)" "$([ "$(firstmove)" = e2e4 ] && echo yes)"

run chess 'draw\n' -b -d 1
check "-d 1 makes it search one ply (opens b1c3)" "$([ "$(firstmove)" = b1c3 ] && echo yes)"

run chess 'draw\n' -d 1 -b
check "the options can come in either order" "$([ "$(firstmove)" = b1c3 ] && echo yes)"

run chess 'draw\n' --black --depth 1
check "--black and --depth are the long forms" "$([ "$(firstmove)" = b1c3 ] && echo yes)"

run chess '' -c 1 -d 1
check "-c 1 -d 1 plays a whole game against itself" "$([ $status = 0 ] && has '^Game: 1' "$out" && echo yes)"

run chess '' --selfplay 1 --depth 1
check "--selfplay is the long form of -c" "$([ $status = 0 ] && has '^Game: 1' "$out" && echo yes)"

run chessless 'draw\n' -d 3
check "chessless accepts -d" "$([ $status = 0 ] && has '^Draw\.' "$out" && echo yes)"

# --- the forms that already existed ---

run chess 'e2e4\ndraw\n'
check "with no option you play White" "$([ $status = 0 ] && has '^1\. e2e4 ' "$out" && has '^Draw\.' "$out" && echo yes)"

# --- mistakes ---

mistake() {
	name=$1
	wanted=$2
	shift 2
	run chess '' "$@"
	check "$name: exits with status 1" "$([ $status = 1 ] && echo yes)"
	check "$name: says \"$wanted\"" "$(has "$wanted" "$err" && echo yes)"
	check "$name: points to -h and starts no game" "$(has "chess -h" "$err" && [ ! -s "$out" ] && echo yes)"
}

mistake "-d without a number" "needs a depth" -d
mistake "-d 0" "needs a depth" -d 0
mistake "-d abc" "needs a depth" -d abc
mistake "-d 2.5" "needs a depth" -d 2.5
mistake "-c without a number" "needs a number of games" -c
mistake "-c 0" "needs a number of games" -c 0
mistake "an unknown option" "unknown option -x" -x
mistake "-b with -c" "not both" -b -c 1
mistake "-g with -c" "cannot be used with -c" -g -c 1
mistake "-m without -g" "only works with -g" -m
mistake "--marks without -g" "only works with -g" -b --marks
mistake "-c with --gui" "cannot be used with -c" -c 1 --gui

echo
if [ $failed = 0 ]; then
	echo "command line test: all passed"
else
	echo "command line test: $failed failed"
	exit 1
fi
