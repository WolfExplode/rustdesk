#!/bin/bash
# Android controller wheel e2e. For each APK in <apks>/<variant>/app.apk: connect to the X11 host by
# direct IP, then turn one notch down and one up with a virtual high-resolution mouse (8 x 15/120,
# kernel style: REL_WHEEL only with the 8th) and with a standard one (REL_WHEEL 1 + 120/120).
# The host logs every wheel button it gets; timeline.txt says when each case ran.
# Usage: android.sh <out> <apks>
set -u
out=$1 apks=$2
mkdir -p "$out/shots"
here=$(cd "$(dirname "$0")" && pwd)
PKG=com.carriez.flutter_hbb
PW=$(cat "$RUNNER_TEMP/shared/hostpw")
UI="python3 -I $here/ui.py"
X=$RUNNER_TEMP/cur.xml
log() { echo "$(date -u +%H:%M:%S.%3N) $*" | tee -a "$out/timeline.txt"; }
prop() { adb shell getprop "$1" | tr -d '\r'; }
dump() {
  for _ in 1 2 3; do
    rm -f "$X"
    adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 && adb pull /sdcard/ui.xml "$X" >/dev/null 2>&1 && return 0
    sleep 1
  done
  return 1
}
N=0
shot() { N=$((N + 1)); adb exec-out screencap -p > "$out/shots/$(printf '%02d' $N)-$1.png"; dump && $UI list "$X" > "$out/shots/$(printf '%02d' $N)-$1.txt"; }
tap() { adb shell input tap "$1" "$2"; }
anr() { dump && xy=$($UI find "$X" '^Wait$') && { tap $xy; sleep 2; }; return 0; }
conns() { docker exec host sh -c 'ss -tn state established "( sport = :31218 )" | tail -n +2 | wc -l'; }
booted() { for _ in $(seq 90); do [ "$(prop sys.boot_completed)" = 1 ] && return 0; sleep 2; done; return 1; }

# One case: a fresh virtual mouse, a small move so the app sees it hover, then one notch.
wheel() { # label kind(hi|std) dir(1 up, -1 down)
  local f=$RUNNER_TEMP/case.json i ev
  {
    echo '{"id":1,"command":"register","name":"E2E Wheel Mouse","vid":1133,"pid":16514,"bus":"usb","configuration":['
    echo ' {"type":"UI_SET_EVBIT","data":[1,2]},{"type":"UI_SET_KEYBIT","data":[272,273,274]},'
    echo ' {"type":"UI_SET_RELBIT","data":[0,1,6,8,11,12]}]}'
    echo '{"id":1,"command":"delay","duration":2500}'
    echo '{"id":1,"command":"inject","events":[2,0,4,0,0,0]}'
    echo '{"id":1,"command":"delay","duration":800}'
    if [ "$2" = hi ]; then
      for i in 1 2 3 4 5 6 7 8; do
        ev="2,11,$((15 * $3))"; [ $i = 8 ] && ev="$ev,2,8,$3"
        echo "{\"id\":1,\"command\":\"inject\",\"events\":[$ev,0,0,0]}"
        echo '{"id":1,"command":"delay","duration":12}'
      done
    else
      echo "{\"id\":1,\"command\":\"inject\",\"events\":[2,8,$3,2,11,$((120 * $3)),0,0,0]}"
    fi
    echo '{"id":1,"command":"delay","duration":1500}'
  } > "$f"
  adb push "$f" /data/local/tmp/case.json >/dev/null
  log "== case $1 $2:$3 start"
  adb shell uinput /data/local/tmp/case.json > /dev/null 2>&1
  log "== case $1 $2:$3 end"
  sleep 1
}

cases() { # label
  wheel "$1" hi -1; wheel "$1" hi 1; wheel "$1" std -1; wheel "$1" std 1
}

connect() { # label
  local i
  adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
  sleep 12; anr; shot "$1-launched"
  adb shell am start -a android.intent.action.VIEW -d "rustdesk://10.0.2.2:31218?password=$PW" "$PKG" >/dev/null
  for i in $(seq 40); do
    sleep 3
    anr
    if dump && xy=$($UI find "$X" '^(OK|Got it|Skip)$') && ! $UI find "$X" '[Pp]assword' >/dev/null; then tap $xy; continue; fi
    if [ "$(conns)" -gt 0 ] && dump && ! $UI find "$X" '[Pp]assword|Connecting|Logging' >/dev/null; then
      sleep 5; shot "$1-session"; log "session $1 up"; return 0
    fi
  done
  shot "$1-no-session"; log "session $1 not up"; return 1
}

adb wait-for-device; adb root >/dev/null 2>&1; sleep 3; adb wait-for-device; booted
log "api $(prop ro.build.version.sdk) release $(prop ro.build.version.release) build $(prop ro.build.id) type $(prop ro.build.type)"
flag=$(adb shell aflags list 2>/dev/null | tr -d '\r' | grep -i 'high_resolution_scroll' | tr -s ' ')
log "high_resolution_scroll: ${flag:-(no such flag)}"
adb shell settings put secure immersive_mode_confirmations confirmed
sleep 20; anr

run() { # pass label
  local v apk
  for apk in "$apks"/*/app.apk; do
    v=$(basename "$(dirname "$apk")")
    adb uninstall "$PKG" >/dev/null 2>&1
    adb install -r -g "$apk" | tail -1
    log "== variant $v ($1): apk $(sha256sum "$apk" | cut -c1-12)"
    connect "$v-$1" && cases "$v-$1"
    adb shell am force-stop "$PKG"; sleep 3
  done
}
run default

# Where the flag is there but off, turn it on and run again: OEM builds may ship it on.
if echo "$flag" | grep -q 'disabled'; then
  adb shell aflags enable android.companion.virtualdevice.flags.high_resolution_scroll 2>&1 | tail -2
  adb reboot; sleep 10; adb wait-for-device; booted; adb root >/dev/null 2>&1; sleep 3; adb wait-for-device; booted
  log "high_resolution_scroll after enable: $(adb shell aflags list 2>/dev/null | tr -d '\r' | grep -i 'high_resolution_scroll' | tr -s ' ')"
  sleep 20; anr
  run flagon
fi
adb logcat -d > "$out/logcat.txt" 2>/dev/null
log "== done"
