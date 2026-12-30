#!/usr/bin/env bash
set -euo pipefail

output_parent="${1:-${TMPDIR:-/tmp}}"
output="$(mktemp -d -- "$output_parent/cmtv-media.XXXXXX")"

ffmpeg -nostdin -hide_banner -loglevel error \
  -f lavfi -i 'testsrc2=size=1280x720:rate=30' \
  -f lavfi -i 'anullsrc=channel_layout=stereo:sample_rate=48000' \
  -map 0:v:0 -map 1:a:0 -t 8 \
  -c:v libx264 -pix_fmt yuv420p -preset fast -g 120 -sc_threshold 0 \
  -c:a aac -b:a 128k -movflags +faststart "$output/patron-cmtv.mp4"

ffmpeg -nostdin -hide_banner -loglevel error -i "$output/patron-cmtv.mp4" \
  -map 0:v:0 -map 0:a:0 -c copy -f hls -hls_time 4 -hls_playlist_type vod \
  -hls_segment_filename "$output/segmento-%03d.ts" "$output/patron-cmtv.m3u8"

printf '%s\n' "$output"
