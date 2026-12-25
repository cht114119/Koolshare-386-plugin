#!/bin/bash
########################################################################
# Koolshare 386 插件打包脚本
# 参考 vxiaov/vClash 的打包方式：生成 release/temps.tar.gz 与 release/rog.tar.gz
########################################################################

usage() {
    cat <<END
 Usage:
    $(basename $0) go [temps|rog|shadowsocks|all] [version]  # 打包离线安装包（默认 all）
    $(basename $0) pack <version>                # 打包并提交版本标签

 示例:
    $(basename $0) go
    $(basename $0) go rog 5.9.24-1
    $(basename $0) go shadowsocks
    $(basename $0) go temps 1.1
    $(basename $0) pack 1.0
END
}

md5_of() {
    md5 -q "$1" 2>/dev/null || md5sum "$1" | awk '{print $1}'
}

build_one() {
    name="$1"
    version="$2"
    if [ -f "./${name}/${name}/version" ]; then
        [ -n "${version}" ] || version=$(sed -n '1p' ./${name}/${name}/version | cut -d: -f2)
        echo "${name}:${version}" > ./${name}/${name}/version
    fi
    mkdir -p ./release
    tar zcf ./release/${name}.tar.gz ${name}/
    echo "完成: release/${name}.tar.gz  version=${version:-custom}  md5=$(md5_of ./release/${name}.tar.gz)"
}

pack() {
    version="$1"
    build_one temps "${version}"
    build_one rog ""
    build_one shadowsocks ""
    git add -A
    git commit -m "build: 提交离线安装包 (temps ${version})"
    [ -n "${version}" ] && git tag "${version}"
}

target="${1:-go}"
case "$target" in
    go)
        what="${2:-all}"
        ver="$3"
        case "$what" in
            temps)       build_one temps "$ver" ;;
            rog)         build_one rog "$ver" ;;
            shadowsocks) build_one shadowsocks "$ver" ;;
            all)         build_one temps "$ver"; build_one rog ""; build_one shadowsocks "" ;;
            *)     usage ;;
        esac
        ;;
    pack) pack "$2" ;;
    *)    usage ;;
esac
