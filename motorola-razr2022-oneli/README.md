# Motorola razr 2022 (`oneli` / XT2251-1) — DroidSpaces GKI 5.10.198 内核工程

## 当前生产状态（已实机全项验收通过）

- **设备**：Motorola razr 2022（`XT2251-1` / `oneli_cn` / Android 14 `U2SL34.1-42-14`，活动槽 `_b`）
- **运行内核**：`5.10.198-android12-9-00001-gdroidspaces`（`deprecated/android12-5.10-2024-01` + `clang-r416183b` 12.0.5 + `CONFIG_LTO_CLANG_FULL=y` + `CONFIG_CFI_CLANG=y` + 官方双 kABI 保护补丁）
- **原厂驱动兼容**：`402 / 402` 模块全部正常加载（外屏 `cyttsp5_mt`、Wi-Fi、Ready For DP 1.4、Magisk Root 全部保留）
- **DroidSpaces v6.6.0 实机检测**：`27 / 27` 项全绿（`MUST HAVE` 10/10、`RECOMMENDED` 9/9、`OPTIONAL` 8/8）
- **损坏内屏防误触**：已通过 Magisk 模块 `/data/adb/modules/disable_inner_touch_oneli` + `/data/adb/service.d/disable_inner_touch_oneli.sh` 解绑内屏 `goodix_ts.0`，保留外屏 `cyttsp5_mt` 与指纹

## 关键文件与校验

- **当前已刷入 `boot_b` 的生产镜像（含全套 USB 串口驱动 CH340/CP210x/FTDI/PL2303）**：
  - `kernel/out/boot-clean-5.10.198-full-lto-usbserial.img`
  - SHA-256: `7f35e3c273e376f70136f1d1f565c762531c4d7a3a65fc55863f69195b5e196c`
- **编译内核 `Image`**：
  - `kernel/out/Image-5.10.198-android12-9-full-lto-droidspaces`
  - SHA-256: `cd3b0006a2b556e2646d409c26014cd77c09a30274cba5f0219c6b0a42ae058e`
- **原厂安全回滚镜像（随时可一键还原）**：
  - `backups/boot_b-stock-clean.img`（直接 `fastboot flash boot_b`）
  - `backups/boot_b-stock-magisk.img`（原始 96 MiB 完整 `dd` 备份，SHA-256: `e1faf53e32f1064cdaf1735035d7dc895f689370f902804acbab75910e5c6ab8`）

## 常用脚本

- 重新编译内核（OrbStack `ubuntu24.04LTS`）：`scripts/build_gki_510_2024_01_full_lto.sh`
- 无损重打包 Android Boot v4：`scripts/repack_boot_v4.py`
- 内屏触摸禁用 Magisk 模块源码：`magisk-modules/disable_inner_touch_oneli/`
