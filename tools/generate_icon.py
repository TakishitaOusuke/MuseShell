#!/usr/bin/env python3
"""Generate the 1024x1024 app icon PNG with the standard library only.

Design: dark graphite background, a vermillion ring with a vermillion
center dot (a "shell / core" motif), matching the app's dark +
single-accent design rules. Distinct from NativeProbe's solid disc.
"""
import struct
import zlib
from pathlib import Path

SIZE = 1024
BG = (24, 24, 27)        # graphite
FG = (232, 64, 32)       # vermillion
CENTER = SIZE // 2
DOT = 90                 # center dot radius
RING_IN = 210            # ring inner radius
RING_OUT = 300           # ring outer radius
HAIRLINE = 345           # thin gray ring radius (outer edge)


def pixel(x: int, y: int):
    dx = x - CENTER
    dy = y - CENTER
    d2 = dx * dx + dy * dy
    if d2 <= DOT * DOT:
        return FG
    if RING_IN * RING_IN <= d2 <= RING_OUT * RING_OUT:
        return FG
    if d2 <= HAIRLINE * HAIRLINE and d2 > (HAIRLINE - 6) * (HAIRLINE - 6):
        return (90, 90, 96)
    return BG


def main() -> None:
    raw = bytearray()
    for y in range(SIZE):
        raw.append(0)  # filter: none
        for x in range(SIZE):
            raw.extend(pixel(x, y))

    def chunk(typ: bytes, data: bytes) -> bytes:
        out = struct.pack(">I", len(data)) + typ + data
        out += struct.pack(">I", zlib.crc32(typ + data) & 0xFFFFFFFF)
        return out

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 6))
    png += chunk(b"IEND", b"")

    out_path = (
        Path(__file__).resolve().parent.parent
        / "MuseShell" / "Assets.xcassets" / "AppIcon.appiconset" / "Icon-1024.png"
    )
    out_path.write_bytes(png)
    print(f"wrote {out_path} ({len(png)} bytes)")


if __name__ == "__main__":
    main()
