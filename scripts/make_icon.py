#!/usr/bin/env python3
"""生成奶娃上岛图标 (1024x1024 PNG)，纯标准库，CI 里直接跑。
深色底 + 顶部黑色灵动岛胶囊 + 黄色梨形奶娃探头。"""
import math
import struct
import sys
import zlib

W = H = 1024


def lerp(a, b, t):
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def inside_ellipse(x, y, cx, cy, rx, ry):
    return ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1


def pet_pixel(x, y, cx, cy, scale):
    """在 (cx,cy) 为中心、scale 为半宽的区域画奶娃，命中返回颜色否则 None。"""
    # 梨形：圆头 + 大身体
    if inside_ellipse(x, y, cx, cy - scale * 0.28, scale * 0.66, scale * 0.75) or \
       inside_ellipse(x, y, cx, cy + scale * 0.42, scale, scale * 0.80):
        shade = 1 - 0.16 * abs(x - cx) / scale
        r, g, b = (round(252 * shade), round(198 * shade), round(48 * shade))
        if inside_ellipse(x, y, cx, cy + scale * 0.40, scale * 0.64, scale * 0.56):
            r, g, b = (255, 246, 224)
        # 凸眼
        for ex in (cx - scale * 0.27, cx + scale * 0.27):
            ey = cy - scale * 0.34
            if math.hypot(x - ex, y - ey) <= scale * 0.20:
                r, g, b = (255, 255, 255)
            if math.hypot(x - ex, y - ey) <= scale * 0.11:
                r, g, b = (28, 28, 30)
            if math.hypot(x - ex + scale * 0.04, y - ey + scale * 0.05) <= scale * 0.035:
                r, g, b = (255, 255, 255)
        # 微笑
        d = math.hypot(x - cx, y - (cy - scale * 0.10))
        if scale * 0.22 <= d <= scale * 0.28 and y > cy - scale * 0.04:
            r, g, b = (120, 84, 20)
        # 皇冠
        if cy - scale * 1.28 <= y <= cy - scale * 0.92 and abs(x - cx) <= scale * 0.42:
            t = (x - (cx - scale * 0.42)) / (scale * 0.84)
            peak = 1 - abs((t * 2) % 1 - 0.5) * 2  # 两个尖
            top = cy - scale * 0.92 - peak * scale * 0.34
            if y >= top:
                r, g, b = (255, 196, 26)
        return r, g, b
    return None


def pixel(x, y):
    # 深蓝黑渐变底
    t = y / H
    r, g, b = lerp((16, 18, 34), (42, 36, 64), t)
    # 星点
    if (x * 7919 + y * 104729) % 9973 < 3:
        r, g, b = (220, 225, 255)
    # 大奶娃（下半部）
    c = pet_pixel(x, y, 512, 640, 300)
    if c:
        r, g, b = c
    # 灵动岛胶囊（顶部）
    in_pill = (232 <= x <= 792 and 96 <= y <= 232 and
               (262 <= x <= 762 or math.hypot(x - 262, y - 164) <= 68 or math.hypot(x - 762, y - 164) <= 68))
    if in_pill:
        r, g, b = (5, 5, 8)
        # 岛里探头的小奶娃
        c = pet_pixel(x, y, 330, 172, 52)
        if c:
            r, g, b = c
        # 摄像头点
        if math.hypot(x - 700, y - 164) <= 16:
            r, g, b = (34, 38, 52)
    return r, g, b


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else "AppIcon.png"
    raw = bytearray()
    for y in range(H):
        raw.append(0)
        for x in range(W):
            raw.extend(pixel(x, y))

    def chunk(tag, data):
        c = struct.pack(">I", len(data)) + tag + data
        return c + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", W, H, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 6))
    png += chunk(b"IEND", b"")
    with open(out, "wb") as f:
        f.write(png)
    print(f"icon written: {out} ({len(png)} bytes)")


if __name__ == "__main__":
    main()
