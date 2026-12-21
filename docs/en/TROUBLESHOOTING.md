# STROMBOLI 1.31.9 — Troubleshooting and known issues

## Freeze / display flicker while switching FM → Pd

**1.31.3: new Pd engine, tested on the instrument: no freeze (20 Dec 2026).** 1.31.4: CZ shapes and noise, Pd always below VA (at most 90% with everything on). Test on 1.31.2: turning ALGORITHM in Pd makes the display flicker, heavy settings freeze the volca. In the emulator Pd with the filter ran at 94% (97% with effects). 1.31.3 gives Pd its own two-line engine (74%, 78% with effects), below VA. Earlier history:

**Status up to 1.31.2: unresolved.** Reported on real hardware only with certain FM presets, especially when notes or sequences are playing. Source changes in 1.30.1 address Pd waveform mapping and bounds but do not establish that the remaining freeze is solved. Practical precaution: stop PLAY, release notes, and switch engines with no active voices. Test on the instrument (1.31): Pd with the filter on freezes even with no effects; FM and VA do not. Cause found: the 1.30 Pd oscillator ran from SRAM and divided on every sample of every voice, costs the emulator estimate does not see. 1.31.1 moves it to ITCM without division (to be tested). Finding from the 1.31 tests (emulator, estimate = instructions + 2 × taken branches): the heaviest combinations already present in 1.30.1 exceed the 4311-cycle budget on single samples — six Pd voices with every operator on, SYNC+FM, filter with two LFOs, 8-stage phaser and reverb peak at about 4400 cycles (average 4131); with DLY REV the average is about 4190 and peaks about 4480; VA with DLY REV peaks about 4480. Overload is still not a proven cause of the FM → Pd freeze. If the instrument hangs, power-cycle it and avoid repeating the same live transition; keep backups of programs and patterns.

For developers, isolate the failing presets and examine (a) active-voice kernel/state transition, (b) per-operator waveform indices, and (c) worst-case CPU load with effects and six voices. A CPU limit alone has **not** been proven to be the root cause.

## DLY REV has a low-level echo that does not fade

This behavior was reported in 1.30 and confirmed fixed in the tested 1.30.1. The underlying issue is a quantization limit cycle in negative 8-bit feedback samples. If it persists, verify that the *actual* 1.30.1 installer rather than an older 1.30 WAV was installed. REVERB alone has an independent reverb path.

## Update WAV fails

Use the second-generation FM2 only; power with an adapter or fresh batteries. Back up programs/patterns. Enter the updater by holding **FUNC + PLAY** during power-up, connect playback output only to **SYNC IN**, disable computer notifications, EQ, normalization or sound enhancements. If the display reports `Err_xxxx`, retry from update mode with the correct release WAV. Never play updater WAV data through speakers or headphones.

## Loud clicks, slow response or effect overload

The existing source guide identifies 8-stage stereo phaser combined with reverb as a heavy configuration. Try 6/4 stages or MONO. This workaround is not a diagnosis of the Pd switching freeze.

## SysEx backup omissions

Standard Korg dumps may not include STROMBOLI extension blocks for filters, LFOs, effects and pattern motion. Follow [the SysEx specification](../SYSEX_STROMBOLI.md) for extension blocks in addition to the Korg dump. Preserve the order described in that protocol document.

## Reporting a reproducible issue

Record the starting program/pattern, FM/VA/Pd setting, active notes/polyphony, effect types, transport PLAY/STOP, exact control sequence, and whether the same behavior reproduces after a restart. Keep the problematic preset for investigation.

## STROMBOLI answers (1.29–1.31.9)

On the instrument the volca receives STROMBOLI messages (sending from the editor works) but its answers do not reach the computer, through any interface (tested with a Zoom U-24 and MIDI Monitor, 21/12/2026). The editor therefore reads only the Korg part and uses defaults for filter, LFOs, effects, glide, probabilities and the rest; reading patterns in blocks does not work. 1.31.9 moves the answers to the firmware MIDI poll: not enough. Work in progress.
