"""Every exe and dll in the Windows package finds the DLLs it needs in its own folder, or they belong to Windows.

    python3 tools/check_windows_package.py <the package's folder>

Windows looks beside the program it starts, not in the folder above. A DLL that is only on the building PC (the
Visual C++ runtime is on nearly all of them) would otherwise be missed until a player's PC doesn't have it.
"""
import struct
import sys
from pathlib import Path

# part of every Windows 10 and 11; api-ms-win-* is the C runtime that comes with them
WINDOWS = set("""advapi32 d3d12 d3dcompiler_47 dbghelp dwmapi dxgi gdi32 imm32 kernel32 ntdll ole32 oleaut32 setupapi
shell32 user32 version windowscodecs winmm ws2_32""".split())
GAME = "unchained.dll"  # the game's code: built on the player's PC, so never in the package


def imports(path):
    """The DLLs a PE file names, the ones it loads later (delayed) included."""
    data = path.read_bytes()
    pe = struct.unpack_from("<I", data, 0x3C)[0]
    if data[:2] != b"MZ" or data[pe:pe + 4] != b"PE\0\0":
        raise ValueError("not a Windows program")
    count, optional_size = struct.unpack_from("<H12xH", data, pe + 6)
    optional = pe + 24
    directories = optional + {0x20B: 112, 0x10B: 96}[struct.unpack_from("<H", data, optional)[0]]
    sections = [struct.unpack_from("<4I", data, optional + optional_size + 40 * i + 8) for i in range(count)]

    def offset(rva):
        for size, start, raw_size, raw in sections:
            if start <= rva < start + max(size, raw_size):
                return raw + rva - start
        raise ValueError("an address outside every section")

    names = []
    for directory, entry_size, name_at in ((1, 20, 12), (13, 32, 4)):  # imports, delayed imports
        rva = struct.unpack_from("<I", data, directories + 8 * directory)[0]
        at = offset(rva) if rva else 0
        while at and (name := struct.unpack_from("<I", data, at + name_at)[0]):
            start = offset(name)
            names.append(data[start:data.index(b"\0", start)].decode("ascii"))
            at += entry_size
    return names


def main():
    package = Path(sys.argv[1])
    files = sorted(p for p in package.rglob("*") if p.suffix.lower() in (".exe", ".dll"))
    if not files:
        print(f"{package}: no programs in it")
        return 1
    missing = 0
    for path in files:
        beside = {p.name.lower() for p in path.parent.iterdir()}
        for name in imports(path):
            low = name.lower()
            if low in beside or low == GAME or low.startswith("api-ms-win-") or low.removesuffix(".dll") in WINDOWS:
                continue
            print(f"{path.relative_to(package)} needs {name}, which is not beside it")
            missing += 1
    if not missing:
        print(f"{len(files)} programs and DLLs find everything they need")
    return 1 if missing else 0


if __name__ == "__main__":
    sys.exit(main())
