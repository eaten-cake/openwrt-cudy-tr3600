#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "$ROOT/output"

echo "=== Cloning OpenWrt openwrt-25.12 ==="
git clone --depth 1 --branch openwrt-25.12 https://github.com/openwrt/openwrt.git "$ROOT/openwrt"
cd "$ROOT/openwrt"

echo "=== Applying TR3600 v1 device support (PR #24596) ==="
device_support_revision="046aec0dccd90f5a156cb8e9725c121c81955dd3"
curl --fail --location --retry 3 \
  "https://github.com/openwrt/openwrt/commit/${device_support_revision}.patch" \
  -o "$ROOT/output/device-support.patch"
if git apply --reverse --check "$ROOT/output/device-support.patch" 2>/dev/null; then
  echo "Device support commit is already present in openwrt-25.12"
else
  git apply --check "$ROOT/output/device-support.patch"
  git apply "$ROOT/output/device-support.patch"
fi

echo "=== Applying TR3600 hardware fixes (LED, PWM0 fan curve, Wi-Fi MAC) ==="
git clone --depth 1 https://github.com/hyqhyq3/openwrt-cudy-tr3600.git "$ROOT/device-fixes"
git apply --check "$ROOT/device-fixes/cudy-tr3600-v1-fixes.patch"
git apply "$ROOT/device-fixes/cudy-tr3600-v1-fixes.patch"

echo "=== Applying RTL8221B EEE fix (PR #25996) ==="
git apply --check "$ROOT/patches/02-tr3600-rtl8221b-eee-fix.patch"
git apply "$ROOT/patches/02-tr3600-rtl8221b-eee-fix.patch"

echo "=== Updating and installing feeds ==="
./scripts/feeds update -a
./scripts/feeds install -a

echo "=== Adding official OpenClash ==="
git clone --depth 1 https://github.com/vernesong/OpenClash.git "$ROOT/OpenClash"
rm -rf package/luci-app-openclash
cp -a "$ROOT/OpenClash/luci-app-openclash" package/

echo "=== Bundling official ARM64 Meta/Mihomo core ==="
mkdir -p files/etc/openclash/core
core_revision=$(git ls-remote https://github.com/vernesong/OpenClash.git refs/heads/core | awk '{print $1}')
[[ "$core_revision" =~ ^[0-9a-f]{40}$ ]] || { echo "Cannot resolve OpenClash core revision"; exit 1; }
core_url="https://raw.githubusercontent.com/vernesong/OpenClash/${core_revision}/master/meta/clash-linux-arm64.tar.gz"
curl --fail --location --retry 3 "$core_url" -o "$ROOT/output/openclash-core.tar.gz"
tar -xOzf "$ROOT/output/openclash-core.tar.gz" clash > files/etc/openclash/core/clash_meta
test -s files/etc/openclash/core/clash_meta
file files/etc/openclash/core/clash_meta | grep -q 'ELF 64-bit.*ARM aarch64'
chmod 0755 files/etc/openclash/core/clash_meta
{
  printf 'OpenClash core revision: %s\n' "$core_revision"
  printf 'OpenClash core URL: %s\n' "$core_url"
  sha256sum "$ROOT/output/openclash-core.tar.gz" files/etc/openclash/core/clash_meta
} > "$ROOT/output/openclash-core.txt"
rm -f "$ROOT/output/openclash-core.tar.gz"

echo "=== Generating and verifying .config ==="
cp "$ROOT/config.seed" .config
make defconfig
cp .config "$ROOT/output/build.config"

missing=0
while IFS= read -r setting; do
  case "$setting" in
    CONFIG_*=y)
      if ! grep -Fxq "$setting" .config; then
        echo "Missing required setting: $setting" | tee -a "$ROOT/output/missing-settings.txt"
        missing=1
      fi
      ;;
  esac
done < "$ROOT/config.seed"
(( missing == 0 )) || exit 1

{
  printf 'OpenWrt commit: '; git rev-parse HEAD
  printf 'OpenWrt branch: '; git branch --show-current
  printf 'Device support backport: %s\n' "$device_support_revision"
  printf 'Device fixes commit: '; git -C "$ROOT/device-fixes" rev-parse HEAD
  printf 'OpenClash commit: '; git -C "$ROOT/OpenClash" rev-parse HEAD
  ./scripts/feeds list -s
} > "$ROOT/output/sources.txt"

echo "=== Prepare completed successfully ==="
