#!/usr/bin/env python3
"""
Repack an Android Boot Image v4 by replacing only the kernel Image while
preserving the exact stock header, OS version, cmdline, ramdisk, and signature
padding. Intended for safe RAM-only `fastboot boot` testing on razr 2022 (oneli).
"""

import argparse
import hashlib
import struct
from pathlib import Path

PAGE_SIZE = 4096


def align_up(n: int, align: int = PAGE_SIZE) -> int:
    return (n + align - 1) & ~(align - 1)


def sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def main() -> None:
    parser = argparse.ArgumentParser(description="Repack Android boot v4 with a new kernel Image")
    parser.add_argument("--stock-boot", required=True, type=Path, help="Path to backed-up stock/Magisk boot.img")
    parser.add_argument("--kernel", required=True, type=Path, help="Path to new uncompressed ARM64 Image")
    parser.add_argument("--output", required=True, type=Path, help="Path to output boot.img")
    args = parser.parse_args()

    stock = args.stock_boot.read_bytes()
    kernel = args.kernel.read_bytes()

    if stock[:8] != b"ANDROID!":
        raise SystemExit("ERROR: stock boot image does not start with ANDROID! magic")

    ksize, rsize, os_version, hdr_size = struct.unpack("<4I", stock[8:24])
    hdr_ver = struct.unpack("<I", stock[40:44])[0]
    if hdr_ver != 4:
        raise SystemExit(f"ERROR: expected boot header v4, got v{hdr_ver}")

    if len(kernel) < 64 or kernel[56:60] != b"ARMd":
        raise SystemExit("ERROR: new kernel does not look like an uncompressed ARM64 Image (missing ARMd magic)")

    # Extract original ramdisk and trailing signature (if any)
    old_k_end = PAGE_SIZE + align_up(ksize)
    old_r_end = old_k_end + align_up(rsize)
    ramdisk = stock[old_k_end:old_k_end + rsize]

    # Build new v4 header: update kernel_size and zero out signature_size (offset 1580..1584)
    # because fastboot boot with an unlocked bootloader does not require AVB boot_signature.
    new_hdr = bytearray(stock[:PAGE_SIZE])
    struct.pack_into("<I", new_hdr, 8, len(kernel))
    struct.pack_into("<I", new_hdr, 1580, 0)

    out = bytearray()
    out.extend(new_hdr)
    out.extend(kernel)
    out.extend(b"\x00" * (align_up(len(kernel)) - len(kernel)))
    out.extend(ramdisk)
    out.extend(b"\x00" * (align_up(len(ramdisk)) - len(ramdisk)))

    if len(out) > len(stock):
        raise SystemExit(f"ERROR: new boot image ({len(out)} bytes) exceeds partition size ({len(stock)} bytes)")

    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_bytes(out)

    print(f"Stock boot   : {args.stock_boot} ({len(stock)} bytes, old kernel={ksize}, ramdisk={rsize})")
    print(f"New kernel   : {args.kernel} ({len(kernel)} bytes, sha256={sha256_bytes(kernel)})")
    print(f"Output boot  : {args.output} ({len(out)} bytes, sha256={sha256_bytes(bytes(out))})")


if __name__ == "__main__":
    main()
