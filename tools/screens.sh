#!/bin/sh
# Screen-size check (Conor's rule, 14 Dec 2026: everything must look and work
# right on every screen size). Renders the given levels at a tall phone, a
# standard phone, a very tall phone and a tablet shape, into <out>/<size>/.
#   tools/screens.sh <out_dir> 5-1 5-2 ...
out=$1; shift
for size in 720x1280 720x1560 720x1600 900x1200; do
  mkdir -p "$out/$size"
  xvfb-run -a godot --path game --rendering-driver opengl3 --resolution $size \
    -s res://tools/level_shots.gd -- "$out/$size" "$@" > /dev/null 2>&1
done
echo "screens in $out"
