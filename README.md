# [![温度监控](https://raw.githubusercontent.com/cht114119/Koolshare-386-plugin/main/temps/res/icon-temps.png)](https://raw.githubusercontent.com/cht114119/Koolshare-386-plugin/main/temps/res/icon-temps.png) Koolshare 386 插件集（温度监控 + ROG工具箱风扇优化版）

# Koolshare 386 插件项目说明

> 适用于 `Koolshare 华硕官改 / 梅林改版 380/384/386/388 固件` 的自用插件集合，目前包含：
> - **温度监控（temps）**：CPU / 2.4G / 5G 温度实时查看与分时段历史走势图，纯 Shell + HTML/JS 实现，无架构相关二进制；
> - **ROG工具箱（rog，风扇自动策略优化版）**：基于 koolshare/rogsoft 5.9.24，修正 RAX80 风扇自动策略跳过 CPU 温度、阈值过低导致频繁 4 档狂转的问题。
>
> 科学上网插件（fancyss / shadowsocks）不在本仓库维护，历史安装包请前往 [hq450/fancyss_history_package](https://github.com/hq450/fancyss_history_package)。

## 获取安装包

| 插件 | Github分支 | 支持Koolshare路由器固件版本 | CPU架构 | Github下载链接 | 国内CDN下载链接 |
| --- | --- | --- | --- | --- | --- |
| 温度监控 | main | 华硕官改、梅林改版 380/384/386/388（持续更新） | 全架构（纯脚本） | [temps.tar.gz](https://github.com/cht114119/Koolshare-386-plugin/raw/main/release/temps.tar.gz) | [CDN安装包](https://cdn.jsdelivr.net/gh/cht114119/Koolshare-386-plugin@main/release/temps.tar.gz) |
| ROG工具箱（风扇优化版） | main | 华硕官改、梅林改版 380/384/386/388（RAX80 风扇控制） | 全架构（纯脚本） | [rog.tar.gz](https://github.com/cht114119/Koolshare-386-plugin/raw/main/release/rog.tar.gz) | [CDN安装包](https://cdn.jsdelivr.net/gh/cht114119/Koolshare-386-plugin@main/release/rog.tar.gz) |

## 安装方法

1. 下载所需插件的 `temps.tar.gz` 或 `rog.tar.gz` 离线安装包；
2. 进入路由器后台 → **软件中心** → 右上角「离线安装」→ 上传安装包；
3. 安装完成后在软件中心点击对应图标即可打开。

源码内 `build.sh` 可重新生成安装包：

```bash
./build.sh go            # 同时生成两个安装包
./build.sh go temps 1.0  # 仅生成温度监控安装包
./build.sh go rog 5.9.24-1
```

## 说明

1. **实时查看**：CPU、WiFi 2.4G、WiFi 5G 温度，每 10 秒刷新。
2. **分时段走势图**：支持 30 分钟 / 1 小时 / 6 小时 / 24 小时 / 3 天 / 7 天切换，显示最高、最低、平均温度，鼠标悬停可查看具体时间点数值。
3. **数据来源**：CPU 读取 `/sys/class/thermal/thermal_zone0/temp`，WiFi 读取 `wl -i eth6/eth7 phy_tempsense` 并换算为摄氏度。
4. **不写闪存**：历史数据（每 10 秒一条，7 天滚动约 250KB）保存在 `/tmp/temps_history.csv` 内存中，避免磨损 jffs2 分区；路由器重启后历史清空并自动重新开始采样。
5. **开机自启**：安装时复制 `/koolshare/init.d/S99temps.sh`，重启后自动拉起采样进程。
6. **卸载清理**：软件中心卸载时会停止采样进程、删除历史数据、图标、页面与 dbus 注册信息。

## ROG工具箱（风扇自动策略优化版）修改说明

原版 `rog_config.sh` / `V50rog.sh` 在「自动策略」下仅执行 `LD_PRELOAD=/rom/libnvram.so fanCtl -d`，而 RAX80 原厂 `fanCtl` 存在两个问题：

1. `fanCtlSkipCpu` 未设置时会跳过 CPU 温度，导致待机时风扇关闭（0 档），CPU 长期 80°C 以上；
2. `fanCtlLevel` 默认阈值 `80,70,70,70` 使 WiFi 原始温度 >80（芯片约 60°C）就直接拉满 4 档狂转。

本版本在 `rog_config.sh` 与 `V50rog.sh` 中加入 `ensure_fan_defaults()`：仅在 nvram 未设置时写入

```
fanCtlSkipCpu=0
fanCtlLevel=72,86,90,95
```

对应关系为 `max(CPU°C, WiFi raw)` >95→4档、>90→3档、>86→2档、>72→1档、否则 0 档。已设值不会被覆盖，用户仍可自行调整；卸载时仅清理插件文件与 dbus 注册，不改动这两项 nvram。

实测效果：CPU 从 83.7°C 降至 73~78°C，待机稳定在 1 档，不再动辄 4 档狂转。

## 科学上网插件（fancyss）

本仓库不再包含科学上网插件（shadowsocks / fancyss）的源码与安装包，历史版本安装包请前往：

- [hq450/fancyss_history_package](https://github.com/hq450/fancyss_history_package)

小提示：如果使用 fancyss 并想降低后台状态探测开销，可在插件设置中把状态检测间隔调大（对应 `ss_basic_interval=5`），或设置 `ss_basic_nofrnipcheck=1` 跳过启动外网 IP 检测。

## 主界面

打开软件中心中的「温度监控」插件：顶部为三项实时温度卡片，中部为可按时间段切换的温度曲线图与统计信息，右上角可返回软件中心。

## 问题反馈

1. **提交 issue**：详细描述或截图出现的问题提交到 [Issues](https://github.com/cht114119/Koolshare-386-plugin/issues)。
2. **Fork 本项目**：欢迎自行修复并分享代码。

