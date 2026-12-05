# STROMBOLI 1.31.1: repository files

Nothing here is needed to update the volca fm2: use the [release](https://github.com/mongio/stromboli-fm2/releases/latest) zip and the guide. Italian version: [`docs/CARTELLA_TECNICA.md`](../CARTELLA_TECNICA.md).

## Documents

| File | Content |
|---|---|
| `docs/en/GUIDE.md`, `docs/it/MANUALE.md` | Full manual (English, Italian); PDFs in `docs/pdf/` |
| `docs/en/QUICK_REFERENCE.md`, `docs/it/GUIDA_RAPIDA.md` | One-page controls |
| `docs/en/FEATURES.md`, `docs/it/CARATTERISTICHE.md` | All features |
| `docs/en/TROUBLESHOOTING.md`, `docs/it/PROBLEMI_NOTI.md` | Known issues |
| `docs/en/TESTS_1_31.txt`, `docs/PROVE_1_31.txt` | Tests to do on the instrument |
| `docs/en/TECHNICAL_NOTES_1_31.md`, `docs/NOTE_TECNICHE_1_31.md` | Glide internals, space, CPU load |
| `docs/PD_1_30.md`, `docs/RIVERBERO_1_30.md` | Pd engine; plate reverb and DLY REV (Italian) |
| `docs/SYSEX_STROMBOLI.md` | STROMBOLI SysEx format (program and pattern blocks) |
| `docs/diagrams/` | Signal path, engines, storage |
| `docs/archivio/` | Guides, tests and technical notes of 1.13 – 1.30 (historical; English in `docs/archivio/en/`) |

## Sources

| File | Content |
|---|---|
| `src/fm2_129.S` | Audio code in ITCM (0x2000) |
| `src/fm2_129_sram.S` | Non-audio code in SRAM (0x200164B0) |
| `src/fm2_129_flash.S` | Chain, MIDI and effect types in the pattern, in flash (0x0020FC40) |
| `src/fm2_131_glide.S` | 1.31: glide, DRIFT, depth, CC 5 / 65, EDIT descriptors; in RAM at 0x2000EF40 (free tail of section ff12) |
| `src/fm2_131_itcm.S` | 1.31: interrupt stub (0x174C) and the rewritten Korg voice loop (0x11C6, same length); 1.31.1: Pd oscillator in ITCM (0x1D10) without division |
| `editor/stromboli_editor.html` | HTML editor (Chrome / Edge, Web MIDI) |

## Build and checks

| File | Purpose |
|---|---|
| `build_patch.py` | Builds the image from the original Korg 1.12, checking every changed byte |
| `build_release.py` | Install WAV and restore WAV (exact 1.12) in `dist/` |
| `verify_release.py` | Full check: every test, WAV decoding and FSK install |
| `verify_patch.py`, `verify_panel.py`, `verify_114.py` … `verify_131.py` | Tests per version |
| `verify_1301.py`, `test_logica_1_30_1.py` | 1.30.1 fixes (Pd, DLY REV feedback) |
| `baseline/` | Korg 1.12 decoding and the ARM emulator |
| `reference/` | Put the 1.12 restore WAV (or the official Korg zip) here to build; not in the repository |
