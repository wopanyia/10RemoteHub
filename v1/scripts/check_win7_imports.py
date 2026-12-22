#!/usr/bin/env python3
"""检查 Windows 7 32 位构建产物：
1) PE 机器类型必须是 x86 (IMAGE_FILE_MACHINE_I386 = 0x14c)；
2) 不得静态导入 Win8+/Win10+ 才有的 DLL / 函数（否则在 Win7 上加载即失败）。

用法: python check_win7_imports.py <exe> [<exe> ...]
"""
import struct
import sys

FORBIDDEN_DLLS = {
    # Rust 标准库在 Win10 基线下的导入（Win7 目标 i686-win7-windows-msvc 不应出现）
    "api-ms-win-core-synch-l1-2-0.dll",     # WaitOnAddress / WakeByAddress* (Win8+)
    "bcryptprimitives.dll",                 # ProcessPrng (Win10 1809+)
    # WinRT：Win8+ 才有；Win7 进程加载时找不到该 DLL 会直接失败
    "api-ms-win-core-winrt-l1-1-0.dll",
    "api-ms-win-core-winrt-string-l1-1-0.dll",
    "api-ms-win-core-winrt-error-l1-1-0.dll",
    "api-ms-win-core-winrt-error-l1-1-1.dll",
    "api-ms-win-core-winrt-registration-l1-1-0.dll",
    "api-ms-win-core-winrt-roparameterizediid-l1-1-0.dll",
    "api-ms-win-shcore-stream-winrt-l1-1-0.dll",
    "combase.dll",
    "dcomp.dll",                            # DirectComposition (Win8+)
    "windows.ui.dll",
    "onecoreuap.dll",
}
FORBIDDEN_FUNCS = {
    "WaitOnAddress", "WakeByAddressAll", "WakeByAddressSingle",       # Win8+
    "ProcessPrng",                                                     # Win10 1809+
    "GetSystemTimePreciseAsFileTime",                                  # Win8+
    "GetDpiForWindow", "GetDpiForSystem", "GetSystemMetricsForDpi",    # Win10
    "SetProcessDpiAwarenessContext", "SetThreadDpiAwarenessContext",   # Win10
    "GetProcessMitigationPolicy",                                      # Win8+
    "DiscardVirtualMemory",                                            # Win8.1+
    "GetTickCount64",                                                  # Vista+ (仅提示，不拦)
}
SOFT_NOTE_FUNCS = {"GetTickCount64"}


def rva_to_off(data, nsec, sec_off, rva):
    for i in range(nsec):
        s = sec_off + i * 40
        vsize, vaddr, rsize, roff = struct.unpack_from("<IIII", data, s + 8)
        if vaddr <= rva < vaddr + max(vsize, rsize):
            return rva - vaddr + roff
    return None


def read_cstr(data, off):
    end = data.index(b"\0", off)
    return data[off:end].decode("latin1")


def parse_imports(path):
    with open(path, "rb") as f:
        data = f.read()
    if data[:2] != b"MZ":
        raise SystemExit(f"{path}: not a PE file")
    pe = struct.unpack_from("<I", data, 0x3C)[0]
    if data[pe:pe + 4] != b"PE\0\0":
        raise SystemExit(f"{path}: not a PE file")
    machine, nsec = struct.unpack_from("<HH", data, pe + 4)
    opt = pe + 24
    magic = struct.unpack_from("<H", data, opt)[0]
    pe32plus = magic == 0x20B
    sec_off = opt + struct.unpack_from("<H", data, pe + 20)[0]
    dd_off = opt + (112 if pe32plus else 96)
    imp_rva, _ = struct.unpack_from("<II", data, dd_off + 8)
    out = {}
    if imp_rva == 0:
        return machine, out
    off = rva_to_off(data, nsec, sec_off, imp_rva)
    while True:
        ilt, _ts, _fwd, name_rva, iat = struct.unpack_from("<IIIII", data, off)
        if name_rva == 0:
            break
        dll = read_cstr(data, rva_to_off(data, nsec, sec_off, name_rva)).lower()
        funcs = []
        thunk_off = rva_to_off(data, nsec, sec_off, ilt or iat)
        step = 8 if pe32plus else 4
        fmt = "<Q" if pe32plus else "<I"
        while True:
            v = struct.unpack_from(fmt, data, thunk_off)[0]
            if v == 0:
                break
            if v & (1 << (63 if pe32plus else 31)):
                funcs.append("ord#%d" % (v & 0xFFFF))
            else:
                hint_off = rva_to_off(data, nsec, sec_off, v)
                hint = struct.unpack_from("<H", data, hint_off)[0]
                name = read_cstr(data, hint_off + 2)
                funcs.append(name)
            thunk_off += step
        out[dll] = funcs
        off += 20
    return machine, out


def main(paths):
    failed = False
    for path in paths:
        machine, imports = parse_imports(path)
        bad = []
        for dll, funcs in sorted(imports.items()):
            if dll in FORBIDDEN_DLLS:
                bad.append(f"DLL {dll} ({', '.join(funcs[:4])})")
            for fn in funcs:
                if fn in FORBIDDEN_FUNCS and fn not in SOFT_NOTE_FUNCS:
                    bad.append(f"{dll}!{fn}")
        status = "OK" if machine == 0x14C and not bad else "FAIL"
        print(f"[{status}] {path}: machine=0x{machine:04X} imports={len(imports)} dlls")
        for d in sorted(imports):
            print(f"      - {d} ({len(imports[d])})")
        if machine != 0x14C:
            print(f"      !! not x86 (expected 0x014C)")
            failed = True
        for b in bad:
            print(f"      !! Win7 forbidden import: {b}")
            failed = True
    if failed:
        raise SystemExit(1)


if __name__ == "__main__":
    if len(sys.argv) < 2:
        raise SystemExit(__doc__)
    main(sys.argv[1:])
