"""生成项目自制音效与循环音乐（仅标准库，16-bit mono 22050 Hz）。

运行：
    python scripts_tooling/gen_audio.py

输出：
    assets/audio/sfx/*.wav
    assets/audio/bgm/*.wav
所有音频均为程序合成，无第三方采样，授权为项目自制。
"""

from __future__ import annotations

import math
import os
import random
import struct
import wave

SR = 22050
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SFX_DIR = os.path.join(ROOT, "assets", "audio", "sfx")
BGM_DIR = os.path.join(ROOT, "assets", "audio", "bgm")


def write_wav(path: str, samples: list[float], peak: float = 0.85) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    maximum = max(1e-6, max(abs(value) for value in samples))
    scale = peak / maximum
    frames = bytearray()
    for value in samples:
        frames += struct.pack("<h", int(max(-1.0, min(1.0, value * scale)) * 32767))
    with wave.open(path, "wb") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(SR)
        handle.writeframes(bytes(frames))


def tone(freq: float, duration: float, volume: float = 0.5, decay: float = 3.0) -> list[float]:
    count = int(SR * duration)
    return [volume * math.sin(2 * math.pi * freq * i / SR) * math.exp(-decay * i / count) for i in range(count)]


def sweep(start_freq: float, end_freq: float, duration: float, volume: float = 0.5) -> list[float]:
    count = int(SR * duration)
    phase = 0.0
    result = []
    for i in range(count):
        progress = i / count
        freq = start_freq + (end_freq - start_freq) * progress
        phase += 2 * math.pi * freq / SR
        envelope = math.sin(math.pi * progress) ** 0.7
        result.append(volume * math.sin(phase) * envelope)
    return result


def noise(duration: float, volume: float = 0.4, decay: float = 5.0, seed: int = 1) -> list[float]:
    rng = random.Random(seed)
    count = int(SR * duration)
    return [volume * (rng.random() * 2 - 1) * math.exp(-decay * i / count) for i in range(count)]


def mix(*tracks: list[float]) -> list[float]:
    length = max(len(track) for track in tracks)
    result = [0.0] * length
    for track in tracks:
        for index, value in enumerate(track):
            result[index] += value
    return result


def pad(samples: list[float], duration: float) -> list[float]:
    length = int(SR * duration)
    if len(samples) >= length:
        return samples[:length]
    return samples + [0.0] * (length - len(samples))


def sfx() -> None:
    write_wav(os.path.join(SFX_DIR, "sfx_ui_click.wav"), tone(1400, 0.06, 0.5, 9.0), 0.5)
    write_wav(os.path.join(SFX_DIR, "sfx_hit_melee.wav"),
              mix(tone(120, 0.18, 0.7, 6.0), noise(0.18, 0.45, 8.0, 2)), 0.85)
    write_wav(os.path.join(SFX_DIR, "sfx_hit_ranged.wav"),
              mix(noise(0.08, 0.5, 10.0, 3), tone(1800, 0.06, 0.25, 12.0)), 0.7)
    write_wav(os.path.join(SFX_DIR, "sfx_dodge.wav"),
              mix(sweep(280, 1400, 0.22, 0.5), noise(0.22, 0.18, 6.0, 4)), 0.8)
    write_wav(os.path.join(SFX_DIR, "sfx_skill.wav"),
              mix(sweep(220, 780, 0.5, 0.55), tone(440, 0.5, 0.2, 2.0), noise(0.4, 0.12, 4.0, 5)), 0.85)
    write_wav(os.path.join(SFX_DIR, "sfx_wall_hit.wav"),
              mix(tone(70, 0.35, 0.8, 4.0), noise(0.35, 0.5, 6.0, 6)), 0.9)
    write_wav(os.path.join(SFX_DIR, "sfx_tower_fire.wav"),
              mix(tone(160, 0.22, 0.7, 7.0), noise(0.22, 0.4, 7.0, 7)), 0.8)
    upgrade = pad(mix(
        pad(tone(523, 0.25, 0.4, 1.0), 0.2),
        [0.0] * int(SR * 0.12) + pad(tone(659, 0.25, 0.4, 1.0), 0.2),
        [0.0] * int(SR * 0.24) + pad(tone(784, 0.35, 0.45, 1.2), 0.35),
    ), 0.7)
    write_wav(os.path.join(SFX_DIR, "sfx_upgrade.wav"), upgrade, 0.8)
    horn = mix(sweep(110, 82, 1.2, 0.6), tone(55, 1.2, 0.4, 1.2), noise(0.3, 0.15, 5.0, 8))
    write_wav(os.path.join(SFX_DIR, "sfx_boss_enter.wav"), horn, 0.9)
    victory = pad(mix(
        pad(tone(523, 0.25, 0.35, 2.0), 0.2),
        [0.0] * int(SR * 0.15) + pad(tone(659, 0.25, 0.35, 2.0), 0.2),
        [0.0] * int(SR * 0.30) + pad(tone(784, 0.4, 0.4, 2.0), 0.3),
        [0.0] * int(SR * 0.50) + pad(tone(1046, 0.7, 0.35, 1.6), 0.6),
    ), 1.4)
    write_wav(os.path.join(SFX_DIR, "sfx_victory.wav"), victory, 0.85)
    defeat = pad(mix(
        pad(tone(330, 0.4, 0.35, 1.5), 0.35),
        [0.0] * int(SR * 0.25) + pad(tone(262, 0.5, 0.35, 1.5), 0.45),
        [0.0] * int(SR * 0.55) + pad(tone(196, 0.8, 0.35, 1.2), 0.6),
    ), 1.5)
    write_wav(os.path.join(SFX_DIR, "sfx_defeat.wav"), defeat, 0.85)


def pluck(freq: float, duration: float = 0.9) -> list[float]:
    return [0.18 * math.sin(2 * math.pi * freq * i / SR) * math.exp(-3.0 * i / (SR * duration)) for i in range(int(SR * duration))]


def bgm_prep() -> None:
    duration = 24.0
    length = int(SR * duration)
    samples = [0.0] * length
    for i in range(length):
        t = i / SR
        samples[i] += 0.08 * math.sin(2 * math.pi * 110 * t)
        samples[i] += 0.05 * math.sin(2 * math.pi * 164.8 * t)
    notes = [261.6, 329.6, 392.0, 440.0, 392.0, 329.6, 293.7, 261.6]
    rng = random.Random(11)
    for bar in range(12):
        freq = notes[bar % len(notes)]
        if rng.random() < 0.25:
            continue
        start = int(SR * bar * 2.0)
        sample = pluck(freq)
        for index, value in enumerate(sample):
            if start + index < length:
                samples[start + index] += value
    write_wav(os.path.join(BGM_DIR, "bgm_prep.wav"), samples, 0.55)


def bgm_battle() -> None:
    duration = 24.0
    length = int(SR * duration)
    samples = [0.0] * length
    for i in range(length):
        t = i / SR
        samples[i] += 0.07 * math.sin(2 * math.pi * 55 * t)
        samples[i] += 0.04 * math.sin(2 * math.pi * 82.4 * t)
    for beat in range(int(duration * 2)):
        start = int(SR * beat * 0.5)
        sample = mix(tone(78, 0.18, 0.55, 9.0), noise(0.1, 0.18, 12.0, beat))
        for index, value in enumerate(sample):
            if start + index < length:
                samples[start + index] += value
    for beat in range(int(duration)):
        start = int(SR * (beat + 0.5))
        sample = noise(0.12, 0.22, 9.0, 100 + beat)
        for index, value in enumerate(sample):
            if start + index < length:
                samples[start + index] += value
    write_wav(os.path.join(BGM_DIR, "bgm_battle.wav"), samples, 0.5)


def bgm_boss() -> None:
    duration = 20.0
    length = int(SR * duration)
    samples = [0.0] * length
    for i in range(length):
        t = i / SR
        samples[i] += 0.08 * math.sin(2 * math.pi * 73.4 * t)
        samples[i] += 0.05 * math.sin(2 * math.pi * 110 * t + 0.4 * math.sin(2 * math.pi * 0.3 * t))
    for beat in range(int(duration * 4)):
        start = int(SR * beat * 0.25)
        sample = tone(100, 0.1, 0.35, 12.0) if beat % 2 == 0 else noise(0.07, 0.12, 14.0, beat)
        for index, value in enumerate(sample):
            if start + index < length:
                samples[start + index] += value
    write_wav(os.path.join(BGM_DIR, "bgm_boss.wav"), samples, 0.55)


def main() -> None:
    sfx()
    bgm_prep()
    bgm_battle()
    bgm_boss()
    print("[audio] generated")


if __name__ == "__main__":
    main()
