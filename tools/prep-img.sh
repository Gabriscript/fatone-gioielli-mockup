#!/usr/bin/env bash
# Crop the client's product photos (transparent padding + white margins), lift off-white to pure white,
# export WebP into img/. Run from the project folder: bash tools/prep-img.sh
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p img tmp
LIFT="colorlevels=rimax=0.965:gimax=0.965:bimax=0.965"

bbox() { # $1 file, $2 filter before cropdetect -> prints w:h:x:y
  ffmpeg -hide_banner -i "$1" -vf "$2,cropdetect=limit=${3:-8}:round=2:reset=0:skip=0" -f null - 2>&1 | grep -o 'crop=[0-9:]*' | tail -1 | cut -d= -f2
}
pad() { # $1 w:h:x:y, $2 pad px -> padded square-ish box clamped to $3 x $4
  IFS=: read -r w h x y <<<"$1"; local p=$2 W=$3 H=$4
  x=$((x-p)); y=$((y-p)); w=$((w+2*p)); h=$((h+2*p))
  ((x<0)) && x=0; ((y<0)) && y=0; ((x+w>W)) && w=$((W-x)); ((y+h>H)) && h=$((H-y))
  echo "$w:$h:$x:$y"
}

product() { # $1 src, $2 out name (no ext)
  local s="src/$1" t="tmp/$2.png"
  if file -b "$s" | grep -q '^PNG'; then
    ffmpeg -hide_banner -loglevel error -y -i "$s" -f lavfi -i "color=white:s=1000x1000" \
      -filter_complex "[1][0]overlay=format=auto,$LIFT,format=rgb24" -frames:v 1 "$t"
  else
    ffmpeg -hide_banner -loglevel error -y -i "$s" -vf "$LIFT" -frames:v 1 "$t"
  fi
  local dims; dims=$(ffprobe -v error -show_entries stream=width,height -of csv=p=0:s=x "$t")
  local W=${dims%x*} H=${dims#*x}
  local b; b=$(bbox "$t" "negate,format=gray" 1)
  local bw=${b%%:*}; local p=$(( (bw > 300 ? bw : 300) / 10 ))
  ffmpeg -hide_banner -loglevel error -y -i "$t" -vf "crop=$(pad "$b" $p $W $H),scale='min(900,iw)':-2:flags=lanczos,unsharp=3:3:0.4" \
    -c:v libwebp -quality 82 "img/$2.webp"
  echo "img/$2.webp $(ffprobe -v error -show_entries stream=width,height -of csv=p=0:s=x "img/$2.webp")"
}

cutout() { # keeps transparency: $1 src, $2 out
  local b; b=$(bbox "src/$1" "alphaextract")
  ffmpeg -hide_banner -loglevel error -y -i "src/$1" -vf "crop=$b,unsharp=3:3:0.4" -c:v libwebp -quality 85 "img/$2.webp"
  echo "img/$2.webp (alpha)"
}

photo() { # lifestyle: $1 src, $2 out, $3 max width
  ffmpeg -hide_banner -loglevel error -y -i "src/$1" -vf "scale='min(${3:-1400},iw)':-2:flags=lanczos" -c:v libwebp -quality 80 "img/$2.webp"
  echo "img/$2.webp"
}

product anello-donna-ti-sento-milano-12426zi.jpg anello-12426zi
product anello-donna-ti-sento-milano-12429zy.jpg anello-12429zy
product anello-donna-ti-sento-milano-78072tz.jpg anello-78072tz
product bracciale-donna-ciclon-001892.jpg bracciale-ciclon
product bracciale-donna-fatone-brc-ngz-750-01.jpg bracciale-fatone-750
product bracciale-uomo-zancan-exb955.jpg bracciale-zancan-exb955
product collana-donna-ti-sento-milano-34050yp.jpg collana-perle-34050yp
product collana-uomo-zancan-esc046.jpg croce-zancan-esc046
product collana-uomo-zancan-exc540.jpg croce-zancan-exc540
product orecchino-donna-ti-sento-milano-7789zy.jpg orecchini-7789zy
product orecchino-donna-ti-sento-milano-78068zy.jpg orecchini-78068zy
product orologio-cronografo-uomo-d1-milano-d1-chbj27-39-mm.jpg d1-chbj27
product orologio-donna-eberhard-41035-s-ca-qb-35-mm.jpg eberhard-41035
product orologio-donna-eberhard-61009br-ca-qb-30-mm.jpg eberhard-61009br
product orologio-uomo-eberhard-31071-ca-41-mm.jpg eberhard-31071
product orologio-uomo-eberhard-e-co-41030-32-se-cp-41-mm.jpg eberhard-41030
cutout orologio-uomo-eberhard-41034-vs-cpv-43-mm.jpg eberhard-41034-cutout
cutout site-logo-footer-1_1.png logo-white
cutout site-prestashop-logo-1644940989.jpg logo-dark
photo site-banner002-3.png editorial-anelli 1100
photo site-banner-min.png editorial-mani 1240
photo site-bann-min-2.png editorial-d1 1440

# "blue chrome" art versions: white keyed out so the blue panel shows through the metal.
# Only for poster panels without price (dial/stone colours change), never for product cards.
keyed() { ffmpeg -hide_banner -loglevel error -y -i "img/$1.webp" -vf "colorkey=white:0.06:0.12,format=yuva420p" -c:v libwebp -quality 85 "img/$1-blue.webp"; echo "img/$1-blue.webp"; }
keyed bracciale-ciclon
keyed eberhard-61009br
keyed bracciale-zancan-exb955
keyed croce-zancan-exc540
