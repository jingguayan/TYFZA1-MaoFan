#!/usr/bin/env bash
# TYFZA1-MaoFan defconfig 后校验 + 源码注入。
# MaoFan / RouteLink 不在 feed 里，自研仪表盘与垃圾
# 清理在本仓库 packages/ 下：统一在此注入 package/ 后再 defconfig。
# defconfig 对依赖不满足的包静默丢弃，故关键包逐个卡关、缺一停编；
# DESIGN.md 排除清单逐个防回潮。
# 用法: validate-config.sh <openwrt源码目录> <profile>
set -euo pipefail

SRC="${1:?Usage: validate-config.sh <src-dir> <profile>}"
PROFILE="${2:?Usage: validate-config.sh <src-dir> <profile>}"
REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$SRC"

# rtl9617c feed 锁定与上游 a7e2a9e 同期提交（2026-12-29 11:49 配对）：
# 上游 feeds.conf.default 里该 feed 跟 main，12-30 的 wfo r27 用了
# a7e2a9e 没有的 host_ops.account_ni_tx_ack / tx_info.port 接口，
# 双变体编译在 rtl9617c-wfo 处失败（run 53005367985）。此处在编译前
# 把 feed 切回同期提交并同步子模块；toys feed 同理锁定其当前 HEAD。
RTL9617C_FEED_PIN=b136438dd78605779d085fcec04ab7b18d468c20
RTL9617C_TOYS_PIN=c99f6fc2483d2eeb0ddbe014b9391a733682df81
for spec in "rtl9617c $RTL9617C_FEED_PIN" "rtl9617c_toys $RTL9617C_TOYS_PIN"; do
  set -- $spec
  feed_dir="feeds/$1"; pin="$2"
  [ -d "$feed_dir/.git" ] || { echo "::error::缺 $feed_dir，无法锁定 feed"; exit 1; }
  if [ "$(git -C "$feed_dir" rev-parse HEAD)" != "$pin" ]; then
    git -C "$feed_dir" fetch -q origin "$pin" 2>/dev/null || git -C "$feed_dir" fetch -q origin
    git -C "$feed_dir" checkout -q "$pin"
    git -C "$feed_dir" submodule update --init --recursive -q
  fi
  echo "feed $1 已锁定 $(git -C "$feed_dir" rev-parse --short HEAD)"
done
if grep -rq "account_ni_tx_ack" feeds/rtl9617c/rtl9617c-wfo/kmod/ 2>/dev/null; then
  echo "::error::rtl9617c-wfo 仍是新版（account_ni_tx_ack），与上游 a7e2a9e 不兼容"
  exit 1
fi
echo "rtl9617c-wfo 版本与上游 a7e2a9e 兼容性卡关通过"

if [ ! -d package/luci-theme-maofan ] || [ ! -d package/routelinkd ] || \
   [ ! -d package/luci-app-tyfza1-dashboard ]; then
  echo "注入 MaoFan + RouteLink + 自研插件源码包..."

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

  for pkg in luci-theme-maofan luci-app-maofan maofan-data maofan-stun \
             luci-app-tyfza1-dashboard luci-app-cleaner \
             routelinkd luci-app-routelink luci-i18n-routelink-zh-cn; do
    echo "CONFIG_PACKAGE_${pkg}=y" >> .config
  done

  # 出厂预设（uci-defaults 只跑一次；保留设置升级时不覆盖用户已改项）：
  # - MaoFan 设为默认主题，深/浅跟随系统（主题原生行为，不锁死）
  # - LAN 保持出厂 192.168.1.1（与已知能开机的 408c870 版一致，
  #   不做访客网/LAN 改段等首次启动网络改动，排除干扰项）
  # - UPnP 默认关
  mkdir -p package/base-files/files/etc/uci-defaults
  cat > package/base-files/files/etc/uci-defaults/99-tyfza1-maofan-defaults <<'EOS'
#!/bin/sh
uci -q set luci.themes.Maofan=/luci-static/maofan
uci -q set luci.main.mediaurlbase=/luci-static/maofan
uci commit luci
# 重功能默认关（编进去随时能开，开机不偷跑）
uci -q set upnpd.config.enabled='0' && uci commit upnpd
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
  luci-app-ddns luci-app-upnp \
  luci-app-timecontrol luci-app-control-webrestriction \
  luci-app-openclash ruby-yaml kmod-tun \
  zerotier \
  routelinkd luci-app-routelink kmod-sched-core kmod-ifb \
  kmod-usb-storage \
  luci-app-ttyd luci-app-fileassistant \
  luci-app-wol iperf3 \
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
  vsftpd vsftpd-alt luci-app-mwan3 luci-app-sqm luci-app-banip \
  luci-app-adblock luci-app-https-dns-proxy luci-app-watchcat \
  luci-app-aria2 luci-app-ksmbd luci-app-eqos \
  luci-app-oaf appfilter kmod-oaf oaf \
  luci-proto-wireguard kmod-wireguard wireguard-tools \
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
