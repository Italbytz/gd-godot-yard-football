#!/usr/bin/env python3
"""
CLI Asset Pipeline for gd-godot-crazy-cage-football:
  1. Sobel Normal Maps for all 3 arena floors via ImageMagick + numpy
  2. Stadium SFX (.ogg) via Python DSP + SoX (reverb/punch) + FFmpeg (vorbis)
  3. Blender headless 3D floodlight_tower.glb
"""

import math
import os
import shutil
import subprocess
import wave
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parent.parent
TEX_DIR = ROOT / "assets" / "textures"
SFX_DIR = ROOT / "audio" / "sfx"
SFX_DIR.mkdir(parents=True, exist_ok=True)


def _write_ppm(path: Path, rgb: np.ndarray) -> None:
    h, w, _ = rgb.shape
    header = f"P6\n{w} {h}\n255\n".encode("ascii")
    path.write_bytes(header + np.clip(rgb, 0, 255).astype(np.uint8).tobytes())


def generate_floor_normal_maps() -> None:
    if not shutil.which("magick"):
        return
    floors = ["pitch_turf.png", "rooftop_court_floor.png", "cyber_grid_floor.png"]
    for name in floors:
        src = TEX_DIR / name
        if not src.exists():
            continue
        out_png = TEX_DIR / name.replace(".png", "_normal.png")
        tmp_pgm = TEX_DIR / f"_tmp_{name}.pgm"
        tmp_ppm = TEX_DIR / f"_tmp_{name}_nrm.ppm"

        # Convert to 512x512 grayscale heightmap
        subprocess.run(["magick", str(src), "-resize", "512x512!", "-colorspace", "Gray", str(tmp_pgm)], check=True)
        raw_bytes = tmp_pgm.read_bytes()
        # Parse PGM P5 header
        lines = []
        idx = 0
        while len(lines) < 3:
            nl = raw_bytes.find(b"\n", idx)
            line = raw_bytes[idx:nl].decode("ascii").strip()
            idx = nl + 1
            if line and not line.startswith("#"):
                lines.append(line)
        w, h = map(int, lines[1].split())
        height = np.frombuffer(raw_bytes[idx:idx + w * h], dtype=np.uint8).reshape(h, w).astype(np.float32) / 255.0

        dx = np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)
        dy = np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)
        strength = 3.2
        nx, ny, nz = -dx * strength, -dy * strength, np.ones_like(height)
        n_len = np.sqrt(nx * nx + ny * ny + nz * nz)
        nrm_rgb = np.stack([
            ((nx / n_len) * 0.5 + 0.5) * 255.0,
            ((ny / n_len) * 0.5 + 0.5) * 255.0,
            ((nz / n_len) * 0.5 + 0.5) * 255.0,
        ], axis=-1)
        _write_ppm(tmp_ppm, nrm_rgb)
        subprocess.run(["magick", str(tmp_ppm), str(out_png)], check=True)
        tmp_pgm.unlink(missing_ok=True)
        tmp_ppm.unlink(missing_ok=True)
        print("  -> Normal map:", out_png.name)


def _save_dsp_ogg(name: str, samples: np.ndarray, sox_fx: list = None, sr: int = 44100) -> None:
    tmp_wav = SFX_DIR / f"_tmp_{name}.wav"
    tmp_sox = SFX_DIR / f"_tmp_{name}_sox.wav"
    out_ogg = SFX_DIR / f"{name}.ogg"

    pcm = np.clip(samples * 32767.0, -32767, 32767).astype(np.int16)
    with wave.open(str(tmp_wav), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(pcm.tobytes())

    src_for_ffmpeg = tmp_wav
    if shutil.which("sox") and sox_fx:
        subprocess.run(["sox", str(tmp_wav), str(tmp_sox), *sox_fx], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        src_for_ffmpeg = tmp_sox

    if shutil.which("ffmpeg"):
        subprocess.run(
            ["ffmpeg", "-y", "-i", str(src_for_ffmpeg), "-ac", "2", "-c:a", "vorbis", "-strict", "-2", "-b:a", "192k", str(out_ogg)],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
    tmp_wav.unlink(missing_ok=True)
    tmp_sox.unlink(missing_ok=True)


def generate_stadium_sfx() -> None:
    sr = 44100
    rng = np.random.default_rng(101)

    # 1. Punchy Soccer Kick
    t_k = np.linspace(0, 0.18, int(sr * 0.18), endpoint=False)
    f_k = 210.0 * np.exp(-22.0 * t_k) + 48.0
    ph_k = np.cumsum(2 * math.pi * f_k / sr)
    sig_k = (np.sin(ph_k) * 0.85 + rng.uniform(-0.35, 0.35, len(t_k)) * np.exp(-35.0 * t_k)) * np.exp(-12.0 * t_k)
    _save_dsp_ogg("sfx_kick", sig_k, ["reverb", "18", "bass", "+3"], sr)

    # 2. Metallic Goalpost Clang
    t_p = np.linspace(0, 0.45, int(sr * 0.45), endpoint=False)
    sig_p = (np.sin(2 * math.pi * 620 * t_p) * 0.5
             + np.sin(2 * math.pi * 1190 * t_p) * 0.35
             + np.sin(2 * math.pi * 1840 * t_p) * 0.25) * np.exp(-8.5 * t_p)
    _save_dsp_ogg("sfx_post", sig_p, ["reverb", "35"], sr)

    # 3. Referee Whistle
    t_w = np.linspace(0, 0.35, int(sr * 0.35), endpoint=False)
    pea = 1.0 + 0.25 * np.sin(2 * math.pi * 38.0 * t_w)
    f_w = 2780.0 + 90.0 * np.sin(2 * math.pi * 38.0 * t_w)
    ph_w = np.cumsum(2 * math.pi * f_w / sr)
    env_w = np.minimum(1.0, t_w / 0.02) * np.exp(-2.5 * np.maximum(0.0, t_w - 0.12))
    _save_dsp_ogg("sfx_whistle", np.sin(ph_w) * pea * env_w * 0.6, ["reverb", "30"], sr)

    # 4. Stadium Goal Horn + Crowd Roar
    t_g = np.linspace(0, 1.35, int(sr * 1.35), endpoint=False)
    horn = (np.sin(2 * math.pi * 220 * t_g) + 0.6 * np.sin(2 * math.pi * 277.18 * t_g) + 0.5 * np.sin(2 * math.pi * 329.63 * t_g)) * 0.4
    crowd = np.convolve(rng.uniform(-1, 1, len(t_g)), np.ones(16) / 16.0, mode="same") * 0.55
    env_g = np.minimum(1.0, t_g / 0.08) * np.exp(-1.4 * np.maximum(0.0, t_g - 0.45))
    _save_dsp_ogg("sfx_goal", (horn + crowd) * env_g, ["reverb", "55"], sr)

    # 5. Sprint Boost Whoosh
    t_b = np.linspace(0, 0.28, int(sr * 0.28), endpoint=False)
    f_b = 180.0 + 620.0 * (t_b / 0.28)
    ph_b = np.cumsum(2 * math.pi * f_b / sr)
    sig_b = (np.sin(ph_b) * 0.5 + rng.uniform(-0.4, 0.4, len(t_b))) * np.sin(math.pi * t_b / 0.28)
    _save_dsp_ogg("sfx_boost", sig_b, ["reverb", "25"], sr)


def generate_blender_models() -> None:
    blender_bin = shutil.which("blender") or ("/Applications/Blender.app/Contents/MacOS/Blender" if os.path.exists("/Applications/Blender.app/Contents/MacOS/Blender") else None)
    script = Path(__file__).resolve().parent / "blender_gen_assets.py"
    if blender_bin and script.exists():
        subprocess.run([blender_bin, "--background", "--python", str(script)], check=True, stdout=subprocess.DEVNULL)


def main() -> None:
    print("[1/3] Generating floor normal maps via ImageMagick + numpy...")
    generate_floor_normal_maps()
    print("[2/3] Generating stadium SFX via DSP + SoX + FFmpeg...")
    generate_stadium_sfx()
    print("[3/3] Generating 3D floodlight_tower.glb via Blender headless...")
    generate_blender_models()
    print("Crazy Cage Football asset pipeline complete!")


if __name__ == "__main__":
    main()
