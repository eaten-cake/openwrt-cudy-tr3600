# OpenWrt 25.12 for Cudy TR3600 v1

Minimal, reproducible GitHub Actions build for **Cudy TR3600 v1** (`mediatek/filogic`, MT7987B + MT7990 Wi-Fi 7).

## Included

- **Base**: Official OpenWrt `openwrt-25.12` stable branch (Linux 6.12)
- **Hardware Patches**:
  - Device support backport ([PR #24596](https://github.com/openwrt/openwrt/pull/24596))
  - LED status colors, PWM0 4-level fan thermal curve (65/72/80/88 °C), and Wi-Fi MAC offsets ([hyqhyq3/openwrt-cudy-tr3600](https://github.com/hyqhyq3/openwrt-cudy-tr3600))
  - RTL8221B 2.5G PHY EEE fix (`eee-broken-100tx`, `eee-broken-1000t`, [PR #25996](https://github.com/openwrt/openwrt/pull/25996))
- **UI**: Default clean LuCI (HTTP, LAN `192.168.1.1`) + Simplified Chinese (`zh-cn`)
- **Proxy**: Official `luci-app-openclash` + bundled ARM64 Meta/Mihomo core + `dnsmasq-full` (`nftset`) + `kmod-nft-tproxy` + `kmod-tun` + `kmod-inet-diag` + `ip-full`
- **USB Phone Tethering**: Android (RNDIS/CDC/NCM) + iPhone (`ipheth`, `usbmuxd`, `libimobiledevice`)

## Usage

1. Run **Actions → Build OpenWrt 25.12 for Cudy TR3600 v1 → Run workflow**.
2. Download the artifact and verify `sha256sums`.
3. From Cudy's official OpenWrt intermediate firmware, flash `openwrt-*-cudy_tr3600-v1-squashfs-sysupgrade.bin` via LuCI (uncheck *Keep settings* on first migration).
