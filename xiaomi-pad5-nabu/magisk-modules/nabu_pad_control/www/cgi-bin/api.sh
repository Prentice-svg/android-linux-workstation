#!/system/bin/sh
echo "Content-Type: application/json; charset=utf-8"
echo "Cache-Control: no-store"
echo ""

CMD=""
for kv in $(echo "$QUERY_STRING" | tr '&' ' '); do
  k="${kv%%=*}"
  v="${kv#*=}"
  [ "$k" = "cmd" ] && CMD="$v"
done

CTRL="/data/adb/modules/nabu_pad_control/system/bin/nabu-ctrl"
case "$CMD" in
  ubuntu-start|ubuntu-stop|ubuntu-restart|kde-start|kde-stop|sunpanel-restart|drop-caches|fps-60|fps-120)
    msg="$("$CTRL" "$CMD" 2>&1 | tr '"' "'" | tr '\n' ' ')"
    st="$("$CTRL" status)"
    printf '{"ok":true,"msg":"%s","status":%s}\n' "$msg" "$st"
    ;;
  status|"")
    st="$("$CTRL" status)"
    printf '{"ok":true,"status":%s}\n' "$st"
    ;;
  *)
    printf '{"ok":false,"msg":"unknown cmd"}\n'
    ;;
esac
