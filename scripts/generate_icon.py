#!/usr/bin/env python3
"""念念 App 图标生成器。

设计依据（见 CLAUDE.md「视觉调性」）：默认天青冷蓝、中性极简，不走少女风。
色值取自 Niannian/Core/Theme：primary 0x8FC8EC、primaryDeep 0x4795CC、
scaffold 0xF4FAFE、textPrimary 0x2B3640。

输出 1024x1024 sRGB PNG，无 alpha、无圆角（圆角由 iOS 系统蒙版处理）。
用法：
  python3 scripts/generate_icon.py            # 生成全部方案到 build/icon-preview/
  python3 scripts/generate_icon.py --final wordmark   # 把指定方案写入 asset catalog
依赖 Pillow（pip install Pillow）。
"""

import argparse
import os

from PIL import Image, ImageDraw, ImageFont

SIZE = 1024
SS = 2  # 超采样倍率：先在 2x 画再缩回，文字 / 圆环边缘更干净

# 主题色（与 Swift token 一一对应）
PRIMARY = 0x8FC8EC
PRIMARY_DEEP = 0x4795CC
SCAFFOLD = 0xF4FAFE
TEXT_PRIMARY = 0x2B3640
PRIMARY_TINT = 0xDCEEFB  # scaffold 与 primary 之间的浅天青，用作浅色方案底部
DEEP_DARKER = 0x2F6FA8   # primaryDeep 再压暗，用作深色方案底部
GLYPH_LIGHT = 0xCDE8F8   # 深底上的浅天青字，做同色系层次

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSET_ICON = os.path.join(
    REPO_ROOT,
    "Niannian/Resources/Assets.xcassets/AppIcon.appiconset/icon-1024.png",
)
RESOURCE_ICON = os.path.join(REPO_ROOT, "Niannian/Resources/AppIcon/icon-1024.png")
PREVIEW_DIR = os.path.join(REPO_ROOT, "build", "icon-preview")

# macOS 自带中文字体候选，按优先级（路径, ttc 索引, 备注）
FONT_CANDIDATES = [
    ("/System/Library/Fonts/Hiragino Sans GB.ttc", 1),   # W6 Medium
    ("/System/Library/Fonts/Hiragino Sans GB.ttc", 0),   # W3
    ("/System/Library/Fonts/STHeiti Medium.ttc", 0),
]


def rgb(hex_value):
    """0xRRGGBB 转 (r, g, b)。"""
    return ((hex_value >> 16) & 0xFF, (hex_value >> 8) & 0xFF, hex_value & 0xFF)


def lerp(a, b, t):
    """两个 RGB 之间线性插值。"""
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def vertical_gradient(size, top_hex, bottom_hex):
    """竖直线性渐变底图（top→bottom），返回 RGB Image。

    先生成 1xH 单列再横向拉伸，避免逐像素双循环。
    """
    top, bottom = rgb(top_hex), rgb(bottom_hex)
    col = Image.new("RGB", (1, size))
    px = col.load()
    for y in range(size):
        px[0, y] = lerp(top, bottom, y / (size - 1))
    return col.resize((size, size))


def load_font(px_size):
    """按候选列表加载第一个可用的中文字体。"""
    for path, index in FONT_CANDIDATES:
        if os.path.exists(path):
            return ImageFont.truetype(path, px_size, index=index)
    raise RuntimeError("未找到可用中文字体，请检查 FONT_CANDIDATES")


def fit_font(char, target_ratio, canvas):
    """二分逼近字号，使字形最大边约为 canvas * target_ratio，保证留白一致。"""
    target = canvas * target_ratio
    px_size = int(target)  # 初值
    probe = Image.new("RGB", (canvas, canvas))
    draw = ImageDraw.Draw(probe)
    for _ in range(6):
        font = load_font(px_size)
        l, t, r, b = draw.textbbox((0, 0), char, font=font)
        measured = max(r - l, b - t)
        if abs(measured - target) <= 2:
            break
        px_size = max(1, round(px_size * target / measured))
    return load_font(px_size)


def draw_glyph(img, char, color_hex, target_ratio=0.56, dy_ratio=-0.015):
    """把字形按字形包围盒精确居中绘制（dy 微调上移补偿视觉重心）。"""
    canvas = img.size[0]
    font = fit_font(char, target_ratio, canvas)
    draw = ImageDraw.Draw(img)
    l, t, r, b = draw.textbbox((0, 0), char, font=font)
    cx = (canvas - (r - l)) / 2 - l
    cy = (canvas - (b - t)) / 2 - t + dy_ratio * canvas
    draw.text((cx, cy), char, font=font, fill=rgb(color_hex))


def make_wordmark():
    """方案 1 · 天青渐变 + 白色「念」。自信、品牌识别强。"""
    img = vertical_gradient(SIZE * SS, PRIMARY, PRIMARY_DEEP)
    draw_glyph(img, "念", 0xFFFFFF)
    return img


def make_light():
    """方案 2 · 浅天青底 + 深蓝「念」。最贴「明亮干净」，轻盈极简。"""
    img = vertical_gradient(SIZE * SS, SCAFFOLD, PRIMARY_TINT)
    draw_glyph(img, "念", PRIMARY_DEEP)
    return img


def make_deep():
    """方案 3 · 深蓝底 + 浅天青「念」。同色系层次，沉稳高级。"""
    img = vertical_gradient(SIZE * SS, PRIMARY_DEEP, DEEP_DARKER)
    draw_glyph(img, "念", GLYPH_LIGHT)
    return img


def make_ripple():
    """方案 4 · 抽象「一念」：单点 + 双层涟漪。

    扣核心理念——单事提醒、念起即收、完成即消散。不含文字，纯几何。
    """
    img = vertical_gradient(SIZE * SS, SCAFFOLD, PRIMARY_TINT)
    draw = ImageDraw.Draw(img)
    c = SIZE * SS / 2
    deep = rgb(PRIMARY_DEEP)
    mid = rgb(PRIMARY)

    def ring(radius, width, color):
        draw.ellipse(
            [c - radius, c - radius, c + radius, c + radius],
            outline=color,
            width=width,
        )

    ring(0.30 * SIZE * SS, int(0.012 * SIZE * SS), mid)    # 外圈涟漪（浅）
    ring(0.205 * SIZE * SS, int(0.016 * SIZE * SS), deep)  # 内圈涟漪（深）
    r_dot = 0.085 * SIZE * SS                              # 中心实点（这一念）
    draw.ellipse([c - r_dot, c - r_dot, c + r_dot, c + r_dot], fill=deep)
    return img


def make_bird():
    """方案 5 · 飞鸟徽记。

    天青渐变底 + 白色飞鸽。扣核心理念——提醒（鸟鸣报信）、
    完成即销毁（事了飞走）、轻盈短暂。坐标基于 1024 画布。
    """
    canvas = SIZE * SS
    img = vertical_gradient(canvas, PRIMARY, PRIMARY_DEEP)
    draw = ImageDraw.Draw(img)
    scale = canvas / SIZE

    def p(point):
        return (point[0] * scale, point[1] * scale)

    def poly(points, color_hex):
        draw.polygon([p(point) for point in points], fill=rgb(color_hex))

    def ellipse(box, color_hex):
        draw.ellipse([value * scale for value in box], fill=rgb(color_hex))

    # 主剪影优先保证小尺寸识别：头部凸起、明确喙、单大翼、短尾。
    body = [
        (176, 558), (310, 496), (418, 500),
        (492, 398), (530, 278), (584, 410),
        (666, 468), (745, 444), (858, 506),
        (760, 538), (686, 602), (556, 690),
        (430, 660), (330, 594),
    ]
    inner_wing = [
        (408, 500), (530, 278), (558, 620), (470, 588),
    ]
    tail_gap = [
        (176, 558), (302, 555), (214, 616),
    ]
    beak = [
        (766, 472), (856, 500), (766, 520),
    ]

    poly(body, 0xFFFFFF)
    ellipse((686, 430, 778, 522), 0xFFFFFF)
    poly(beak, 0xFFFFFF)
    poly(tail_gap, PRIMARY)
    poly(inner_wing, 0xEAF6FD)
    return img


VARIANTS = {
    "wordmark": make_wordmark,
    "light": make_light,
    "deep": make_deep,
    "ripple": make_ripple,
    "bird": make_bird,
}


def render(variant):
    """渲染指定方案并缩回 1024（超采样抗锯齿），返回无 alpha 的 RGB Image。"""
    img = VARIANTS[variant]()
    return img.resize((SIZE, SIZE), Image.LANCZOS).convert("RGB")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--final",
        choices=list(VARIANTS),
        help="把指定方案写入 asset catalog 作为正式图标",
    )
    parser.add_argument(
        "--only",
        choices=list(VARIANTS),
        help="只渲染指定方案到预览目录（迭代用）",
    )
    args = parser.parse_args()

    if args.final:
        icon = render(args.final)
        icon.save(ASSET_ICON)
        icon.save(RESOURCE_ICON)
        print(f"已写入正式图标：{ASSET_ICON}（方案 {args.final}）")
        print(f"已同步资源副本：{RESOURCE_ICON}")
        return

    os.makedirs(PREVIEW_DIR, exist_ok=True)
    names = [args.only] if args.only else list(VARIANTS)
    for name in names:
        out = os.path.join(PREVIEW_DIR, f"{name}.png")
        render(name).save(out)
        print(f"预览：{out}")


if __name__ == "__main__":
    main()
