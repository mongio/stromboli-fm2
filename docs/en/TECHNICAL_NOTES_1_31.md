# Technical notes 1.31: glide, DRIFT and depth

## Where the pitch is

Every Korg operator plays `record +8 + r6` in log units (`1 << 24` = one octave): `record +8` is the operator pitch computed at voice start, `r6` the voice offset (pitch EG + pitch LFO) computed every sample in the ITCM voice loop `0x10DA`. VA and Pd use the same code (`va_body`).

## Glide in the voice loop (no cost)

- The loop `0x11C6..0x1215` (80 bytes, 24 instructions) is rewritten in place by the builder: same length, same instruction count, same work, plus `r6 += G`, `G = [ip+0x18]`.
- Room comes from shorter encodings of two constants (`mov.w r4,#0x1000000`, `sub.w r3,r5,#0x800000`). No Korg branch enters the region.
- Voice header bytes `+0x18..+0x1F` are never read or written by Korg (sentinel test). `+0x18` = G, `+0x1C` = D. With glide off they stay 0: RAM identical to Korg.

## Decay and drift in the interrupt (only when needed)

- The ITCM literal `0x0238` of the modulation call points to the stub `GL_ISR` (ITCM `0x174C`) only while a voice glides or drifts (set by `gl_on`, restored by `gl_tick`). No cost with glide off.
- `GL_ISR` counts samples and calls `gl_tick` every 4 samples, then jumps to `mod_audio`.
- `gl_tick`: one voice per call (each voice every 24 samples): `G -= G·D >> 32`; glide over at 2 cents: G = 0, or with depth the slow drift decay (τ ≈ 0.4 s) plus a random kick each round (Ornstein-Uhlenbeck).
- `gl_dtab`: `D = 2^32 (1 − e^(−24/τ))`, `τ = T/3` at 50 kHz, `T = 5 ms · 600^((t−1)/98)`.

## Note start (gl_on)

- Called from `multi_gain` (SRAM, after every Korg voice start) with the voice and `note << 8`.
- Block of the voice's program: part A `ext_live`, parts b/C `ext_bank` of the part program.
- Last/previous note per part; the same note while another voice holds it (voices per note) = same event.
- ON: `G = (start − note) · 2^24 / 3072`. LEGATO: only if a voice record (`0x2000330C + i·0x34`, state 1) holds another note. DRIFT: random G, ±1 semitone at depth 50. Curve SP: `D · 12 / max(1, semitones)`. Depth > 50: random offset of each operator's `record +8`, up to ±30 cents.

## Program block

Bytes 37 GLId, 38 GLti, 39 GLcU, 40 dEPt. Block version unchanged (1): bytes 37–46 were always 0, so old blocks read as glide off and a block with glide is still valid for 1.30.1.

## Space

- Blob `src/fm2_131_glide.S` in the free tail of section ff12 (copied by the loader to `0x20006000`, Korg data ends at `0x2000EF27`): `0x2000EF40..0x2000FFF0`.
- The EDIT descriptors of the block moved there from the full SRAM blob, with GLId GLti GLcU dEPt after L2dv (Korg step limit `0x3D` → `0x41`).
- State: ITCM `0x3890..0x38FF`; stub: ITCM `0x174C`. CC 5 / 65 via `gl_cc` from `midi_multi`.

## CPU (emulator, instructions + 2 × taken branches; average / single-sample peak)

| Case | 1.30.1 | 1.31 glide off | 1.31 depth 99, 6 voices |
|---|---|---|---|
| Pd all on, filter, 2 LFOs, phaser 8, reverb | 4131 / 4408 | same | 4156 / 4477 |
| Pd as above, DLY REV | 4193 / 4478 | same | 4218 / 4531 |
| VA SYNC+FM, DLY REV | 4136 / 4484 | same | 4162 / 4523 |
| FM, DLY REV | 4032 / 4291 | same | 4057 / 4364 |

The 1.30.1 peaks already exceed the 4311 budget on single samples in the heaviest cases.

## 1.31.1: lighter Pd engine

Instrument test (1.31): Pd with the filter on freezes even without effects; FM and VA do not. Emulator profile, 6 voices, filter on: estimate Pd 4039 vs VA 3843, but per sample Pd also ran **7 UDIV** (up to 12 cycles each on Cortex-M7) and **216 instructions from SRAM** (VA: 0), costs the estimate does not count.

- New `pd_itcm` in ITCM `0x1D10..0x1DFF` (240 bytes, free space after the chain state); `va_osc` jumps there with `ldr pc, =0x1D11` instead of `0x20016561`. The 1.30 `pd_osc` stays in SRAM, unused.
- Every shape is one division `0.5 · num / den` (SA, Sq, PU); rE needs none (its window is applied after the shared cosine).
- Division by reciprocal: `n = den << clz`, `R = pd_rtab[n >> 22]` (512 words in the glide blob, `2^40 / i`), result `(num · R >> 32) << (clz − 7)`. Exact for DCW 0; elsewhere at most +0.26 % at the knees of the phase, where the cosine is flat (audio differences −50 to −85 dB, rE identical).
- After: no SRAM instructions and no UDIV in the Pd oscillator; the per-sample estimate is about the same (4045 with the filter): the gain on the real processor is the removed divisions and SRAM fetches.

## 1.31.1: lighter Pd engine

Instrument test (1.31): Pd with the filter on freezes even without effects; FM and VA do not. Emulator profile, 6 voices, filter on: estimate Pd 4039 vs VA 3843, but per sample Pd also ran **7 UDIV** (up to 12 cycles each on Cortex-M7) and **216 instructions from SRAM** (VA: 0), costs the estimate does not count.

- New `pd_itcm` in ITCM `0x1D10..0x1DFF` (240 bytes, free space after the chain state); `va_osc` jumps there with `ldr pc, =0x1D11` instead of `0x20016561`. The 1.30 `pd_osc` stays in SRAM, unused.
- Every shape is one division `0.5 · num / den` (SA, Sq, PU); rE needs none (its window is applied after the shared cosine).
- Division by reciprocal: `n = den << clz`, `R = pd_rtab[n >> 22]` (512 words in the glide blob, `2^40 / i`), result `(num · R >> 32) << (clz − 7)`. Exact for DCW 0; elsewhere at most +0.26 % at the knees of the phase, where the cosine is flat (audio differences −50 to −85 dB, rE identical).
- After: no SRAM instructions and no UDIV in the Pd oscillator; the per-sample estimate is about the same (4045 with the filter): the gain on the real processor is the removed divisions and SRAM fetches.

## 1.31.2: EDIT wrap-around

Three in-place replacements in the Korg code (copied SRAM, same size) of the limits that stopped the step:
- `0x20012982` (PARAMETER, page A 0x16..0x41): `cmp r1,#0x41; it gt; movgt r1,#0x16; cmp r1,#0x16; it lt; movlt r1,#0x41`.
- `0x20012996` (PARAMETER, operators 0x00..0x16): `cmp r1,#0x16; itt hi; asrhi r1,r1,#31; andhi r1,r1,#0x16` (−1 → 0x16, 0x17 → 0).
- `0x200129B8` (OPERATOR +/−, 0..6): `cmp r1,#6; itt hi; asrhi r1,r1,#31; andhi r1,r1,#6`.
Setting the operator directly (`0x200129A4`) keeps the Korg limits.
