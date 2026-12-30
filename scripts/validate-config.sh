#!/usr/bin/env bash
# TYFZA1-MaoFan defconfig 后校验 + 源码注入。
# MaoFan / RouteLink / OpenAppFilter 不在 feed 里，自研仪表盘与垃圾
# 清理在本仓库 packages/ 下：统一在此注入 package/ 后再 defconfig。
# defconfig 对依赖不满足的包静默丢弃，故关键包逐个卡关、缺一停编；
# DESIGN.md 排除清单逐个防回潮。
# 用法: validate-config.sh <openwrt源码目录> <profile>
set -euo pipefail

SRC="${1:?Usage: validate-config.sh <src-dir> <profile>}"
PROFILE="${2:?Usage: validate-config.sh <src-dir> <profile>}"
REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$SRC"

if [ ! -d package/luci-theme-maofan ] || [ ! -d package/routelinkd ] || \
   [ ! -d package/OpenAppFilter ] || [ ! -d package/luci-app-tyfza1-dashboard ]; then
  echo "注入 MaoFan + RouteLink + OpenAppFilter + 自研插件源码包..."

  # 自研插件（源码在本仓库 packages/ 下）
  cp -r "$REPO_DIR/packages/luci-app-tyfza1-dashboard" package/luci-app-tyfza1-dashboard
  cp -r "$REPO_DIR/packages/luci-app-cleaner" package/luci-app-cleaner
  chmod +x package/luci-app-tyfza1-dashboard/root/usr/libexec/rpcd/luci.tyfza1
  chmod +x package/luci-app-cleaner/root/usr/libexec/rpcd/luci.cleaner

  # MaoFan 主题四件套
  git clone --depth=1 https://github.com/huladabang/luci-theme-maofan.git /tmp/maofan-src
  for p in luci-theme-maofan luci-app-maofan maofan-data maofan-stun; do
    [ -d "/tmp/maofan-src/packages/$p" ] || { echo "::error::MaoFan 上游缺 packages/$p"; exit 1; }
    cp -r "/tmp/maofan-src/packages/$p" "package/$p"
  done
  echo "MaoFan 已注入: $(grep -m1 '^PKG_VERSION' package/luci-theme-maofan/Makefile || echo unknown)"

  # RouteLink 手机 App 管理
  git clone --depth=1 https://github.com/tsix2019/RouteLink.git /tmp/routelink-src
  cp -r /tmp/routelink-src/openwrt/routelinkd package/routelinkd
  cp -r /tmp/routelink-src/openwrt/luci-app-routelink package/luci-app-routelink
  echo "RouteLink 已注入"

  # OpenAppFilter：feed 里可能有同名旧版 appfilter/luci-app-oaf/oaf，
  # 同名包只能有一个来源，先删 feed 旧包链接与源码，再注入上游新版，
  # 并卡关版本与残留，防旧版顶包（旧版默认关、界面与后端对不上）。
  for pkg in appfilter luci-app-oaf oaf; do
    for link in package/feeds/*/"$pkg"; do
      [ -e "$link" ] || [ -L "$link" ] || continue
      target="$(readlink -f "$link" 2>/dev/null || true)"
      rm -f "$link"
      if [ -n "$target" ] && [ -d "$target" ]; then
        rm -rf "$target"
      fi
      echo "已删除 feed 旧版 OAF 包: $link"
    done
  done
  git clone --depth=1 https://github.com/destan19/OpenAppFilter.git package/OpenAppFilter
  rm -rf package/OpenAppFilter/.git
  if ! grep -q '^PKG_VERSION:=7\.' package/OpenAppFilter/open-app-filter/Makefile; then
    echo "::error::OpenAppFilter 注入后不是 7.x，停止编译"
    grep '^PKG_VERSION' package/OpenAppFilter/open-app-filter/Makefile || true
    exit 1
  fi
  # 三件齐全且特征文件确实随包安装到 /etc/fwxd（上游 Makefile 实查：
  # appfilter 包安装 feature.bin + custom_feature.cfg + init + oafd）
  for f in open-app-filter/Makefile luci-app-oaf/Makefile oaf/Makefile \
           open-app-filter/files/feature.bin open-app-filter/files/appfilter.init; do
    [ -s "package/OpenAppFilter/$f" ] || { echo "::error::OpenAppFilter 上游缺 $f"; exit 1; }
  done
  grep -q '^PKG_VERSION:=7\.' package/OpenAppFilter/luci-app-oaf/Makefile || {
    echo "::error::luci-app-oaf 不是 7.x，停止编译"; exit 1; }
  grep -q 'files/feature.bin.*etc/fwxd/feature.bin' package/OpenAppFilter/open-app-filter/Makefile || {
    echo "::error::appfilter 包未把 feature.bin 装到 /etc/fwxd，停止编译"; exit 1; }
  grep -q 'files/custom_feature.cfg.*etc/fwxd/custom_feature.cfg' package/OpenAppFilter/open-app-filter/Makefile || {
    echo "::error::appfilter 包未把 custom_feature.cfg 装到 /etc/fwxd，停止编译"; exit 1; }
  grep -q '^7\.' package/OpenAppFilter/open-app-filter/files/oaf_version || {
    echo "::error::oaf_version 不是 7.x，停止编译"; exit 1; }
  # 免费补充特征：自写域名特征替换上游空 custom_feature.cfg。
  # 格式经上游 fwx_custom_feature.c 解析器实查：appid~名称:[协议;;端口;域名;URI;载荷,...]
  # appid 后缀须 900-999，域名 ≤31 字符，整行 ≤799；文件内不能写注释行。
  [ -s "$REPO_DIR/files/custom_feature.cfg" ] || {
    echo "::error::仓库 files/custom_feature.cfg 缺失或为空"; exit 1; }
  if grep -qvE '^[0-9]+~[^:]+:\[(tcp|udp);;[^;]*;[^;]{1,31};[^;]{0,63};[^],]*(,(tcp|udp);;[^;]*;[^;]{1,31};[^;]{0,63};[^],]*)*\]$' \
       "$REPO_DIR/files/custom_feature.cfg"; then
    echo "::error::files/custom_feature.cfg 有行不符合 OAF 自定义特征格式"
    grep -nvE '^[0-9]+~[^:]+:\[(tcp|udp);;[^;]*;[^;]{1,31};[^;]{0,63};[^],]*(,(tcp|udp);;[^;]*;[^;]{1,31};[^;]{0,63};[^],]*)*\]$' \
      "$REPO_DIR/files/custom_feature.cfg" || true
    exit 1
  fi
  cp "$REPO_DIR/files/custom_feature.cfg" \
     package/OpenAppFilter/open-app-filter/files/custom_feature.cfg
  echo "OAF 免费补充特征已注入: $(grep -c . package/OpenAppFilter/open-app-filter/files/custom_feature.cfg) 个应用"
  for pkg in appfilter luci-app-oaf oaf; do
    if ls -d package/feeds/*/"$pkg" >/dev/null 2>&1; then
      echo "::error::feed 里仍有旧版 OAF 包 $pkg，停止编译防顶包"
      ls -ld package/feeds/*/"$pkg"
      exit 1
    fi
  done
  echo "OpenAppFilter 已注入新版: $(grep -m1 '^PKG_VERSION' package/OpenAppFilter/open-app-filter/Makefile)，feed 旧包已清"

  for pkg in luci-theme-maofan luci-app-maofan maofan-data maofan-stun \
             luci-app-tyfza1-dashboard luci-app-cleaner \
             routelinkd luci-app-routelink luci-i18n-routelink-zh-cn \
             luci-app-oaf appfilter kmod-oaf luci-i18n-oaf-zh-cn; do
    echo "CONFIG_PACKAGE_${pkg}=y" >> .config
  done

  # 出厂预设（uci-defaults 只跑一次；保留设置升级时不覆盖用户已改项）：
  # - MaoFan 设为默认主题，深/浅跟随系统（主题原生行为，不锁死）
  # - LAN 仍是出厂 192.168.1.1 时改为 192.168.10.1，避开光猫网段
  # - 访客 Wi-Fi 预设但默认关；UPnP/应用过滤/aria2/广告拦截默认关
  mkdir -p package/base-files/files/etc/uci-defaults
  cat > package/base-files/files/etc/uci-defaults/99-tyfza1-maofan-defaults <<'EOS'
#!/bin/sh
uci -q set luci.themes.Maofan=/luci-static/maofan
uci -q set luci.main.mediaurlbase=/luci-static/maofan
uci commit luci
if [ "$(uci -q get network.lan.ipaddr)" = "192.168.1.1" ]; then
  uci set network.lan.ipaddr='192.168.10.1'
  uci commit network
fi
# 访客网络预设（隔离内网，默认关，仪表盘快捷开关可启停）
if ! uci -q get network.guest >/dev/null; then
  uci set network.guest=interface
  uci set network.guest.proto='static'
  uci set network.guest.ipaddr='192.168.20.1'
  uci set network.guest.netmask='255.255.255.0'
  uci commit network
  uci add dhcp dhcp >/dev/null
  uci set dhcp.@dhcp[-1].interface='guest'
  uci set dhcp.@dhcp[-1].start='100'
  uci set dhcp.@dhcp[-1].limit='150'
  uci set dhcp.@dhcp[-1].leasetime='12h'
  uci commit dhcp
fi
if ! uci -q get wireless.guest >/dev/null; then
  radio=$(uci -q show wireless | sed -n "s/^wireless\.\([^.]*\)=wifi-device/\1/p" | head -1)
  if [ -n "$radio" ]; then
    uci set wireless.guest=wifi-iface
    uci set wireless.guest.device="$radio"
    uci set wireless.guest.mode='ap'
    uci set wireless.guest.network='guest'
    uci set wireless.guest.ssid='TYFZA1-Guest'
    uci set wireless.guest.encryption='psk2'
    uci set wireless.guest.key='tyfza1guest'
    uci set wireless.guest.isolate='1'
    uci set wireless.guest.disabled='1'
    uci commit wireless
  fi
fi
# OAF 应用过滤默认关但配置完整：上游 init 首次生成 fwx 时默认
# appfilter.enable=1，这里抢先生成完整 fwx 配置并设为 0（保留设置
# 升级时已有配置不覆盖用户选择，只补缺失段）。
if [ ! -e /etc/config/fwx ]; then
  cat > /etc/config/fwx <<'FWXEOF'
config global global
	option lan_ifname 'br-lan'
	option tcp_rst '1'
	option theme_mode '1'
	option feature_token ''

config appfilter appfilter
	option enable '0'

config macfilter macfilter
	option enable '0'

config record 'record'
	option enable '1'
	option record_time '3'
	option app_valid_time '3'
	option history_data_size '10'
	option history_data_path '/tmp/oaf'
	option base_data_path '/tmp/oaf'

config network network
	option work_mode '0'

config dashboard 'dashboard'

config advanced 'advanced'
	option disable_hnat '0'

config status 'status'
	option notice_status '0'
FWXEOF
fi
uci -q get fwx.appfilter >/dev/null || {
  uci set fwx.appfilter=appfilter
  uci set fwx.appfilter.enable='0'
  uci commit fwx
}
uci -q get fwx.advanced >/dev/null || {
  uci set fwx.advanced=advanced
  uci set fwx.advanced.disable_hnat='0'
  uci commit fwx
}
# 重功能默认关（编进去随时能开，开机不偷跑）
uci -q set upnpd.config.enabled='0' && uci commit upnpd
uci -q set aria2.main.enabled='0' && uci commit aria2
uci -q set adblock.global.adb_enabled='0' && uci commit adblock
exit 0
EOS
  chmod +x package/base-files/files/etc/uci-defaults/99-tyfza1-maofan-defaults

  make defconfig
  echo "注入完成（MaoFan 默认主题，深/浅跟随系统）"
fi

fail=0
check_y() {
  if grep -q "^$1=y" .config; then
    echo "OK  $1=y"
  else
    echo "::error::$1 未被选中（defconfig 静默丢弃？查依赖链）"
    fail=1
  fi
}

check_y CONFIG_TARGET_taurus
check_y CONFIG_TARGET_taurus_generic
check_y "CONFIG_TARGET_taurus_generic_DEVICE_${PROFILE}"
for pkg in \
  luci luci-app-firewall luci-app-package-manager dnsmasq-full \
  luci-theme-maofan luci-app-maofan maofan-data maofan-stun \
  luci-app-tyfza1-dashboard luci-app-cleaner \
  luci-app-ddns luci-app-upnp luci-app-mwan3 luci-app-sqm irqbalance \
  luci-app-wifischedule \
  luci-app-oaf appfilter kmod-oaf \
  luci-app-eqos luci-app-timecontrol luci-app-control-webrestriction \
  luci-app-nlbwmon luci-app-vnstat2 vnstat2 \
  luci-app-openclash ruby-yaml kmod-tun \
  luci-app-https-dns-proxy luci-app-adblock luci-app-banip \
  luci-proto-wireguard kmod-wireguard wireguard-tools zerotier \
  routelinkd luci-app-routelink kmod-sched-core kmod-ifb \
  luci-app-ksmbd ksmbd-server luci-app-vsftpd vsftpd-alt \
  luci-app-diskman luci-app-aria2 aria2 luci-app-p910nd p910nd \
  kmod-usb-storage kmod-usb-net-rndis kmod-usb-net-cdc-ether \
  luci-app-ttyd luci-app-fileassistant luci-app-watchcat \
  luci-app-autoreboot luci-app-wol openssh-sftp-server iperf3 \
  block-mount; do
  check_y "CONFIG_PACKAGE_${pkg}"
done

N=$(grep -c '^CONFIG_TARGET_taurus_generic_DEVICE_.*=y' .config || true)
if [ "$N" -ne 1 ]; then
  echo "::error::应只选中 1 个机型，实际 $N 个"
  grep '^CONFIG_TARGET_taurus_generic_DEVICE_' .config || true
  fail=1
fi

# DESIGN.md 排除清单防回潮
for pkg in \
  luci-app-dockerman dockerd luci-app-istorex \
  luci-app-netdata netdata \
  luci-app-samba4 samba4-server \
  luci-app-passwall luci-app-ssr-plus \
  luci-app-adguardhome adguardhome \
  tailscale luci-app-frpc frpc \
  luci-app-quickstart quickstart luci-app-store \
  luci-app-openvpn-client openvpn-openssl \
  vsftpd \
  luci-app-argon-config luci-theme-argon luci-theme-aurora; do
  if grep -q "^CONFIG_PACKAGE_${pkg}=y" .config; then
    echo "::error::${pkg} 被选中，与 DESIGN.md 排除清单不符"
    fail=1
  else
    echo "OK  ${pkg} 未选中（符合设计）"
  fi
done

if [ "$fail" -ne 0 ]; then
  echo "::error::配置校验失败，停止编译，不出包"
  exit 1
fi
echo "配置校验全部通过: profile=$PROFILE"
