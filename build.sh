#!/bin/bash
########################################################################
# 温度监控插件打包脚本
# 参考 vxiaov/vClash 的打包方式：生成 release/temps.tar.gz 离线安装包
########################################################################

usage() {
    cat <<END
 Usage:
    $(basename $0) go <version>     # 打包指定版本安装包，例如: $(basename $0) go 1.0
    $(basename $0) pack <version>   # 打包并提交版本标签

 Params:
    version : 版本号，例如 1.0
END
}

generate_package() {
    new_version="$1"
    [ -n "${new_version}" ] || { usage; exit 1; }
    echo "正在生成 release 安装包 ..."
    echo "temps:${new_version}" > ./temps/temps/version
    mkdir -p ./release
    tar zcf ./release/temps.tar.gz temps/
    md5=$(md5 -q ./release/temps.tar.gz 2>/dev/null || md5sum ./release/temps.tar.gz | awk '{print $1}')
    echo "完成: release/temps.tar.gz  version=${new_version}  md5=${md5}"
}

pack() {
    generate_package "$1" || exit 1
    git add -A
    git commit -m "build: 提交温度监控 $1 离线安装包"
    git tag "$1"
}

case "$1" in
    go)   generate_package "$2" ;;
    pack) pack "$2" ;;
    *)    usage ;;
esac
