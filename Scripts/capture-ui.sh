#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
ROOT="$(pwd)"
BUILD_DIR="$ROOT/Build"
SIM_DIR="$BUILD_DIR/sim"
SHOTS="$BUILD_DIR/shots"
rm -rf "$SIM_DIR" "$SHOTS"
mkdir -p "$SHOTS"

stage() { echo "== [$(date -u +%H:%M:%S)] $* =="; }

run_limited() {
  local secs="$1"
  shift
  "$@" &
  local pid=$!
  (
    sleep "$secs"
    if kill -0 "$pid" 2>/dev/null; then
      echo "!! TIMEOUT ${secs}s: $*"
      kill -TERM "$pid" 2>/dev/null || true
      sleep 2
      kill -KILL "$pid" 2>/dev/null || true
    fi
  ) >/dev/null 2>&1 &
  local watch=$!
  local rc=0
  wait "$pid" || rc=$?
  kill "$watch" 2>/dev/null || true
  wait "$watch" 2>/dev/null || true
  return $rc
}

stage "Build for iOS Simulator"
SIM_LOG="$BUILD_DIR/xcodebuild-sim.log"
set +e
run_limited 300 xcodebuild \
  -project Caiyun.xcodeproj \
  -target Caiyun \
  -configuration Debug \
  -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' \
  SYMROOT="$SIM_DIR/products" \
  OBJROOT="$SIM_DIR/obj" \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGNING_ALLOWED=NO \
  ENABLE_BITCODE=NO \
  build > "$SIM_LOG" 2>&1
STATUS=$?
set -e
tail -n 20 "$SIM_LOG"
if [ $STATUS -ne 0 ]; then
  echo "---- SIMULATOR BUILD FAILED (status=$STATUS) ----"
  grep -nE "error:|fatal error:|BUILD FAILED|TIMEOUT" "$SIM_LOG" | head -n 60 || true
  exit $STATUS
fi

APP="$SIM_DIR/products/Debug-iphonesimulator/Caiyun.app"
if [ ! -d "$APP" ]; then
  echo "未找到模拟器产物: $APP"
  exit 1
fi

stage "Pick simulators"
xcrun simctl list runtimes
xcrun simctl list devices available -j > "$BUILD_DIR/sim_devices.json"
python3 - "$BUILD_DIR/sim_devices.json" > "$BUILD_DIR/sim_devices.env" <<'PY'
import json, sys
with open(sys.argv[1], encoding="utf-8") as f:
    data = json.load(f)
devices = []
for runtime, items in data.get("devices", {}).items():
    if "iOS" not in runtime:
        continue
    for d in items:
        if d.get("isAvailable", True):
            devices.append((runtime, d["name"], d["udid"]))
def pick(kind):
    cands = [x for x in devices if kind.lower() in x[1].lower()]
    if not cands:
        raise SystemExit(f"no {kind} simulator available")
    cands.sort(key=lambda x: ("Pro" in x[1], x[0]), reverse=True)
    return cands[0]
for var, kind in (("IPHONE", "iPhone"), ("IPAD", "iPad")):
    rt, name, udid = pick(kind)
    print(f'{var}_UDID={udid}')
    print(f'{var}_NAME="{name}"')
    print(f'{var}_RUNTIME="{rt}"')
PY
source "$BUILD_DIR/sim_devices.env"
echo "iPhone: $IPHONE_NAME ($IPHONE_UDID) $IPHONE_RUNTIME"
echo "iPad:   $IPAD_NAME ($IPAD_UDID) $IPAD_RUNTIME"

boot_device() {
  local udid="$1" label="$2"
  stage "$label boot $udid"
  xcrun simctl shutdown "$udid" >/dev/null 2>&1 || true
  run_limited 90 xcrun simctl boot "$udid" >/dev/null 2>&1 || true
  local state="" i=0
  for i in $(seq 1 45); do
    state="$(run_limited 30 xcrun simctl list devices -j | python3 -c 'import json,sys; udid=sys.argv[1]; d=json.load(sys.stdin); print(next((x.get("state","") for rt in d.get("devices",{}).values() for x in rt if x.get("udid")==udid), ""))' "$udid" 2>/dev/null || true)"
    if [ "$state" = "Booted" ]; then break; fi
    sleep 2
  done
  stage "$label state=$state (loop=$i)"
  if [ "$state" != "Booted" ]; then
    xcrun simctl list devices
    echo "$label failed to boot"
    exit 1
  fi
  run_limited 120 xcrun simctl install "$udid" "$APP"
  stage "$label installed app"
}

shoot() {
  local udid="$1" name="$2" wait_s="$3"
  shift 3
  stage "shoot $name $*"
  xcrun simctl terminate "$udid" local.caiyun.ios >/dev/null 2>&1 || true
  run_limited 30 xcrun simctl launch "$udid" local.caiyun.ios "$@" >/dev/null
  sleep "$wait_s"
  run_limited 30 xcrun simctl io "$udid" screenshot "$SHOTS/$name.png" >/dev/null
  echo "Captured $name.png ($(stat -f%z "$SHOTS/$name.png") bytes)"
}

stage "iPhone screenshots"
boot_device "$IPHONE_UDID" "iPhone"
xcrun simctl ui "$IPHONE_UDID" appearance light >/dev/null 2>&1 || true
shoot "$IPHONE_UDID" "iphone-light-top" 8
shoot "$IPHONE_UDID" "iphone-light-daily" 4 -ui-section daily
shoot "$IPHONE_UDID" "iphone-light-aqi" 4 -ui-section aqi
shoot "$IPHONE_UDID" "iphone-light-life" 4 -ui-section life
xcrun simctl ui "$IPHONE_UDID" appearance dark >/dev/null 2>&1 || true
shoot "$IPHONE_UDID" "iphone-dark-top" 4
shoot "$IPHONE_UDID" "iphone-dark-daily" 4 -ui-section daily
xcrun simctl ui "$IPHONE_UDID" appearance light >/dev/null 2>&1 || true
shoot "$IPHONE_UDID" "iphone-light-cities" 4 -ui-open-cities
shoot "$IPHONE_UDID" "iphone-light-search" 7 -ui-open-cities -ui-search-query 大雁塔
xcrun simctl shutdown "$IPHONE_UDID" >/dev/null 2>&1 || true

if [ "${CAPTURE_IPAD:-0}" = "1" ]; then
  stage "iPad screenshots"
  boot_device "$IPAD_UDID" "iPad"
  xcrun simctl ui "$IPAD_UDID" appearance light >/dev/null 2>&1 || true
  shoot "$IPAD_UDID" "ipad-light-top" 8
  xcrun simctl ui "$IPAD_UDID" appearance dark >/dev/null 2>&1 || true
  shoot "$IPAD_UDID" "ipad-dark-top" 4
  xcrun simctl shutdown "$IPAD_UDID" >/dev/null 2>&1 || true
else
  echo "Skipping iPad screenshots (set CAPTURE_IPAD=1 to enable)"
fi

COUNT="$(ls -1 "$SHOTS"/*.png | wc -l | tr -d ' ')"
stage "Total screenshots: $COUNT"
ls -lh "$SHOTS"
if [ "$COUNT" -lt 8 ]; then
  echo "截图数量不足"
  exit 1
fi