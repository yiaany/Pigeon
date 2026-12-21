#!/bin/zsh
set -eu
cd "${0:A:h:h}"
out=.build/languages
mkdir -p "$out"
typeset -A counts
while IFS=$'\t' read -r lang voice phrase; do
    counts[$lang]=$(("${counts[$lang]:-0}" + 1))
    name="$out/$lang-${counts[$lang]}"
    say -v "$voice" -o "$name.aiff" "$phrase"
    ffmpeg -nostdin -v error -y -i "$name.aiff" -ac 1 -ar 48000 "$name.wav"
    if [[ $(stat -f%z "$name.wav") -lt 96000 ]]; then
        echo "Missing or empty voice output for $voice. Check macOS speech settings." >&2
        exit 1
    fi
done < Tools/Multilingual.tsv
for lang in fr es; do
    ffmpeg -nostdin -v error -y -i "$out/en-2.wav" -i "$out/$lang-1.wav" \
      -filter_complex '[0:a][1:a]concat=n=2:v=0:a=1[a]' -map '[a]' "$out/en-$lang.wav"
done
