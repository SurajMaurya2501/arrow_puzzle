#!/usr/bin/env python3
"""Generate clean, punchy 44100 Hz 16-bit mono WAV SFX for ArrowFlow.

Uses only the Python standard library (no external pip installs required).
All clips have zero leading silence and soft-normalized peak levels.
"""

from __future__ import annotations

import math
import os
import random
import struct
import wave
from pathlib import Path

SAMPLE_RATE = 44100
MAX_INT16 = 32767


def write_wav(path: Path, samples: list[float], peak_level: float = 0.88) -> None:
    """Normalize samples to peak_level and write as 44.1 kHz 16-bit mono WAV."""
    if not samples:
        raise ValueError(f"Cannot write empty audio buffer to {path}")

    peak = max(abs(s) for s in samples)
    scale = (peak_level / peak) if peak > 1e-9 else 0.0

    path.parent.mkdir(parents=True, exist_ok=True)
    frames = bytearray(len(samples) * 2)
    for i, s in enumerate(samples):
        val = max(-1.0, min(1.0, s * scale))
        struct.pack_into("<h", frames, i * 2, int(round(val * MAX_INT16)))

    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        wf.writeframes(frames)


def generate_escape_whoosh(rng: random.Random) -> list[float]:
    """~180 ms crisp short air swipe / whoosh using sweeping band-pass noise."""
    duration_s = 0.180
    n_samples = int(SAMPLE_RATE * duration_s)
    attack_s = 0.015
    decay_s = 0.165

    # One-pole low-pass and high-pass state for sweeping band-pass filtering.
    lp_state = 0.0
    hp_state = 0.0
    prev_x = 0.0

    # Short moving-average buffer for smooth, airy texture.
    ma_buf = [0.0] * 4
    ma_idx = 0

    samples: list[float] = []
    for i in range(n_samples):
        t = i / SAMPLE_RATE
        u = i / max(1, n_samples - 1)

        # Raw white noise source (immediate non-zero energy at sample 0).
        noise = rng.uniform(-1.0, 1.0)

        # Moving average smoothing to soften harsh high-end hiss.
        ma_buf[ma_idx] = noise
        ma_idx = (ma_idx + 1) % len(ma_buf)
        smooth_noise = sum(ma_buf) / len(ma_buf)

        # Sweep center cutoff upward then tuck down cleanly for a tight swipe.
        sweep_curve = math.sin(math.pi * min(1.0, u * 1.08))
        lp_cutoff = 900.0 + 3600.0 * (sweep_curve ** 0.75)
        hp_cutoff = 260.0 + 1100.0 * (u ** 0.85)

        lp_alpha = 1.0 - math.exp(-2.0 * math.pi * lp_cutoff / SAMPLE_RATE)
        hp_alpha = math.exp(-2.0 * math.pi * hp_cutoff / SAMPLE_RATE)

        lp_state += lp_alpha * (smooth_noise - lp_state)
        hp_state = hp_alpha * (hp_state + lp_state - prev_x)
        prev_x = lp_state

        # Subtle airy resonance body.
        band = hp_state

        # Snappy exponential attack (~15 ms) + smooth decay (~165 ms).
        if t < attack_s:
            # Start slightly above 0 for zero leading silence while avoiding hard click.
            env = 0.12 + 0.88 * (1.0 - math.exp(-t / (attack_s * 0.30)))
        else:
            dt = t - attack_s
            decay_progress = dt / decay_s
            env = math.exp(-decay_progress * 4.2) * (1.0 - (decay_progress ** 3))
            env = max(0.0, env)

        # Tiny 4 ms safety taper at the very end so clip stops cleanly.
        tail_samples = int(0.004 * SAMPLE_RATE)
        if i >= n_samples - tail_samples:
            env *= (n_samples - 1 - i) / max(1, tail_samples)

        samples.append(band * env)

    return samples


def generate_escape_zip(rng: random.Random) -> list[float]:
    """~220 ms rising slide-whistle / fast zip (~380 Hz -> 1450 Hz)."""
    duration_s = 0.220
    n_samples = int(SAMPLE_RATE * duration_s)
    f_start = 380.0
    f_end = 1450.0
    fade_in_s = 0.010
    fade_out_s = 0.040

    phase = 0.0
    lp_noise = 0.0
    hp_noise = 0.0
    prev_lp = 0.0

    samples: list[float] = []
    for i in range(n_samples):
        t = i / SAMPLE_RATE
        u = i / max(1, n_samples - 1)

        # Exponential/cubic upward pitch curve for a crisp, fast zip.
        curve = 0.65 * (u ** 1.45) + 0.35 * (u ** 2.6)
        freq = f_start * ((f_end / f_start) ** curve)
        phase += 2.0 * math.pi * freq / SAMPLE_RATE

        # Blend pure sine with a touch of soft triangle harmonic for warmth.
        sine = math.sin(phase)
        tri = (2.0 / math.pi) * math.asin(sine)
        tone = 0.80 * sine + 0.20 * tri

        # Faint breathy noise tail rising with the whistle.
        noise = rng.uniform(-1.0, 1.0)
        lp_alpha = 1.0 - math.exp(-2.0 * math.pi * (1600.0 + 2600.0 * u) / SAMPLE_RATE)
        hp_alpha = math.exp(-2.0 * math.pi * 1100.0 / SAMPLE_RATE)
        lp_noise += lp_alpha * (noise - lp_noise)
        hp_noise = hp_alpha * (hp_noise + lp_noise - prev_lp)
        prev_lp = lp_noise
        breath = hp_noise * (0.04 + 0.09 * u)

        # Crisp 10 ms fade-in and clean 40 ms fade-out (zero leading silence).
        if t < fade_in_s:
            env = 0.08 + 0.92 * (t / fade_in_s)
        elif t > duration_s - fade_out_s:
            rem = (duration_s - t) / fade_out_s
            env = max(0.0, rem) ** 1.4
        else:
            env = 0.92 + 0.08 * math.sin(math.pi * u)

        samples.append((tone + breath) * env)

    return samples


def generate_escape_snap(rng: random.Random) -> list[float]:
    """~280 ms two-stage rising zip (0-180 ms) + crisp snap/pop (180-280 ms)."""
    duration_s = 0.280
    stage1_s = 0.180
    n_samples = int(SAMPLE_RATE * duration_s)

    f_start = 350.0
    f_end = 1200.0
    fade_in_s = 0.010

    phase_zip = 0.0
    phase_click = 0.0
    hp_snap = 0.0
    prev_noise = 0.0
    lp_snap = 0.0

    samples: list[float] = []
    for i in range(n_samples):
        t = i / SAMPLE_RATE
        out = 0.0

        # Stage 1 (0 - 180 ms): fast upward pitch sweep + faint breath.
        if t <= stage1_s:
            u = t / stage1_s
            curve = 0.60 * (u ** 1.4) + 0.40 * (u ** 2.4)
            freq = f_start * ((f_end / f_start) ** curve)
            phase_zip += 2.0 * math.pi * freq / SAMPLE_RATE

            sine = math.sin(phase_zip)
            tri = (2.0 / math.pi) * math.asin(sine)
            tone = 0.78 * sine + 0.22 * tri

            if t < fade_in_s:
                env = 0.10 + 0.90 * (t / fade_in_s)
            elif t > stage1_s - 0.016:
                # Slight tuck into the snap transient for punchy contrast.
                rem = (stage1_s - t) / 0.016
                env = 0.45 + 0.55 * max(0.0, rem)
            else:
                env = 0.85 + 0.15 * u

            out += tone * env * 0.72

        # Stage 2 (180 - 280 ms): sharp percussive snap/pop burst + transient click.
        if t >= stage1_s:
            st = t - stage1_s

            # High-frequency filtered noise burst (~25 ms fast decay).
            noise = rng.uniform(-1.0, 1.0)
            lp_alpha = 1.0 - math.exp(-2.0 * math.pi * 6200.0 / SAMPLE_RATE)
            hp_alpha = math.exp(-2.0 * math.pi * 1950.0 / SAMPLE_RATE)
            lp_snap += lp_alpha * (noise - lp_snap)
            hp_snap = hp_alpha * (hp_snap + lp_snap - prev_noise)
            prev_noise = lp_snap
            noise_env = math.exp(-st / 0.010) * (1.0 if st < 0.055 else max(0.0, 1.0 - (st - 0.055) / 0.045))

            # Crisp transient click dropping 1800 Hz -> 600 Hz over ~30 ms.
            click_u = min(1.0, st / 0.030)
            click_freq = 1800.0 * ((600.0 / 1800.0) ** click_u)
            phase_click += 2.0 * math.pi * click_freq / SAMPLE_RATE
            click_env = math.exp(-st / 0.011)

            # Tiny harmonic snap ring tail fading cleanly before 280 ms.
            snap_tail_env = math.exp(-st / 0.028)
            snap_body = math.sin(phase_click) * (0.75 * click_env + 0.25 * snap_tail_env)

            out += hp_snap * noise_env * 0.85 + snap_body * 0.90

        # Smooth 5 ms end taper to guarantee zero click.
        tail_samples = int(0.005 * SAMPLE_RATE)
        if i >= n_samples - tail_samples:
            out *= (n_samples - 1 - i) / max(1, tail_samples)

        samples.append(out)

    return samples


def generate_mirror_ting() -> list[float]:
    """~140 ms crisp high glassy sine chime (~1850 Hz + faint harmonic overtone)."""
    duration_s = 0.140
    n_samples = int(SAMPLE_RATE * duration_s)
    f_fund = 1850.0
    f_harm = 1850.0 * 2.756  # Glassy inharmonic overtone.

    samples: list[float] = []
    for i in range(n_samples):
        t = i / SAMPLE_RATE

        # Instant crisp attack (tiny 1.5 ms ramp) with glassy fast decay.
        attack = 0.20 + 0.80 * min(1.0, t / 0.0015)
        env_fund = math.exp(-t / 0.038)
        env_harm = math.exp(-t / 0.016)

        sig = (
            0.84 * math.sin(2.0 * math.pi * f_fund * t) * env_fund
            + 0.16 * math.sin(2.0 * math.pi * f_harm * t) * env_harm
        ) * attack

        # Smooth 6 ms end taper.
        tail_samples = int(0.006 * SAMPLE_RATE)
        if i >= n_samples - tail_samples:
            sig *= (n_samples - 1 - i) / max(1, tail_samples)

        samples.append(sig)

    return samples


def generate_escape_rocket(rng: random.Random) -> list[float]:
    """~420 ms sleek mini-rocket launch: sub-thump + thruster whoosh + whine."""
    duration_s = 0.420
    n_samples = int(SAMPLE_RATE * duration_s)

    # Layer 1: Ignition sub-thump (0 - 90 ms): 160 Hz -> 55 Hz.
    phase_sub = 0.0
    # Layer 2: Multi-pole LP + sweeping BP noise + simple pink-ish integrator.
    pink_b0 = 0.0
    pink_b1 = 0.0
    pink_b2 = 0.0
    lp1 = 0.0
    lp2 = 0.0
    hp = 0.0
    prev_lp2 = 0.0
    ma_buf = [0.0] * 3
    ma_idx = 0
    # Layer 3: Subtle airy lift-off whine (40 - 360 ms): 320 Hz -> 1100 Hz.
    phase_whine = 0.0

    samples: list[float] = []
    for i in range(n_samples):
        t = i / SAMPLE_RATE
        out = 0.0

        # 1) Ignition Sub-Thump (0 - 90 ms) — immediate energy at sample 0.
        if t <= 0.095:
            su = min(1.0, t / 0.090)
            sub_freq = 160.0 * ((55.0 / 160.0) ** (su ** 0.72))
            phase_sub += 2.0 * math.pi * sub_freq / SAMPLE_RATE
            sub_attack = 0.25 + 0.75 * min(1.0, t / 0.004)
            sub_env = math.exp(-t / 0.026) * sub_attack
            out += math.sin(phase_sub) * sub_env * 0.95

        # 2) Rising Thruster Whoosh (20 - 420 ms).
        if t >= 0.020:
            wt = t - 0.020
            wu = min(1.0, wt / 0.400)

            white = rng.uniform(-1.0, 1.0)
            # Lightweight 3-pole pink-ish noise shaping for warm thruster body.
            pink_b0 = 0.997 * pink_b0 + white * 0.029
            pink_b1 = 0.985 * pink_b1 + white * 0.032
            pink_b2 = 0.950 * pink_b2 + white * 0.048
            pink = (pink_b0 + pink_b1 + pink_b2 + white * 0.18) * 1.45

            # Moving-average softener.
            ma_buf[ma_idx] = pink
            ma_idx = (ma_idx + 1) % len(ma_buf)
            smooth = sum(ma_buf) / len(ma_buf)

            # Brightness rises rapidly as rocket accelerates upward.
            lp_cutoff = 520.0 + 4800.0 * (wu ** 1.15)
            hp_cutoff = 140.0 + 1350.0 * (wu ** 1.35)
            lp_alpha = 1.0 - math.exp(-2.0 * math.pi * lp_cutoff / SAMPLE_RATE)
            hp_alpha = math.exp(-2.0 * math.pi * hp_cutoff / SAMPLE_RATE)

            lp1 += lp_alpha * (smooth - lp1)
            lp2 += lp_alpha * (lp1 - lp2)
            hp = hp_alpha * (hp + lp2 - prev_lp2)
            prev_lp2 = lp2

            # Fast ignition swell, smooth fade-out over the last ~120 ms.
            if wt < 0.055:
                w_env = (wt / 0.055) ** 0.75
            elif t > duration_s - 0.120:
                rem = (duration_s - t) / 0.120
                w_env = max(0.0, rem) ** 1.65
            else:
                w_env = 0.92 + 0.08 * math.sin(math.pi * wu)

            out += hp * w_env * 1.05

        # 3) Subtle High-Pitch Whine / Doppler Tail (40 - 360 ms, ~15-20% mix).
        if 0.040 <= t <= 0.360:
            tu = (t - 0.040) / 0.320
            w_freq = 320.0 * ((1100.0 / 320.0) ** (tu ** 1.2))
            phase_whine += 2.0 * math.pi * w_freq / SAMPLE_RATE

            sine = math.sin(phase_whine)
            tri = (2.0 / math.pi) * math.asin(sine)
            whine = 0.65 * sine + 0.35 * tri

            if tu < 0.18:
                t_env = tu / 0.18
            elif tu > 0.62:
                t_env = max(0.0, (1.0 - tu) / 0.38) ** 1.4
            else:
                t_env = 1.0

            out += whine * t_env * 0.17

        # Gentle soft-clip saturation for punchy, cohesive warmth.
        out = math.tanh(out * 1.15)

        # Tiny 6 ms end taper to guarantee zero click.
        tail_samples = int(0.006 * SAMPLE_RATE)
        if i >= n_samples - tail_samples:
            out *= (n_samples - 1 - i) / max(1, tail_samples)

        samples.append(out)

    return samples


def generate_cartoon_boing_pop() -> list[float]:
    """~220 ms bouncy cartoon 'boing-pop!' with elastic pitch wobble + bubble pop."""
    duration_s = 0.220
    n_samples = int(SAMPLE_RATE * duration_s)
    phase = 0.0
    phase_pop = 0.0

    samples: list[float] = []
    for i in range(n_samples):
        t = i / SAMPLE_RATE
        u = i / max(1, n_samples - 1)

        # Elastic upward boing with playful vibrato wobble.
        base_f = 260.0 + 360.0 * (u ** 0.72)
        wobble = 65.0 * math.sin(2.0 * math.pi * 24.0 * t) * math.exp(-t / 0.11)
        freq = max(120.0, base_f + wobble)
        phase += 2.0 * math.pi * freq / SAMPLE_RATE

        # Warm cartoon tone (sine + soft 2nd harmonic).
        env = (0.20 + 0.80 * min(1.0, t / 0.005)) * math.exp(-t / 0.11)
        out = (0.78 * math.sin(phase) + 0.22 * math.sin(2.0 * phase)) * env

        # Playful crisp bubble-pop transient around 145 ms.
        if t >= 0.145:
            pt = t - 0.145
            pop_u = min(1.0, pt / 0.032)
            pop_f = 520.0 * ((1480.0 / 520.0) ** (pop_u ** 0.65))
            phase_pop += 2.0 * math.pi * pop_f / SAMPLE_RATE
            pop_env = math.exp(-pt / 0.012)
            out += math.sin(phase_pop) * pop_env * 0.75

        tail_samples = int(0.006 * SAMPLE_RATE)
        if i >= n_samples - tail_samples:
            out *= (n_samples - 1 - i) / max(1, tail_samples)

        samples.append(math.tanh(out * 1.15))

    return samples


def generate_cartoon_zip_zing() -> list[float]:
    """~240 ms classic animated slide-whistle 'zoop!' (tiny dip then fast rise)."""
    duration_s = 0.240
    n_samples = int(SAMPLE_RATE * duration_s)
    phase = 0.0

    samples: list[float] = []
    for i in range(n_samples):
        t = i / SAMPLE_RATE
        u = i / max(1, n_samples - 1)

        # Classic anticipation dip (0 - 35 ms) then snappy upward zoop!
        if u < 0.16:
            du = u / 0.16
            freq = 390.0 - 110.0 * math.sin(math.pi * du)
        else:
            zu = (u - 0.16) / 0.84
            freq = 310.0 * ((1920.0 / 310.0) ** (zu ** 1.35))

        phase += 2.0 * math.pi * freq / SAMPLE_RATE
        sine = math.sin(phase)
        tri = (2.0 / math.pi) * math.asin(sine)
        tone = 0.84 * sine + 0.16 * tri

        # Smooth playful bell-like envelope with immediate non-zero start.
        if t < 0.006:
            env = 0.18 + 0.82 * (t / 0.006)
        elif u > 0.76:
            env = max(0.0, (1.0 - u) / 0.24) ** 1.45
        else:
            env = 0.90 + 0.10 * math.sin(math.pi * u)

        out = tone * env
        tail_samples = int(0.006 * SAMPLE_RATE)
        if i >= n_samples - tail_samples:
            out *= (n_samples - 1 - i) / max(1, tail_samples)

        samples.append(out)

    return samples


def generate_cartoon_plop_shoot() -> list[float]:
    """~200 ms hollow cork-pop 'plop!' + bright upward cartoon 'pew!'."""
    duration_s = 0.200
    n_samples = int(SAMPLE_RATE * duration_s)
    phase_pop = 0.0
    phase_pew = 0.0

    samples: list[float] = []
    for i in range(n_samples):
        t = i / SAMPLE_RATE
        out = 0.0

        # Stage 1: Cork/mouth pop (0 - 45 ms), hollow upward pitch jump.
        if t <= 0.050:
            pu = min(1.0, t / 0.036)
            pop_f = 190.0 * ((760.0 / 190.0) ** (pu ** 0.55))
            phase_pop += 2.0 * math.pi * pop_f / SAMPLE_RATE
            pop_env = (0.30 + 0.70 * min(1.0, t / 0.002)) * math.exp(-t / 0.015)
            out += math.sin(phase_pop) * pop_env * 0.92

        # Stage 2: Bright playful upward 'pew!' glide (28 - 200 ms).
        if t >= 0.028:
            pt = t - 0.028
            pu = min(1.0, pt / 0.172)
            pew_f = 540.0 * ((1680.0 / 540.0) ** (pu ** 0.85))
            phase_pew += 2.0 * math.pi * pew_f / SAMPLE_RATE
            pew_attack = min(1.0, pt / 0.008)
            pew_env = pew_attack * (1.0 - pu ** 1.8) * math.exp(-pt / 0.13)
            out += (0.76 * math.sin(phase_pew) + 0.24 * math.sin(2.0 * phase_pew)) * pew_env * 0.78

        tail_samples = int(0.006 * SAMPLE_RATE)
        if i >= n_samples - tail_samples:
            out *= (n_samples - 1 - i) / max(1, tail_samples)

        samples.append(math.tanh(out * 1.15))

    return samples


def generate_cartoon_twang_fly() -> list[float]:
    """~260 ms bouncy arrow bowstring 'twang!' morphing into a playful fly-away zip."""
    duration_s = 0.260
    n_samples = int(SAMPLE_RATE * duration_s)
    phase_twang = 0.0
    phase_zip = 0.0

    samples: list[float] = []
    for i in range(n_samples):
        t = i / SAMPLE_RATE
        u = i / max(1, n_samples - 1)
        out = 0.0

        # Plucked rubbery twang (0 - 170 ms) with bright harmonics + wobble.
        if t <= 0.180:
            tu = t / 0.180
            twang_f = 240.0 + 42.0 * math.sin(2.0 * math.pi * 28.0 * t) * math.exp(-t / 0.08)
            twang_f += 130.0 * (tu ** 1.2)
            phase_twang += 2.0 * math.pi * twang_f / SAMPLE_RATE
            tw_env = (0.35 + 0.65 * min(1.0, t / 0.003)) * math.exp(-t / 0.068)
            twang = (
                0.62 * math.sin(phase_twang)
                + 0.26 * math.sin(2.0 * phase_twang) * math.exp(-t / 0.04)
                + 0.12 * math.sin(3.0 * phase_twang) * math.exp(-t / 0.025)
            )
            out += twang * tw_env * 0.90

        # Light airy upward fly-away tail (55 - 260 ms).
        if t >= 0.055:
            zt = t - 0.055
            zu = min(1.0, zt / 0.205)
            zip_f = 480.0 * ((1750.0 / 480.0) ** (zu ** 1.25))
            phase_zip += 2.0 * math.pi * zip_f / SAMPLE_RATE
            z_env = min(1.0, zt / 0.018) * ((1.0 - zu) ** 1.25)
            out += math.sin(phase_zip) * z_env * 0.56

        tail_samples = int(0.006 * SAMPLE_RATE)
        if i >= n_samples - tail_samples:
            out *= (n_samples - 1 - i) / max(1, tail_samples)

        samples.append(math.tanh(out * 1.12))

    return samples


def generate_escape_swoosh_flick(rng: random.Random) -> list[float]:
    """~210 ms snappy card/arrow flick transient + accelerating air exit swoosh."""
    duration_s = 0.210
    n_samples = int(SAMPLE_RATE * duration_s)
    lp_state = 0.0
    hp_state = 0.0
    prev_lp = 0.0
    phase_flick = 0.0

    samples: list[float] = []
    for i in range(n_samples):
        t = i / SAMPLE_RATE
        u = i / max(1, n_samples - 1)
        out = 0.0

        # Crisp tactile flick transient (0 - 28 ms).
        if t <= 0.032:
            fu = min(1.0, t / 0.024)
            f_freq = 1450.0 * ((520.0 / 1450.0) ** fu)
            phase_flick += 2.0 * math.pi * f_freq / SAMPLE_RATE
            f_env = math.exp(-t / 0.008)
            out += math.sin(phase_flick) * f_env * 0.72

        # Accelerating silky air exit swoosh (0 - 210 ms).
        noise = rng.uniform(-1.0, 1.0)
        lp_cutoff = 1100.0 + 5200.0 * (u ** 0.9)
        hp_cutoff = 420.0 + 2200.0 * (u ** 1.35)
        lp_alpha = 1.0 - math.exp(-2.0 * math.pi * lp_cutoff / SAMPLE_RATE)
        hp_alpha = math.exp(-2.0 * math.pi * hp_cutoff / SAMPLE_RATE)
        lp_state += lp_alpha * (noise - lp_state)
        hp_state = hp_alpha * (hp_state + lp_state - prev_lp)
        prev_lp = lp_state

        s_env = (0.18 + 0.82 * math.sin(math.pi * min(1.0, u * 1.05))) * ((1.0 - u) ** 0.7)
        out += hp_state * s_env * 1.25

        tail_samples = int(0.005 * SAMPLE_RATE)
        if i >= n_samples - tail_samples:
            out *= (n_samples - 1 - i) / max(1, tail_samples)

        samples.append(math.tanh(out * 1.1))

    return samples


def generate_escape_bubble_bloop() -> list[float]:
    """~190 ms playful double bubble 'bloop-bloop!' ascending off-screen."""
    duration_s = 0.190
    n_samples = int(SAMPLE_RATE * duration_s)
    phase1 = 0.0
    phase2 = 0.0

    samples: list[float] = []
    for i in range(n_samples):
        t = i / SAMPLE_RATE
        out = 0.0

        # Bubble 1 (0 - 80 ms): 340 Hz -> 920 Hz.
        if t <= 0.085:
            u1 = min(1.0, t / 0.068)
            f1 = 340.0 * ((920.0 / 340.0) ** (u1 ** 0.62))
            phase1 += 2.0 * math.pi * f1 / SAMPLE_RATE
            e1 = (0.25 + 0.75 * min(1.0, t / 0.004)) * math.exp(-t / 0.028)
            out += math.sin(phase1) * e1 * 0.85

        # Bubble 2 (55 - 190 ms): 520 Hz -> 1480 Hz.
        if t >= 0.055:
            t2 = t - 0.055
            u2 = min(1.0, t2 / 0.095)
            f2 = 520.0 * ((1480.0 / 520.0) ** (u2 ** 0.58))
            phase2 += 2.0 * math.pi * f2 / SAMPLE_RATE
            e2 = (0.15 + 0.85 * min(1.0, t2 / 0.005)) * math.exp(-t2 / 0.036)
            out += (0.85 * math.sin(phase2) + 0.15 * math.sin(2.0 * phase2)) * e2 * 0.90

        tail_samples = int(0.006 * SAMPLE_RATE)
        if i >= n_samples - tail_samples:
            out *= (n_samples - 1 - i) / max(1, tail_samples)

        samples.append(math.tanh(out * 1.12))

    return samples


def generate_escape_laser_zoop() -> list[float]:
    """~200 ms soft retro arcade 'zoop!' with warm FM shimmer tail."""
    duration_s = 0.200
    n_samples = int(SAMPLE_RATE * duration_s)
    phase = 0.0
    mod_phase = 0.0

    samples: list[float] = []
    for i in range(n_samples):
        t = i / SAMPLE_RATE
        u = i / max(1, n_samples - 1)

        carrier_f = 420.0 * ((1750.0 / 420.0) ** (u ** 1.15))
        mod_phase += 2.0 * math.pi * (carrier_f * 2.0) / SAMPLE_RATE
        mod_index = 0.55 * math.exp(-t / 0.065)

        phase += 2.0 * math.pi * carrier_f / SAMPLE_RATE
        sig = math.sin(phase + mod_index * math.sin(mod_phase))

        if t < 0.006:
            env = 0.22 + 0.78 * (t / 0.006)
        else:
            env = math.exp(-t / 0.095) * (1.0 - (u ** 2.6))

        out = sig * max(0.0, env)
        tail_samples = int(0.006 * SAMPLE_RATE)
        if i >= n_samples - tail_samples:
            out *= (n_samples - 1 - i) / max(1, tail_samples)

        samples.append(out)

    return samples


def generate_escape_whistle_bye(rng: random.Random) -> list[float]:
    """~270 ms cute departing whistle ('wheee!') with gentle Doppler drop & breeze."""
    duration_s = 0.270
    n_samples = int(SAMPLE_RATE * duration_s)
    phase = 0.0
    lp = 0.0
    hp = 0.0
    prev_lp = 0.0

    samples: list[float] = []
    for i in range(n_samples):
        t = i / SAMPLE_RATE
        u = i / max(1, n_samples - 1)

        # Rise playfully 660 -> 1520 Hz, then gently bend down to ~1180 Hz exiting frame.
        if u < 0.62:
            ru = u / 0.62
            freq = 660.0 * ((1520.0 / 660.0) ** (ru ** 1.1))
        else:
            du = (u - 0.62) / 0.38
            freq = 1520.0 * ((1180.0 / 1520.0) ** (du ** 1.3))

        phase += 2.0 * math.pi * freq / SAMPLE_RATE
        tone = math.sin(phase)

        # Whisper-light breeze tail so it feels airy leaving the frame.
        noise = rng.uniform(-1.0, 1.0)
        lp_alpha = 1.0 - math.exp(-2.0 * math.pi * 3200.0 / SAMPLE_RATE)
        hp_alpha = math.exp(-2.0 * math.pi * 1200.0 / SAMPLE_RATE)
        lp += lp_alpha * (noise - lp)
        hp = hp_alpha * (hp + lp - prev_lp)
        prev_lp = lp
        breeze = hp * (0.05 + 0.08 * math.sin(math.pi * u))

        if t < 0.008:
            env = 0.16 + 0.84 * (t / 0.008)
        elif u > 0.65:
            env = max(0.0, (1.0 - u) / 0.35) ** 1.5
        else:
            env = 0.90 + 0.10 * math.sin(math.pi * u)

        out = (tone + breeze) * env
        tail_samples = int(0.006 * SAMPLE_RATE)
        if i >= n_samples - tail_samples:
            out *= (n_samples - 1 - i) / max(1, tail_samples)

        samples.append(out)

    return samples


def main() -> None:
    repo_root = Path(__file__).resolve().parent.parent
    out_dir = repo_root / "assets" / "audio"
    rng = random.Random(42)

    whoosh_path = out_dir / "escape_whoosh.wav"
    zip_path = out_dir / "escape_zip.wav"
    snap_path = out_dir / "escape_snap.wav"
    rocket_path = out_dir / "escape_rocket.wav"
    ting_path = out_dir / "mirror_ting.wav"
    cartoon_boing_path = out_dir / "cartoon_boing_pop.wav"
    cartoon_zip_path = out_dir / "cartoon_zip_zing.wav"
    cartoon_plop_path = out_dir / "cartoon_plop_shoot.wav"
    cartoon_twang_path = out_dir / "cartoon_twang_fly.wav"
    swoosh_flick_path = out_dir / "escape_swoosh_flick.wav"
    bubble_bloop_path = out_dir / "escape_bubble_bloop.wav"
    laser_zoop_path = out_dir / "escape_laser_zoop.wav"
    whistle_bye_path = out_dir / "escape_whistle_bye.wav"

    write_wav(whoosh_path, generate_escape_whoosh(rng), peak_level=0.82)
    write_wav(zip_path, generate_escape_zip(rng), peak_level=0.86)
    write_wav(snap_path, generate_escape_snap(rng), peak_level=0.88)
    write_wav(rocket_path, generate_escape_rocket(rng), peak_level=0.88)
    write_wav(cartoon_boing_path, generate_cartoon_boing_pop(), peak_level=0.88)
    write_wav(cartoon_zip_path, generate_cartoon_zip_zing(), peak_level=0.86)
    write_wav(cartoon_plop_path, generate_cartoon_plop_shoot(), peak_level=0.88)
    write_wav(cartoon_twang_path, generate_cartoon_twang_fly(), peak_level=0.88)
    write_wav(swoosh_flick_path, generate_escape_swoosh_flick(rng), peak_level=0.84)
    write_wav(bubble_bloop_path, generate_escape_bubble_bloop(), peak_level=0.88)
    write_wav(laser_zoop_path, generate_escape_laser_zoop(), peak_level=0.86)
    write_wav(whistle_bye_path, generate_escape_whistle_bye(rng), peak_level=0.86)

    created = [
        whoosh_path,
        zip_path,
        snap_path,
        rocket_path,
        cartoon_boing_path,
        cartoon_zip_path,
        cartoon_plop_path,
        cartoon_twang_path,
        swoosh_flick_path,
        bubble_bloop_path,
        laser_zoop_path,
        whistle_bye_path,
    ]
    if not ting_path.exists():
        write_wav(ting_path, generate_mirror_ting(), peak_level=0.80)
        created.append(ting_path)

    print("Generated audio files:")
    for path in created:
        size_kb = os.path.getsize(path) / 1024.0
        with wave.open(str(path), "rb") as wf:
            dur_ms = (wf.getnframes() / wf.getframerate()) * 1000.0
            print(
                f"  {path.relative_to(repo_root)} | "
                f"{wf.getframerate()} Hz | {wf.getnchannels()}ch | "
                f"{wf.getsampwidth() * 8}-bit | {dur_ms:.1f} ms | {size_kb:.2f} KB"
            )


if __name__ == "__main__":
    main()
