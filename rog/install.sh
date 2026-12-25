#!/bin/sh
########################################################################
# ROG工具箱（风扇自动策略优化版）离线安装脚本
# 基于 koolshare/rogsoft 5.9.24，修正 RAX80 fanCtl 自动策略阈值
# 项目地址: https://github.com/cht114119/Koolshare-386-plugin
########################################################################
source /koolshare/scripts/base.sh

app_name="rog"
KSROOT="/koolshare"
WKDIR="$(dirname $0)"

LOGGER() {
    logger -s -t "${app_name}" "$@"
}

exit_install() {
    if [ "$1" = "0" ]; then
        LOGGER "ROG工具箱（风扇策略优化版）安装完成！"
        exit 0
    else
        LOGGER "安装失败，返回错误码 [$1]！请反馈至 https://github.com/cht114119/Koolshare-386-plugin/issues"
        exit "$1"
    fi
}

platform_test() {
    [ -d "${KSROOT}" ] || exit_install 101
    [ -x "${KSROOT}/bin/httpdb" ] || exit_install 102
    which skipd >/dev/null 2>&1 || exit_install 103
}

remove_files() {
    LOGGER "清理旧版文件..."
    rm -rf ${KSROOT}/${app_name}
    rm -f ${KSROOT}/scripts/rog_*.sh
    rm -f ${KSROOT}/scripts/uninstall_${app_name}.sh
    rm -f ${KSROOT}/webs/Module_${app_name}.asp
    rm -f ${KSROOT}/res/icon-${app_name}.png
    rm -f ${KSROOT}/init.d/*${app_name}.sh
}

copy_files() {
    LOGGER "复制插件文件..."
    mkdir -p ${KSROOT}/${app_name}
    cp -rf ${WKDIR}/${app_name}/* ${KSROOT}/${app_name}/ || exit_install 10
    cp -f ${WKDIR}/scripts/rog_config.sh ${KSROOT}/scripts/ || exit_install 11
    cp -f ${WKDIR}/scripts/rog_status.sh ${KSROOT}/scripts/ || exit_install 12
    cp -f ${WKDIR}/init.d/V50rog.sh ${KSROOT}/init.d/ || exit_install 13
    cp -f ${WKDIR}/uninstall.sh ${KSROOT}/scripts/uninstall_${app_name}.sh || exit_install 14
    chmod 755 ${KSROOT}/scripts/rog_*.sh ${KSROOT}/scripts/uninstall_${app_name}.sh ${KSROOT}/init.d/V50rog.sh
    cp -f ${WKDIR}/webs/Module_${app_name}.asp ${KSROOT}/webs/ || exit_install 15
    cp -f ${WKDIR}/res/icon-${app_name}.png ${KSROOT}/res/ || exit_install 16
}

init_env() {
    PLVER=$(sed -n '1p' ${KSROOT}/${app_name}/version | cut -d: -f2)
    [ -n "${PLVER}" ] || PLVER="5.9.24-1"
    dbus set softcenter_module_${app_name}_install="1"
    dbus set softcenter_module_${app_name}_name="${app_name}"
    dbus set softcenter_module_${app_name}_title="ROG工具箱"
    dbus set softcenter_module_${app_name}_description="温度显示、风扇控制（自动策略已优化）"
    dbus set softcenter_module_${app_name}_version="${PLVER}"
    dbus set softcenter_module_${app_name}_home_url="Module_${app_name}.asp"
    dbus set rog_fan_level="5" 2>/dev/null
}

start_fan() {
    [ -f /koolshare/init.d/V50rog.sh ] && sh /koolshare/init.d/V50rog.sh
}

platform_test
remove_files
copy_files
init_env
start_fan
exit_install 0
