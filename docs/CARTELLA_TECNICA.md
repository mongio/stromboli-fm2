# STROMBOLI 1.31.2: file del repository

Per aggiornare il volca fm2 non serve niente di questa pagina: basta lo zip della [release](https://github.com/mongio/stromboli-fm2/releases/latest) e la guida (`docs/GUIDA_1_31.txt`, nello zip `LEGGIMI.txt`). Versione inglese: [`docs/en/REPOSITORY_FILES.md`](en/REPOSITORY_FILES.md).

## Documenti

| File | Contenuto |
|---|---|
| `docs/it/MANUALE.md`, `docs/en/GUIDE.md` | Manuale completo (italiano, inglese); PDF in `docs/pdf/` |
| `docs/it/GUIDA_RAPIDA.md`, `docs/en/QUICK_REFERENCE.md` | Comandi in una pagina |
| `docs/it/CARATTERISTICHE.md`, `docs/en/FEATURES.md` | Tutte le funzioni |
| `docs/it/PROBLEMI_NOTI.md`, `docs/en/TROUBLESHOOTING.md` | Problemi noti |
| `docs/GUIDA_1_31.txt`, `docs/MANUALE_1_31.txt`, `docs/PROVE_1_31.txt` | Guida, manuale sintetico e prove da fare sullo strumento (nello zip: LEGGIMI, MANUALE, PROVE) |
| `docs/en/TESTS_1_31.txt` | Prove in inglese |
| `docs/NOTE_TECNICHE_1_31.md`, `docs/en/TECHNICAL_NOTES_1_31.md` | Glide: ciclo delle voci, interrupt, spazio, carico del processore |
| `docs/PD_1_30.md`, `docs/RIVERBERO_1_30.md` | Motore Pd e riverbero plate / DLY REV |
| `docs/SYSEX_STROMBOLI.md` | Formato SysEx STROMBOLI (blocchi di programma e pattern) |
| `docs/diagrams/` | Schemi: percorso del segnale, motori, dove si salva cosa |
| `docs/archivio/` | Guide, prove e note tecniche delle versioni dalla 1.13 alla 1.30 (storiche) |

## Sorgenti

| File | Contenuto |
|---|---|
| `src/fm2_129.S` | Codice audio in ITCM (0x2000): delay, LOFI, DLY REV, riverbero, modulazioni, filtro, VA e Pd |
| `src/fm2_129_sram.S` | Codice non audio in SRAM (0x200164B0): pannello, pagine, EDIT, clock, parti, blocchi, SysEx |
| `src/fm2_129_flash.S` | Catena, MIDI e tipi di effetto nel pattern, in flash (0x0020FC40) |
| `src/fm2_131_glide.S` | 1.31: glide, DRIFT, dEPt, CC 5 / 65, descrittori EDIT del blocco, tabella dei reciproci del Pd; in RAM a 0x2000EF40 (coda libera della sezione ff12) |
| `src/fm2_131_itcm.S` | 1.31: stub dell'interrupt (0x174C) e ciclo delle voci Korg riscritto (0x11C6, stessa lunghezza); 1.31.1: oscillatore Pd in ITCM (0x1D10) senza divisione |
| `editor/stromboli_editor.html` | Editor HTML (Chrome / Edge, Web MIDI) |

## Costruzione e verifiche

| File | Funzione |
|---|---|
| `build_patch.py` | Costruisce l'immagine dall'originale Korg 1.12, controllando ogni byte cambiato |
| `build_release.py` | WAV di installazione e di ripristino (1.12 esatta) in `dist/` |
| `verify_release.py` | Verifica completa: tutte le prove, decodifica e installazione FSK dei WAV |
| `verify_patch.py`, `verify_panel.py` | Prove ereditate dalla 1.13 e raccolta di tutte le prove |
| `verify_114.py` … `verify_129.py` | Prove delle funzioni introdotte in ogni versione (1.14 – 1.30) |
| `verify_1301.py`, `test_logica_1_30_1.py` | Correzioni della 1.30.1 (Pd, ora sul codice ITCM della 1.31.1; feedback del DLY REV) |
| `verify_131.py` | 1.31: glide spento identico al ciclo Korg, modi, drift, EDIT, CC, parti, processore; 1.31.1: Pd ITCM confrontato con il Pd 1.30 |
| `baseline/` | Decodifica dell'originale Korg 1.12 ed emulatore ARM |
| `reference/` | Qui va il WAV di ripristino 1.12 (o lo zip ufficiale Korg) per costruire; non è nel repository |
