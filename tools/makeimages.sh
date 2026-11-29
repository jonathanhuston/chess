#!/bin/sh
# Makes the piece images the graphical interface (gui.icn) draws, from the
# artwork of the Swift chess program. Needs sips, which comes with macOS.
#
#	tools/makeimages.sh "/path/to/chess resources/Assets.xcassets"
#
# Gcon cannot scale an image, so each piece is stored at the size it is
# drawn: for 80-pixel squares in images/1x, and at twice that in images/2x
# for a display with two device pixels to the point (see gui.icn). The
# proportions are the Swift program's, which draws the pieces wider than
# the artwork: a piece fills 0.73 by 0.91 of its square, a pawn 0.45 by
# 0.72, and a fallen king lies 0.91 by 0.45.

assets=$1
if [ ! -d "$assets" ]; then
	echo "usage: tools/makeimages.sh /path/to/Assets.xcassets" >&2
	exit 1
fi

cd "$(dirname "$0")/.." || exit 2

# make NAME HEIGHT WIDTH: the size is for images/1x
make() {
	source="$assets/$1.imageset/$1.png"
	target=$(echo "$1" | tr -d ' ').png
	sips -z "$2" "$3" "$source" --out "images/1x/$target" > /dev/null || exit 1
	sips -z $(($2 * 2)) $(($3 * 2)) "$source" --out "images/2x/$target" > /dev/null || exit 1
}

mkdir -p images/1x images/2x
for color in White Black; do
	for piece in King Queen Rook Knight Bishop; do
		make "$color $piece" 73 58
	done
	make "$color Pawn" 58 36
	make "Dead $color King" 36 73
done
ls images/1x | wc -l | xargs echo "images made for each size:"
