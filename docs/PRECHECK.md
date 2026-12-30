# 编译前包预检记录（2026-12-30）

底子 crysister/rtl9617c-immortalwrt 自带 feeds：immortalwrt/packages 与 immortalwrt/luci（pin 提交）、openwrt routing/telephony/video、crysister rtl9617c/rtl9617c_toys。workflow 另加 openclash（vernesong/OpenClash）与 lienol（Lienol/openwrt-package）两个 feed，排在上游之前。

## 在 feed 中确认存在的包

immortalwrt/luci（applications/ 或 protocols/）：
luci-app-ddns、luci-app-upnp、luci-app-mwan3、luci-app-sqm、luci-app-wifischedule、luci-app-eqos（依赖 tc+kmod-sched-core+kmod-ifb）、luci-app-nlbwmon、luci-app-vnstat2（依赖 vnstat2+vnstati2）、luci-app-https-dns-proxy、luci-app-adblock、luci-app-banip、luci-app-ksmbd（依赖 ksmbd-server）、luci-app-vsftpd、luci-app-diskman、luci-app-aria2（依赖 aria2+ariang）、luci-app-p910nd、luci-app-ttyd、luci-app-watchcat、luci-app-autoreboot、luci-app-wol、luci-app-package-manager、luci-app-firewall、luci-proto-wireguard（依赖 wireguard-tools）。

immortalwrt/packages：
aria2、irqbalance、vnstat2、ksmbd-tools、banip、adblock、https-dns-proxy、mwan3、sqm-scripts、nlbwmon、zerotier、iperf3、openssh（openssh-sftp-server）、ttyd、watchcat、ddns-scripts、wifischedule、vsftpd、miniupnpd（miniupnpd-nftables）、p910nd。

lienol feed：luci-app-timecontrol、luci-app-control-webrestriction、luci-app-fileassistant。
openclash feed：luci-app-openclash。

内核/基础包（上游 target 与 package/ 自带）：dnsmasq-full、kmod-wireguard、kmod-usb-storage、kmod-usb-net-rndis、kmod-usb-net-cdc-ether、kmod-usb-net-ipheth、kmod-fs-ext4/vfat/exfat/ntfs3、kmod-nft-tproxy、kmod-nft-socket、kmod-tun、block-mount。

## 不在 feed、由校验脚本注入的包

- MaoFan 四件套（luci-theme-maofan、luci-app-maofan、maofan-data、maofan-stun）：huladabang/luci-theme-maofan 的 packages/ 目录确认存在。
- RouteLink（routelinkd、luci-app-routelink）：tsix2019/RouteLink 的 openwrt/ 目录确认存在。
- OpenAppFilter（luci-app-oaf、appfilter、kmod-oaf）：destan19/OpenAppFilter 确认存在，版本卡关 7.x；feed 同名旧包先删除防顶包。
- 自研 luci-app-tyfza1-dashboard、luci-app-cleaner：本仓库 packages/。

## 名字修正与替代

- vnstat 的正确包名是 **vnstat2 / luci-app-vnstat2**（无 luci-app-vnstat），配置已按 vnstat2 写。
- luci-app-diskman 默认带 btrfs-progs（体积大），配置中关掉 btrfs/mdadm/raid 可选件，只留 lsblk。
- 电话口 FXS 的 LuCI 页面（luci-app-rtl9617c-fxs）在 rtl9617c 两个 feed 里未找到，未编入；FXS 驱动仍由上游 DEVICE_PACKAGES 带入，不影响电话口硬件。
- luci-app-zerotier 页面与 zerotier 核心同带 init 脚本会冲突，只编 zerotier 核心（命令行/UCI 配置），校验脚本防回潮。
