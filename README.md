# STROMBOLI — Alternative firmware for Korg volca fm2

**The volca fm2, expanded.** Six-operator FM and alternative operator waveforms, Virtual Analog and Phase Distortion, per-voice filters and LFOs, glide with analogue-style drift, expressive delays and modulation effects, a probability-based sequencer, generative tools, and flexible split/layer performance.

> **Independent and unofficial. For second-generation Korg volca fm2 only.** Not for the first-generation volca fm. Back up data before installation.

## Start here

| Get the firmware | Learn the instrument | Explore everything |
|---|---|---|
| [Latest GitHub release](https://github.com/mongio/stromboli-fm2/releases/latest) | [English manual](docs/en/GUIDE.md) · [Manuale italiano](docs/it/MANUALE.md) | [Features](docs/en/FEATURES.md) · [Caratteristiche](docs/it/CARATTERISTICHE.md) |
| [English quick reference](docs/en/QUICK_REFERENCE.md) | [Guida rapida italiana](docs/it/GUIDA_RAPIDA.md) | [Known issues](docs/en/TROUBLESHOOTING.md) · [Problemi noti](docs/it/PROBLEMI_NOTI.md) |

## STROMBOLI web editor

**[Open / download the STROMBOLI editor (HTML)](editor/stromboli_editor.html)**

Download the HTML file and open it in Chrome or Edge (Web MIDI): programs (engines, operators, filter, LFOs, glide), banks of 64, DX7 bank import, patterns (effects, filter motion, probability and conditions), backup and restore.

## Feature overview

- **Three synthesis engines:** classic six-operator FM, a compact VA synthesizer, and Pd phase distortion with Casio CZ-inspired waveforms.
- **Expanded sound design:** eight operator waves, per-voice LP/BP/HP filter, envelope, two LFOs, live cutoff and resonance with motion recording.
- **Glide (1.31):** OFF / ON / LEGATO / DRIFT, constant time or constant rate, and a depth control for slow analogue-style drift, random starting pitches and operator detuning; saved per program, MIDI CC 5 / 65.
- **Effects:** chorus, phaser and tremolo; lush stereo reverb, clean delay, dirty tape-like LOFI delay and 8-bit **DLY REV** into the plate reverb.
- **Sequencer:** per-step probability and conditions, global probability, ratchet, microtiming, swing, directional playback and evolving scale-aware note mutation.
- **Performance:** extended arpeggios with MIDI OUT, 15 scales, HOLD, humanize, octave variation, free pattern chaining, three-part split/layer with shared six-voice allocation.
- **MIDI and editing:** program-change support, filter CCs, and STROMBOLI-specific SysEx extension messages for external editors.

![Audio routing](docs/diagrams/signal-path.svg)

## Version 1.31.9 (test release)

**New:** glide in EDIT, page A, after L2dv — `GLId` (OF / On / LE legato / dr drift), `GLti` time (5 ms – 3 s), `GLcU` curve (constant time or per octave), `dEPt` pitch instability in every mode. Saved in the program; programs from older versions play with glide off, and a program with glide is still valid on 1.30.1. No CPU cost with glide off. Glide tested on the instrument (1.31).

**1.31.9 (test release, known issue):** on the instrument the STROMBOLI SysEx answers still do not reach the computer (first test, 21/12/2026); the editor then reads only the Korg part of programs and patterns and uses defaults for the STROMBOLI part, and reading patterns in blocks does not work. Sending to the volca works. Change in this build: the STROMBOLI SysEx answers (program and pattern blocks, pattern in 16 blocks) now leave from the Korg MIDI poll like the Korg dumps; up to 1.31.8 they were sent from the MIDI receive and never left the instrument (the editor fell back silently to default filter, LFO, effects, probabilities…).

**1.31.8:** fixes 1.31.7, whose block answers did not reach the editor on the instrument (the code sat in the main-stack zone at the top of section ff12); the editor gets an on-screen keyboard (two octaves, mouse or computer keys) and a Program Change button.

**1.31.7:** the editor can read patterns in 16 short blocks (STROMBOLI SysEx type 4, 148 bytes each) for MIDI interfaces that lose long SysEx, such as the Zoom L6max; box "pattern a blocchi" at the top of the editor. Nothing else changes on the instrument.

**1.31.6:** in EDIT, PARAMETER skips the parameters an engine does not use, like OPERATOR: VA OP3 has no frequency parameters, VA OP4/OP5 and Pd OP3/OP4 (envelopes only) neither frequency nor WAvE, and FdbK is skipped on page A in VA and Pd. FM unchanged.

**1.31.5:** the ALGORITHM knob covers only the modes of the engine over its whole travel: VA 1–8, Pd 1–4 (MIX, OCT with line 2 an octave up, RING, N2 with the OP3 noise on line 2 only); FM keeps 32 algorithms. Older programs play as before.

**1.31.4:** Pd gets the 8 Casio CZ shapes on both lines (SA Sq PU rE, dS double sine, SP saw-pulse, r2 / r3 resonance with triangle / trapezoid window) and OP3 noise modulation (level and envelope roughen the pitch of both lines, CZ style); in EDIT, OPERATOR +/- skips the operators an engine does not use (VA OP6, Pd OP5 and OP6). Pd stays below VA (at most 90% CPU with everything on, six voices and the filter).

**1.31.3:** light Pd engine — two Casio CZ style phase distortion lines (OP1, OP2 with its own pitch) sharing one DCW envelope (OP4), ALGORITHM RING or mix; about 74% CPU with six voices and the filter instead of 94%, below VA. Pd programs with OSC 1 only sound the same; OSC 2, sub/noise and the OP5 envelope change. Program Change: reception switch in the global parameters (power-on with FUNC, key 10 `PrgCh`), and a Program Change equal to the program in use is ignored.

**1.31.2:** in EDIT the PARAMETER encoder and OPERATOR +/− wrap around (back from the first parameter of page A reaches dEPt and the glide settings at once; OPERATOR − from 1 goes to A).

**1.31.1:** lighter Pd engine — with the filter on, Pd froze the volca on 1.31. The Pd oscillator now runs from ITCM like VA and no longer divides on every sample; the shapes sound the same. To be tested on the instrument: see [tests](docs/en/TESTS_1_31.txt) · [prove](docs/PROVE_1_31.txt).

**Also included (1.30.1):** DLY REV without the endless faint tail (confirmed on hardware) and Pd waveform-index fixes. **Known issue (up to 1.31.2):** Pd froze with the filter on or heavy settings, and switching some FM presets to Pd while playing could freeze the device; 1.31.1 lightened the oscillator, 1.31.3 gives Pd its own light engine (to be tested on the instrument). See [Known issues](docs/en/TROUBLESHOOTING.md).

## Install, back up, recover

1. Back up your patterns and programs. Include STROMBOLI SysEx extension data when needed; see [SysEx reference](docs/SYSEX_STROMBOLI.md).
2. Download the correct release package from [Releases](https://github.com/mongio/stromboli-fm2/releases).
3. Connect the computer headphone output to **SYNC IN** on the fm2, **never** to its audio output or to speakers. Disable notifications and audio processing.
4. Start update mode with **FUNC + PLAY** while powering on, then play the install WAV. Wait for `End` and restart.
5. The official Korg 1.12 updater is the recovery route described in the full manual.

**Updater WAVs are data, not music. Never audition them through speakers or headphones.**

## Documentation

- [Full English manual](docs/en/GUIDE.md) · [Manuale italiano](docs/it/MANUALE.md)
- [English PDF manual](docs/pdf/STROMBOLI_1_31_MANUAL_EN.pdf) · [Manuale italiano PDF](docs/pdf/STROMBOLI_1_31_MANUALE_IT.pdf)
- [Features EN](docs/en/FEATURES.md) · [Caratteristiche IT](docs/it/CARATTERISTICHE.md)
- [Quick reference EN](docs/en/QUICK_REFERENCE.md) · [Guida rapida IT](docs/it/GUIDA_RAPIDA.md)
- [Troubleshooting EN](docs/en/TROUBLESHOOTING.md) · [Problemi noti IT](docs/it/PROBLEMI_NOTI.md)
- [Firmware architecture diagrams](docs/diagrams/engines.svg) · [Signal path](docs/diagrams/signal-path.svg) · [Save model](docs/diagrams/storage.svg)
- [STROMBOLI SysEx specification](docs/SYSEX_STROMBOLI.md)
- [Repository files](docs/en/REPOSITORY_FILES.md) · [File del repository](docs/CARTELLA_TECNICA.md) · [Older versions (archive)](docs/archivio/)

## Development and licensing

This project patches the original Korg firmware. It is not affiliated with or endorsed by Korg. The patch source and tools are licensed under GPL-3.0-only; the Korg firmware retains its own licensing. See [LICENSING.md](LICENSING.md).

The documentation pages do not alter audio firmware, build tools or release assets.
