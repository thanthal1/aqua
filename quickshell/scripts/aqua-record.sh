#!/bin/bash
# AQUA screen recorder: video from wf-recorder, sound from PipeWire.
#
#   aqua-record.sh start [--output NAME | --region "X,Y WxH"] [--audio off|system|mic] [--dir DIR]
#   aqua-record.sh stop      stop the recording in progress (it then saves)
#   aqua-record.sh status    prints "recording" or "idle"
#   aqua-record.sh notify FILE SECONDS   the "Recording saved" bubble, with
#                            Open / Show in Files (waits for the click)
#
# `start` runs until stopped (stop, Ctrl+C, or SIGTERM) and prints one line
# per change for the shell to follow:
#   recording FILE · saving · saved FILE SECONDS · error MESSAGE
#
# Sound is recorded on its own and joined to the video when you stop. System
# sound listens to what's playing on the default output, which never changes
# a Bluetooth headset's mode; only "mic" records a microphone (a Bluetooth
# headset's own mic would switch it to call quality while recording).
set -u
RUN="${XDG_RUNTIME_DIR:-/tmp}/aqua-record"
PIDFILE="$RUN.pid"

running() { [ -f "$PIDFILE" ] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; }

notify() {
  local f="$1" secs="${2:-0}" thumbs th uri act
  thumbs="${XDG_CACHE_HOME:-$HOME/.cache}/aqua/recordings"; mkdir -p "$thumbs"
  th="$thumbs/$(basename "$f" .mp4).jpg"
  ffmpeg -v error -y -ss 0.3 -i "$f" -frames:v 1 -vf "scale=480:-2" "$th" 2>/dev/null || th=video-x-generic
  act=$(notify-send -a "Screen Recorder" -i "$th" -A open=Open -A show="Show in Files" \
        "Recording saved" "$(basename "$f") · $((secs / 60)):$(printf %02d $((secs % 60)))")
  case "$act" in
    open) xdg-open "$f" ;;
    show)
      uri=$(python3 -c 'import pathlib, sys; print(pathlib.Path(sys.argv[1]).as_uri())' "$f")
      gdbus call --session --dest org.freedesktop.FileManager1 --object-path /org/freedesktop/FileManager1 \
        --method org.freedesktop.FileManager1.ShowItems "['$uri']" "" >/dev/null 2>&1 || xdg-open "$(dirname "$f")" ;;
  esac
}

case "${1:-}" in
  notify) notify "${2:?file}" "${3:-0}"; exit 0 ;;
  stop)   running && kill -TERM "$(cat "$PIDFILE")"; exit 0 ;;
  status) running && echo recording || echo idle; exit 0 ;;
  start)  shift ;;
  *)      sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'; exit 2 ;;
esac

if running; then echo "error A recording is already running"; exit 1; fi

region=""; output=""; audio=system
dir="${XDG_VIDEOS_DIR:-$HOME/Videos}/Recordings"
while [ $# -gt 0 ]; do
  case "$1" in
    --region) region="$2"; shift 2 ;;
    --output) output="$2"; shift 2 ;;
    --audio)  audio="$2"; shift 2 ;;
    --dir)    [ -n "$2" ] && dir="$2"; shift 2 ;;
    *) echo "error Unknown option $1"; exit 2 ;;
  esac
done

mkdir -p "$dir" || { echo "error Can't create $dir"; exit 1; }
name="Recording from $(date '+%Y-%m-%d %H-%M-%S')"
final="$dir/$name.mp4"
tmp=$(mktemp -d "$RUN.XXXXXX") || exit 1
echo $$ > "$PIDFILE"
cleanup() { rm -rf "$tmp"; [ "$(cat "$PIDFILE" 2>/dev/null)" = "$$" ] && rm -f "$PIDFILE"; }
trap cleanup EXIT

# Hardware H.264 when the GPU can really do it (VA-API: Intel needs
# intel-media-driver, AMD's comes with mesa), the CPU otherwise. Whether
# the GPU can is found by encoding one tiny frame, once per boot: a driver
# file being there proves nothing (mesa ships AMD's on Intel machines too).
cache="$RUN.encoder"
if [ ! -s "$cache" ]; then
  if [ -e /dev/dri/renderD128 ] && ffmpeg -v error -init_hw_device vaapi=va:/dev/dri/renderD128 \
       -f lavfi -i nullsrc=s=256x256 -frames:v 1 -vf format=nv12,hwupload -c:v h264_vaapi -f null - >/dev/null 2>&1; then
    echo gpu > "$cache"
  else
    echo cpu > "$cache"
  fi
fi
if [ "$(cat "$cache")" = gpu ]; then
  enc=(-c h264_vaapi -d /dev/dri/renderD128)
else
  # H.264 in 4:2:0 needs even sizes; an area can come out odd in pixels
  enc=(-c libx264 -p preset=veryfast -p crf=23 -x yuv420p -F "crop=trunc(iw/2)*2:trunc(ih/2)*2")
fi

geo=()
[ -n "$region" ] && geo=(-g "$region")
[ -n "$output" ] && geo=(-o "$output")

stop=0
trap 'stop=1' INT TERM

# Matroska while recording: it's still readable if anything dies mid-way
wf-recorder -y "${geo[@]}" "${enc[@]}" -f "$tmp/video.mkv" > "$tmp/video.log" 2>&1 &
vpid=$!
apid=""
case "$audio" in
  system) pw-record -P '{ stream.capture.sink = true node.name = aqua-record media.name = "AQUA screen recording" }' "$tmp/audio.wav" > "$tmp/audio.log" 2>&1 & apid=$! ;;
  mic)    pw-record -P '{ node.name = aqua-record media.name = "AQUA screen recording" }' "$tmp/audio.wav" > "$tmp/audio.log" 2>&1 & apid=$! ;;
esac
started=$(date +%s.%N)
echo "recording $final"

while [ "$stop" = 0 ] && kill -0 "$vpid" 2>/dev/null; do
  sleep 0.25 & wait $! 2>/dev/null
done
seconds=$(awk -v a="$started" -v b="$(date +%s.%N)" 'BEGIN { printf "%d", b - a + 0.5 }')

# stop both recorders and give them a moment to finish their files
for p in $vpid $apid; do kill -TERM "$p" 2>/dev/null; done
for _ in $(seq 1 40); do
  alive=0; for p in $vpid $apid; do kill -0 "$p" 2>/dev/null && alive=1; done
  [ "$alive" = 0 ] && break
  sleep 0.2
done
for p in $vpid $apid; do kill -KILL "$p" 2>/dev/null; done
wait 2>/dev/null

if [ ! -s "$tmp/video.mkv" ]; then
  echo "error $(grep -v '^\s*$' "$tmp/video.log" | tail -1 | cut -c1-160)"
  exit 1
fi

echo saving
if [ -s "$tmp/audio.wav" ]; then
  ffmpeg -v error -y -i "$tmp/video.mkv" -i "$tmp/audio.wav" -map 0:v -map 1:a \
         -c:v copy -c:a aac -b:a 160k -shortest -movflags +faststart "$final" 2> "$tmp/mux.log"
else
  ffmpeg -v error -y -i "$tmp/video.mkv" -map 0:v -c copy -movflags +faststart "$final" 2> "$tmp/mux.log"
fi
if [ ! -s "$final" ]; then
  echo "error Couldn't save the video: $(tail -1 "$tmp/mux.log" | cut -c1-160)"
  exit 1
fi
echo "saved $final $seconds"
