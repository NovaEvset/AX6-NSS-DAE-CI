#!/bin/bash
set -e

# 当前工作目录为 ./wrt/package/

# 1. 移除官方 feed 中可能冲突的旧版 v2ray-geodata / argon / dae / honk
rm -rf ../feeds/luci/applications/luci-app-dae*
rm -rf ../feeds/luci/applications/luci-app-honk*
rm -rf ../feeds/luci/themes/luci-theme-argon*
rm -rf ../feeds/packages/net/{v2ray-geodata,dae*,honk*}

# 2. 克隆 argon 主题（兼容 OpenWrt 25.12 / 6.18）
echo ">>> Cloning sbwml/luci-theme-argon (openwrt-25.12)..."
git clone --depth=1 --single-branch --branch openwrt-25.12 https://github.com/sbwml/luci-theme-argon.git luci-theme-argon

# 3. 克隆官方 daeuniverse/openwrt-packages，提取 honk / honk-geodata / luci-app-honk / luci-lib-daeuniverse / vmlinux-btf-builtin
echo ">>> Cloning official daeuniverse/openwrt-packages..."
git clone --single-branch --branch main https://github.com/daeuniverse/openwrt-packages.git /tmp/daeuniverse-openwrt-packages

calc_luci_ver() {
	local repo="$1" pkg="$2" sub="$3" ts hash yday secs
	if [ "$sub" = "po" ]; then
		read -r ts hash <<EOF
$(git -C "$repo/$pkg" log -1 --format='%ct %h' --abbrev=7 -- po 2>/dev/null || true)
EOF
	else
		read -r ts hash <<EOF
$(git -C "$repo/$pkg" log -1 --format='%ct %h' --abbrev=7 -- . ':(exclude)po' 2>/dev/null || true)
EOF
	fi
	if [ -n "$ts" ] && [ -n "$hash" ]; then
		yday="$(date -u -d "@$ts" "+%y.%j")"
		secs="$((ts % 86400))"
		printf '%s.%05d~%s' "$yday" "$secs" "$hash"
	fi
}

for pkg in honk honk-geodata luci-app-honk luci-lib-daeuniverse vmlinux-btf-builtin; do
	rm -rf "./$pkg"
	cp -a "/tmp/daeuniverse-openwrt-packages/$pkg" "./$pkg"
	if [ "$pkg" = "luci-app-honk" ] || [ "$pkg" = "luci-lib-daeuniverse" ]; then
		SRC_VER="$(calc_luci_ver /tmp/daeuniverse-openwrt-packages "$pkg" src)"
		PO_VER="$(calc_luci_ver /tmp/daeuniverse-openwrt-packages "$pkg" po)"
		[ -z "$PO_VER" ] && PO_VER="$SRC_VER"
		if [ -n "$SRC_VER" ]; then
			sed -i '/feeds\/luci\/luci\.mk/i PKG_SRC_VERSION:='"${SRC_VER}"'\nPKG_PO_VERSION:='"${PO_VER}" "./$pkg/Makefile"
			echo "  pinned $pkg -> SRC=${SRC_VER}, PO=${PO_VER}"
		fi
	fi
done
rm -rf /tmp/daeuniverse-openwrt-packages

# 4. 克隆官方 honk v0.1.0-beta.8 源码到 package/honk/src（与 honk/Makefile 的 HONK_GIT_TAG 对应）
echo ">>> Cloning official daeuniverse/honk v0.1.0-beta.8..."
git clone --depth=1 --single-branch --branch v0.1.0-beta.8 https://github.com/daeuniverse/honk.git ./honk/src

# ImmortalWrt 6.18 内核自带完整 BTF (/sys/kernel/btf/vmlinux)，将 honk/Makefile 的依赖显式指向 vmlinux-btf-builtin 避免 Kconfig/apk 缺包
sed -i 's/+vmlinux-btf\([[:space:]]\)/+vmlinux-btf-builtin\1/g' ./honk/Makefile

# 仅编译 Clash API（默认 features: clash-api,jemalloc,rprx + ebpf；不编译 native-api / native-ui / doona）
echo ">>> Patching honk build for clash-api-only..."
python3 - ./honk/build.sh <<'PY'
import sys

path = sys.argv[1]
text = open(path, encoding='utf-8').read()

old_build = 'cargo build --release -p honk-core --features ebpf,native-ui --target "${target}"'
new_build = 'cargo build --release -p honk-core --features ebpf --target "${target}"'
if old_build not in text:
    raise SystemExit('honk/build.sh: build feature line not found')
text = text.replace(old_build, new_build, 1)

start = text.index('if [ ! -f "ci/fetch-doona.sh" ]; then')
end_marker = 'echo "honk: embedding the doona UI from ${HONK_DOONA_DIR}"'
end = text.index(end_marker) + len(end_marker)
text = text[:start] + '# clash-api-only build: doona/native-ui is intentionally not compiled in\n' + text[end:]

start_marker = '# native-ui embeds the asset table with its paths'
start = text.index(start_marker)
end_marker = 'echo "honk: ${binary} contains the embedded doona UI"'
end = text.index(end_marker) + len(end_marker)
text = text[:start] + '# clash-api-only build: no embedded UI to verify\n' + text[end:]

open(path, 'w', encoding='utf-8').write(text)
PY

# 默认配置：Clash API + 内置下载 zashboard，不包含 native_api（clash-api-only 构建下启用 native_api 会拒绝启动）
cp -f "$GITHUB_WORKSPACE/files/etc/honk/config.dae" ./honk/files/config.dae

# LuCI 页面按 clash-api-only 调整：移除 native API/doona 与 --store db 开关，网页入口指向 zashboard
cp -f "$GITHUB_WORKSPACE/package/luci-app-honk/main.js" ./luci-app-honk/htdocs/luci-static/resources/view/honk/main.js
sed -i "s/_('Open doona')/_('Open zashboard')/g" ./luci-lib-daeuniverse/htdocs/luci-static/resources/daeuniverse/service.js

# 5. 安装带修复版更新脚本的 v2ray-geodata（geoip + geosite + updater）
echo ">>> Installing custom v2ray-geodata..."
cp -a "$GITHUB_WORKSPACE/package/v2ray-geodata" ./

echo ">>> Packages.sh done"
