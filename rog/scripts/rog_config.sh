#!/bin/sh
source /koolshare/scripts/base.sh
eval $(dbus export rog)
# define model for logging
model="$(nvram get odmpid)"

# 自动策略修正：原版 fanCtlSkipCpu 未设置时会跳过 CPU 温度，且默认阈值
# 80/70/70/70 使 WiFi 原始温度 >80（约 60°C）就拉满 4 档。
# 仅在未设置时写入合理默认值，不覆盖用户自定义配置。
ensure_fan_defaults(){
	local changed=0
	[ -z "$(nvram get fanCtlSkipCpu)" ] && { nvram set fanCtlSkipCpu=0; changed=1; }
	[ -z "$(nvram get fanCtlLevel)" ] && { nvram set fanCtlLevel=72,86,90,95; changed=1; }
	[ "$changed" = "1" ] && nvram commit >/dev/null 2>&1
}

fan_control(){
	ensure_fan_defaults
	local RFL=$rog_fan_level
	case $rog_fan_level in
	0)
		logger "[软件中心]手动控制：关闭${model}风扇！"
		killall fanCtl >/dev/null 2>&1
		LD_PRELOAD=/rom/libnvram.so fanCtl 0 >/dev/null 2>&1 &
		;;
	1|2|3|4)
		logger "[软件中心]手动控制：将${model}风扇调节至${rog_fan_level}挡！"
		killall fanCtl >/dev/null 2>&1
		LD_PRELOAD=/rom/libnvram.so fanCtl $rog_fan_level >/dev/null 2>&1 &
		;;
	5|*)
		logger "[软件中心]手动控制：将${model}风扇调节至自动控制策略！"
		killall fanCtl >/dev/null 2>&1
		LD_PRELOAD=/rom/libnvram.so fanCtl -d >/dev/null 2>&1 &
		;;
	esac
}

case $2 in
1)
	# mem clean
	sync
	echo 1 > /proc/sys/vm/drop_caches
	http_response "$1"
	;;
2)
	# fan control
	http_response "$1"
	fan_control
	;;
esac
