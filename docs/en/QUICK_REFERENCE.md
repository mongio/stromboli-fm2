# STROMBOLI 1.31.9 — Quick reference

**For the second-generation volca fm2 only.**

| Action | Control |
|---|---|
| Open extended pages | `FUNC + EDIT` |
| Move between pages | `OCTAVE + / −` |
| Edit page value | `VELOCITY slider` |
| Edit sound/program | `EDIT → OPERATOR ± → PROGRAM knob → VELOCITY` |
| Choose synthesis engine | `EDIT → operator A → EnGn = FM / VA / Pd` |
| Modulation type | `FUNC + 3 (OFF → CHORUS → PHASER → TREMOLO)` |
| Space/time effect | `FUNC + 4 (OFF → REVERB → DELAY → LOFI → DLY REV)` |
| Effect pages | `FUNC + EDIT → FX / dt / Fb` |
| Modulation pages | `FUNC + EDIT → MOD / rt / rS (Fo)` |
| Program Change on/off (1.31.3) | power-on with `FUNC`, key 10: `PrgCh  On` / `PrgCh Off`, REC saves |
| Pd (1.31.4) | two CZ lines: OP1, OP2 (8 CZ shapes, own pitch), OP3 = noise, OP4 = DCW; ALGORITHM 1 MIX, 2 OCT, 3 RING, 4 N2 (1.31.5; VA 1–8); OPERATOR skips OP5–6; PARAMETER skips frequency and WAvE of OP3/OP4 (1.31.6) |
| EDIT wrap (1.31.2) | PARAMETER: back from the first parameter → last (on A: dEPt, GLcU, GLti, GLId); OPERATOR − from 1 → A |
| Glide (1.31) | `EDIT → operator A → GLId (OF / On / LE / dr), GLti, GLcU, dEPt`; MIDI CC 5 time, CC 65 on/off |
| Filter live | `FUNC + TRANSPOSE (cutoff); FUNC + VELOCITY (resonance)` |
| Toggle scale | `FUNC + SAVE` |
| HOLD | `FUNC + OCTAVE +` |
| HOLD key behavior | `FUNC + OCTAVE −` |
| Chain settings | `FUNC + EDIT → CR` |
| Split/layer | `FUNC + EDIT → PA / Pb / PC` |
| Save program | `SAVE` |
| Save pattern | `WRITE / FUNC + MEMORY (per documented workflow)` |

## Extended-page order

`P → C → GL → HU → OC → SC → tn → MOD → rt → rS → FX → dt → Fb → dr → Mu → rA → ti → CR → PA → Pb → PC`

## Where edits are stored

| Program (SAVE) | Pattern (WRITE) |
|---|---|
| Engine, operator waves, filter, filter LFOs | Steps, motion, parts, effects, filter motion |

> **Known issue:** Some live FM → Pd switches can freeze the unit. Stop playback and release notes before changing on affected presets.
