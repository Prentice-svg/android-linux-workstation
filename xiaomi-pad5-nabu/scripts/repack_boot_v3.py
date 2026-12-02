#!/usr/bin/env python3
"""Repack Android Boot Image v3 replacing only the kernel Image while keeping the original ramdisk and header."""
import struct
import sys
from pathlib import Path

PAGE_SIZE = 4096

def align(n: int, page: int = PAGE_SIZE) -> int:
    return (n + page - 1) // page * page

def main():
    if len(sys.argv) != 4:
        print(f"Usage: {sys.argv[0]} <orig_boot_v3.img> <new_kernel_Image> <out_boot.img>")
        sys.exit(1)

    orig_path, kern_path, out_path = map(Path, sys.argv[1:4])
    orig = orig_path.read_bytes()
    new_kern = kern_path.read_bytes()

    assert orig[:8] == b"ANDROID!", "Not an Android boot image"
    hdr_ver = struct.unpack_from("<I", orig, 40)[0]
    assert hdr_ver == 3, f"Expected boot header v3, got v{hdr_ver}"

    orig_ksize, orig_rsize = struct.unpack_from("<II", orig, 8)
    k_off = PAGE_SIZE
    r_off = k_off + align(orig_ksize)
    ramdisk = orig[r_off : r_off + orig_rsize]

    hdr = bytearray(orig[:PAGE_SIZE])
    struct.pack_into("<II", hdr, 8, len(new_kern), len(ramdisk))

    out = bytearray()
    out.extend(hdr)
    out.extend(new_kern)
    out.extend(b"\x00" * (align(len(new_kern)) - len(new_kern)))
    out.extend(ramdisk)
    out.extend(b"\x00" * (align(len(ramdisk)) - len(ramdisk)))

    out_path.write_bytes(out)
    print(f"Repacked Boot v3: {out_path} ({len(out)} bytes)")
    print(f"  old kernel: {orig_ksize} -> new kernel: {len(new_kern)}")
    print(f"  ramdisk preserved: {len(ramdisk)} bytes")

if __name__ == "__main__":
    main()
