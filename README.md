# AX6-NSS-DAE-CI

专为 **Redmi AX6（原厂分区 `redmi_ax6-stock`）** 定制的轻量化 **纯有线主路由** ImmortalWrt 云编译仓库。

## 特性亮点
- **上游源码**：`VIKINGYFY/immortalwrt`（`main` 分支，**Linux 6.18 LTS** 内核 + 满血高通 **NSS FW 12.5 + ECM** 硬件加速）
- **无 Wi-Fi 极致精简**：完整剔除 Wi-Fi（收回 Q6 预留内存）、USB、外接文件系统（ext4/f2fs/ntfs/automount）与废弃隧道驱动，留足内存给代理与转发
- **预装 `honk`（仅 Clash API 构建）**：基于官方 `daeuniverse/openwrt-packages` 编译 `honk`（不包含 native API / doona）+ `luci-app-honk` + `luci-lib-daeuniverse`（含中文）+ `vmlinux-btf-builtin` + `v2ray-geoip/geosite` + 自动规则更新器
- **分流数据源**：`geosite.dat` 使用 Loyalsoldier `v2ray-rules-dat`，`geoip.dat` 使用 MetaCubeX `meta-rules-dat` 的 `geoip-lite.dat`，由 `v2ray-geodata-updater` 每周更新并热重载 honk
- **zashboard 管理**：默认配置启用 `experimental.clash_api` 与 `external_ui: 'zashboard'`，首次启动时由 honk 自动下载 zashboard 到 `/etc/honk/data/zashboard`，访问 `http://192.168.1.1:9090/ui/`
- **完整内核特性**：Linux 6.18 eBPF/BTF/CO-RE、TCX、cgroup v2、NFQUEUE 以及 `/sys/fs/bpf` 开机自动挂载
- **无坑默认调优**：
  - 彻底移除与 NSS/eBPF 冲突的 `kmod-nft-fullcone` 与软件 Flow Offload
  - 内置均衡版 `/etc/sysctl.d/99-ax6-optimize.conf`（`conntrack 65536`、`established 3600s`、`tcp_fastopen=0`、`tcp_mtu_probing=1`、`4MB/64KB` Socket 缓冲，不限速且稳长连接）
  - 修复南大软件源镜像拼写（`mirrors.nju.edu.cn/immortalwrt`）与每周 geo 规则热重载

## 默认信息
- **后台地址**：`192.168.1.1`
- **主机名**：`AX6-OWRT`
- **默认主题**：`argon`
- **登录密码**：无（首次登录后请自行设置）
- **honk**：默认未启用（在 LuCI「服务 -> honk」中开启）；默认 `config.dae` 仅直连并开启 Clash API `192.168.1.1:9090`，先将 `secret` 从 `CHANGE_ME_LONG_RANDOM_SECRET` 改为随机字符串后再启用
- **zashboard**：`http://192.168.1.1:9090/ui/`（首次启动自动下载）

## 手动触发编译
进入仓库 **Actions -> `AX6-6.18-HONK-NOWIFI` -> Run workflow** 即可触发云编译，完成后固件自动发布到 **Releases**。
