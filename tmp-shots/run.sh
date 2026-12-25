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
open /Applications/Klappbar.app; sleep 5
for n in Safe Notes Clips Chat Archive; do open /Applications/$n.app; sleep 2; done
sleep 2; ./ui apps; ./ui move 300 500; sleep 1
read X Y <<< "$(fpos)"; read JX JY <<< "$(./ui pos $B.Jukebox | tail -1)"; echo "folder $X jukebox $JX"
if [ "$X" -gt "$JX" ]; then ./ui cmddrag $X $Y $((JX-8)); sleep 4; fi
./ui move 300 500; sleep 8; echo "pos $(fpos)"; read X Y <<< "$(fpos)"
pkill -f universalAccessAuthWarn; sleep 1
alive() { pgrep -x Klappbar >/dev/null && echo "CHECK $1: running" || echo "CHECK $1: not running"; }
view() { shot $1 ${2:-420}; ./ui key 53 1; sleep 1; }
restart() { alive "$1"; defaults write no.timoamling.klappbar content $2; open /Applications/Klappbar.app; sleep 9; pkill -f universalAccessAuthWarn; ./ui move 300 500; sleep 1; read X Y <<< "$(fpos)"; echo "pos $X $Y"; }
./ui right $X $Y; sleep 1; ./ui move 300 500; sleep 1; view menu 380
./ui left $X $Y; sleep 1; ./ui move $X $((Y+22+196)); sleep 1; view fan
alive before
./ui left $X $Y; sleep 1; ./ui left $X $((Y+15+6*56+20)); sleep 2; restart "quit from fan" grid
./ui left $X $Y; sleep 2; ./ui move $((X+138)) $((Y+70)); sleep 1; view grid
alive before
./ui left $X $Y; sleep 1; ./ui left $X $((Y+15+200+20)); sleep 2; restart "quit from grid" list
./ui left $X $Y; sleep 2; ./ui move $X $((Y+22+6+126)); sleep 1; view list
alive before
./ui left $X $Y; sleep 1; ./ui left $X $((Y+15+228+20)); sleep 2; restart "quit from list" fan
alive before
./ui right $X $Y; sleep 1; ./ui key 125 10; ./ui key 36 1; sleep 3; alive "quit from menu"
for f in out/*.png; do
  n=$(basename $f .png); sips -g pixelWidth -g pixelHeight $f | tail -2
  base64 -i $f | tr -d '\n' | fold -w 8000 | sed "s/^/IMG:$n:/"; echo
done
true
