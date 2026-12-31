# 2027-01-01 瘦身修复版

对照主仓库 408c870 版（本机曾正常开机）复盘：首版 MaoFan 包多出约 149 个包，含 mwan3、banip、adblock、https-dns-proxy、sqm、eqos、watchcat、aria2、ksmbd 等网络类服务，刷入后 LAN/DHCP 无响应（169、灯不亮），内存启动同样复现。本版摘除上述嫌疑服务，只保留 MaoFan 主题（科技感 UI）、自研仪表盘、垃圾清理、OpenClash、RouteLink、WireGuard、ZeroTier 与必需件；OpenAppFilter 按用户决定一并移除，仪表盘应用过滤开关同步删除，校验脚本防回潮。出厂 LAN 保持 192.168.1.1（与 408c870 一致）；上游锁定 408c870 同期提交 a7e2a9e（其后上游改了 DTS 预留内存、PCIe MSI、WFO 无线等，属干扰项）；访客网预设、WireGuard、USB 网卡驱动一并摘除，首次启动不做任何网络改动。首轮瘦身版编译（c2188c4）双变体失败：上游锁 a7e2a9e 后 rtl9617c feed 仍跟 main，其 wfo r27 用了旧上游没有的 `account_ni_tx_ack` / `tx_info.port` 接口；已把 rtl9617c feed 锁定与 a7e2a9e 同期提交 b136438（wfo r26）、toys feed 锁定 c99f6fc，校验脚本编译前卡关防再漂移。

---

# TYFZA1 MaoFan 固件首版

天邑 TYFZA1 全千兆版（FPGA / ASIC 双变体）独立固件首版，从零设计：

- **面板**：MaoFan 主题默认 + 自研科技仪表盘首页（KPI 四卡、流量脉冲曲线、CPU/内存/温度环形仪表、物理接口、无线与 USB、快捷开关），深色/浅色双模式跟随系统、可手动锁定，手机端自适应。
- **网络**：dnsmasq-full、IPv6、DDNS、UPnP、mwan3 双线切换、SQM（默认关）、irqbalance、硬件流量分载。
- **无线**：双频 Wi-Fi 6、Wi-Fi 定时开关、访客网络预设（默认关，仪表盘一键启停）。
- **管控**：OpenAppFilter 7.x 应用过滤（个人免费、不用 VIP：自带基础特征库 + 自写抖音/快手/B站/王者荣耀/和平精英/微信视频号域名补充特征，默认关，仪表盘开启自动关硬件分载、关闭恢复）、按 IP 限速、上网时间控制、nlbwmon 按设备流量、vnstat2 月流量账本。
- **代理与 DNS**：OpenClash（核心按需下载）、DoH、广告域名拦截（默认关）、banIP。
- **组网**：WireGuard、ZeroTier 核心、RouteLink 手机管理。
- **USB**：ksmbd 内核级文件共享、FTP、磁盘管理、aria2 离线下载（默认关）、打印机共享、手机 USB 共享/4G 网卡驱动。
- **系统**：ttyd、文件管理、垃圾清理（可视化占用）、watchcat 断网自愈、定时重启、WOL、SFTP、iperf3。
- **低占用**：常驻最小化、重功能默认关；不含 Docker/Netdata/Samba4/PassWall/AdGuardHome/Tailscale/frp/商店类首页。
- **出厂预设**：LAN 192.168.10.1，一口 WAN、3 口 + Wi-Fi 作 LAN，升级保留设置。

刷机前确认 board_name 与变体一致（FPGA: `tianyi,tyfza1-4ge`；ASIC: `tianyi,tyfza1-4ge-asic`），核 SHA-256 且 `sysupgrade -T` 通过后保留设置刷机。
