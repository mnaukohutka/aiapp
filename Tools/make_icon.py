#!/usr/bin/env python3
"""Generates the 1024x1024 app icon without external dependencies."""
import math
import struct
import sys
import zlib

SIZE = 1024
TOP = (10, 16, 32)
BOTTOM = (26, 40, 72)
RAIL_X = 360
NODES = [
    (292, (0, 145, 255)),
    (512, (70, 167, 88)),
    (732, (142, 78, 198)),
]
RAIL_TOP = 292
RAIL_BOTTOM = 732
RAIL_HALF_WIDTH = 10
NODE_RADIUS = 74


def smoothstep(distance):
    return min(max(0.5 - distance, 0.0), 1.0)


def circle_alpha(x, y, cx, cy, r):
    return smoothstep(math.hypot(x - cx, y - cy) - r)


def rrect_alpha(x, y, cx, cy, hw, hh, r):
    qx = abs(x - cx) - (hw - r)
    qy = abs(y - cy) - (hh - r)
    ax = max(qx, 0.0)
    ay = max(qy, 0.0)
    return smoothstep(math.hypot(ax, ay) + min(max(qx, qy), 0.0) - r)


def blend(dst, src, alpha):
    return tuple(dst[i] * (1 - alpha) + src[i] * alpha for i in range(3))


def build_pixels():
    rows = []
    for y in range(SIZE):
        row = bytearray()
        for x in range(SIZE):
            t = y / (SIZE - 1)
            color = tuple(TOP[i] + (BOTTOM[i] - TOP[i]) * t for i in range(3))

            glow = max(0.0, 1.0 - math.hypot(x - RAIL_X, y - SIZE * 0.5) / 620.0)
            color = blend(color, (0, 145, 255), 0.16 * glow * glow)

            rail = rrect_alpha(x, y, RAIL_X, (RAIL_TOP + RAIL_BOTTOM) / 2,
                               RAIL_HALF_WIDTH, (RAIL_BOTTOM - RAIL_TOP) / 2, RAIL_HALF_WIDTH)
            color = blend(color, (255, 255, 255), 0.22 * rail)

            for index, (node_y, node_color) in enumerate(NODES):
                alpha = circle_alpha(x, y, RAIL_X, node_y, NODE_RADIUS)
                if alpha > 0:
                    color = blend(color, node_color, alpha)
                    ring = abs(math.hypot(x - RAIL_X, y - node_y) - (NODE_RADIUS - 7))
                    if index == 1:
                        color = blend(color, (255, 255, 255), 0.55 * smoothstep(ring - 3))

                bar_alpha = rrect_alpha(x, y, 620, node_y - 20, 150, 15, 15)
                if bar_alpha > 0:
                    color = blend(color, (255, 255, 255), 0.92 * bar_alpha)
                sub_alpha = rrect_alpha(x, y, 565, node_y + 24, 95, 10, 10)
                if sub_alpha > 0:
                    color = blend(color, (255, 255, 255), 0.42 * sub_alpha)

            row += bytes(int(min(max(c, 0.0), 255.0)) for c in color)
        rows.append(row)
    return rows


def write_png(path, rows):
    raw = bytearray()
    for row in rows:
        raw.append(0)
        raw += row
    def chunk(tag, data):
        return (struct.pack(">I", len(data)) + tag + data
                + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF))
    header = struct.pack(">IIBBBBB", SIZE, SIZE, 8, 2, 0, 0, 0)
    png = (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header)
           + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b""))
    with open(path, "wb") as handle:
        handle.write(png)


if __name__ == "__main__":
    target = sys.argv[1] if len(sys.argv) > 1 else "Resources/iOS/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
    write_png(target, build_pixels())
    print("icon written:", target)
