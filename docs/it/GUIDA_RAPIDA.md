# STROMBOLI 1.31.6 — Guida rapida

**Solo per volca fm2 di seconda generazione.**

| Azione | Comando |
|---|---|
| Aprire pagine aggiuntive | `FUNC + EDIT` |
| Cambiare pagina | `OCTAVE + / −` |
| Modificare il valore | `VELOCITY slider` |
| Modificare il programma | `EDIT → OPERATOR ± → PROGRAM knob → VELOCITY` |
| Scegliere il motore | `EDIT → operator A → EnGn = FM / VA / Pd` |
| Effetto modulazione | `FUNC + 3 (OFF → CHORUS → PHASER → TREMOLO)` |
| Effetto ambiente/ritardo | `FUNC + 4 (OFF → REVERB → DELAY → LOFI → DLY REV)` |
| Pagine effetti | `FUNC + EDIT → FX / dt / Fb` |
| Pagine modulazione | `FUNC + EDIT → MOD / rt / rS (Fo)` |
| Program Change on/off (1.31.3) | accensione con `FUNC`, tasto 10: `PrgCh  On` / `PrgCh Off`, REC salva |
| Pd (1.31.4) | due linee CZ: OP1, OP2 (8 forme CZ, intonazione propria), OP3 = rumore, OP4 = DCW; ALGORITHM 1 MIX, 2 OCT, 3 RING, 4 N2 (1.31.5; VA 1–8); OPERATOR salta OP5–6; PARAMETER salta frequenza e WAvE di OP3/OP4 (1.31.6) |
| EDIT in tondo (1.31.2) | PARAMETER: indietro dal primo parametro → ultimo (in A: dEPt, GLcU, GLti, GLId); OPERATOR − da 1 → A |
| Glide (1.31) | `EDIT → operator A → GLId (OF / On / LE / dr), GLti, GLcU, dEPt`; MIDI CC 5 tempo, CC 65 on/off |
| Filtro dal vivo | `FUNC + TRANSPOSE (cutoff); FUNC + VELOCITY (resonance)` |
| Attivare/disattivare scala | `FUNC + SAVE` |
| Sustain virtuale | `FUNC + OCTAVE +` |
| Comportamento HOLD | `FUNC + OCTAVE −` |
| Impostazioni catena | `FUNC + EDIT → CR` |
| Split/layer | `FUNC + EDIT → PA / Pb / PC` |
| Salvare programma | `SAVE` |
| Salvare pattern | `WRITE / FUNC + MEMORY (come descritto nel manuale)` |

## Ordine pagine FUNC + EDIT

`P → C → GL → HU → OC → SC → tn → MOD → rt → rS → FX → dt → Fb → dr → Mu → rA → ti → CR → PA → Pb → PC`

## Dove si salvano le modifiche

| Programma (SAVE) | Pattern (WRITE) |
|---|---|
| Motore, forme operatori, filtro, LFO filtro | Step, motion, parti, effetti, motion filtro |

> **Problema noto:** Alcuni passaggi FM → Pd durante l'esecuzione possono bloccare il Volca. Con preset problematici interrompi PLAY e rilascia le note prima del cambio.
