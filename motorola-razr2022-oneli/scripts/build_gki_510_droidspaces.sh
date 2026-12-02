#!/usr/bin/env bash
set -euo pipefail

SRC_DIR="${SRC_DIR:-/home/prentice/build/razr2022-gki-5.10/common}"
OUT_DIR="${OUT_DIR:-/home/prentice/build/razr2022-gki-5.10/out-r416183b}"
CLANG_BIN="${CLANG_BIN:-/home/prentice/build/razr2022-gki-5.10/clang-r416183b/bin}"
PATCH_DIR="${PATCH_DIR:-/mnt/mac/Users/prentice/Develop/Linux-Phone/razr2022-oneli-droidspaces/kernel/patches}"
ARTIFACT_DIR="${ARTIFACT_DIR:-/mnt/mac/Users/prentice/Develop/Linux-Phone/razr2022-oneli-droidspaces/kernel/out}"

export PATH="$CLANG_BIN:$PATH"
clang --version | head -n 2

cd "$SRC_DIR"

echo "=== [1/4] Applying DroidSpaces GKI 5.10 kABI patches (slots 3/4/5) ==="
git checkout -- include/linux/sched.h include/linux/sched/user.h
for p in \
  "$PATCH_DIR/001b.GKI-below-6.12-fix_sysvipc_kabi_3_4_5.patch" \
  "$PATCH_DIR/002.5.10_or_lower_use_android_abi_padding_for_posix_mqueue.patch"; do
  patch -p1 < "$p"
  echo "Applied: $(basename "$p")"
done

echo "=== [2/4] Updating gki_defconfig with kABI-safe DroidSpaces options ==="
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

# Strictly kABI-safe GKI options per Droidspaces-OSS Documentation/Kernel-Configuration.md
# (Deliberately omitting CONFIG_CFS_BANDWIDTH and CONFIG_CGROUP_PIDS which break kABI)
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
  CONFIG_TMPFS_XATTR; do
  enable_opt "$opt"
done

# Pin KMI-compatible localversion without -dirty suffix
touch "$SRC_DIR/.scmversion"
mkdir -p "$OUT_DIR"

echo "=== [3/4] Generating .config ==="
MAKE_COMMON=(
  ARCH=arm64
  CROSS_COMPILE=aarch64-linux-gnu-
  LLVM=1
  LLVM_IAS=1
  HOSTCC=/usr/bin/gcc
  HOSTCXX=/usr/bin/g++
)

make -C "$SRC_DIR" O="$OUT_DIR" "${MAKE_COMMON[@]}" gki_defconfig

# Ensure UTS_RELEASE carries -android12-9 KMI tag cleanly, and use ThinLTO
# (keeps CONFIG_LTO_CLANG=y + CONFIG_CFI_CLANG=y + KMI ABI intact while fitting in 8GB RAM)
"$SRC_DIR/scripts/config" --file "$OUT_DIR/.config" \
  --set-str LOCALVERSION "-android12-9-00001-gdroidspaces" \
  --disable LOCALVERSION_AUTO \
  --disable LTO_CLANG_FULL \
  --enable LTO_CLANG_THIN \
  --enable CFI_PERMISSIVE

make -C "$SRC_DIR" O="$OUT_DIR" "${MAKE_COMMON[@]}" olddefconfig

echo "=== Config verification ==="
grep -E "^CONFIG_(SYSVIPC|POSIX_MQUEUE|IPC_NS|PID_NS|USER_NS|DEVTMPFS|OVERLAY_FS|MACVLAN|NETFILTER_XT_MATCH_ADDRTYPE|TMPFS_POSIX_ACL|LOCALVERSION|LTO_CLANG|CFI_CLANG|CFI_PERMISSIVE|MODVERSIONS)=" "$OUT_DIR/.config" || true

# Ensure `python` resolves to python3 for 5.10 link-vmlinux.sh
SHIM_BIN="/tmp/gki510-bin"
mkdir -p "$SHIM_BIN"
ln -sf "$(command -v python3)" "$SHIM_BIN/python"
export PATH="$SHIM_BIN:$PATH"

echo "=== [4/4] Compiling ARM64 Image ==="
NPROC="$(nproc)"
make -C "$SRC_DIR" O="$OUT_DIR" \
  -j"$NPROC" \
  "${MAKE_COMMON[@]}" \
  KCFLAGS="-D__ANDROID_COMMON_KERNEL__" \
  Image

mkdir -p "$ARTIFACT_DIR"
cp -f "$OUT_DIR/arch/arm64/boot/Image" "$ARTIFACT_DIR/Image-5.10-android12-9-droidspaces"
cp -f "$OUT_DIR/.config" "$ARTIFACT_DIR/config-5.10-android12-9-droidspaces.txt"
sha256sum "$ARTIFACT_DIR/Image-5.10-android12-9-droidspaces" "$ARTIFACT_DIR/config-5.10-android12-9-droidspaces.txt"
echo "=== BUILD_SUCCESS ==="
