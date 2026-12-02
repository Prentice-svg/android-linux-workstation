#!/system/bin/sh
echo "Content-Type: application/json; charset=utf-8"
echo "Cache-Control: no-store"
echo ""

CMD=""
ARG=""
for kv in $(echo "$QUERY_STRING" | tr '&' ' '); do
  k="${kv%%=*}"
  v="${kv#*=}"
  [ "$k" = "cmd" ] && CMD="$v"
  [ "$k" = "arg" ] && ARG="$v"
done

CTRL="/data/adb/modules/razr_cover_control/system/bin/razr-ctrl"
case "$CMD" in
  outer|inner|auto|touch-off|touch-on|kde-start|kde-stop|ubuntu-start|ubuntu-stop)
    msg="$("$CTRL" "$CMD" 2>&1 | tr '"' "'" | tr '\n' ' ')"
    st="$("$CTRL" status)"
    printf '{"ok":true,"msg":"%s","status":%s}\n' "$msg" "$st"
    ;;
  dpi)
    case "$ARG" in
      220|240|260|280|300|320|360|reset)
        msg="$("$CTRL" dpi "$ARG" 2>&1 | tr '"' "'" | tr '\n' ' ')"
        st="$("$CTRL" status)"
        printf '{"ok":true,"msg":"%s","status":%s}\n' "$msg" "$st"
        ;;
      *)
        printf '{"ok":false,"msg":"invalid dpi"}\n'
        ;;
    esac
    ;;
  rotate)
    case "$ARG" in
      land|port|port270|auto)
        msg="$("$CTRL" rotate "$ARG" 2>&1 | tr '"' "'" | tr '\n' ' ')"
        st="$("$CTRL" status)"
        printf '{"ok":true,"msg":"%s","status":%s}\n' "$msg" "$st"
        ;;
      *)
        printf '{"ok":false,"msg":"invalid rotate mode"}\n'
        ;;
    esac
    ;;
  status|"")
    st="$("$CTRL" status)"
    printf '{"ok":true,"status":%s}\n' "$st"
    ;;
  *)
    printf '{"ok":false,"msg":"unknown cmd"}\n'
    ;;
esac
