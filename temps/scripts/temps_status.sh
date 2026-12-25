#!/bin/sh
# temps_status.sh — 供 koolshare /_api/ 调用，返回温度历史 CSV
# 页面调用：{"id":<num>,"method":"temps_status.sh","params":["history",<秒数>],"fields":""}
. /koolshare/scripts/base.sh
F=/tmp/temps_history.csv

# 重试响应，避免偶发 -8
resp() {
  n=0
  while [ "$n" -lt 3 ]; do
    code=$(curl -s -m 5 -o /dev/null -w '%{http_code}' -X POST -d "$1" "http://$LANIP:3030/_resp/$ID")
    [ "$code" = "200" ] && return 0
    n=$((n + 1))
    sleep 1
  done
  return 1
}
case "$2" in
  now)
    cpu=$(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null)
    w6=$(wl -i eth6 phy_tempsense 2>/dev/null | awk '{print $1}')
    w7=$(wl -i eth7 phy_tempsense 2>/dev/null | awk '{print $1}')
    l1=$(cut -d' ' -f1 /proc/loadavg 2>/dev/null)
    line=$(awk -v t="$(date +%s)" -v c="$cpu" -v a="$w6" -v b="$w7" -v l="$l1" 'BEGIN{
      cc = (c ~ /^[0-9]+$/) ? sprintf("%.1f", c/1000) : "";
      aa = (a ~ /^[0-9]+$/) ? sprintf("%.1f", a/2+20) : "";
      bb = (b ~ /^[0-9]+$/) ? sprintf("%.1f", b/2+20) : "";
      printf "%s,%s,%s,%s,%s", t, cc, aa, bb, l
    }')
    resp "$line"
    ;;
  history|*)
    sec="$3"
    case "$sec" in ''|*[!0-9]*) sec=604800 ;; esac
    cutoff=$(( $(date +%s) - sec ))
    res=$(awk -F, -v cut="$cutoff" '
      NR>1 && ($1+0)>=cut { a[++n]=$0 }
      END {
        k = (n > 1500) ? int(n/1500)+1 : 1
        for (i=1;i<=n;i+=k) print a[i]
      }
    ' "$F" 2>/dev/null | tr '\n' ';')
    resp "$res"
    ;;
esac
