# [![温度监控](https://raw.githubusercontent.com/cht114119/Koolshare-386-plugin/main/temps/res/icon-temps.png)](https://raw.githubusercontent.com/cht114119/Koolshare-386-plugin/main/temps/res/icon-temps.png) 温度监控插件

# 温度监控项目说明

> 适用于 `Koolshare 华硕官改 / 梅林改版 380/384/386/388 固件` 的路由器温度监控插件，提供 CPU / 2.4G / 5G 温度的实时查看与分时段历史走势图。纯 Shell + HTML/JS 实现，无架构相关二进制，全平台通用。

## 获取安装包

| Github分支 | 支持Koolshare路由器固件版本 | CPU架构 | Github下载链接 | 国内CDN下载链接 |
| --- | --- | --- | --- | --- |
| main | 华硕官改、梅林改版 380/384/386/388（持续更新） | 全架构（纯脚本） | [Github安装包](https://github.com/cht114119/Koolshare-386-plugin/raw/main/release/temps.tar.gz) | [CDN安装包](https://cdn.jsdelivr.net/gh/cht114119/Koolshare-386-plugin@main/release/temps.tar.gz) |

## 安装方法

1. 下载 `temps.tar.gz` 离线安装包；
2. 进入路由器后台 → **软件中心** → 右上角「离线安装」→ 上传 `temps.tar.gz`；
3. 安装完成后在软件中心点击「温度监控」图标即可打开。

源码内 `build.sh` 可重新生成安装包：

```bash
./build.sh go 1.0
```

## 说明

1. **实时查看**：CPU、WiFi 2.4G、WiFi 5G 温度，每 10 秒刷新。
2. **分时段走势图**：支持 30 分钟 / 1 小时 / 6 小时 / 24 小时 / 3 天 / 7 天切换，显示最高、最低、平均温度，鼠标悬停可查看具体时间点数值。
3. **数据来源**：CPU 读取 `/sys/class/thermal/thermal_zone0/temp`，WiFi 读取 `wl -i eth6/eth7 phy_tempsense` 并换算为摄氏度。
4. **不写闪存**：历史数据（每 10 秒一条，7 天滚动约 250KB）保存在 `/tmp/temps_history.csv` 内存中，避免磨损 jffs2 分区；路由器重启后历史清空并自动重新开始采样。
5. **开机自启**：安装时复制 `/koolshare/init.d/S99temps.sh`，重启后自动拉起采样进程。
6. **卸载清理**：软件中心卸载时会停止采样进程、删除历史数据、图标、页面与 dbus 注册信息。

## 主界面

打开软件中心中的「温度监控」插件：顶部为三项实时温度卡片，中部为可按时间段切换的温度曲线图与统计信息，右上角可返回软件中心。

## 问题反馈

1. **提交 issue**：详细描述或截图出现的问题提交到 [Issues](https://github.com/cht114119/Koolshare-386-plugin/issues)。
2. **Fork 本项目**：欢迎自行修复并分享代码。

## 相关项目

- [vxiaov/vClash](https://github.com/vxiaov/vClash)：Clash 插件，本项目 README 结构与离线包组织方式参考了该项目。
- [koolshare/rogsoft](https://github.com/koolshare/rogsoft)：Koolshare 软件中心插件仓库。
