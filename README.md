# TYFZA1 × MaoFan Firmware

天邑 TYFZA1 全千兆版（4×千兆、双频 Wi-Fi 6、USB 3.0、RTL9617C 四核 A55、512MB 内存、256MB 闪存）专属自编译固件项目，与其他机型项目完全独立。

## 设计目标

- **面板好看不老套**：MaoFan（猫点饭）主题为默认，深色科技仪表盘首页配合 MaoFan 的暖橙下载 / 青蓝上传配色、毛玻璃圆角卡片、68px 图标栏与 iOS 风格开关。
- **功能丰富**：网络基础、无线、上网时间控制、OpenClash、ZeroTier、RouteLink、USB 存储、系统工具，一类功能只留一个主力。
- **内存占用低**：常驻服务最小化，重功能默认关、按需开；闲置目标 180MB 以内，开代理后仍留 130MB 以上余量。

## 效果图

![桌面仪表盘（深色）](design/dashboard-desktop.webp)

![桌面仪表盘（浅色）](design/dashboard-light.webp)

![登录页](design/login.webp)

![手机端](design/dashboard-mobile.webp)

> 效果图为设计示意，图中的速率、IP、版本号等为示例数据；实现时全部读取设备真实状态，WAN 口为千兆。

## 功能清单（2027-01-01 瘦身版）

- **面板**：MaoFan 主题默认（科技感 UI）+ 自研科技仪表盘（KPI、流量曲线、CPU/内存/温度、接口、无线/USB、快捷开关），深/浅双模式跟随系统。
- **网络**：dnsmasq-full、IPv6、DDNS、UPnP（默认关）、硬件分载。
- **无线**：双频 Wi-Fi 6。
- **管控**：上网时间控制、网址过滤。
- **代理**：OpenClash（核心按需下载）。
- **组网**：ZeroTier 核心、RouteLink 手机管理。
- **USB**：USB 存储与 ext4/vfat/exfat/ntfs3 文件系统。
- **系统**：ttyd、文件管理、垃圾清理、WOL、iperf3。
- 不含 OpenAppFilter、mwan3、banIP、广告拦截、Docker/Netdata/Samba4/PassWall/AdGuardHome/Tailscale/frp/商店类首页。
- 上游锁定 crysister/rtl9617c-immortalwrt 提交 `a7e2a9e`（与已知能开机版本同期），rtl9617c feed 同步锁定同期提交 `b136438`、toys feed 锁定 `c99f6fc`（feed 跟 main 的 wfo 新版与旧上游接口不兼容、曾致编译失败）；出厂 LAN 192.168.1.1，首次启动不做网络改动。

## 最近更新

- **2027-01-01 瘦身修复版（编译中）**：对照已知能开机版本复盘，摘除 mwan3/banip/adblock/https-dns-proxy/sqm/eqos/watchcat/aria2/ksmbd 等网络嫌疑服务并移除 OpenAppFilter，锁定上游 a7e2a9e，取消访客网预设与 LAN 改段；保留 MaoFan 科技感主题、自研仪表盘与垃圾清理。产物发布后更新下方产物表。
- **2026-12-31 首版 bcf6a2f**：刷入后 LAN/DHCP 无响应（169、灯不亮），已回退原厂，勿再刷此版。

## 最新产物


首版已于 2026-12-31 发布：[Release build-2026-12-31-bcf6a2f](https://github.com/jingguayan/TYFZA1-MaoFan/releases/tag/build-2026-12-31-bcf6a2f)（run #2 双变体编译成功，Release 含双变体 sysupgrade/recovery、sha256sums.txt、BUILD-INFO.txt、build-*.config 与 manifest）。

| 变体 | board_name | sysupgrade 包 | 大小 | SHA-256 |
|---|---|---|---|---|
| FPGA | `tianyi,tyfza1-4ge` | `immortalwrt-taurus-generic-tianyi_tyfza1_4ge-squashfs-sysupgrade.itb` | 35.8 MB | `3b44a63b60f912e53800e526835e4d32f076602fb922ce2c11da56b0ea8ace20` |
| ASIC | `tianyi,tyfza1-4ge-asic` | `immortalwrt-taurus-generic-tianyi_tyfza1_4ge_asic-squashfs-sysupgrade.itb` | 35.5 MB | `0841735bb4c114e72beeadfaca266df2984b3ebdc9222b536734992e605f218f` |

recovery 包：FPGA `immortalwrt-taurus-generic-tianyi_tyfza1_4ge-initramfs-recovery.itb`（42.8 MB，SHA-256 `675fea718e2f27495d4e6bed731c1d59ef6e5456593bb657581cb54339b24459`）；ASIC `immortalwrt-taurus-generic-tianyi_tyfza1_4ge_asic-initramfs-recovery.itb`（42.3 MB，SHA-256 `68d533ef395ee3eaf2ab68bb104f9c2c7a5c2e128e2bed2870693eb0c848b269`）。

编译准备记录：包预检见 [docs/PRECHECK.md](docs/PRECHECK.md)，配置在 `configs/`，自研插件在 `packages/`，校验脚本 `scripts/validate-config.sh`。GitHub Actions 流程文件已上传到 `.github/workflows/build.yml`（双变体并行、自动发 Release，只改文档不触发）。

## 刷机提醒

TYFZA1 全千兆版分 FPGA / ASIC 两变体，刷前确认 board_name（FPGA: `tianyi,tyfza1-4ge`；ASIC: `tianyi,tyfza1-4ge-asic`），只刷对上的包；核 SHA-256 且 `sysupgrade -T` 通过后刷机；新版先内存启动 recovery 包验证 LAN/DHCP 再正式刷入。LAN 默认 192.168.1.1。
