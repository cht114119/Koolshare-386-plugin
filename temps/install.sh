#!/bin/sh
########################################################################
# 温度监控插件离线安装脚本 for Koolshare 梅林改版 / 官改固件 (380/384/386/388)
# 项目地址: https://github.com/cht114119/Koolshare-386-plugin
########################################################################
source /koolshare/scripts/base.sh

app_name="temps"
KSROOT="/koolshare"
WKDIR="$(dirname $0)"

LOGGER() {
    logger -s -t "${app_name}" "$@"
}

exit_install() {
    if [ "$1" = "0" ]; then
        LOGGER "温度监控插件安装完成！"
        exit 0
    else
        LOGGER "安装失败，返回错误码 [$1]！请将日志反馈至 https://github.com/cht114119/Koolshare-386-plugin/issues"
        exit "$1"
    fi
}

platform_test() {
    [ -d "${KSROOT}" ] || exit_install 101
    [ -x "${KSROOT}/bin/httpdb" ] || exit_install 102
    which skipd >/dev/null 2>&1 || exit_install 103
}

remove_files() {
    LOGGER "清理旧版本文件..."
    rm -rf ${KSROOT}/${app_name}
    rm -f ${KSROOT}/scripts/${app_name}_*.sh
    rm -f ${KSROOT}/scripts/uninstall_${app_name}.sh
    rm -f ${KSROOT}/webs/Module_${app_name}.asp
    rm -f ${KSROOT}/res/icon-${app_name}.png
    rm -f ${KSROOT}/init.d/S??${app_name}.sh
}

copy_files() {
    LOGGER "复制插件文件..."
    mkdir -p ${KSROOT}/${app_name}
    cp -rf ${WKDIR}/${app_name}/* ${KSROOT}/${app_name}/ || exit_install 10
    cp -f ${WKDIR}/scripts/temps_daemon.sh ${KSROOT}/scripts/ || exit_install 11
    cp -f ${WKDIR}/scripts/temps_status.sh ${KSROOT}/scripts/ || exit_install 12
    cp -f ${WKDIR}/uninstall.sh ${KSROOT}/scripts/uninstall_${app_name}.sh || exit_install 13
    chmod 755 ${KSROOT}/scripts/temps_*.sh ${KSROOT}/scripts/uninstall_${app_name}.sh
    cp -f ${WKDIR}/webs/Module_${app_name}.asp ${KSROOT}/webs/ || exit_install 14
    cp -f ${WKDIR}/res/icon-${app_name}.png ${KSROOT}/res/ || exit_install 15
    cp -f ${WKDIR}/init.d/S99${app_name}.sh ${KSROOT}/init.d/ || exit_install 16
    chmod 755 ${KSROOT}/init.d/S99${app_name}.sh
}

init_env() {
    PLVER=$(sed -n '1p' ${KSROOT}/${app_name}/version | cut -d: -f2)
    [ -n "${PLVER}" ] || PLVER="1.0"
    dbus set softcenter_module_${app_name}_install="1"
    dbus set softcenter_module_${app_name}_name="${app_name}"
    dbus set softcenter_module_${app_name}_title="温度监控"
    dbus set softcenter_module_${app_name}_description="CPU / 2.4G / 5G 温度实时监控与分时段走势图"
    dbus set softcenter_module_${app_name}_version="${PLVER}"
    dbus set softcenter_module_${app_name}_home_url="Module_${app_name}.asp"
}

start_daemon() {
    LOGGER "启动温度采样服务..."
    kill $(cat /var/run/temps_daemon.pid 2>/dev/null) 2>/dev/null
    nohup sh ${KSROOT}/scripts/temps_daemon.sh >/dev/null 2>&1 </dev/null &
}

platform_test
remove_files
copy_files
init_env
start_daemon
exit_install 0
