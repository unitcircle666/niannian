#!/usr/bin/env python3
"""合成念念的 5 个内置音效，覆盖 Niannian/Resources/Sounds/ 下的占位文件。

纯标准库（wave/math/struct）合成单声道 16bit WAV，再用 afconvert 转 CAF。
音色取向：中性克制、短促柔和，与 App 的极简调性一致，不刺耳。
重新生成：  python3 scripts/generate_sounds.py
"""
import math
import os
import struct
import subprocess
import tempfile
import wave

SR = 44100
SOUNDS_DIR = os.path.join(os.path.dirname(__file__), "..", "Niannian", "Resources", "Sounds")


def soft_edges(buf, attack=0.004, release=0.02):
    """淡入淡出，消除起止爆音（click）。"""
    a = int(SR * attack)
    r = int(SR * release)
    for i in range(min(a, len(buf))):
        buf[i] *= i / a
    for i in range(min(r, len(buf))):
        buf[-1 - i] *= i / r
    return buf


def partial(buf, freq, dur, amp, tau, phase=0.0):
    """叠加一个带指数衰减的正弦分音到 buf（原地）。"""
    n = int(SR * dur)
    while len(buf) < n:
        buf.append(0.0)
    for i in range(n):
        t = i / SR
        buf[i] += amp * math.exp(-t / tau) * math.sin(2 * math.pi * freq * t + phase)


def glide(buf, f0, f1, dur, amp, tau):
    """频率从 f0 线性滑到 f1（水滴感），相位连续积分。"""
    n = int(SR * dur)
    while len(buf) < n:
        buf.append(0.0)
    ph = 0.0
    for i in range(n):
        t = i / SR
        f = f0 + (f1 - f0) * (i / n)
        ph += 2 * math.pi * f / SR
        buf[i] += amp * math.exp(-t / tau) * math.sin(ph)


def normalize(buf, peak=0.85):
    m = max((abs(x) for x in buf), default=1.0) or 1.0
    k = peak / m
    return [x * k for x in buf]


def make_ding():
    """清脆单音提示，默认音。A5 + 八度泛音，快速衰减。"""
    buf = []
    partial(buf, 880.0, 0.5, 1.0, 0.18)
    partial(buf, 1760.0, 0.5, 0.25, 0.10)
    return soft_edges(normalize(buf))


def make_bell():
    """钟声：非整数泛音 + 长衰减，金属余韵。基频 D5。"""
    buf = []
    base = 587.33
    for mult, amp, tau in [(1.0, 1.0, 1.1), (2.0, 0.6, 0.9),
                           (2.41, 0.4, 0.7), (3.0, 0.25, 0.5), (4.5, 0.15, 0.35)]:
        partial(buf, base * mult, 1.4, amp, tau)
    return soft_edges(normalize(buf))


def make_drop():
    """水滴：高到低的快速下滑 + 短促衰减。"""
    buf = []
    glide(buf, 900.0, 380.0, 0.28, 1.0, 0.09)
    partial(buf, 300.0, 0.28, 0.3, 0.06)  # 触底低频补一下"啵"
    return soft_edges(normalize(buf, peak=0.8))


def make_piano():
    """钢琴单音：C5 + 谐波列，高次谐波衰减更快，带轻微击键瞬态。"""
    buf = []
    base = 523.25
    for k, amp, tau in [(1, 1.0, 0.9), (2, 0.5, 0.6), (3, 0.28, 0.4),
                        (4, 0.16, 0.3), (5, 0.09, 0.22)]:
        partial(buf, base * k, 1.1, amp, tau)
    # 击键瞬态：极短的宽频起音
    attack_n = int(SR * 0.012)
    for i in range(attack_n):
        buf[i] += 0.18 * (1 - i / attack_n) * math.sin(2 * math.pi * 2200 * i / SR)
    return soft_edges(normalize(buf))


def make_celebrate():
    """庆祝：C5-E5-G5-C6 上行琶音，每音清脆叠出愉悦感。"""
    notes = [(523.25, 0.0), (659.25, 0.12), (783.99, 0.24), (1046.5, 0.36)]
    total = int(SR * 0.95)
    buf = [0.0] * total
    for freq, start in notes:
        off = int(SR * start)
        seg = []
        partial(seg, freq, 0.55, 1.0, 0.16)
        partial(seg, freq * 2, 0.55, 0.2, 0.09)
        for i, s in enumerate(seg):
            if off + i < total:
                buf[off + i] += s
    return soft_edges(normalize(buf))


def write_caf(samples, name):
    ints = [max(-32768, min(32767, int(x * 32767))) for x in samples]
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        wav_path = tmp.name
    with wave.open(wav_path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", v) for v in ints))
    caf_path = os.path.join(SOUNDS_DIR, name + ".caf")
    subprocess.run(
        ["afconvert", "-f", "caff", "-d", "LEI16@44100", wav_path, caf_path],
        check=True,
    )
    os.unlink(wav_path)
    print(f"  {name}.caf  ({os.path.getsize(caf_path) // 1024} KB, {len(samples) / SR:.2f}s)")


def main():
    builders = {
        "ding": make_ding,
        "bell": make_bell,
        "drop": make_drop,
        "piano": make_piano,
        "celebrate": make_celebrate,
    }
    print("生成音效 →", os.path.normpath(SOUNDS_DIR))
    for name, fn in builders.items():
        write_caf(fn(), name)
    print("完成")


if __name__ == "__main__":
    main()
