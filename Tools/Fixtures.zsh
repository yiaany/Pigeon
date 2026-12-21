#!/bin/zsh
set -eu
cd "${0:A:h:h}"
mkdir -p .build
swiftc -swift-version 6 -O Sources/ModelFiles.swift Tools/DownloadCheck.swift -o .build/DownloadCheck
.build/DownloadCheck
say -v Samantha -o .build/voice.aiff 'Please review the changes before we release the new version on Friday.'
say -v Milena -o .build/ru.aiff 'Посмотри, пожалуйста, как работает запись голоса и вставка текста в приложение.'
afconvert .build/voice.aiff .build/voice.wav -d LEI16@16000 -f WAVE -c 1
afconvert .build/ru.aiff .build/ru.wav -d LEI16@48000 -f WAVE -c 1
say -v Milena -o .build/mix1.aiff 'Пожалуйста, открой'
say -v Samantha -o .build/mix2.aiff 'SwiftUI'
say -v Milena -o .build/mix3.aiff 'и проверь настройки приложения.'
ffmpeg -v error -y -i .build/mix1.aiff -i .build/mix2.aiff -i .build/mix3.aiff -filter_complex '[0:a][1:a][2:a]concat=n=3:v=0:a=1[a]' -map '[a]' -ar 48000 -ac 1 .build/mixed.wav

zsh Tools/Languages.zsh
