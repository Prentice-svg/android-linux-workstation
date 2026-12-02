# Android Linux Workstation (`DroidSpaces` + Custom Kernels + Control Apps)

将闲置/主力安卓设备改造为 **24 小时常驻 Linux 服务器 + 按需启动 KDE Plasma Wayland 移动开发工作站** 的完整工程实践集合，涵盖自定义内核编译、Magisk 控制模块、原生安卓控制台 App、GPU/USB 直通与双容器架构。

Turn Android smartphones and tablets into **24/7 headless Linux servers + on-demand KDE Plasma Wayland mobile workstations** powered by [DroidSpaces](https://github.com/Droidspaces), custom Linux kernels, Magisk modules, and native Android touch control apps.

---

## 设备目录 / Supported Devices

| 目录 / Folder | 设备 / Device | 代号 / Codename | SoC & 内核 / Kernel | 核心亮点 / Highlights |
| :--- | :--- | :--- | :--- | :--- |
| [`xiaomi-pad5-nabu/`](./xiaomi-pad5-nabu) | **Xiaomi Pad 5** (12+512GB) | `nabu` | Snapdragon 860 · Linux `4.14.180` | 4.14 全功能 DroidSpaces + ESP32 USB 串口内核、双容器（122 MB 常驻 `ubuntu-server` + 按需 `kde-anland`）、`Pad 控制台`（60/120Hz 硬件高刷切换、Sun-Panel、PhysLab-Nexus）、KDE 传感器与视频色彩修复 |
| [`motorola-razr2022-oneli/`](./motorola-razr2022-oneli) | **Motorola razr 2022** (XT2251-1) | `oneli` | Snapdragon 8+ Gen 1 · GKI `5.10.198` | GKI 5.10 LTO 内核 + KABI 补丁、外屏常亮锁屏与内屏防误触、`Razr 控制台`（外屏方向/DPI/容器一键管理）、双容器 Ubuntu + KDE Wayland |

---

## 双容器架构 / Dual-Container Architecture

两台设备均采用**「轻量常驻服务器 + 按需重型桌面」**双容器分离架构，兼顾日常省电/低内存与随时移动开发：

```text
Android Host (Magisk + DroidSpaces + Local Control Panel :18080)
 ├── [24/7 Always-On]  ubuntu-server  (~120 MB RSS)
 │    ├── Nginx (:80 / :5180)      -> PhysLab-Nexus Web 平台
 │    ├── Sun-Panel v2 (:3002)     -> 统一导航与服务入口
 │    ├── Avahi mDNS               -> *.local 局域网免 IP 访问
 │    └── OpenSSH (:2222)
 │
 └── [On-Demand Dev]   kde-anland     (启动即用，关闭释放 ~4 GB 内存)
      ├── Debian 13 + KDE Plasma 6 Wayland (Anland + Adreno GPU 硬件加速)
      ├── VS Code / Chrome / Docker / AI CLI 工具链
      └── ESP32 USB 串口透传 (/dev/ttyACM* / /dev/ttyUSB*)
```

---

## 仓库结构 / Repository Layout

```text
.
├── xiaomi-pad5-nabu/              # 小米平板 5 (nabu) 完整方案
│   ├── android-app/               # 原生安卓 App（Pad 控制台 / Sun-Panel / PhysLab）
│   ├── magisk-modules/            # nabu_pad_control 本地控制后端 (127.0.0.1:18080)
│   ├── scripts/                   # 4.14.180 内核编译脚本 & boot v3 打包工具
│   └── README.md
│
└── motorola-razr2022-oneli/       # 摩托罗拉 razr 2022 (oneli) 完整方案
    ├── android-app/               # 原生安卓 App（Razr 外屏控制台）
    ├── docs/                      # DroidSpaces & Anland 配置参考文档
    ├── kernel/patches/            # GKI 5.10 SYSVIPC / POSIX_MQUEUE KABI 补丁
    ├── magisk-modules/            # 外屏控制模块 & 内屏触摸禁用模块
    ├── scripts/                   # GKI 5.10 LTO 内核编译脚本 & boot v4 打包工具
    └── README.md
```

> **说明**：大于 50 MB 的原厂分区备份（`backups/`）、内核编译产物（`kernel/out/`）和 RootFS 压缩包（`downloads/`）已通过 `.gitignore` 排除，避免仓库膨胀；如需复现，可使用各设备目录下的编译脚本和文档从零构建。
