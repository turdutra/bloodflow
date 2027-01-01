#!/bin/bash
# Starts BloodFlow on port 19330 with generated clips, and stand-ins for qBittorrent, TMDb and a language model.
# Usage: server.sh NEW_EMPTY_FOLDER. Then, in a folder where `npm install playwright` was run, in this order:
#   node 9-variables.mjs FOLDER; node 8-library.mjs FOLDER; node 6-paths.mjs FOLDER; node 7-labels.mjs FOLDER; node 5-fileflows.mjs FOLDER; node 4-assistant.mjs FOLDER; node 1-flows.mjs FOLDER; node a-books.mjs FOLDER; REAL=1 node 2-everything-else.mjs FOLDER; node 3-layout.mjs
# b-already.mjs, c-deleted.mjs, d-tags.mjs, e-together.mjs, f-setup.mjs, g-tidy.mjs and k-series.mjs each want a fresh server of their own.
# Without REAL=1 the page comes from ui/index.html, so a change needs no rebuild.
set -u
S=$(realpath "${1:?give a new empty folder}"); R=$(realpath "$(dirname "$0")/../.."); P=19330
mkdir -p "$S/lib/movies" "$S/lib/tv" "$S/clips" "$S/downloads/Film.One.2020.1080p-GRP/Sample" "$S/downloads/Show.Name.S01.1080p"
for x in Film.One.2020.1080p-GRP/film.one.mkv Film.One.2020.1080p-GRP/Sample/sample.mkv Film.One.2020.1080p-GRP/film.one.en.srt Loose.Film.2019.mkv Show.Name.S01.1080p/Show.Name.S01E01.mkv Show.Name.S01.1080p/Show.Name.S01E02.mkv Twin.Film.2001.mkv; do echo "$x" > "$S/downloads/$x"; done
for i in 1 2 3; do [ -f "$S/clips/clip $i.mkv" ] || ffmpeg -nostdin -v error -f lavfi -i "testsrc2=size=1280x720:rate=24:duration=$((i*15))" -f lavfi -i "sine=duration=$((i*15))" -c:v libx264 -preset ultrafast -crf 14 -c:a aac "$S/clips/clip $i.mkv"; done
echo broken > "$S/clips/broken.mkv"
fake() { python3 - "$R/src/$1" "const $2: str = r#\"" "$3" <<'P'
import sys
t=open(sys.argv[1]).read();i=t.index(sys.argv[2])+len(sys.argv[2]);open(sys.argv[3],'w').write(t[i:t.index('"#\n',i)])
P
}
fake torrents_tests.blood FAKE "$S/fake.py"; python3 -I "$S/fake.py" "$S" "$S" &
mkdir "$S/llm"; fake assistant_tests.blood LLM "$S/llm/fake.py"; python3 -I "$S/llm/fake.py" "$S/llm" &
sleep 1; echo "fake qBittorrent and TMDb on port $(cat "$S/port"), fake language model on port $(cat "$S/llm/port")"
# Comics and EPUBs are opened with Python, which the box has to see where it is not the one of the system.
export BF_BOX_SEE=${BF_BOX_SEE:-$(python3 -c 'import sys,os;print(":".join({os.path.realpath(p) for p in (sys.prefix,sys.base_prefix)} | {sys.prefix}))')}
PATH=$R/build:$PATH BF_DATA=$S/data BF_PORT=$P exec "$R/build/bloodflow"
