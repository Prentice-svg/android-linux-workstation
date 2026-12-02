#!/usr/bin/env bash
set -euo pipefail

BASE_DIR="/home/prentice/build/razr2022-gki-5.10"
SRC_DIR="$BASE_DIR/common-2024-01"
OUT_DIR="$BASE_DIR/out-2024-01-full-lto"
CLANG_BIN="$BASE_DIR/clang-r416183b/bin"
PATCH_DIR="/mnt/mac/Users/prentice/Develop/Linux-Phone/razr2022-oneli-droidspaces/kernel/patches"
ARTIFACT_DIR="/mnt/mac/Users/prentice/Develop/Linux-Phone/razr2022-oneli-droidspaces/kernel/out"

export PATH="$CLANG_BIN:$PATH"
clang --version | head -n 2

echo "=== [0/5] Ensuring extra 12G swap for Full LTO ==="
SWAP_FILE="/var/tmp/gki-lto.swap"
if ! swapon --show | grep -q "$SWAP_FILE"; then
  if [ ! -f "$SWAP_FILE" ]; then
    sudo fallocate -l 12G "$SWAP_FILE"
    sudo chmod 600 "$SWAP_FILE"
    sudo mkswap "$SWAP_FILE"
  fi
  sudo swapon "$SWAP_FILE" || true
fi
free -h

echo "=== [1/5] Fetching exact android12-5.10-2024-01 source ==="
mkdir -p "$BASE_DIR"
if [ ! -d "$SRC_DIR/.git" ]; then
  git init "$SRC_DIR"
  git -C "$SRC_DIR" remote add origin https://android.googlesource.com/kernel/common
  git -C "$SRC_DIR" fetch --depth=1 origin refs/heads/deprecated/android12-5.10-2024-01
  git -C "$SRC_DIR" checkout FETCH_HEAD
fi
cd "$SRC_DIR"
git --no-pager log -1 --oneline
head -n 5 Makefile

echo "=== [2/5] Applying DroidSpaces GKI 5.10 kABI patches ==="
git checkout -- include/linux/sched.h include/linux/sched/user.h arch/arm64/configs/gki_defconfig
for p in \
  "$PATCH_DIR/001.GKI-below-6.12-fix_sysvipc_kabi_6_7_8.patch" \
  "$PATCH_DIR/002.5.10_or_lower_use_android_abi_padding_for_posix_mqueue.patch"; do
  patch -p1 < "$p"
  echo "Applied: $(basename "$p")"
done

echo "=== [3/5] Updating gki_defconfig (Full LTO + kABI-safe DroidSpaces) ==="
DEFCONFIG="arch/arm64/configs/gki_defconfig"
enable_opt() {
  local opt="$1"
  if grep -qE "^${opt}=y$" "$DEFCONFIG"; then
    return 0
  elif grep -qE "^# ${opt} is not set$" "$DEFCONFIG"; then
    sed -i "s/^# ${opt} is not set$/${opt}=y/" "$DEFCONFIG"
  else
    echo "${opt}=y" >> "$DEFCONFIG"
  fi
}

for opt in \
  CONFIG_SYSVIPC \
  CONFIG_POSIX_MQUEUE \
  CONFIG_IPC_NS \
  CONFIG_PID_NS \
  CONFIG_DEVTMPFS \
  CONFIG_NETFILTER_XT_MATCH_ADDRTYPE \
  CONFIG_USER_NS \
  CONFIG_IP6_NF_NAT \
  CONFIG_IP6_NF_TARGET_MASQUERADE \
  CONFIG_MACVLAN \
  CONFIG_IP_NF_TARGET_REJECT \
  CONFIG_IP6_NF_TARGET_REJECT \
  CONFIG_NETFILTER_XT_TARGET_LOG \
  CONFIG_NETFILTER_XT_MATCH_RECENT \
  CONFIG_IP_SET \
  CONFIG_IP_SET_HASH_IP \
  CONFIG_IP_SET_HASH_NET \
  CONFIG_NETFILTER_XT_SET \
  CONFIG_TMPFS_POSIX_ACL \
  CONFIG_TMPFS_XATTR \
  CONFIG_USB_SERIAL \
  CONFIG_USB_SERIAL_GENERIC \
  CONFIG_USB_SERIAL_CH341 \
  CONFIG_USB_SERIAL_CP210X \
  CONFIG_USB_SERIAL_FTDI_SIO \
  CONFIG_USB_SERIAL_PL2303; do
  enable_opt "$opt"
done

touch "$SRC_DIR/.scmversion"
mkdir -p "$OUT_DIR"

MAKE_COMMON=(
  ARCH=arm64
  CROSS_COMPILE=aarch64-linux-gnu-
  LLVM=1
  LLVM_IAS=1
  HOSTCC=/usr/bin/gcc
  HOSTCXX=/usr/bin/g++
)

echo "=== [4/5] Generating .config (keeping stock CONFIG_LTO_CLANG_FULL=y) ==="
make -C "$SRC_DIR" O="$OUT_DIR" "${MAKE_COMMON[@]}" gki_defconfig

"$SRC_DIR/scripts/config" --file "$OUT_DIR/.config" \
  --set-str LOCALVERSION "-android12-9-00001-gdroidspaces" \
  --disable LOCALVERSION_AUTO \
  --enable LTO_CLANG_FULL \
  --disable LTO_CLANG_THIN \
  --enable CFI_CLANG \
  --disable DEBUG_INFO \
  --disable DEBUG_INFO_DWARF4 \
  --disable DEBUG_INFO_BTF

make -C "$SRC_DIR" O="$OUT_DIR" "${MAKE_COMMON[@]}" olddefconfig

echo "=== Config verification ==="
grep -E "^CONFIG_(SYSVIPC|POSIX_MQUEUE|IPC_NS|PID_NS|USER_NS|DEVTMPFS|OVERLAY_FS|MACVLAN|NETFILTER_XT_MATCH_ADDRTYPE|TMPFS_POSIX_ACL|LOCALVERSION|LTO_CLANG|CFI_CLANG|MODVERSIONS)=" "$OUT_DIR/.config" || true

SHIM_BIN="/tmp/gki510-bin"
mkdir -p "$SHIM_BIN"
ln -sf "$(command -v python3)" "$SHIM_BIN/python"
export PATH="$SHIM_BIN:$PATH"

echo "=== [5/5] Compiling Full LTO ARM64 Image ==="
NPROC="$(nproc)"
make -C "$SRC_DIR" O="$OUT_DIR" \
  -j"$NPROC" \
  "${MAKE_COMMON[@]}" \
  KCFLAGS="-D__ANDROID_COMMON_KERNEL__" \
  Image

mkdir -p "$ARTIFACT_DIR"
cp -f "$OUT_DIR/arch/arm64/boot/Image" "$ARTIFACT_DIR/Image-5.10.198-android12-9-full-lto-droidspaces"
cp -f "$OUT_DIR/.config" "$ARTIFACT_DIR/config-5.10.198-android12-9-full-lto-droidspaces.txt"
sha256sum "$ARTIFACT_DIR/Image-5.10.198-android12-9-full-lto-droidspaces" "$ARTIFACT_DIR/config-5.10.198-android12-9-full-lto-droidspaces.txt"
echo "=== BUILD_2024_01_FULL_LTO_SUCCESS ==="
