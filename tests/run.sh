#!/bin/sh
# Runs the rule tests, the brain tests, the command line test, the tests of
# the graphical interface (on a hidden canvas: no window appears), the render
# test, then perft on six reference positions.
# Needs gcon and python3 on the PATH; can be started from any directory.
#
#	tests/run.sh		quick (about 30 seconds)
#	tests/run.sh full	deeper perft (a few seconds more)
#
# The exit status is 0 only if everything passed.

cd "$(dirname "$0")/.." || exit 2

status=0
printf 'g2h1N\ndraw\n' | gcon run tests/rules_test.icn || status=1
echo
gcon run tests/brain_test.icn || status=1
echo
tests/cli_test.sh || status=1
echo
gcon run tests/gui_test.icn || status=1
echo
python3 tests/render_test.py || status=1
echo
gcon run tests/perft.icn "$@" || status=1
exit $status
