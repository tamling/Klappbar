#!/bin/bash
# Temporary: reproduces unplugging an external display with several desktops.
cd "$(dirname "$0")"; mkdir -p out
B=com.example.klappbar
swiftc sample.swift -o sample; swiftc ui.swift -o ui; swiftc win.swift -o win; swiftc spaces.swift -o spaces || exit 1
clang -fobjc-arc -undefined dynamic_lookup vdisplay.m -framework Cocoa -o vdisplay || exit 1
for n in Archive Chat Clips Jukebox Stopwatch Sunny Safe; do
  A=/Applications/$n.app; mkdir -p $A/Contents/MacOS $A/Contents/Resources
  cp sample $A/Contents/MacOS/$n; cp icons/$n.icns $A/Contents/Resources/icon.icns; cp icons/$n-bar.png $A/Contents/Resources/bar.png
  P=$A/Contents/Info.plist; plutil -create xml1 $P
  for kv in CFBundleIdentifier=$B.$n CFBundleExecutable=$n CFBundleName=$n CFBundlePackageType=APPL CFBundleIconFile=icon; do plutil -insert ${kv%%=*} -string ${kv#*=} $P; done
  codesign --force --sign - $A
done
N=0
bar() { # screenshots of the menu bar of every screen
  N=$((N+1)); echo "== $N $1"; ./spaces list; ./spaces items
  ./spaces list | sed -n 's/.*screen .*(\([-0-9.]*\), \([-0-9.]*\), \([-0-9.]*\), \([-0-9.]*\))/\1 \2 \3 \4/p' > screens
  H=$(head -1 screens | awk '{print int($4)}'); i=0
  while read x y w h; do
    i=$((i+1)); screencapture -x -R$(awk "BEGIN{print int($x+$w-620)\",\"int($H-$y-$h)}"),620,34 out/$(printf %02d $N)-$i.png </dev/null
  done < screens
}
right() { osascript -e 'tell application "System Events" to key code 124 using control down'; sleep 2; }
left() { osascript -e 'tell application "System Events" to key code 123 using control down'; sleep 2; }
walk() { for k in 1 2 3 4 5; do bar "$1, desktop $k from the left"; right; done; for k in 1 2 3 4 5; do left; done; }
plus() { # x of the screen's center, x of its plus button
  ./spaces mc; sleep 2; ./ui move $1 5; sleep 1; ./ui move $1 25; sleep 2
  ./ui move $2 102; sleep 1; ./ui left $2 102; sleep 1; ./ui left $2 102; sleep 1
  screencapture -x -D$3 full.png; sips -Z 900 -s format jpeg full.png --out out/mc$3.jpg >/dev/null
  ./spaces mc; sleep 2; ./spaces list
}
defaults read com.apple.spaces spans-displays
defaults delete no.timoamling.klappbar
defaults write no.timoamling.klappbar hidden -array $B.Archive $B.Chat $B.Clips
defaults write no.timoamling.klappbar display stack
for n in Archive Chat Clips Sunny Stopwatch Jukebox; do open /Applications/$n.app; sleep 1; done
K=/Applications/Klappbar.app/Contents/MacOS/Klappbar
walk() { ./ui move 300 400; for k in 1 2 3 4 5; do left; done; for k in 1 2 3 4; do bar "$1, desktop $k"; right; done; }
rehold() { open /Applications/Safe.app; sleep 2; pkill -x Safe; sleep 2; }
$K & sleep 6; pkill -f universalAccessAuthWarn; pkill -x Klappbar; sleep 1
./vdisplay & sleep 5
plus 960 1892 1; plus -800 -28 2
./win 0 Main1 & sleep 2
./win 1 Ext1 & sleep 2
./ui left -800 700; sleep 1; right; ./win 1 Ext2 & sleep 2
echo "#### A: Klappbar launched and list renewed while the external display is there"
$K & sleep 5; rehold; bar "A plugged"
pkill -x vdisplay; sleep 6; walk "A"
echo "#### B: plugged in again as the main display"
./vdisplay & sleep 6; ./spaces extmain; sleep 3; rehold; bar "B plugged"
pkill -x vdisplay; sleep 6; walk "B"
echo "#### C: full-screen window on the external display"
./vdisplay & sleep 6; ./win 1 Full full & sleep 5; rehold; bar "C plugged"
pkill -x vdisplay; sleep 6; walk "C"
echo "#### D: list renewed right after unplugging"
./vdisplay & sleep 6; pkill -x vdisplay; rehold; walk "D"
echo "#### E: without Klappbar"
pkill -x Klappbar; ./vdisplay & sleep 6; pkill -x vdisplay; sleep 6; walk "E"
log show --last 10m --style compact --predicate 'process == "MenuBarAgent" AND (messageType == error OR messageType == fault OR eventMessage CONTAINS[c] "assessment" OR eventMessage CONTAINS[c] "display")' | cut -c1-260 | awk '!s[substr($0,60)]++' | head -150 | sed 's/^/LOG /'
for f in out/*; do
  n=$(basename ${f%.*}); base64 -i $f | tr -d '\n' | fold -w 8000 | sed "s/^/IMG:$n:/"; echo
done
true
