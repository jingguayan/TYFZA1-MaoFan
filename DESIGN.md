# TYFZA1 全千兆版固件设计（从零设计）

硬件：RTL9617C 四核 A55、512MB 内存、256MB 闪存、4×千兆口、双频 Wi-Fi 6、USB 3.0、电话口。定位：家庭主路由。FPGA / ASIC 两变体都编、功能一致，刷机按 board_name 选包。

## 原则

1. 常驻服务最小化：页面类插件不打开不占内存，守护进程逐个说明理由。
2. 一类功能只留一个：不叠两套代理、两套 DNS、多套主题。
3. 内核级优先：能用内核模块解决的不用大体积用户态程序。
4. 重功能默认关：编进去随时能开，开机不偷跑。

## 面板 UI

- MaoFan 主题默认（深色科技风），仪表盘首页配合其视觉语言：暖橙下载 / 青蓝上传、毛玻璃圆角卡、68px 图标栏、iOS 风格开关、猫咪角标。
- 深色 / 浅色双模式：MaoFan 原生支持跟随系统深浅色 + 手动切换（切回与系统同侧自动恢复跟随）；仪表盘、登录页、手机端同步双模式，默认跟随系统，可手动锁定深色或浅色。
- 仪表盘落地页：KPI 四卡（下载/上传/连接数/在线设备）、流量脉冲曲线、CPU/内存/温度环形仪表、连接流向图、物理接口状态、无线与 USB、快捷开关（OpenClash/应用过滤/WireGuard/访客 Wi-Fi/USB 共享/广告拦截）。
- 登录页：流体渐变背景 + 毛玻璃卡片。手机端单列卡片 + 底部导航。

## 功能清单

- 网络基础：dnsmasq-full、IPv6、DDNS、UPnP（默认关）、mwan3、SQM（默认关）、irqbalance、硬件流量分载默认开。
- 无线：双频 Wi-Fi 6、Wi-Fi 定时开关、访客网络预设（默认关）。
- 管控：OpenAppFilter 应用过滤（7.x 个人免费，不依赖 VIP；自带基础特征库 + 自写域名补充特征，默认关，开启自动关硬件分载、关闭恢复，与 OpenClash TUN 冲突需二选一，详见 docs/OAF-FREE.md）、按 IP 限速、上网时间控制、nlbwmon、vnstat。
- 代理与 DNS：OpenClash（核心按需下载）、DoH（https-dns-proxy）、广告域名拦截（默认关）、banIP。
- 组网远程：WireGuard 为主、ZeroTier 核心为备、RouteLink 手机管理。
- USB：ksmbd 文件共享、FTP、磁盘管理、aria2（默认关）、打印机共享、手机 USB 共享/4G 网卡驱动。
- 系统：ttyd、文件管理、垃圾清理、watchcat、定时重启、WOL、SFTP、iperf3、软件包管理。

## 不进固件

Docker/iStoreX、Netdata、Samba4、PassWall/SSR Plus+、AdGuardHome、Tailscale、frp、商店/QuickStart 类首页、OpenVPN。

## 内存与闪存目标

闲置 ≤180MB；管控/统计/共享全开约 230MB；开 OpenClash 约 350–380MB，余量 ≥130MB。固件包 ≤70MB，剩余空间 ≥150MB。刷后以实测验收。

## 出厂预设

一口 WAN（DHCP/PPPoE 可切）、3 口 + Wi-Fi 作 LAN；LAN 192.168.10.1；Wi-Fi 双频同名、预设密码首次登录提示改；UPnP/访客网/代理/应用过滤/下载默认关。升级保留设置。
