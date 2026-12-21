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

## 1.31.3: light Pd, Program Change

**Pd load.** Instrument test (1.31.2): Pd makes the display flicker when ALGORITHM is turned and freezes with heavy settings or when switching from FM to Pd. Emulator profile (6 voices, filter with two LFOs, estimate instructions + 2 × branches, budget 4311 cycles at 50 kHz): Pd 4071 (94%), with chorus and reverb 4202 (97%); VA 3869 / 3999. ALGORITHM moves little (3600–4100). Pd ran the whole `va_simple` (OP4, OP5, OSC 2, OSC 1, OP3 sub/noise, modes) plus `pd_itcm`.

- New kernel `pk_kernel` in ITCM `0x1774..0x17FF` (original FF after `gl_isr`; 132 bytes): `va_env` of OP4 → DCW (`sl`, max 1<<24); `va_body` of OP2 (record 4) and, when on, a Pd shape (record 1..4 → 5..8) or `va_sin` (record 5); `va_body` of OP1 (record 5) → `pd_itcm`; RING when `mode & 3 == 2` (modes 2 and 6) `w1 × w2 >> 24`, else `w1 + w2`; return to `0x123A`. Pointers in `r9` (`ip` = r12 is the voice).
- Selector `pk_sel` in ITCM `0x1F90..0x1FFF` (FF after the 1.17 texts): the BL at `0x0020DFA8` comes here instead of entry `0x209C`; byte 110 with bits 7 and 6 → `pk_kernel` (`0x1775`), else `va_kernel_of`.
- `alg_kernel` (ALGORITHM with notes sounding) puts `pk_kernel` back in Pd; `wave_fix` treats `pk_kernel` as a VA/Pd engine.
- Profile after: Pd 3210 (74%), with chorus and reverb 3341 (78%); `v131/cpu` Pd with DLY REV mean 3316, peak 3575 (VA 4136 / 4484). OSC 1 alone (OP2 at 0): output sample-identical to 1.31.2.

**Program Change.** Korg global settings: one 16-bit word at `0x2001D098` (read by `0x2001354C(&w, 0)`, valid when `0x20002D9C+0xA0`, default `0x61`), bits 0..8 = keys 1..9; the power-on menu with FUNC (`0x20012390`) masks with `ubfx #0,#9`, accepts keys with mask `0x1FF`, shows the text with `0x20010798` and stores with `0x20013570` on REC. `0x00205CA8(n)` reads bit n at run time.
- Bit 9 = Program Change **off** (so every word saved so far means "on"). The menu shows the bit inverted, so LED 10 is lit with On like the others.
- `0x200123AC` `ubfx r5,r5,#0,#9` → BL `gm_read` (`ubfx #0,#10`, `eor #0x200`); `0x2001241C` mask `0x1FF` → `0x3FF`; `0x20012448` BL `0x20010798` → `gm_text` (key 10: `PrgCh Off` / `PrgCh  On`); `0x2001249A` BL `0x20013570` → `gm_save` (`eor #0x200`).
- `midi_in` (flash) calls `pc_apply` (SRAM) instead of `0x200133A4`: bit 9 set → ignored; program equal to `[0x20002A08]` → ignored; else `0x200133A4(0x20002A08, n, 1)` as before.
- Korg 1.12 firmware with bit 9 set: the 9-bit mask hides it and clears it at the first REC of the menu.
- Tests `verify_1313.py`: menu (Korg unchanged, key 10, LED, REC / PLAY, key 7 with bit 9), Program Change (on, off with notes still playing, globals never read = on, same program ignored, other channel).

## 1.31.4: CZ shapes, noise, OPERATOR skipping

- **Shapes.** The Pd `WAvE` setter accepts 0..7 on OP1 and OP2 (`pd_wave_max` 7 7 0 0 0 0); `wave_voice` clamps the Pd OSC records at 8 (OSC1 = shape + 6, OSC2 = shape + 1). `pd_itcm` (ITCM 0x1D10, now 212 bytes) sends shapes ≥ 3 to `px_ext` (ITCM 0x3B04, FF after the phaser table): rE (window 1 − x, as 1.30), r2 (window 2x / 2(1 − x), at least 1), r3 (window min(1, 2(1 − x))), all with the resonant phase of rE; dS and SP in `py_ds_sp` (ITCM 0x198C, FF after the CR names): dS phase x + d (frac(2x) − x), continuous at half period; SP phase 0.5 x / m up to 2m (m as SA), then 0 (cos = 1). Back to `p2_cos` / `p2_div`. OSC2 uses the same shapes (records 1..8 → 5..12, no more `va_sin`).
- **Noise.** `pk_kernel` reads the OP3 record (+0x194): off skips everything; else `va_env` of OP3 and `pk_noise` (ITCM 0x1F90): xorshift32 at `NOISE_STATE` 0x3870 (free gap after the filter state), phase offset = noise × min(envelope, 1) / 2 (up to 1/4 period), added to the reading phase of both lines (not the stored phase). Mix in `pk_mixer`. `pk_sel` moved to 0x3DC8 (word aligned: the literal pools need it).
- **Assembly.** `assemble_itcm_131` runs two passes: each section has its place (`ITCM_131_AT`) and gets the addresses of the others (`P2_DIV`, `P2_COS`, `PK_NOISE`, `PK_MIX`, `PX_DS_SP`).
- **OPERATOR.** `0x200129B4` (`ldrb r3,[r0,#4]; add r1,r3`) → `op_step` in the glide blob: mask per engine (VA bit 5 = OP6, Pd bits 4 and 5 = OP5 and OP6), single steps going round as in 1.31.2 skipping masked operators, then the native store 0x200129A4. Wave name and maximum tables moved to the glide blob (SRAM full): `GL_VA_WAVE_*`, `GL_PD_WAVE_*`; in Pd OP3 `no`, OP4 `dC`, OP5–6 `--`.
- **Load** (estimate, 6 voices, filter, 2 LFOs): two-line Pd 3306 (77%), with effects 3437 (80%); with noise 3649 / 3780 (85 / 88%); r3 + r3 + noise 3739 / 3870 (87 / 90%, peak 4153); VA all 3911 / 4042.
- **Tests** `verify_1314.py`: shapes (records, DCW 0 = sine for SA Sq PU dS SP, 8 different shapes with DCW open, rising centroid, level), OSC2 (records), noise (OP3 changes the sound, raises the spectral floor, off = deterministic), OPERATOR (FM / VA / Pd rounds both ways, starting from an excluded operator), EDIT names. With OP3 off and shapes 0..3 the output is sample-identical to 1.31.3.

## 1.31.5: Pd modes, limited ALGORITHM

- **Knob.** The Korg algorithm setter `0x20014AF0` (r0 = knob 0..31, called by the panel `0x20012CD0` and by motion `0x20012CB6`; `cmp r0,#0x1f; push {r3-r7,lr}`) → `alg_limit` in the glide blob: in VA r0 = r0 × 8 / 32 (modes 0..7), in Pd r0 × 4 / 32 (0..3), FM unchanged; then the two replaced instructions and back to `0x20014AF4`. The display shows the stored value + 1.
- **Pd modes** (`mode & 3` in voice record 0, `+0xA4`): 0 MIX, 1 OCT (reading phase of line 2 doubled: an octave up, continuous because the shapes read 24 bits), 2 RING (as before: 2 and 6), 3 N2 (OP3 noise not added to the phase of line 1). Cost: a couple of instructions per line, about 60 cycles with 6 voices (two-line Pd 3366 = 78%, r3 + r3 + noise + effects 3930 = 91%, peak 4213).
- **Compatibility:** VA reads `algorithm & 7` as before; Pd RING (3, 7, 11…) stays RING, MIX of old values 1, 5, 9… stays MIX; 2, 6, 10… become OCT, 4, 8, 12… N2.
- **Tests** `verify_1315.py`: knob (FM 32 positions identical to Korg, VA 8, Pd 4 over the whole travel, engine bits untouched), OCT (line 2 at 264 Hz instead of 132 Hz, line 1 identical), N2 (line 1 identical without noise, line 2 noisy), RING 2 = 6, mode 4 = MIX.

## 1.31.6: PARAMETER skips unused parameters

- **Hook** at the entry of the Korg PARAMETER step `0x20012978` (`ldrb r2,[r0,#4]; cmp r2,#6`, r0 = EDIT state `0x20002A08`, r1 = step) → `par_step` in the glide blob: same wrap as 1.31.2 (operators 0x00..0x16, page A 0x16..0x41), skipping the bits of `pm_mask`, then the Korg stores `0x20012958` / `0x20012968`. The 1.31.2 patches at `0x20012982` / `0x20012996` stay but are no longer reached.
- **`pm_mask`** (r2 = operator 0..5, 6 = A → r4): FM 0; VA OP3 `0x3C0000` (OSCM FreC FrEf dEtU, 0x12..0x15), VA OP4/OP5 and Pd OP3/OP4 `0x7C0000` (WAvE 0x16 too), A `0x100` (FdbK, 0x16 + 8). Envelope operators only go through `va_env` (EG, level, AMS at `+0xC`), never the record pitch; feedback exists only in the FM kernels.
- **`op_step`**: after the new operator, if the current parameter (`[r0+2]`) is masked it goes to OLvL 0x11, with `[r0+5] = 0xFF`, `[r0+6] = 0` like the Korg store.
- **Tests** `verify_1316.py`: full wrap forwards and backwards for every engine and operator (FM 23 / 44, VA OP3 19, OP4-5 18, Pd OP3-4 18, A 43), display after the wrap, OPERATOR onto a masked parameter.

## 1.31.7: patterns in blocks (STROMBOLI SysEx type 4)

- Reason: the Zoom L6max loses long SysEx from MIDI IN to USB (256-byte pieces; after a USB transfer not finished within 100 ms its firmware 1.10 stays "busy" until USB is unplugged). Programs (~170 bytes) pass, the Korg pattern dump (2196 bytes) does not.
- Request `F0 7D 53 54 01 02 04 slot blk F7` (slot 0..15, blk 0..15) → answer `F0 7D 53 54 01 01 04 slot blk [120 bytes packed 7-in-8] F7`, 148 bytes. Source: RAM bank `[ROOT] + slot * 0x780 + blk * 120`, the same as the Korg dump 0x4C (`0x20013FA4` fills its buffer with `0x200134D0`).
- Code: `sx_message` (SRAM blob) takes type 4 as a request only and calls `sx_chunk` in the glide blob (moved into `sx_send` in 1.31.8, see below). `sx_chunk`: pump busy (bit 0x10 of `0x20002E60+0x14`) = drop, 120 bytes to `0x2001D126`, 9-byte header through `0x20015379`, data through the Korg pump `0x20013DF5` (packed, F7 at the end).
- Editor: box "pattern a blocchi" (localStorage), `reqPatternBlocks`: 16 requests, 1 s timeout, 3 tries per block.
- Tests `verify_1317.py`: three slots, 16 blocks each = bank, 148 bytes, no status byte inside, out-of-range requests ignored, type 4 data ignored, same source as the Korg dump, type 2 request and Korg dump received after the blocks.

## 1.31.8: type 4 out of the stack zone

- On the instrument 1.31.7 did not answer: `sx_chunk` sat at `0x2000FF6C–0x2000FFF0`, the top of section ff12 copied to `0x20006000`, where the main stack grows down (initial MSP `0x20010000`, literal at logical `0x700`). The emulator does not use it, so the tests passed.
- Type 4 now lives in `sx_send` (SRAM blob, end `0x2001B020`): r2 = block, 9-byte header for type 4 (`sx_header` 4 bytes longer), source `[ROOT] + slot * 0x780 + blk * 120`. `GLIDE_LIMIT` lowered to `0x2000FF70`: the stack is above.
- Editor: on-screen keyboard and Program Change (`0xC0 | channel, program - 1`).

## 1.31.9: STROMBOLI answers from the MIDI poll

- Mario's test with the U-24 and MIDI Monitor: the Korg dumps arrive, no STROMBOLI answer (not even types 0/1/2); STROMBOLI reception works (filter sent and heard). Up to 1.31.8 `sx_message` called `sx_send` inside the reception of the F7 byte (hook 0x200146EC); on the instrument nothing comes out, in the emulator it does.
- Now `sx_message` only marks the request in `sx_header` (+9 type + 1, +10 num, +8 block). Hook at 0x200141A8 (first instruction of the Korg MIDI poll, `PUSH.W {r3-r11,lr}`) → `sx_poll_v` (SRAM) → entry +20 of the flash blob table → `sx_poll`: with a request and the pump free (bit 0x10 of `0x20002E60+0x14`) it calls `sx_send`, then runs the displaced PUSH and goes back to 0x200141AC. Same path as the Korg dumps.
- Tests: in the emulator the poll drops the dump in progress when byte `0x20001DB0` (read by 0x200153F0 → 0x2021C1) is 0; the tests set it to 1 as on the instrument, where the Korg dumps leave from there. `verify_1317`: blocks, ignored requests, real Korg dump 0x1C equal to the blocks, Korg and STROMBOLI requests back to back (both answered). `verify_129`: STROMBOLI answers from the poll, no answer inside the reception.
- Space: SRAM up to 0x2001B030 (limit 0x2001B040), flash blob up to 0x20FFCC (limit 0x20FFF0).
