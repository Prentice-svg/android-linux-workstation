#!/system/bin/sh
MODDIR=${0%/*}
LOG="$MODDIR/last.log"
BB="/data/adb/magisk/busybox"

{
  echo "[$(date)] starting nabu_pad_control"
  i=0
  while [ "$(getprop sys.boot_completed)" != "1" ] && [ $i -lt 60 ]; do
    sleep 1
    i=$((i + 1))
  done
  sleep 2

  killall httpd 2>/dev/null || true
  "$BB" httpd -p 127.0.0.1:18080 -h "$MODDIR/www"
  echo "[$(date)] httpd started on 127.0.0.1:18080 (rc=$?)"
} > "$LOG" 2>&1
