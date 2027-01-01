#!/bin/bash
# Runs an image the way deploy/compose.yaml does and sends one generated clip through it.
# Usage: smoke.sh IMAGE     (needs docker, curl and python3)
set -euo pipefail
IMAGE=$1; T=$(mktemp -d); NAME=bloodflow-smoke-$$; chmod 755 "$T"; mkdir "$T/data" "$T/media"; chmod 777 "$T/data" "$T/media"
trap 'docker logs "$NAME" 2>&1 | tail -20; docker rm -f "$NAME" >/dev/null; docker run --rm --user 0 --entrypoint rm -v "$T:/t" "$IMAGE" -rf /t/data /t/media; rm -rf "$T"' EXIT
docker run --rm --user 568:568 -v "$T/media:/media" --entrypoint ffmpeg "$IMAGE" -nostdin -v error -f lavfi -i testsrc2=size=640x360:rate=24:duration=5 -f lavfi -i sine=duration=5 -c:v libx264 -c:a aac /media/clip.mkv
docker run -d --name "$NAME" --user 568:568 --read-only --tmpfs /tmp --cap-drop ALL --security-opt no-new-privileges --memory 4g --pids-limit 2000 \
  -e BF_URL=https://films.example.org -p 127.0.0.1:19299:19200 -v "$T/data:/data" -v "$T/media:/media" "$IMAGE" >/dev/null
api() { curl -fsS -m 20 -b "$T/cookies" -c "$T/cookies" -H 'x-bloodflow: 1' -H 'Host: films.example.org' "http://127.0.0.1:19299/api/$1" "${@:2}"; }
for _ in $(seq 60); do curl -s -o /dev/null http://127.0.0.1:19299/ && break; sleep 1; done
[ "$(curl -s -o /dev/null -w '%{http_code}' -H 'Host: evil.example' http://127.0.0.1:19299/)" = 403 ] || { echo "a website's own name can set it up"; exit 1; }
api setup -d '{"name":"boss","password":"0123456789"}' >/dev/null
[ "$(curl -s -o /dev/null -w '%{http_code}' -H 'x-bloodflow: 1' -d '{"name":"other","password":"0123456789"}' http://127.0.0.1:19299/api/setup)" = 401 ] || { echo "it can be set up twice"; exit 1; }
echo "about: $(api about)"; api about | grep -q '"sandbox":"on' || { echo "the sandbox is not on"; exit 1; }
[ "$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:19299/api/state)" = 401 ] || { echo "it answers without a login"; exit 1; }
# Every kind of program once: filters, fonts, other encoders, archives, documents and photos.
docker run --rm --user 568:568 --tmpfs /tmp --workdir /tmp --entrypoint sh "$IMAGE" -euc '
  f="ffmpeg -nostdin -v error -y"; printf "1\n00:00:00,000 --> 00:00:02,000\nHello\n" > s.srt
  $f -f lavfi -i testsrc2=size=320x240:duration=1 -pix_fmt yuv420p10le -c:v libx265 -x265-params log-level=error:colorprim=bt2020:transfer=smpte2084:colormatrix=bt2020nc -color_primaries bt2020 -color_trc smpte2084 -colorspace bt2020nc h.mkv
  $f -i h.mkv -vf zscale=t=linear:npl=100,format=gbrpf32le,zscale=p=bt709,tonemap=hable:desat=0,zscale=t=bt709:m=bt709:r=tv,format=yuv420p,subtitles=s.srt -c:v libx264 k.mkv
  $f -i k.mkv -c:v libsvtav1 -preset 12 a.mkv; $f -i a.mkv -frames:v 1 p.webp; $f -i a.mkv -frames:v 1 p.jpg
  bsdtar -c --format 7zip -f x.7z p.jpg; bsdtar -tf x.7z >/dev/null; exiftool p.jpg >/dev/null; pdftotext -v 2>/dev/null
  $f -f lavfi -i color=white:size=1200x300 -vf "drawtext=text=Words on paper:fontsize=90:x=60:y=90" -frames:v 1 w.png
  tesseract w.png w -l eng+por --dpi 200 -c textonly_pdf=1 pdf 2>/dev/null; qpdf --empty --pages w.pdf -- v.pdf; pdftotext v.pdf - | grep -q "Words on paper"' || { echo "a program in the image does not work"; exit 1; }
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

# And deploy/compose.yaml as it is: only the media folder, image and port change.
C="$T/compose"; mkdir -p "$C/media"; sudo chown 0:0 "$C/media"; sudo chmod 755 "$C/media"
sed -e "s|/mnt/pool/media|$C/media|; s|image: .*|image: $IMAGE|; s|\"19200:19200\"|\"127.0.0.1:19298:19200\"|" "$(dirname "$0")/../deploy/compose.yaml" > "$C/compose.yaml"
dc() { docker compose -p bfsmoke -f "$C/compose.yaml" "$@"; }
end() { dc down -v -t 20 >/dev/null 2>&1 || true; sudo rm -rf "$C"; }
# A media folder it may not write in has to be named.
dc up -d >/dev/null 2>&1; sleep 5; SAID=$(dc logs bloodflow 2>&1 | grep -m1 'stopped:' || true); echo "$SAID"
case "$SAID" in *"user 568"*"may not write in /media"*) ;; *) echo "it does not say what is wrong"; end; exit 1;; esac
sudo chown 568:568 "$C/media"; dc up -d --force-recreate >/dev/null 2>&1
for _ in $(seq 60); do curl -s -o /dev/null http://127.0.0.1:19298/ && break; sleep 1; done
R=$(curl -s -o /dev/null -w '%{http_code}' -H 'x-bloodflow: 1' -d '{"name":"boss","password":"0123456789"}' http://127.0.0.1:19298/api/setup)
O=$(sudo stat -c '%u:%g %a' "$C/media/.bloodflow/temp" "$C/media/.bloodflow/trash" | tr '\n' ' '); dc logs bloodflow 2>&1 | tail -2
dc up -d --force-recreate >/dev/null 2>&1; sleep 4; A=$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:19298/api/state); end
[ "$R" = 200 ] || [ "$R" = 204 ] || { echo "the compose file does not start: setup answered $R"; exit 1; }
[ "$O" = "568:568 700 568:568 700 " ] || { echo "the folders are not as they should be: $O"; exit 1; }
[ "$A" = 401 ] || { echo "the account is gone in a new container: $A"; exit 1; }
echo "the compose file works"
