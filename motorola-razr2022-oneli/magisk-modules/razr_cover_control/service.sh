#!/system/bin/sh
MODDIR=${0%/*}
LOG="$MODDIR/last.log"
CTRL="$MODDIR/system/bin/razr-ctrl"
PREF="$MODDIR/pref.conf"
BB="/data/adb/magisk/busybox"

{
  echo "[$(date)] starting razr_cover_control"
  i=0
  while [ "$(getprop sys.boot_completed)" != "1" ] && [ $i -lt 60 ]; do
    sleep 1
    i=$((i + 1))
  done
  sleep 2

  # 1. Disable damaged inner screen touch
  "$CTRL" touch-off

  # 2. Lock display to outer cover screen + saved DPI
  "$CTRL" outer

  # 3. Apply saved rotation preference (default: land; user can switch to port/port270/auto anytime)
  rot="land"
  [ -f "$PREF" ] && p_rot="$(grep '^rot=' "$PREF" | cut -d= -f2)" && [ -n "$p_rot" ] && rot="$p_rot"
  "$CTRL" rotate "$rot"

  # 4. Start lightweight local touch control panel on 127.0.0.1:18080
  pkill -f "httpd.*127\.0\.0\.1:18080" 2>/dev/null || true
  "$BB" httpd -p 127.0.0.1:18080 -h "$MODDIR/www"
  echo "[$(date)] httpd started on 127.0.0.1:18080 (rc=$?)"
} > "$LOG" 2>&1
