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
shot() { screencapture -x out/$1.png; echo "SHOT $1"; }
fpos() { ./ui pos no.timoamling.klappbar | tail -1; }
./ui trust; ./ui hidpi; sleep 4; ./ui screen
for n in Sunny Stopwatch Jukebox; do open /Applications/$n.app; sleep 2; done
defaults delete no.timoamling.klappbar
defaults write no.timoamling.klappbar hidden -array $B.Archive $B.Chat $B.Clips $B.Notes $B.Safe $B.Skybox
open /Applications/Klappbar.app; sleep 5
for n in Safe Notes Clips Chat Archive; do open /Applications/$n.app; sleep 2; done
sleep 2; ./ui apps; ./ui move 300 500; sleep 1
echo "pos $(fpos)"; read X Y <<< "$(fpos)"
shot bar-collapsed
./ui left $X $Y; sleep 1; ./ui move $X $((Y+22+196)); sleep 1; shot fan
./ui key 53 1; sleep 1
./ui right $X $Y; sleep 1; ./ui move 300 500; sleep 1; shot menu
./ui key 125 4; ./ui key 36 1; sleep 1; ./ui left $X $Y; sleep 2; shot grid; ./ui key 53 1; sleep 1
./ui right $X $Y; sleep 1; ./ui key 125 5; ./ui key 36 1; sleep 1; ./ui left $X $Y; sleep 2; shot list; ./ui key 53 1; sleep 1
./ui right $X $Y; sleep 1; ./ui key 125 7; ./ui key 36 1; sleep 3; ./ui move 300 500; sleep 1; shot selection
./ui left 300 500; sleep 1
./ui right $X $Y; sleep 1; ./ui key 125 8; ./ui key 36 1; sleep 3; ./ui move 300 500; sleep 1; shot bar-expanded
defaults read no.timoamling.klappbar
pkill -x Klappbar; sleep 2
echo "== Phase 2: mit Bedienungshilfen (erbt sie von der Shell)"
defaults write no.timoamling.klappbar content fan
/Applications/Klappbar.app/Contents/MacOS/Klappbar & sleep 7
echo "pos $(fpos)"; read X Y <<< "$(fpos)"
shot p2-start
./ui left $X $Y; sleep 1; ./ui left $X $((Y+22+196)); sleep 3; shot p2-app-menu
./ui key 53 1; sleep 3; shot p2-after-menu
./ui right $X $Y; sleep 1; ./ui key 125 8; ./ui key 36 1; sleep 3; shot p2-expanded
for n in Archive Chat Clips Notes Safe Jukebox Stopwatch Sunny; do echo "$n $(./ui pos $B.$n)"; done; read X Y <<< "$(fpos)"; echo "folder $X $Y"
read JX JY <<< "$(./ui pos $B.Jukebox | tail -1)"; read SX SY <<< "$(./ui pos $B.Safe | tail -1)"
./ui cmddrag $JX $JY $((SX-4)); sleep 4; shot p2-dragged
for n in Safe Jukebox; do echo "$n $(./ui pos $B.$n)"; done; echo "folder $(fpos)"
defaults read no.timoamling.klappbar
pkill -x Klappbar
for f in out/*.png; do
  n=$(basename $f .png); sips -g pixelWidth -g pixelHeight $f | tail -2
  sips -s format jpeg -s formatOptions 88 $f --out x.jpg >/dev/null
  base64 -i x.jpg | tr -d '\n' | fold -w 8000 | sed "s/^/IMG:$n:/"; echo
done
true
