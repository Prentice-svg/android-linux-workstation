#!/usr/bin/env bash
set -euo pipefail

SRC_DIR="/home/prentice/nabu-kernel/kernel"
OUT_DIR="/home/prentice/nabu-kernel/out"
CLANG_BIN="/home/prentice/build/razr2022-gki-5.10/clang-r416183b/bin"
ARTIFACT_DIR="/mnt/mac/Users/prentice/Develop/Linux-Phone/xiaomi-pad5-nabu-droidspaces/kernel/out"

export PATH="$CLANG_BIN:$PATH"
clang --version | head -n 2

mkdir -p "$OUT_DIR" "$ARTIFACT_DIR"
cd "$SRC_DIR"

MAKE_ARGS=(
  -j"$(nproc)"
  O="$OUT_DIR"
  ARCH=arm64
  CC=clang
  LD=ld.lld
  AR=llvm-ar
  NM=llvm-nm
  OBJCOPY=llvm-objcopy
  OBJDUMP=llvm-objdump
  STRIP=llvm-strip
  CLANG_TRIPLE=aarch64-linux-gnu-
  CROSS_COMPILE=aarch64-linux-gnu-
  CROSS_COMPILE_ARM32=arm-linux-gnueabi-
)

echo "=== [1/3] Configuring from exact stock /proc/config.gz + DroidSpaces options ==="
cp -f /mnt/mac/Users/prentice/Develop/Linux-Phone/xiaomi-pad5-nabu-droidspaces/backups/config-4.14.180-stock.txt "$OUT_DIR/.config"

scripts/config --file "$OUT_DIR/.config" \
  --set-str LOCALVERSION "-perf-g668a89c94642" \
  --disable LOCALVERSION_AUTO \
  --enable MODVERSIONS \
  --enable NAMESPACES \
  --enable UTS_NS \
  --enable IPC_NS \
  --enable USER_NS \
  --enable PID_NS \
  --enable NET_NS \
  --enable CGROUPS \
  --enable CGROUP_CPUACCT \
  --enable CGROUP_DEVICE \
  --enable CGROUP_FREEZER \
  --enable CGROUP_PIDS \
  --enable CGROUP_SCHED \
  --enable CPUSETS \
  --enable MEMCG \
  --enable MEMCG_SWAP \
  --enable BLK_CGROUP \
  --enable SYSVIPC \
  --enable POSIX_MQUEUE \
  --enable OVERLAY_FS \
  --enable VETH \
  --enable BRIDGE \
  --enable BRIDGE_NETFILTER \
  --enable IP_NF_NAT \
  --enable IP_NF_TARGET_MASQUERADE \
  --enable NF_NAT_IPV4 \
  --enable NETFILTER_XT_MATCH_ADDRTYPE \
  --enable NETFILTER_XT_MATCH_CONNTRACK \
  --enable IP6_NF_NAT \
  --enable IP6_NF_TARGET_MASQUERADE \
  --enable SECCOMP \
  --enable SECCOMP_FILTER \
  --enable DEVPTS_MULTIPLE_INSTANCES \
  --enable TMPFS_POSIX_ACL \
  --enable TMPFS_XATTR \
  --enable SHMEM \
  --enable CHECKPOINT_RESTORE \
  --enable KEYS \
  --enable USB_ACM \
  --enable USB_SERIAL \
  --enable USB_SERIAL_CH341 \
  --enable USB_SERIAL_CP210X \
  --enable USB_SERIAL_FTDI_SIO \
  --enable USB_SERIAL_PL2303 \
  --disable BUILD_ARM64_APPENDED_DTB_IMAGE \
  --disable WERROR

make "${MAKE_ARGS[@]}" olddefconfig

echo "=== [2/3] Building Image ==="
make "${MAKE_ARGS[@]}" Image

echo "=== [3/3] Exporting artifacts ==="
cp -f "$OUT_DIR/arch/arm64/boot/Image" "$ARTIFACT_DIR/Image-4.14.180-nabu-droidspaces"
cp -f "$OUT_DIR/.config" "$ARTIFACT_DIR/config-4.14.180-nabu-droidspaces.txt"
ls -lh "$ARTIFACT_DIR/Image-4.14.180-nabu-droidspaces"
echo "NABU_KERNEL_BUILD_SUCCESS"
