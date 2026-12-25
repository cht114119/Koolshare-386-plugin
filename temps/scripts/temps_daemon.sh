#!/bin/sh
# temps_daemon.sh — 每 10 秒采样 CPU / WiFi 温度，追加写入 /tmp/temps_history.csv（内存，7 天滚动）
# 由 /jffs/scripts/services-start 在开机时拉起
PATH=/koolshare/bin:/koolshare/scripts:/usr/sbin:/usr/bin:/sbin:/bin:$PATH
F=/tmp/temps_history.csv
PIDF=/var/run/temps_daemon.pid

if [ -f "$PIDF" ]; then
  old=$(cat "$PIDF" 2>/dev/null)
  if [ -n "$old" ] && [ -d "/proc/$old" ]; then exit 0; fi
fi
echo $$ > "$PIDF"

[ -f "$F" ] || echo "ts,cpu,w6,w7,load" > "$F"

while true; do
  cpu=$(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null)
  w6=$(wl -i eth6 phy_tempsense 2>/dev/null | awk '{print $1}')
  w7=$(wl -i eth7 phy_tempsense 2>/dev/null | awk '{print $1}')
  l1=$(cut -d' ' -f1 /proc/loadavg 2>/dev/null)
  now=$(date +%s)
  line=$(awk -v t="$now" -v c="$cpu" -v a="$w6" -v b="$w7" -v l="$l1" 'BEGIN{
    cc = (c ~ /^[0-9]+$/) ? sprintf("%.1f", c/1000) : "";
    aa = (a ~ /^[0-9]+$/) ? sprintf("%.1f", a/2+20) : "";
    bb = (b ~ /^[0-9]+$/) ? sprintf("%.1f", b/2+20) : "";
    printf "%s,%s,%s,%s,%s", t, cc, aa, bb, l
  }')
  echo "$line" >> "$F"
  n=$(wc -l < "$F")
  if [ "$n" -gt 61000 ]; then
    tail -n 60480 "$F" > "$F.tmp" && mv "$F.tmp" "$F"
  fi
  sleep 10
done
