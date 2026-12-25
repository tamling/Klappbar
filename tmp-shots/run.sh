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
pick() { ./ui move 300 500; sleep 6; read X Y <<< "$(fpos)"; echo "pos $X $Y"; ./ui right $X $Y; sleep 1; shot menu-$1; ./ui key 125 7; ./ui key 36 1; sleep 4; ./ui move 300 700; sleep 2; shot $1 680; }
pick light
pkill -x Klappbar; swiftc dark.swift -o dark && ./dark; sleep 3; echo "pos style $(defaults read -g AppleInterfaceStyle)"
/Applications/Klappbar.app/Contents/MacOS/Klappbar & sleep 8
pick dark
pkill -x Klappbar
for f in out/*.png; do
  n=$(basename $f .png); sips -g pixelWidth -g pixelHeight $f | tail -2
  base64 -i $f | tr -d '\n' | fold -w 8000 | sed "s/^/IMG:$n:/"; echo
done
true
