# Xiaomi Pad 5 (`nabu`) — DroidSpaces Linux Workstation & Server

将 **小米平板 5（`nabu` / Snapdragon 860 / 12+512GB / MIUI 12.5 Android 11）** 打造为 **24 小时常驻 Ubuntu 服务器 + 按需启动 KDE Plasma 6 Wayland 开发工作站** 的完整方案。

---

## 核心特性 / Highlights

### 1. 自定义 4.14.180 全功能内核 (`scripts/build_nabu_414_droidspaces.sh`)
基于 `MiCode/Xiaomi_Kernel_OpenSource` (`nabu-r-oss`) 与原厂 `/proc/config.gz` 构建，完整保留 28/28 原厂 Vendor 模块（Wi-Fi、exFAT、四扬声器音频等）和原厂触控：
- 完整合入 `DroidSpaces` 4.14 系列 10 个容器内核补丁（Namespaces / Cgroups / SYSVIPC / POSIX MQueue / MACVLAN 等，`droidspaces check` 核心项 10/10 通过）。
- 开启 `CONFIG_DEVTMPFS=y`，使容器内可直接透传 **Adreno 640 GPU (`/dev/kgsl-3d0`)** 与 **USB 总线 (`/dev/bus/usb`)**。
- 开启 `USB_ACM` / `USB_SERIAL`（`CH341`、`CP210X`、`FTDI_SIO`、`PL2303`），直接支持 **ESP32 等单片机串口调试**。
- 修复 `nabu-r-oss` 缺失的 `k82` Novatek NT36523 内置触控固件路径与 `.bss.rtic` 链接问题。

### 2. 双容器架构（低占用常驻 + 按需重型开发）
- **`ubuntu-server`（24/7 常驻，整容器仅占 ~122 MB 内存）**
  - 原生运行 **Sun-Panel v2**（`:3002`，公开访问模式 + 局域网 IP 自动同步）
  - **Nginx**（`:80` / `:5180`）托管 **PhysLab-Nexus** 物理实验平台
  - **Avahi mDNS** 广播 `nabu-server.local`，**OpenSSH** 监听 `:2222`
- **`kde-anland`（按需启动，关闭可释放 ~4 GB 内存）**
  - Debian 13 + KDE Plasma 6 Wayland（Anland + Freedreno FD640 OpenGL 4.6 硬件加速）
  - 预装 VS Code、Chrome、Node.js、Docker 及 AI CLI 工具
  - 内置 `Noto Sans CJK SC` + `JetBrains Mono` 字体，11 寸 2.5K 屏 1.5x 触控友好缩放

### 3. 原生安卓控制台与快捷 App (`android-app/` + `magisk-modules/`)
- **[`magisk-modules/nabu_pad_control/`](./magisk-modules/nabu_pad_control)**：开机自启轻量级 `busybox httpd`（`127.0.0.1:18080`）与 `nabu-ctrl` CLI，提供容器启停、实时内存/IP/服务监控、系统缓存释放以及 **60Hz / 120Hz 真硬件刷新率切换**（`SurfaceFlinger`）。
- **[`android-app/pad-ctrl-app/`](./android-app/pad-ctrl-app)** (`PadControl.apk`)：**Pad 控制台** 原生安卓 App，一屏集中管理双容器、切换 60/120Hz、一键启动 Sun-Panel / PhysLab-Nexus / Anland / DroidSpaces / FlClash / Magisk。
- **[`android-app/sunpanel-app/`](./android-app/sunpanel-app)** (`SunPanel.apk`) & **[`android-app/physlab-nexus-app/`](./android-app/physlab-nexus-app)** (`PhysLab-Nexus.apk`)：安卓桌面独立一键直达图标（基于 `127.0.0.1`，断网/换 Wi-Fi 均可直连）。

---

## 常见坑与核心修复记录 / Key Fixes

| 问题 | 根因 | 解决方案 |
| :--- | :--- | :--- |
| KDE 系统监视器 CPU/内存/网络全空且 `ksystemstats` 占 99% CPU | 高通 4.14 `/proc/cpuinfo` 首尾多了 `Processor :` / `Hardware :` 行，触发 KDE 6 `ksystemstats_plugin_cpu.so` 解析死循环 | 开机通过 systemd `fix-cpuinfo-ksystemstats.service` bind-mount 清洗后的 `/proc/cpuinfo`，147 个传感器全部恢复 |
| KDE Chrome 播放 B 站视频画面泛绿 | `--use-angle=vulkan` 在 Adreno Turnip 驱动上处理视频 YUV/NV12 纹理色彩异常 | 改用 Freedreno FD640 硬件 OpenGL（`--use-gl=angle --use-angle=gl --disable-gpu-memory-buffer-video-frames --disable-accelerated-video-decode`） |
| Android 11 WebView / Google Play 登录闪退 | `/sys/kernel/tracing` 权限为 `0700` 导致 `webview_zygote` 打开 `trace_marker` 失败 | Magisk `service.d` 常驻守护维持 `0755` / `0222` |
| 4.14 内核上 Chromium / Electron 卡 5% | Chromium seccomp-bpf 沙箱与 4.14 反向移植 syscall 冲突 | 启动封装脚本附加 `--no-sandbox --disable-seccomp-filter-sandbox` |

---

## 目录说明

- `scripts/build_nabu_414_droidspaces.sh`：4.14.180 内核完整构建脚本
- `scripts/repack_boot_v3.py`：Android boot v3 镜像解包与重打包脚本
- `magisk-modules/nabu_pad_control/`：Magisk 控制台后端模块
- `android-app/pad-ctrl-app/`：`Pad 控制台` APK 源码与编译脚本
- `android-app/sunpanel-app/`：`Sun-Panel` 桌面直达 APK 源码与编译脚本
- `android-app/physlab-nexus-app/`：`PhysLab-Nexus` 桌面直达 APK 源码
