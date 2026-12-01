# STROMBOLI — Alternative firmware for Korg volca fm2

**The volca fm2, expanded.** Six-operator FM and alternative operator waveforms, Virtual Analog and Phase Distortion, per-voice filters and LFOs, expressive delays and modulation effects, a probability-based sequencer, generative tools, and flexible split/layer performance.

> **Independent and unofficial. For second-generation Korg volca fm2 only.** Not for the first-generation volca fm. Back up data before installation.

## Start here

| Get the firmware | Learn the instrument | Explore everything |
|---|---|---|
| [Latest GitHub release](https://github.com/mongio/stromboli-fm2/releases/latest) | [English manual](docs/en/GUIDE.md) · [Manuale italiano](docs/it/MANUALE.md) | [Features](docs/en/FEATURES.md) · [Caratteristiche](docs/it/CARATTERISTICHE.md) |
| [English quick reference](docs/en/QUICK_REFERENCE.md) | [Guida rapida italiana](docs/it/GUIDA_RAPIDA.md) | [Known issues](docs/en/TROUBLESHOOTING.md) · [Problemi noti](docs/it/PROBLEMI_NOTI.md) |

## STROMBOLI web editor

**[Open / download the STROMBOLI editor (HTML)](editor/stromboli_editor.html)**

The editor is still included in the repository at `editor/stromboli_editor.html`. Download the HTML file and open it in a browser to use the standalone editor. It was never removed; the link disappeared from the homepage when the README was reorganized.

## Feature overview

- **Three synthesis engines:** classic six-operator FM, a compact VA synthesizer, and Pd phase distortion with Casio CZ-inspired waveforms.
- **Expanded sound design:** eight operator waves, per-voice LP/BP/HP filter, envelope, two LFOs, live cutoff and resonance with motion recording.
- **Effects:** chorus, phaser and tremolo; lush stereo reverb, clean delay, dirty tape-like LOFI delay and 8-bit **DLY REV** into the plate reverb.
- **Sequencer:** per-step probability and conditions, global probability, ratchet, microtiming, swing, directional playback and evolving scale-aware note mutation.
- **Performance:** extended arpeggios with MIDI OUT, 15 scales, HOLD, humanize, octave variation, free pattern chaining, three-part split/layer with shared six-voice allocation.
- **MIDI and editing:** program-change support, filter CCs, and STROMBOLI-specific SysEx extension messages for external editors.

![Audio routing](docs/diagrams/signal-path.svg)

## Version 1.30.1 — maintenance status

**DLY REV:** a faint repeat that previously persisted indefinitely below feedback 100 is corrected; this fix has been confirmed on a real volca fm2. **Pd:** waveform index corrections have been made, but **certain live FM → Pd switches can still freeze the device**. See [Known issues](docs/en/TROUBLESHOOTING.md).

The 1.30.1 source update and a verified 1.30.1 installable release are **not interchangeable**. Use only a WAV explicitly supplied as the correct build for your intended version. Do not install an earlier 1.30 WAV expecting these fixes.

## Install, back up, recover

1. Back up your patterns and programs. Include STROMBOLI SysEx extension data when needed; see [SysEx reference](docs/SYSEX_STROMBOLI.md).
2. Download the correct release package from [Releases](https://github.com/mongio/stromboli-fm2/releases).
3. Connect the computer headphone output to **SYNC IN** on the fm2, **never** to its audio output or to speakers. Disable notifications and audio processing.
4. Start update mode with **FUNC + PLAY** while powering on, then play the install WAV. Wait for `End` and restart.
5. The official Korg 1.12 updater is the recovery route described in the full manual.

**Updater WAVs are data, not music. Never audition them through speakers or headphones.**

## Documentation

- [Full English manual](docs/en/GUIDE.md) · [Manuale italiano](docs/it/MANUALE.md)
- [English PDF manual](docs/pdf/STROMBOLI_1_30_1_MANUAL_EN.pdf) · [Manuale italiano PDF](docs/pdf/STROMBOLI_1_30_1_MANUALE_IT.pdf)
- [Features EN](docs/en/FEATURES.md) · [Caratteristiche IT](docs/it/CARATTERISTICHE.md)
- [Quick reference EN](docs/en/QUICK_REFERENCE.md) · [Guida rapida IT](docs/it/GUIDA_RAPIDA.md)
- [Troubleshooting EN](docs/en/TROUBLESHOOTING.md) · [Problemi noti IT](docs/it/PROBLEMI_NOTI.md)
- [Firmware architecture diagrams](docs/diagrams/engines.svg) · [Signal path](docs/diagrams/signal-path.svg) · [Save model](docs/diagrams/storage.svg)
- [STROMBOLI SysEx specification](docs/SYSEX_STROMBOLI.md)

## Development and licensing

This project patches the original Korg firmware. It is not affiliated with or endorsed by Korg. The patch source and tools are licensed under GPL-3.0-only; the Korg firmware retains its own licensing. See [LICENSING.md](LICENSING.md).

The documentation pages do not alter audio firmware, build tools or release assets.
