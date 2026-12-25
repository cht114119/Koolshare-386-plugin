#!/bin/sh
########################################################################
# 温度监控插件卸载脚本
########################################################################
source /koolshare/scripts/base.sh

app_name="temps"
KSROOT="/koolshare"

LOGGER() {
    logger -s -t "${app_name}" "$@"
}

LOGGER "卸载温度监控插件..."
pid=$(cat /var/run/temps_daemon.pid 2>/dev/null)
[ -n "$pid" ] && kill "$pid" 2>/dev/null
for p in $(ps w | grep '[t]emps_daemon.sh' | awk '{print $1}'); do kill "$p" 2>/dev/null; done
[ -f /jffs/scripts/services-start ] && sed -i '/temps_daemon.sh/d' /jffs/scripts/services-start

rm -rf ${KSROOT}/${app_name}
rm -f ${KSROOT}/scripts/${app_name}_*.sh
rm -f ${KSROOT}/scripts/uninstall_${app_name}.sh
rm -f ${KSROOT}/webs/Module_${app_name}.asp
rm -f ${KSROOT}/res/icon-${app_name}.png
rm -f ${KSROOT}/init.d/S??${app_name}.sh
rm -f /tmp/temps_history.csv /var/run/temps_daemon.pid

for k in install name title description version md5 home_url; do
    dbus remove softcenter_module_${app_name}_$k >/dev/null 2>&1
done
LOGGER "温度监控插件卸载完成"
