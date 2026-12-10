#!/bin/sh
# Renders the 4-second scroll-and-tap open (scroll.html) to an MP4, frame by
# frame. Needs Google Chrome and Xcode's command line tools.
#
#   ./video/render-scroll.sh            writes video/row-index-scroll.mp4
#   ./video/render-scroll.sh intercept  writes video/row-index-scroll-intercept.mp4
#
# The lineup and the tapped team live in LINEUP at the top of scroll.html.
set -e
DIR="$(cd "$(dirname "$0")" && pwd)"
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
FPS=60; FRAMES=240; JOBS=8
OUT="$DIR/row-index-scroll${1:+-$1}.mp4"

TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
mkdir "$TMP/frames"
echo "Rendering $FRAMES frames..."

frame() {
  i=$1; t=$(awk "BEGIN{print $i/$FPS}")
  "$CHROME" --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=1 \
    --window-size=1080,1920 --virtual-time-budget=4000 --allow-file-access-from-files \
    --user-data-dir="$TMP/prof$((i % JOBS))" \
    --screenshot="$TMP/frames/f$(printf %04d "$i").png" \
    "file://$DIR/scroll.html?t=$t" >/dev/null 2>&1
}
i=0
while [ $i -lt $FRAMES ]; do
  frame $i &
  i=$((i + 1))
  [ $((i % JOBS)) -eq 0 ] && wait
done
wait

n=$(ls "$TMP/frames" | wc -l | tr -d ' ')
[ "$n" -eq $FRAMES ] || { echo "Only $n of $FRAMES frames rendered"; exit 1; }
echo "Encoding..."
swift "$DIR/render-intro-encode.swift" "$TMP/frames" "$OUT" 2>/dev/null
echo "Done: $OUT"
