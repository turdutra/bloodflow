#!/bin/bash
# Runs an image the way deploy/compose.yaml does and sends one generated clip through it.
# Usage: smoke.sh IMAGE     (needs docker, curl and python3)
set -euo pipefail
IMAGE=$1; T=$(mktemp -d); NAME=bloodflow-smoke-$$; chmod 755 "$T"; mkdir "$T/data" "$T/media"; chmod 777 "$T/data" "$T/media"
trap 'docker logs "$NAME" 2>&1 | tail -20; docker rm -f "$NAME" >/dev/null; docker run --rm --user 0 --entrypoint rm -v "$T:/t" "$IMAGE" -rf /t/data /t/media; rm -rf "$T"' EXIT
docker run --rm --user 568:568 -v "$T/media:/media" --entrypoint ffmpeg "$IMAGE" -nostdin -v error -f lavfi -i testsrc2=size=640x360:rate=24:duration=5 -f lavfi -i sine=duration=5 -c:v libx264 -c:a aac /media/clip.mkv
docker run -d --name "$NAME" --user 568:568 --read-only --tmpfs /tmp --cap-drop ALL --security-opt no-new-privileges --memory 4g --pids-limit 2000 \
  -p 127.0.0.1:19299:19200 -v "$T/data:/data" -v "$T/media:/media" "$IMAGE" >/dev/null
api() { curl -fsS -m 20 -b "$T/cookies" -c "$T/cookies" -H 'x-bloodflow: 1' "http://127.0.0.1:19299/api/$1" "${@:2}"; }
for _ in $(seq 60); do curl -s -o /dev/null http://127.0.0.1:19299/ && break; sleep 1; done
[ "$(curl -s -o /dev/null -w '%{http_code}' -H 'Host: evil.example' http://127.0.0.1:19299/)" = 403 ] || { echo "a website's own name can set it up"; exit 1; }
api setup -d '{"name":"boss","password":"0123456789"}' >/dev/null
[ "$(curl -s -o /dev/null -w '%{http_code}' -H 'x-bloodflow: 1' -d '{"name":"other","password":"0123456789"}' http://127.0.0.1:19299/api/setup)" = 401 ] || { echo "it can be set up twice"; exit 1; }
echo "about: $(api about)"; api about | grep -q '"sandbox":"on' || { echo "the sandbox is not on"; exit 1; }
[ "$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:19299/api/state)" = 401 ] || { echo "it answers without a login"; exit 1; }
docker exec "$NAME" bf-box -r /media/clip.mkv -- head -c 1 /media/clip.mkv >/dev/null || { echo "a boxed program cannot read its own file"; exit 1; }
docker exec "$NAME" bf-box -- cat /data/bloodflow.db >/dev/null 2>&1 && { echo "a boxed program can read the database"; exit 1; }
python3 - "$T" <<'P'
import json,sys
k=[('input.video',{}),('ff.start',{}),('ff.video',{'preset':'ultrafast'}),('ff.run',{}),('file.replace',{})]
doc={'nodes':[{'id':str(i),'kind':t,'config':c} for i,(t,c) in enumerate(k)],'edges':[{'from':str(i),'out':1,'to':str(i+1)} for i in range(len(k)-1)]}
json.dump({'id':0,'name':'hevc','doc':json.dumps(doc)},open(sys.argv[1]+'/flow.json','w'))
json.dump({'id':0,'name':'films','path':'/media','flow_id':1,'enabled':True,'extensions':'mkv','settle_s':0,'scan_s':5},open(sys.argv[1]+'/lib.json','w'))
P
api flows -d @"$T/flow.json" >/dev/null; api libraries -d @"$T/lib.json" >/dev/null
for _ in $(seq 120); do S=$(api files/all); case "$S" in *'"done"'*) break;; *'"failed"'*) echo "$S"; exit 1;; esac; sleep 1; done
CODEC=$(docker exec "$NAME" ffprobe -v error -select_streams v -show_entries stream=codec_name -of csv=p=0 /media/clip.mkv)
[ "$CODEC" = hevc ] || { echo "the clip is still $CODEC"; exit 1; }
docker exec "$NAME" test -f /data/trash/clip.mkv || { echo "the original is not in the trash"; exit 1; }
time docker stop -t 30 "$NAME" >/dev/null; [ "$(docker inspect -f '{{.State.ExitCode}}' "$NAME")" = 0 ] || { echo "it did not stop cleanly"; exit 1; }
echo "the image works"
