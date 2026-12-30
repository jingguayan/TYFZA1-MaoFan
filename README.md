# TYFZA1 × MaoFan Firmware

天邑 TYFZA1 全千兆版（4×千兆、双频 Wi-Fi 6、USB 3.0、RTL9617C 四核 A55、512MB 内存、256MB 闪存）专属自编译固件项目，与其他机型项目完全独立。

## 设计目标

- **面板好看不老套**：MaoFan（猫点饭）主题为默认，深色科技仪表盘首页配合 MaoFan 的暖橙下载 / 青蓝上传配色、毛玻璃圆角卡片、68px 图标栏与 iOS 风格开关。
- **功能丰富**：网络基础、无线、应用过滤与限速、OpenClash、WireGuard/ZeroTier、USB 共享与下载、系统工具，一类功能只留一个主力。
- **内存占用低**：常驻服务最小化，重功能默认关、按需开；闲置目标 180MB 以内，开代理后仍留 130MB 以上余量。

## 效果图

![桌面仪表盘（深色）](design/dashboard-desktop.webp)

![桌面仪表盘（浅色）](design/dashboard-light.webp)

![登录页](design/login.webp)

![手机端](design/dashboard-mobile.webp)

> 效果图为设计示意，图中的速率、IP、版本号等为示例数据；实现时全部读取设备真实状态，WAN 口为千兆。

## 功能清单

- **面板**：MaoFan 主题默认 + 自研科技仪表盘（KPI、流量曲线、CPU/内存/温度、接口、无线/USB、快捷开关），深/浅双模式跟随系统。
- **网络**：dnsmasq-full、IPv6、DDNS、UPnP、mwan3、SQM（默认关）、irqbalance、硬件分载。
- **无线**：双频 Wi-Fi 6、定时开关、访客网络预设（默认关）。
- **管控**：OpenAppFilter 7.x、按 IP 限速、上网时间控制、nlbwmon、vnstat2。
- **代理与 DNS**：OpenClash（核心按需下载）、DoH、广告拦截（默认关）、banIP。
- **组网**：WireGuard、ZeroTier 核心、RouteLink 手机管理。
- **USB**：ksmbd 共享、FTP、磁盘管理、aria2（默认关）、打印机共享、USB 网卡驱动。
- **系统**：ttyd、文件管理、垃圾清理、watchcat、定时重启、WOL、SFTP、iperf3。
- 不含 Docker/Netdata/Samba4/PassWall/AdGuardHome/Tailscale/frp/商店类首页。

## OAF 免费使用说明

OpenAppFilter 7.x 个人免费，不用买 VIP：固件自带基础特征库，另附自写免费补充特征（抖音、快手、B站、王者荣耀、和平精英、微信视频号，域名特征），出厂默认关、仪表盘一键开启（自动关硬件分载、关闭时恢复）。特征库更新在「服务 → 应用过滤 → 特征库」页选免费版在线更新，VIP 只是更丰富特征库、非必需。详见 [docs/OAF-FREE.md](docs/OAF-FREE.md)，内含刷后验收清单（查 7.x 版本、`/etc/fwxd` 特征文件、应用列表、建规则实测拦截、关/开过滤各测速）。

## 状态

编译准备完成：包预检见 [docs/PRECHECK.md](docs/PRECHECK.md)，配置在 `configs/`，自研插件在 `packages/`，校验脚本 `scripts/validate-config.sh`。GitHub Actions 流程文件 `build.yml` 在仓库根目录备用，须由仓库所有者整文件上传到 `.github/workflows/build.yml` 后才会触发编译（双变体并行、自动发 Release，只改文档不触发）。

## 刷机提醒

TYFZA1 全千兆版分 FPGA / ASIC 两变体，刷前确认 board_name（FPGA: `tianyi,tyfza1-4ge`；ASIC: `tianyi,tyfza1-4ge-asic`），只刷对上的包；核 SHA-256 且 `sysupgrade -T` 通过后保留设置刷机。LAN 默认 192.168.10.1。
