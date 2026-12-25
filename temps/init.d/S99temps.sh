#!/bin/sh
# 温度监控插件开机启动入口（由 install.sh 复制到 /koolshare/init.d/S99temps.sh）
source /koolshare/scripts/base.sh
[ -f /koolshare/scripts/temps_daemon.sh ] || exit 0
nohup sh /koolshare/scripts/temps_daemon.sh >/dev/null 2>&1 </dev/null &
