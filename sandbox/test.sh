#!/bin/bash
# Tries to get out of the box, and checks that real work still gets done in it. Usage: test.sh BF_BOX
set -u
BOX=$(realpath "$1"); T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; mkdir "$T/in" "$T/out" "$T/secret"; bad=0
echo key > "$T/secret/db"; ffmpeg -nostdin -v error -f lavfi -i testsrc2=size=320x240:duration=2 -c:v libx264 "$T/in/a.mkv" || exit 1
box() { "$BOX" -r "$T/in/a.mkv" -w "$T/out" "$@"; }
no() { local what=$1; shift; if box "$@" >/dev/null 2>&1; then echo "NOT REFUSED: $what"; bad=1; else echo "refused: $what"; fi; }
yes() { local what=$1; shift; if "$@" >"$T/log" 2>&1; then echo "works: $what"; else echo "BROKEN: $what: $(tail -1 "$T/log")"; bad=1; fi; }
echo "check says: $("$BOX" --check)"
no "reading another file" -- cat "$T/secret/db"
no "writing another file" -- dd if=/dev/zero "of=$T/secret/db" count=1
no "a new file beside the input" -- touch "$T/in/new"
no "changing the input" -- truncate -s 0 "$T/in/a.mkv"
no "removing the input" -- rm "$T/in/a.mkv"
no "a hard link out" -- ln "$T/in/a.mkv" "$T/out/hard"
no "changing the mode of the input" -- chmod 777 "$T/in/a.mkv"
ln -s "$T/secret/db" "$T/out/link"; no "reading through a link" -- cat "$T/out/link"
"$BOX" -r "$T/out/link" -- cat "$T/out/link" >/dev/null 2>&1 && { echo "NOT REFUSED: a link given as input"; bad=1; } || echo "refused: a link given as input"
bash -c 'exec 3<>/dev/udp/127.0.0.1/9' || { echo "BROKEN: the network test itself"; bad=1; }
no "the network" -- bash -c 'exec 3<>/dev/udp/127.0.0.1/9'
no "the network, with the graphics card" -g -- bash -c 'exec 3<>/dev/udp/127.0.0.1/9'
no "signals to others" -- bash -c "kill -0 $$"
no "the environment of others" -- cat "/proc/$$/environ"
no "starting other programs" -- bash -c '/bin/true; exit $?'
yes "starting them when asked" box -p -- bash -c '/bin/true; exit $?'
no "more memory than allowed" -m 200 -- dd if=/dev/zero of=/dev/null bs=400M count=1
no "a file larger than allowed" -f 5 -- dd if=/dev/zero "of=$T/out/big" bs=1M count=20
[ -z "$(BF_PASSWORD=x box -- env | grep BF_)" ] && echo "refused: passwords in the environment" || { echo "NOT REFUSED: passwords in the environment"; bad=1; }
yes "x265" box -- ffmpeg -nostdin -v error -y -i "$T/in/a.mkv" -c:v libx265 -x265-params log-level=error "$T/out/b.mkv"
yes "x264, two threads" box -- ffmpeg -nostdin -v error -y -i "$T/in/a.mkv" -c:v libx264 -threads 2 "$T/out/c.mkv"
if ffmpeg -nostdin -v error -f lavfi -i color=size=256x256:duration=0.1 -c:v hevc_nvenc -f null - 2>/dev/null; then
  yes "NVENC with decoding on the card" box -g -- ffmpeg -nostdin -v error -y -hwaccel cuda -i "$T/in/a.mkv" -c:v hevc_nvenc "$T/out/d.mkv"
else echo "skipped: no NVIDIA card here"; fi
exit $bad
