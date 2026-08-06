#!/usr/bin/env bash

set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
sources="$root/assets/media/qualitatives"
media="$root/assets/media"
thumbs="$root/assets/thumbs"
font_file="${FONT_FILE:-/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf}"

combine_rollout() {
  local source_dir="$1"
  local output_name="$2"
  local poster_time="$3"
  local focused_base="${4:-$source_dir/clutter_free_camera_base.mp4}"

  ffmpeg -hide_banner -loglevel error -stats -y \
    -i "$source_dir/camera_base.mp4" \
    -i "$focused_base" \
    -i "$source_dir/camera_wrist.mp4" \
    -i "$source_dir/clutter_free_camera_wrist.mp4" \
    -filter_complex \
      "[0:v]setpts=PTS-STARTPTS,scale=640:480,fps=24,setsar=1[base_rgb];\
[1:v]setpts=PTS-STARTPTS,scale=640:480,fps=24,setsar=1[base_focused];\
[2:v]setpts=PTS-STARTPTS,scale=640:480,fps=24,setsar=1[wrist_rgb];\
[3:v]setpts=PTS-STARTPTS,scale=640:480,fps=24,setsar=1[wrist_focused];\
[base_rgb][base_focused]hstack=inputs=2:shortest=1[top];\
[wrist_rgb][wrist_focused]hstack=inputs=2:shortest=1[bottom];\
[top][bottom]vstack=inputs=2:shortest=1[out]" \
    -map "[out]" -an -c:v libx264 -preset medium -crf 21 \
    -pix_fmt yuv420p -movflags +faststart "$media/$output_name.mp4"

  ffmpeg -hide_banner -loglevel error -y \
    -ss "$poster_time" -i "$media/$output_name.mp4" -frames:v 1 \
    -vf scale=960:720 -q:v 2 "$thumbs/$output_name.jpg"
}

correct_swap_blue_annotations() {
  local input="$1"
  local output="$2"

  ffmpeg -hide_banner -loglevel error -stats -y \
    -i "$input" \
    -vf \
      "drawbox=x=0:y=438:w=iw:h=102:color=black:t=fill:enable='between(t,0,5.625)',\
drawtext=fontfile=$font_file:text='Pick blue cup':x=16:y=h-text_h-24:fontsize=30:fontcolor=white:box=1:boxcolor=0x404040@0.95:boxborderw=10:enable='between(t,0,0.7625)',\
drawtext=fontfile=$font_file:text='Put blue cup in light-blue plate':x=16:y=h-text_h-24:fontsize=30:fontcolor=white:box=1:boxcolor=0x404040@0.95:boxborderw=10:enable='between(t,0.7625,1.475)',\
drawtext=fontfile=$font_file:text='Pick black cup':x=16:y=h-text_h-24:fontsize=30:fontcolor=white:box=1:boxcolor=0x404040@0.95:boxborderw=10:enable='between(t,1.475,2.5875)',\
drawtext=fontfile=$font_file:text='Put black cup in purple plate':x=16:y=h-text_h-24:fontsize=30:fontcolor=white:box=1:boxcolor=0x404040@0.95:boxborderw=10:enable='between(t,2.5875,3.3875)',\
drawtext=fontfile=$font_file:text='Pick blue cup':x=16:y=h-text_h-24:fontsize=30:fontcolor=white:box=1:boxcolor=0x404040@0.95:boxborderw=10:enable='between(t,3.3875,4.6375)',\
drawtext=fontfile=$font_file:text='Put blue cup in dark-blue plate':x=16:y=h-text_h-24:fontsize=30:fontcolor=white:box=1:boxcolor=0x404040@0.95:boxborderw=10:enable='between(t,4.6375,5.625)'" \
    -an -c:v libx264 -preset medium -crf 18 -pix_fmt yuv420p \
    -movflags +faststart "$output"
}

corrected_swap_blue="$(mktemp --suffix=.mp4)"
trap 'rm -f "$corrected_swap_blue"' EXIT
correct_swap_blue_annotations \
  "$sources/swap_cup_blue/20260208-14h_05m_24s/clutter_free_camera_base.mp4" \
  "$corrected_swap_blue"

combine_rollout \
  "$sources/move_cube/20260208-00h_49m_25s" \
  "pick-place" "2"
combine_rollout \
  "$sources/cover_cube/20260206-14h_53m_24s" \
  "place-stack" "2"
combine_rollout \
  "$sources/swap_cup_blue/20260208-14h_05m_24s" \
  "swap-blue" "0.05" "$corrected_swap_blue"
combine_rollout \
  "$sources/swap_cup_black/20260208-13h_12m_28s" \
  "swap-black" "2"
combine_rollout \
  "$sources/counting/20260621-18h_50m_16s" \
  "scoop-counting" "28"
