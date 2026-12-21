# STROMBOLI 1.31.9 — Caratteristiche complete

**Ambito:** STROMBOLI 1.30.1. Basato sulla documentazione originale 1.30 e sulla correzione delay confermata su hardware. Non tutte le combinazioni sono state verificate sullo strumento.

## Sintesi

| Funzione | Descrizione | Accesso |
|---|---|---|
| **FM, 6 voci** | FM classica a sei operatori con forme d'onda alternative per ogni operatore. | `EDIT → operator → WAvE` |
| **Virtual Analog (VA)** | Due oscillatori, sub/rumore, modulazione PWM e intonazione del secondo oscillatore; otto modi (ALGORITHM 1–8). In EDIT solo gli operatori (OP1–5) e i parametri che usa. | `EDIT → A → EnGn VA` |
| **Phase Distortion (Pd)** | Due linee in stile Casio CZ (OP1, OP2) con le 8 forme CZ, rumore da OP3, DCW dall'inviluppo di OP4; quattro modi (MIX, OCT, RING, N2). In EDIT solo OP1–4 e i parametri che usa. | `EDIT → A → EnGn Pd` |
| **Assegnazione delle voci** | Sei voci complessive condivise fino a tre parti, con limiti per parte. | `FUNC + EDIT → PA / Pb / PC` |

## Programmazione timbrica

| Funzione | Descrizione | Accesso |
|---|---|---|
| **Otto forme d'onda FM** | Si, HA, 34, PU, AL, db, dA, Hb. | `EDIT → operator WAvE` |
| **Filtro** | Filtro 12 dB per voce LP / BP / HP con taglio, risonanza, inviluppo, tracking e dinamica. | `EDIT → A → FLtr / CUtF / rESo` |
| **Due LFO del filtro** | Due LFO con forme, velocità, profondità, destinazioni e sincronizzazione. | `EDIT → A → L1… / L2…` |
| **Cutoff e risonanza dal vivo** | Comandi rapidi e MIDI CC 74 / 71; motion registrabile sui passi. | `FUNC + TRANSPOSE / VELOCITY` |
| **Glide (1.31)** | OFF / ON / LEGATO / DRIFT, tempo da 5 ms a 3 s, tempo costante o velocità costante, instabilità (dEPt: deriva lenta di tipo analogico, partenza casuale in DRIFT, operatori scordati sopra 50); salvato nel programma; MIDI CC 5 / 65. | `EDIT → A → GLId / GLti / GLcU / dEPt` |

## Effetti

| Funzione | Descrizione | Accesso |
|---|---|---|
| **Effetti di modulazione** | CHORUS / PHASER / TREMOLO, alternativi; opzioni stereo. | `FUNC + 3; MOD / rt / rS` |
| **Effetti ambiente/ritardo** | REVERB (plate), DELAY, LOFI, DLY REV, una modalità alla volta. | `FUNC + 4; FX / dt / Fb` |
| **DLY REV** | Eco sporca a 8 bit fino a 640 ms nel plate; risolto il residuo di feedback in 1.30.1. | `FX DLY REV; dt / Fb` |
| **LOFI tipo nastro** | Wow, flutter, ripetizioni più scure, saturazione, possibile autooscillazione oltre 100. | `FX LOFI; dt / Fb` |

## Sequencer

| Funzione | Descrizione | Accesso |
|---|---|---|
| **Probabilità e condizioni** | Probabilità P/C per passo, GL globale e comandi rapidi. | `FUNC + EDIT → P / C / GL` |
| **Direzione del pattern** | Avanti, indietro, pendolo, casuale. | `dr` |
| **Mutazione** | Mutazione delle note nella scala con estensione regolabile. | `Mu` |
| **Ratchet, microtiming, swing** | Ripetizioni, spostamenti temporali e swing. | `rA / ti` |
| **Humanize e ottava** | Variazioni di dinamica e salto casuale di ottava. | `HU / OC` |
| **Catena libera** | Catene in ordine libero con ripetizioni e registrazione. | `CR` |

## Esecuzione, MIDI e salvataggi

| Funzione | Descrizione | Accesso |
|---|---|---|
| **Split e layer** | Fino a tre parti con split, layer, zone di dinamica e parametri MIDI. | `PA / Pb / PC` |
| **Nuovi arpeggiatori** | Up/down, convergente, divergente, pedal e chord, con MIDI OUT. | `ARP TYPE` |
| **Scale musicali** | 15 scale, tonica selezionabile e correzione opzionale del sequencer. | `FUNC + SAVE; SC / tn` |
| **HOLD** | Sustain virtuale, riavvio o spegnimento della nota. | `FUNC + OCTAVE + / −` |
| **SysEx esteso** | Blocchi specifici STROMBOLI per programmi e pattern in aggiunta ai dump Korg. | [Specifica SysEx](../SYSEX_STROMBOLI.md) |
| **Salvataggi** | SAVE per il suono; WRITE per pattern, effetti e motion. | `SAVE / WRITE` |

## Problema noto

**Il passaggio FM → Pd da alcuni programmi durante l'esecuzione può ancora bloccare lo strumento.**

**Non inclusi nella 1.30.1:** SMART MORPH, FM1 LINK.

[Manuale](MANUALE.md) · [Guida rapida](GUIDA_RAPIDA.md)
