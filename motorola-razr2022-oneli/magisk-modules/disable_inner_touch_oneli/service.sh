#!/system/bin/sh
MODDIR=${0%/*}
LOG="$MODDIR/last.log"
{
  echo "[$(date)] starting disable_inner_touch_oneli"
  i=0
  while [ $i -lt 30 ]; do
    if [ -e /sys/bus/platform/drivers/goodix_ts/goodix_ts.0 ]; then
      echo goodix_ts.0 > /sys/bus/platform/drivers/goodix_ts/unbind
      echo "[$(date)] unbound goodix_ts.0 (rc=$?)"
      exit 0
    fi
    sleep 1
    i=$((i + 1))
  done
  echo "[$(date)] goodix_ts.0 not present after 30s"
} > "$LOG" 2>&1
