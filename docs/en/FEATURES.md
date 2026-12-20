# STROMBOLI 1.31.6 — Full feature inventory

**Scope:** STROMBOLI 1.30.1. Based on original source documentation for 1.30, plus maintainer-confirmed 1.30.1 delay fix. Not all combinations have been verified on hardware.

## Synthesis

| Feature | Behavior | Access |
|---|---|---|
| **FM, 6 voices** | Classic six-operator FM with expanded per-operator waveform choices. | `EDIT → operator → WAvE` |
| **Virtual Analog (VA)** | Two oscillators, sub/noise, pulse-width and oscillator-pitch control; eight modes (ALGORITHM 1–8). EDIT shows only the operators (OP1–5) and parameters it uses. | `EDIT → A → EnGn VA` |
| **Phase Distortion (Pd)** | Two Casio CZ style lines (OP1, OP2) with the 8 CZ shapes, OP3 noise, DCW from the OP4 envelope; four modes (MIX, OCT, RING, N2). EDIT shows only OP1–4 and the parameters it uses. | `EDIT → A → EnGn Pd` |
| **Voice allocation** | Six voices shared across up to three parts, with per-part limits. | `FUNC + EDIT → PA / Pb / PC` |

## Sound design

| Feature | Behavior | Access |
|---|---|---|
| **Eight FM operator waves** | Si, HA, 34, PU, AL, db, dA, Hb. | `EDIT → operator WAvE` |
| **Filter** | 12 dB per-voice LP / BP / HP with cutoff, resonance, envelope, tracking and velocity. | `EDIT → A → FLtr / CUtF / rESo` |
| **Two filter LFOs** | Shapes, rates, depths, destinations and tempo sync. | `EDIT → A → L1… / L2…` |
| **Live cutoff and resonance** | Panel shortcuts and MIDI CC 74 / 71; filter motion recorded per step. | `FUNC + TRANSPOSE / VELOCITY` |
| **Glide (1.31)** | OFF / ON / LEGATO / DRIFT, time 5 ms – 3 s, constant time or constant rate, depth (dEPt: slow analogue-style drift, random start in DRIFT, operator detune above 50); saved in the program; MIDI CC 5 / 65. | `EDIT → A → GLId / GLti / GLcU / dEPt` |

## Effects

| Feature | Behavior | Access |
|---|---|---|
| **Modulation slot** | CHORUS / PHASER / TREMOLO, one at a time; stereo options. | `FUNC + 3; MOD / rt / rS` |
| **Time/space slot** | REVERB (plate), DELAY, LOFI, DLY REV, one selection at a time. | `FUNC + 4; FX / dt / Fb` |
| **DLY REV** | Dirty 8-bit echo up to 640 ms into plate reverb; feedback-residue bug fixed in 1.30.1. | `FX DLY REV; dt / Fb` |
| **Tape-style LOFI** | Wow, flutter, darkening repeats, saturation and possible self-oscillation above 100. | `FX LOFI; dt / Fb` |

## Sequencing

| Feature | Behavior | Access |
|---|---|---|
| **Probability and conditions** | Per-step P/C, global GL and quick commands. | `FUNC + EDIT → P / C / GL` |
| **Pattern direction** | Forward, backward, pendulum, random. | `dr` |
| **Mutation** | Scale-aware repeating note offsets with adjustable range. | `Mu` |
| **Ratchet, microtiming, swing** | Repeats, timing offsets and groove adjustments per pattern. | `rA / ti` |
| **Humanize and octave** | Velocity variation and random octave shifting. | `HU / OC` |
| **Free chain** | Nonlinear ordered chains with repeated patterns and chain recording. | `CR` |

## Performance, MIDI, storage

| Feature | Behavior | Access |
|---|---|---|
| **Split and layer** | Up to three parts, note/velocity zones and per-part MIDI settings. | `PA / Pb / PC` |
| **Additional arpeggiator types** | Up/down, converge, diverge, pedal and chord, with MIDI OUT. | `ARP TYPE` |
| **Scale quantization** | 15 scales, configurable tonic and optional live sequencer correction. | `FUNC + SAVE; SC / tn` |
| **HOLD** | Virtual sustain, restart or switch-off behavior. | `FUNC + OCTAVE + / −` |
| **Extended SysEx** | STROMBOLI-specific program and pattern blocks complement Korg dumps. | [SysEx reference](../SYSEX_STROMBOLI.md) |
| **Save model** | SAVE for program sound; WRITE for pattern, effects and motion. | `SAVE / WRITE` |

## Known issue

**FM → Pd switching from some programs can still freeze the unit during playback.**

**Not features of 1.30.1:** SMART MORPH, FM1 LINK.

[Manual](GUIDE.md) · [Quick reference](QUICK_REFERENCE.md)
