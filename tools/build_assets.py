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
import struct
import subprocess
import sys
import wave
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parent.parent
TEX_DIR = ROOT / "assets" / "textures"
SFX_DIR = ROOT / "audio" / "sfx"
MUSIC_DIR = ROOT / "audio" / "music"
SFX_DIR.mkdir(parents=True, exist_ok=True)
MUSIC_DIR.mkdir(parents=True, exist_ok=True)

_PKG_ROOT = ROOT.parents[4] / "packages" / "python" / "pypi-agentic-asset-pipeline"
if _PKG_ROOT.is_dir() and str(_PKG_ROOT) not in sys.path:
    sys.path.insert(0, str(_PKG_ROOT))

from agentic_asset_pipeline import generate_normal_map, save_dsp_ogg


def generate_floor_normal_maps() -> None:
    for name in ["pitch_turf.png", "rooftop_court_floor.png", "cyber_grid_floor.png"]:
        src = TEX_DIR / name
        out_png = TEX_DIR / name.replace(".png", "_normal.png")
        if generate_normal_map(src, out_png, strength=3.2, resize="512x512!"):
            print("  -> Normal map:", out_png.name)


def _save_dsp_ogg(name: str, samples: np.ndarray, sox_fx: list = None, sr: int = 44100) -> None:
    save_dsp_ogg(SFX_DIR / f"{name}.ogg", samples, sox_fx, sr)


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


def _vlq(val: int) -> bytes:
    out = [val & 0x7F]
    val >>= 7
    while val:
        out.append((val & 0x7F) | 0x80)
        val >>= 7
    return bytes(reversed(out))


def _render_midi_loop_to_ogg(name: str, bpm: int, bars_count: int, events: list, tpq: int = 480) -> None:
    sf2_candidates = [
        "/System/Library/Components/CoreAudio.component/Contents/Resources/gs_instruments.dls",
        "/opt/homebrew/Cellar/fluid-synth/2.5.4/share/fluid-synth/sf2/VintageDreamsWaves-v2.sf2",
    ]
    sf2 = next((p for p in sf2_candidates if os.path.exists(p)), None)
    if not (shutil.which("fluidsynth") and shutil.which("ffmpeg") and sf2):
        return

    channel_names = {0: "Lead", 1: "Bass", 2: "Chords / Brass", 3: "Strings / Pad", 9: "Drums"}
    meta_events = [e for e in events if e[1] and e[1][0] == 0xFF]
    by_channel: dict[int, list] = {}
    for t, msg in events:
        if msg and msg[0] != 0xFF:
            by_channel.setdefault(msg[0] & 0x0F, []).append((t, msg))

    def _enc(trk_ev: list, tname: str) -> bytes:
        td = bytearray()
        nb = tname.encode("ascii", errors="replace")
        td.extend(_vlq(0) + b"\xFF\x03" + _vlq(len(nb)) + nb)
        lt = 0
        for t, msg in sorted(trk_ev, key=lambda e: e[0]):
            td.extend(_vlq(max(0, t - lt)))
            td.extend(msg)
            lt = t
        td.extend(_vlq(0) + b"\xFF\x2F\x00")
        return b"MTrk" + struct.pack(">I", len(td)) + bytes(td)

    tracks = [_enc(meta_events, "Tempo")]
    for ch in sorted(by_channel.keys()):
        tracks.append(_enc(by_channel[ch], channel_names.get(ch, f"Track {ch + 1}")))
    midi_bytes = b"MThd" + struct.pack(">IHHH", 6, 1, len(tracks), tpq) + b"".join(tracks)

    midi_dir = MUSIC_DIR / "midi"
    midi_dir.mkdir(parents=True, exist_ok=True)
    gdignore = midi_dir / ".gdignore"
    if not gdignore.exists():
        gdignore.write_text("", encoding="utf-8")
    tmp_mid = midi_dir / f"{name}.mid"
    tmp_wav = MUSIC_DIR / f"_tmp_{name}.wav"
    out_ogg = MUSIC_DIR / f"{name}.ogg"
    tmp_mid.write_bytes(midi_bytes)

    subprocess.run(
        ["fluidsynth", "-ni", "-R", "1", "-C", "1", "-g", "1.0", "-F", str(tmp_wav), "-r", "44100", sf2, str(tmp_mid)],
        check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
    )

    # Read WAV & slice exact 2nd loop [loop_frames : 2 * loop_frames]
    data = tmp_wav.read_bytes()
    pos, fmt_tag, channels, sr, bits, pcm_bytes = 12, 1, 2, 44100, 16, b""
    while pos + 8 <= len(data):
        cid = data[pos:pos + 4]
        csz = struct.unpack("<I", data[pos + 4:pos + 8])[0]
        chunk = data[pos + 8:pos + 8 + csz]
        if cid == b"fmt ":
            fmt_tag, channels, sr, _, _, bits = struct.unpack("<HHIIHH", chunk[:16])
        elif cid == b"data":
            pcm_bytes = chunk
        pos += 8 + csz + (csz & 1)

    raw = (np.frombuffer(pcm_bytes, dtype=np.int16).astype(np.float32) / 32767.0).reshape(-1, channels)
    loop_frames = int(round(sr * bars_count * 4 * (60.0 / float(bpm))))
    if len(raw) >= loop_frames * 2:
        raw = raw[loop_frames:loop_frames * 2]
    peak = float(np.max(np.abs(raw)))
    if peak > 1e-4:
        scaled = np.tanh((raw / peak) * 1.3) * 0.88
        out_pcm = np.clip(scaled * 32767.0, -32767, 32767).astype(np.int16)
        with wave.open(str(tmp_wav), "wb") as wf:
            wf.setnchannels(channels)
            wf.setsampwidth(2)
            wf.setframerate(sr)
            wf.writeframes(out_pcm.tobytes())

    subprocess.run(
        ["ffmpeg", "-y", "-i", str(tmp_wav), "-ac", "2", "-c:a", "vorbis", "-strict", "-2", "-b:a", "192k", str(out_ogg)],
        check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
    )
    # Keep .mid for DAW / Logic Pro import
    tmp_wav.unlink(missing_ok=True)
    print("  -> Music:", out_ogg.name)


def _add_note(events: list, ch: int, pitch: int, vel: int, start_tick: int, dur_tick: int) -> None:
    events.append((start_tick, bytes([0x90 | ch, pitch, vel])))
    events.append((start_tick + dur_tick, bytes([0x80 | ch, pitch, 0])))


def generate_arena_soundtracks() -> None:
    tpq = 480
    bar_len = tpq * 4
    s16 = tpq // 4

    # 1. Menu Groove (105 BPM, 4 bars: Laid-back Locker Room Funk)
    ev_menu = [(0, b"\xFF\x51\x03" + struct.pack(">I", int(60_000_000 / 105))[1:]),
               (0, bytes([0xC0, 4])), (0, bytes([0xC1, 33])), (0, bytes([0xC2, 89])),
               (0, bytes([0xB0, 91, 80])), (0, bytes([0xB2, 91, 95])), (0, bytes([0xB9, 91, 45]))]
    menu_chords = [(45, [57, 60, 64, 67]), (41, [53, 57, 60, 64]), (38, [50, 53, 57, 60]), (40, [52, 56, 59, 64])]
    for lp in range(2):
        off = lp * 4 * bar_len
        for bi, (root, chd) in enumerate(menu_chords):
            t0 = off + bi * bar_len
            for p in chd:
                _add_note(ev_menu, 2, p, 58, t0, bar_len - 20)
            for s in [0, 3, 6, 10, 12, 14]:
                _add_note(ev_menu, 1, root + (12 if s in (6, 14) else 0), 102, t0 + s * s16, s16 * 2)
            for s in [0, 6, 10]:
                for p in chd:
                    _add_note(ev_menu, 0, p + 12, 82, t0 + s * s16, s16 * 2)
            for s in range(16):
                if s in (0, 6, 10):
                    _add_note(ev_menu, 9, 36, 112, t0 + s * s16, s16)
                if s in (4, 12):
                    _add_note(ev_menu, 9, 38, 105, t0 + s * s16, s16)
                _add_note(ev_menu, 9, 42, 70 if s % 2 == 0 else 48, t0 + s * s16, s16 // 2)
    _render_midi_loop_to_ogg("music_menu_custom", 105, 4, ev_menu, tpq)

    # 2. Industrial Cage (128 BPM, 8 bars: Big-Beat Stadium Electro-Rock)
    ev_ind = [(0, b"\xFF\x51\x03" + struct.pack(">I", int(60_000_000 / 128))[1:]),
              (0, bytes([0xC0, 62])), (0, bytes([0xC1, 30])), (0, bytes([0xC2, 81])),
              (0, bytes([0xB0, 91, 85])), (0, bytes([0xB2, 91, 75])), (0, bytes([0xB9, 91, 60]))]
    ind_bars = [40, 40, 43, 45, 40, 40, 47, 45]  # E-G-A power riff
    for lp in range(2):
        off = lp * 8 * bar_len
        for bi, root in enumerate(ind_bars):
            t0 = off + bi * bar_len
            for s in range(16):
                st = t0 + s * s16
                if s % 2 == 0:
                    p = root + (12 if s in (6, 14) else 0)
                    _add_note(ev_ind, 1, p, 112 if s % 4 == 0 else 88, st, s16)
                if s % 4 == 0:
                    _add_note(ev_ind, 9, 36, 120, st, s16 * 2)
                if s in (4, 12):
                    _add_note(ev_ind, 9, 38, 118, st, s16 * 2)
                _add_note(ev_ind, 9, 46 if s % 4 == 2 else 42, 85, st, s16 // 2)
            # Stadium Brass Stabs on beat 1 and 2.5
            for s in [0, 6, 12]:
                for iv in [0, 7, 12]:
                    _add_note(ev_ind, 0, root + 12 + iv, 102, t0 + s * s16, s16 * 2)
            if bi % 4 == 0:
                _add_note(ev_ind, 9, 49, 110, t0, tpq * 2)
            # Lead riff
            for s, note in [(0, root + 24), (3, root + 27), (6, root + 31), (10, root + 29), (12, root + 27)]:
                _add_note(ev_ind, 2, note, 100, t0 + s * s16, s16 * 3 - 20)
    _render_midi_loop_to_ogg("music_industrial", 128, 8, ev_ind, tpq)

    # 3. Sunny Rooftop (118 BPM, 8 bars: Street-Funk / Samba Groove)
    ev_sun = [(0, b"\xFF\x51\x03" + struct.pack(">I", int(60_000_000 / 118))[1:]),
              (0, bytes([0xC0, 12])), (0, bytes([0xC1, 36])), (0, bytes([0xC2, 61])),
              (0, bytes([0xB0, 91, 75])), (0, bytes([0xB2, 91, 80])), (0, bytes([0xB9, 91, 50]))]
    sun_bars = [(48, [60, 64, 67, 71]), (45, [57, 60, 64, 67]), (41, [53, 57, 60, 64]), (43, [55, 59, 62, 67])] * 2
    for lp in range(2):
        off = lp * 8 * bar_len
        for bi, (root, chd) in enumerate(sun_bars):
            t0 = off + bi * bar_len
            for s in [0, 3, 6, 8, 11, 14]:
                _add_note(ev_sun, 1, root + (12 if s in (6, 14) else 0), 108, t0 + s * s16, s16 * 2)
            for s in [0, 3, 6, 10, 12]:
                p = chd[s % len(chd)] + 12
                _add_note(ev_sun, 0, p, 98, t0 + s * s16, s16 * 2)
            for s in [0, 6, 12]:
                for p in chd:
                    _add_note(ev_sun, 2, p, 78, t0 + s * s16, s16 * 2)
            for s in range(16):
                st = t0 + s * s16
                if s in (0, 6, 8, 14):
                    _add_note(ev_sun, 9, 36, 115, st, s16)
                if s in (4, 12):
                    _add_note(ev_sun, 9, 38, 108, st, s16)
                _add_note(ev_sun, 9, 70, 72, st, s16 // 2)  # Maracas
                if s % 4 == 0:
                    _add_note(ev_sun, 9, 56, 88, st, s16)  # Cowbell
                if s % 4 in (1, 3):
                    _add_note(ev_sun, 9, 63 if s % 4 == 1 else 64, 85, st, s16)  # Congas
    _render_midi_loop_to_ogg("music_sunny_rooftop", 118, 8, ev_sun, tpq)

    # 4. Cyber Neon (126 BPM, 8 bars: Synthwave / Outrun)
    ev_cyb = [(0, b"\xFF\x51\x03" + struct.pack(">I", int(60_000_000 / 126))[1:]),
              (0, bytes([0xC0, 81])), (0, bytes([0xC1, 38])), (0, bytes([0xC2, 89])), (0, bytes([0xC3, 90])),
              (0, bytes([0xB0, 91, 95])), (0, bytes([0xB2, 91, 110])), (0, bytes([0xB3, 91, 85])), (0, bytes([0xB9, 91, 55]))]
    cyb_bars = [(45, [57, 60, 64, 67]), (41, [53, 57, 60, 64]), (36, [48, 52, 55, 59]), (43, [55, 59, 62, 67])] * 2
    for lp in range(2):
        off = lp * 8 * bar_len
        for bi, (root, chd) in enumerate(cyb_bars):
            t0 = off + bi * bar_len
            for p in chd:
                _add_note(ev_cyb, 2, p, 68, t0, bar_len - 20)
            for s in range(16):
                st = t0 + s * s16
                _add_note(ev_cyb, 1, root + (12 if s % 4 == 2 else 0), 108 if s % 4 == 0 else 82, st, s16 - 15)
                _add_note(ev_cyb, 3, chd[s % len(chd)] + 12, 72 if s % 2 == 0 else 56, st, s16 - 10)
                if s % 4 == 0:
                    _add_note(ev_cyb, 9, 36, 118, st, s16 * 2)
                if s in (4, 12):
                    _add_note(ev_cyb, 9, 38, 114, st, s16 * 2)
                _add_note(ev_cyb, 9, 46 if s % 4 == 2 else 42, 76, st, s16 // 2)
            for s, p, d in [(0, chd[0] + 12, 3), (3, chd[1] + 12, 3), (6, chd[2] + 12, 6), (12, chd[3] + 12, 4)]:
                _add_note(ev_cyb, 0, p, 110, t0 + s * s16, d * s16 - 20)
    _render_midi_loop_to_ogg("music_cyber_neon", 126, 8, ev_cyb, tpq)

    # 5. Jamaican Yard Theme: "Kingston Reggae" (108 BPM, 4 bars, C Major)
    ev_yard = [
        (0, b"\xFF\x51\x03" + struct.pack(">I", int(60_000_000 / 108))[1:]),
        (0, bytes([0xC0, 114])), (0, bytes([0xC1, 33])), (0, bytes([0xC2, 16])),  # Steel Drums, Bass, Drawbar Organ
        (0, bytes([0xB0, 91, 85])), (0, bytes([0xB2, 91, 75])), (0, bytes([0xB9, 91, 55])),
    ]
    yard_bars = [(36, [48, 52, 55]), (43, [55, 59, 62]), (45, [57, 60, 64]), (41, [53, 57, 60])]
    yard_mel = [(0, 0, 2), (3, 2, 2), (6, 1, 2), (8, 2, 3), (12, 1, 2), (14, 0, 2)]
    for lp in range(2):
        off = lp * 4 * bar_len
        for bi, (root, chd) in enumerate(yard_bars):
            t0 = off + bi * bar_len
            for s in [0, 3, 8, 10, 14]:
                _add_note(ev_yard, 1, root, 114, t0 + s * s16, s16 * 2 - 10)
            for s in [2, 6, 10, 14]:
                for p in chd:
                    _add_note(ev_yard, 2, p + 12, 82, t0 + s * s16, s16)
            for s, idx, d in yard_mel:
                _add_note(ev_yard, 0, chd[idx] + 24, 106, t0 + s * s16, d * s16 - 12)
            for s in range(16):
                st = t0 + s * s16
                if s in (0, 8):
                    _add_note(ev_yard, 9, 36, 118, st, s16 * 2)
                if s == 8:
                    _add_note(ev_yard, 9, 37, 106, st, s16 * 2)
                if s % 2 == 0:
                    _add_note(ev_yard, 9, 42, 74 if s % 4 == 0 else 58, st, s16)
    _render_midi_loop_to_ogg("music_jamaican_yard", 108, 4, ev_yard, tpq)


def main() -> None:
    print("[1/4] Generating floor normal maps via ImageMagick + numpy...")
    generate_floor_normal_maps()
    print("[2/4] Generating stadium SFX via DSP + SoX + FFmpeg...")
    generate_stadium_sfx()
    print("[3/4] Generating 3D floodlight_tower.glb via Blender headless...")
    generate_blender_models()
    print("[4/4] Generating 4 custom arena soundtracks via FluidSynth + FFmpeg...")
    generate_arena_soundtracks()
    print("Crazy Cage Football asset pipeline complete!")


if __name__ == "__main__":
    main()
