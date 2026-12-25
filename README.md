# [![温度监控](https://raw.githubusercontent.com/cht114119/Koolshare-386-plugin/main/temps/res/icon-temps.png)](https://raw.githubusercontent.com/cht114119/Koolshare-386-plugin/main/temps/res/icon-temps.png) Koolshare 386 插件集（温度监控 + ROG工具箱风扇优化版 + 科学上网优化版）

# Koolshare 386 插件项目说明

> 适用于 `Koolshare 华硕官改 / 梅林改版 380/384/386/388 固件` 的自用插件集合，目前包含：
> - **温度监控（temps）**：CPU / 2.4G / 5G 温度实时查看与分时段历史走势图，纯 Shell + HTML/JS 实现，无架构相关二进制；
> - **ROG工具箱（rog，风扇自动策略优化版）**：基于 koolshare/rogsoft 5.9.24，修正 RAX80 风扇自动策略跳过 CPU 温度、阈值过低导致频繁 4 档狂转的问题；
> - **科学上网 lite（shadowsocks，后台开销优化版）**：基于 fancyss 3.5.30 完整离线包（含 xray / chinadns-ng / status-tool 等二进制），默认降低状态探测频率以减少后台流量与 CPU，**不包含任何个人节点配置**。

## 获取安装包

| 插件 | Github分支 | 支持Koolshare路由器固件版本 | CPU架构 | Github下载链接 | 国内CDN下载链接 |
| --- | --- | --- | --- | --- | --- |
| 温度监控 | main | 华硕官改、梅林改版 380/384/386/388（持续更新） | 全架构（纯脚本） | [temps.tar.gz](https://github.com/cht114119/Koolshare-386-plugin/raw/main/release/temps.tar.gz) | [CDN安装包](https://cdn.jsdelivr.net/gh/cht114119/Koolshare-386-plugin@main/release/temps.tar.gz) |
| ROG工具箱（风扇优化版） | main | 华硕官改、梅林改版 380/384/386/388（RAX80 风扇控制） | 全架构（纯脚本） | [rog.tar.gz](https://github.com/cht114119/Koolshare-386-plugin/raw/main/release/rog.tar.gz) | [CDN安装包](https://cdn.jsdelivr.net/gh/cht114119/Koolshare-386-plugin@main/release/rog.tar.gz) |
| 科学上网 lite（优化版） | main | 华硕官改、梅林改版 380/384/386/388 | armv7l / aarch64（内含对应二进制） | [shadowsocks.tar.gz](https://github.com/cht114119/Koolshare-386-plugin/raw/main/release/shadowsocks.tar.gz) | [CDN安装包](https://cdn.jsdelivr.net/gh/cht114119/Koolshare-386-plugin@main/release/shadowsocks.tar.gz) |

## 安装方法

1. 下载所需插件的 `temps.tar.gz`、`rog.tar.gz` 或 `shadowsocks.tar.gz` 离线安装包；
2. 进入路由器后台 → **软件中心** → 右上角「离线安装」→ 上传安装包；
3. 安装完成后在软件中心点击对应图标即可打开。

源码内 `build.sh` 可重新生成安装包：

```bash
./build.sh go            # 同时生成两个安装包
./build.sh go temps 1.0  # 仅生成温度监控安装包
./build.sh go rog 5.9.24-1
./build.sh go shadowsocks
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

## 科学上网 lite（fancyss 后台开销优化版）修改说明

基于路由器上实际运行的 fancyss `3.5.30` 完整离线包（含 `xray`、`chinadns-ng`、`status-tool` 等二进制与规则库）整理，未改动核心转发逻辑，只在 `install.sh` 安装收尾处补充两项默认参数（仅在 dbus 未设置时写入，不覆盖已有配置）：

```
ss_basic_interval=5        # 状态探测间隔 3.5 秒 → 45.5 秒（降频 13 倍）
ss_basic_nofrnipcheck=1    # 跳过启动时的外网 IP 检测
```

原因：原版默认 `ss_failover_enable=1` + `ss_basic_interval=2` 会让 `status-tool` 每 3.5 秒经代理探测 `baidu.com` / `google.com` 并周期性拉起 `ss_status_main.sh`，持续产生隧道流量与 CPU 消耗。优化后保留状态显示和故障转移，但后台探测降频约 13 倍。

**隐私说明**：打包时已排除 `/koolshare/ss/xray.json`（包含节点地址与 UUID 等个人配置），仓库与安装包中不含任何订阅或节点凭据；安装/升级时由插件自身生成或保留用户原有配置。

## 主界面

打开软件中心中的「温度监控」插件：顶部为三项实时温度卡片，中部为可按时间段切换的温度曲线图与统计信息，右上角可返回软件中心。

## 问题反馈

1. **提交 issue**：详细描述或截图出现的问题提交到 [Issues](https://github.com/cht114119/Koolshare-386-plugin/issues)。
2. **Fork 本项目**：欢迎自行修复并分享代码。

