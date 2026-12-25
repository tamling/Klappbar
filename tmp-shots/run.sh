#!/bin/bash
# Vorübergehend: nimmt Screenshots der echten App mit Beispiel-Apps auf.
cd "$(dirname "$0")"; mkdir -p out
B=com.example.klappbar
swiftc sample.swift -o sample; swiftc ui.swift -o ui
for n in Archive Chat Clips Notes Safe Skybox Jukebox Stopwatch Sunny; do
  A=/Applications/$n.app; mkdir -p $A/Contents/MacOS $A/Contents/Resources
  cp sample $A/Contents/MacOS/$n; cp icons/$n.icns $A/Contents/Resources/icon.icns; cp icons/$n-bar.png $A/Contents/Resources/bar.png
  P=$A/Contents/Info.plist; plutil -create xml1 $P
  for kv in CFBundleIdentifier=$B.$n CFBundleExecutable=$n CFBundleName=$n CFBundlePackageType=APPL CFBundleIconFile=icon; do plutil -insert ${kv%%=*} -string ${kv#*=} $P; done
  codesign --force --sign - $A
  /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f $A
done
shot() { screencapture -x -R424,0,600,${2:-420} out/$1.png; echo "SHOT $1"; }
fpos() { ./ui pos no.timoamling.klappbar | tail -1; }
./ui wall "$PWD/wall.png"; sleep 4; ./ui screen
for n in Sunny Stopwatch Jukebox; do open /Applications/$n.app; sleep 2; done
defaults delete no.timoamling.klappbar
defaults write no.timoamling.klappbar hidden -array $B.Archive $B.Chat $B.Clips $B.Notes $B.Safe $B.Skybox
pkill -f universalAccessAuthWarn; defaults write -g AppleShowScrollBars -string WhenScrolling; sleep 1
/Applications/Klappbar.app/Contents/MacOS/Klappbar & sleep 6
for n in Safe Notes Clips Chat Archive; do open /Applications/$n.app; sleep 2; done
start() { /Applications/Klappbar.app/Contents/MacOS/Klappbar & sleep 6; }
pick() { ./ui move 300 500; sleep 3; read X Y <<< "$(fpos)"; ./ui right $X $Y; sleep 1; ./ui key 125 7; ./ui key 36 1; sleep 3; ./ui move 300 700; sleep 1; }
color() { echo "CHECK $1: $(defaults read no.timoamling.klappbar folderColor 2>&1 | tail -1)"; }
wide() { screencapture -x -R150,0,874,680 out/$1.png; echo "SHOT $1"; }
small() { screencapture -x -R484,30,400,310 out/$1.png; echo "SHOT $1"; }
pick; shot light 680
./ui left 830 103; sleep 4; wide panel; color opened
./ui left 380 190; sleep 2; wide wheel; color wheel
./ui left 770 103; sleep 2; wide reset; color reset
./ui left 380 190; sleep 1; ./ui left 960 600; sleep 2; wide outside; color kept
alive=$(pgrep -x Klappbar); echo "CHECK alive: $alive"
for c in 1B1F3B FF2E8C FFE14D 808080; do pkill -x Klappbar; sleep 1; defaults write no.timoamling.klappbar folderColor $c; start; pick; small c$c; done
swiftc dark.swift -o dark && ./dark; sleep 2
for c in 1B1F3B FF2E8C; do pkill -x Klappbar; sleep 1; defaults write no.timoamling.klappbar folderColor $c; start; pick; small d$c; done
pkill -x Klappbar
for f in out/*.png; do
  n=$(basename $f .png); sips -g pixelWidth -g pixelHeight $f | tail -2
  base64 -i $f | tr -d '\n' | fold -w 8000 | sed "s/^/IMG:$n:/"; echo
done
true
