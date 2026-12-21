# STROMBOLI 1.31.9 — Manuale utente

**Firmware alternativo per Korg volca fm2 · Edizione italiana · 20 dicembre 2026**

> **Firmware indipendente, non ufficiale. Solo per il Korg volca fm2 di seconda generazione.** Non installarlo sul volca fm di prima generazione. Esegui il backup di programmi e pattern prima di aggiornare. I file WAV di aggiornamento contengono **dati**, non musica: collegali esclusivamente a **SYNC IN**, mai a casse o cuffie.

## Leggere prima: versione e sicurezza

Questo manuale documenta tutte le funzioni introdotte fino a STROMBOLI **1.30**, indicando qui sotto le **modifiche correttive della 1.30.1**. Le sezioni dettagliate successive conservano la documentazione originale 1.30, compresi gli esempi del display e i nomi storici dei file di compilazione; per il nome esatto del WAV 1.30.1 consulta l'archivio della release corrispondente. **Non** utilizzare un WAV della 1.30 al posto dell'installer 1.30.1.

- **Verificato sull'hardware reale:** DLY REV lasciava in precedenza una coda debolissima ma infinita con feedback inferiore a 100. La correzione 1.30.1 elimina questo residuo numerico; il riverbero autonomo rimane invariato.
- **Ulteriore correzione ai sorgenti:** mappatura degli indici delle forme d'onda dell'oscillatore PD e controllo dei limiti. Questa modifica **non** costituisce una soluzione confermata al crash durante il cambio di motore.
- **Problema noto fino alla 1.31.2:** passando da **alcuni preset FM** al motore **Pd** mentre si suonano note o un pattern, o con impostazioni Pd molto cariche, il display poteva sfarfallare oppure lo strumento poteva bloccarsi. La causa era il carico del processore: il Pd usava tutto il motore VA più l'oscillatore a distorsione di fase. Nella **1.31.3** il Pd ha un motore proprio, molto più leggero (vedi «Novità della 1.31.3»).
- La versione mostrata dal bootloader Korg può rimanere intenzionalmente **1.11**, per consentire il ripristino tramite l'aggiornamento ufficiale 1.12; la guida storica 1.30 descrive anche una schermata separata con la versione beta. Non affidarti alla sola dicitura storica per identificare un'immagine 1.30.1 compilata separatamente.

## Novità della 1.31.9 — risposte STROMBOLI (ancora da sistemare)

**Problema noto (prima prova sullo strumento, 21/12/2026):** le risposte STROMBOLI ancora non arrivano al computer. L'editor legge solo la parte Korg di programmi e pattern e mette i valori di default per la parte STROMBOLI; la lettura a blocchi non funziona. L'invio al volca funziona. Non rimandare al volca, dopo averli letti con l'editor, suoni o pattern con impostazioni STROMBOLI a cui tieni.

Fino alla 1.31.8 il volca riceveva i messaggi STROMBOLI ma non mandava mai le risposte: leggendo un programma o un pattern, l'editor metteva in silenzio i valori di default per filtro, LFO, effetti, glide, probabilità, condizioni e il resto (motore e forme d'onda invece arrivavano, perché viaggiano nel dump Korg). Ora le risposte partono dal ciclo MIDI del firmware, come i dump Korg. Lo stesso vale per la lettura dei pattern a blocchi (da confermare sullo strumento).

## Novità della 1.31.8 — correzione e tastiera

La 1.31.7 sullo strumento non rispondeva alle richieste a blocchi: il codice stava in una zona di memoria usata dalla pila del processore. La 1.31.8 lo sposta in una zona sicura (da confermare sullo strumento). Nell'editor ci sono anche una **tastiera su schermo** in basso (due ottave, mouse o tasti A W S E D F T G Y H U J K, Z / X per l'ottava, velocity regolabile) e il pulsante **Program Change** (programma 1–64 sul canale scelto).

## Novità della 1.31.7 — lettura dei pattern a blocchi (editor)

Per le interfacce MIDI che perdono i SysEx lunghi, come la **Zoom L6max** (dopo il dump Korg di un pattern, 2196 byte, smette di far passare il MIDI finché non si stacca l'USB), l'editor può leggere i pattern in **16 messaggi corti** da 148 byte. Si attiva con la casella **"pattern a blocchi"** in alto nell'editor (la scelta resta memorizzata). Sul volca non cambia nulla: il pattern letto a blocchi è lo stesso del dump Korg. L'invio dei pattern al volca resta il dump Korg.

## Novità della 1.31.6 — PARAMETER con i soli parametri del motore

In EDIT anche la manopola **PARAMETER** salta, come già OPERATOR, i parametri che il motore non usa: per ogni motore compaiono solo i parametri che fanno davvero qualcosa. In **FM** non cambia niente.

| Motore | Operatore | Parametri saltati | Perché |
|---|---|---|---|
| VA | OP3 (sub/rumore) | OSCM FreC FrEf dEtU | il sub segue OSC 1, il rumore non ha intonazione (resta WAvE: S1, S2, no) |
| VA | OP4 (PWM), OP5 (intonazione OSC 2) | OSCM FreC FrEf dEtU WAvE | sono solo inviluppi |
| Pd | OP3 (rumore), OP4 (DCW) | OSCM FreC FrEf dEtU WAvE | sono solo inviluppi |
| VA, Pd | pagina A | FdbK | il feedback è solo dell'FM |

Restano tutti i parametri dell'inviluppo, OLvL, la scala di livello, OrS, AMS e KvS, che negli operatori-inviluppo contano. Se con OPERATOR arrivi su un operatore mentre sei su un parametro che lì non c'è (per esempio FreC passando da OP2 a OP3 nel Pd), il display va su **OLvL**. Nessun costo per il suono: cambia solo la navigazione; i valori salvati non vengono toccati.

## Novità della 1.31.5 — ALGORITHM con i soli modi del motore

In **VA** e **Pd** la manopola ALGORITHM copre, per tutta la sua corsa, solo i modi che il motore ha davvero; il display mostra il numero del modo. In **FM** restano i 32 algoritmi.

| Motore | Posizioni | Modi |
|---|---|---|
| VA | 1–8 | 1 MIX, 2 SYNC, 3 RING, 4 FM, 5 SYNC+FM, 6 MIX con OSC 2 un'ottava sopra, 7 RING + SUB, 8 CROSS |
| Pd | 1–4 | 1 **MIX** (somma delle linee), 2 **OCT** (linea 2 un'ottava sopra la sua intonazione), 3 **RING** (le linee moltiplicate), 4 **N2** (somma, il rumore di OP3 solo sulla linea 2: linea 1 pulita) |

I nuovi modi Pd pesano pochissimo: circa +1,5% di processore rispetto alla 1.31.4 (Pd a due linee 78%, caso più pesante con due linee `r3`, rumore ed effetti 91%, picchi 98%; VA con tutto 94%). **Compatibilità:** i programmi salvati con valori più alti suonano come prima (il VA legge sempre i modi a gruppi di 8; nel Pd 3, 7, 11… restano RING, 1, 5, 9… MIX); un programma Pd con ALGORITHM 2, 6, 10… ora suona OCT, con 4, 8, 12… N2 (conta solo se OP3 ha livello). Anche il motion e il MIDI della manopola seguono le nuove posizioni.

## Novità della 1.31.4 — Pd più CZ, operatori inutilizzati saltati

### Le 8 forme del Casio CZ su entrambe le linee

`WAvE` di **OP1** e **OP2** in Pd ha ora le 8 forme del CZ:

| Display | Forma | Con DCW aperto |
|---|---|---|
| `SA` | dente di sega | dente brillante |
| `Sq` | quadra | quadra |
| `PU` | impulso | impulso stretto |
| `rE` | risonante I (finestra a dente) | risonanza che scende a ogni ciclo |
| `dS` | doppio seno | due archi per ciclo, verso l'ottava sopra |
| `SP` | dente-impulso | mezzo dente, poi piatto |
| `r2` | risonante II (finestra a triangolo) | risonanza che sale e scende |
| `r3` | risonante III (finestra a trapezio) | risonanza piena, poi che scende |

Con DCW chiuso (OP4 a 0) SA, Sq, PU, dS e SP sono la sinusoide; le tre risonanti hanno sempre la loro finestra. OP2 non ha più `Si`: la sinusoide si ottiene con DCW a 0 (un programma con OP2 su `Si` ora suona `dS`).

### OP3 = rumore (noise modulation del CZ)

Il **livello** di OP3 dice quanto rumore entra, il suo **inviluppo** quando (solo all'attacco per un soffio o una percussione, sempre per suoni sporchi). Come nel CZ il rumore sporca l'intonazione delle due linee da dentro, non si aggiunge come suono separato. OP3 a livello 0 = nessun rumore, suono identico alla 1.31.3.

### OPERATOR salta gli operatori inutilizzati

In EDIT, OPERATOR +/− gira solo sugli operatori che il motore usa:

| Motore | Giro di OPERATOR |
|---|---|
| FM | 1 2 3 4 5 6 A |
| VA | 1 2 3 4 5 A (OP6 non usato) |
| Pd | 1 2 3 4 A (OP5, OP6 non usati) |

Sul display `WAvE` mostra anche il ruolo: in Pd OP3 `no` (rumore), OP4 `dC` (DCW).

**Processore** (6 voci, filtro con due LFO, nell'emulatore): Pd a due linee 77% (80% con effetti); con il rumore 85% (88%); caso più pesante, due linee risonanti `r3` + rumore + effetti, 90% (picchi 96%). VA con tutti gli operatori: 91% (94%). Il Pd resta sotto il VA anche con tutto acceso.

## Novità della 1.31.3 — Pd leggero, Program Change

### Motore Pd: due linee in stile Casio CZ

Fino alla 1.31.2 il Pd era il motore VA completo (due oscillatori, sub/rumore, PWM, intonazione di OSC 2, SYNC/FM/CROSS) con OSC 1 a distorsione di fase: con il filtro acceso arrivava al 94–97% del processore e, girando ALGORITHM o con impostazioni cariche, il display tremava o il volca si bloccava. Dalla 1.31.3 il Pd ha un motore suo, essenziale come un Casio CZ: **due linee a distorsione di fase con un solo inviluppo DCW**. Con sei voci, filtro e due LFO lavora intorno al 74% (78% con chorus/phaser e riverbero/delay), meno del VA (90–93%).

| Operatore | Funzione in Pd |
|---|---|
| OP1 | linea 1 — WAvE `SA` `Sq` `PU` `rE`; rapporto/detune, livello, inviluppo |
| OP2 | linea 2 — stesse forme (`tr` suona come `rE`) più `Si` sinusoide; intonazione propria (rapporto e detune: ottave, quinte, battimenti come il CZ «1+2'»); livello 0 = linea spenta |
| OP4 | DCW — il suo inviluppo apre la forma di **entrambe** le linee (0 = sinusoide pura) |
| OP3, OP5, OP6 | non usati (dalla 1.31.4 OP3 = rumore) |

ALGORITHM: **RING** (3, 7, 11, …) moltiplica le due linee, tutti gli altri valori le **sommano** (dalla 1.31.5 quattro modi: MIX, OCT, RING, N2). Niente sub/rumore, niente inviluppo di intonazione di OSC 2, niente SYNC/FM/CROSS: sono le parti che pesavano di più.

**Compatibilità:** un programma Pd con il solo OSC 1 (OP2 a livello 0) suona identico alla 1.31.2. Nei programmi Pd che usavano OSC 2, sub/rumore o l'inviluppo di OP5 cambia il suono: OSC 2 diventa una seconda linea a distorsione di fase, sub/rumore e OP5 non suonano più. VA e FM non sono cambiati. Glide, dEPt, filtro ed effetti funzionano come prima.

### Program Change

- **Ricezione accesa/spenta:** nuovo parametro globale, **tasto 10** del menu all'accensione con FUNC (vedi «Program Change (MIDI IN)»). Display `PrgCh  On` / `PrgCh Off`, LED acceso = ricezione attiva. Si salva con REC come gli altri parametri globali Korg. Di serie è acceso, come prima.
- **Stesso programma ignorato:** un Program Change uguale al programma in uso non ricarica il suono e non tocca il display (per esempio un sequencer che lo invia a ogni Play). Attenzione: se stai modificando un suono senza averlo salvato e arriva lo stesso numero, le modifiche restano (prima venivano perse).

## Novità della 1.31.2 — EDIT in tondo

In EDIT l'encoder **PARAMETER** gira in tondo: indietro dal primo parametro vai all'ultimo, avanti dall'ultimo torni al primo. In pagina A, girando indietro dalla prima voce arrivi subito a `dEPt`, `GLcU`, `GLti`, `GLId`; negli operatori 1–6 dal primo parametro a `WAvE`. Anche **OPERATOR +/−** gira in tondo: da 1 con − vai subito in A, da A con + torni a 1.

## Novità della 1.31.1 — Motore Pd più leggero

Con il filtro acceso il motore Pd bloccava il volca anche senza effetti. Nella 1.31.1 l'oscillatore Pd gira dalla memoria veloce del processore (ITCM), come il VA, e non esegue più una divisione a ogni campione di ogni voce: usa una tabella di reciproci. Le forme SA, Sq, PU e rE suonano come prima (differenze sotto i -50 dB, identiche con DCW a 0). Il resto del firmware non è cambiato.

## Novità della 1.31 — Glide (portamento), DRIFT e dEPt

Il glide fa scivolare l'intonazione da una nota all'altra. Si regola in **EDIT, pagina A, dopo L2dv** e si salva nel programma con SAVE: ogni preset ha il suo glide.

| Display | Parametro | Valori |
|---|---|---|
| `GLId` | modo | `OF` spento · `On` sempre · `LE` legato · `dr` drift |
| `GLti` | tempo per arrivare alla nota | `00` nessuno · `01` = 5 ms … `99` = 3 s |
| `GLcU` | curva | `ti` tempo costante · `SP` velocità costante (GLti = un'ottava) |
| `dEPt` | instabilità dell'intonazione, in tutti i modi | `00`–`99` |

- **On:** ogni nota parte dall'ultima nota suonata (della stessa parte) e scivola fino alla sua. Funziona anche in polifonia: in un accordo ogni voce parte dalla nota prima, quindi l'accordo "piove" dalla nota precedente.
- **LE (legato):** scivola solo se un altro tasto è ancora premuto quando parte la nota nuova, come sui synth monofonici (Moog, TB-303). Note staccate: nessun glide. Col sequencer servono step legati o gate lunghi.
- **dr (drift):** ogni nota parte da un'intonazione a caso vicina alla sua e ci arriva in GLti. `dEPt` decide quanto lontano (50 = fino a un semitono sopra o sotto, 99 = due). Negli accordi ogni voce arriva da una parte diversa: l'accordo "sboccia" e le voci battono tra loro.
- **GLcU:** con `ti` il glide dura sempre GLti, qualunque sia l'intervallo; con `SP` GLti è il tempo per un'ottava: un semitono è rapidissimo, due ottave sono lente, come nei synth analogici.
- **dEPt** (`00` = intonazione pulita come sempre): deriva lenta e casuale di ogni voce mentre la nota suona, come gli oscillatori analogici (fino a circa un quarto di semitono a 99), con battimenti tra le voci; con `OF` è un "drift analogico" senza portamento. Con On e LE ogni scivolata è un po' diversa (tempo). Con dr è la distanza di partenza. Sopra 50, all'inizio di ogni nota anche gli operatori della stessa voce si scordano tra loro (fino a circa 30 cent): in FM il timbro diventa instabile, a tratti inarmonico; in VA e Pd OSC 1 e OSC 2 battono.
- **MIDI** (canale del volca, ricezione MIDI attiva): **CC 5** tempo del glide, **CC 65** glide acceso/spento (acceso = On se era spento; spento = OF).

Il glide sposta tutti gli operatori della voce insieme (come il pitch EG): il timbro FM non cambia mentre la nota scivola.

**Compatibilità:** i programmi salvati prima della 1.31 hanno il glide spento. Le impostazioni stanno nei byte 37–40 del blocco STROMBOLI del programma, che erano sempre a 0: un programma con il glide resta valido anche con la 1.30.1, che lo ignora. La parte DX7 del programma non cambia, quindi l'importazione DX7 non è toccata (le voci importate partono con il glide spento).

**Processore:** nessun costo con il glide spento. Mentre una voce scivola o deriva il carico sale di poco (circa lo 0,6% con tutte e sei le voci in drift). Nota emersa nelle prove della 1.31: le combinazioni più pesanti della 1.30.1 (sei voci Pd o VA con tutti gli operatori accesi, filtro con due LFO, phaser a 8 stadi e riverbero o DLY REV) superano già nell'emulatore il budget di alcuni campioni; se con impostazioni così senti blocchi o crepitii, alleggerisci il suono.

## Orientarsi nella documentazione

- [Elenco completo delle caratteristiche](CARATTERISTICHE.md)
- [Guida rapida ai comandi e all'esecuzione](GUIDA_RAPIDA.md)
- [Risoluzione dei problemi e problemi noti](PROBLEMI_NOTI.md)
- [Manuale inglese](../en/GUIDE.md)
- [Specifica tecnica SysEx (repository originale)](../SYSEX_STROMBOLI.md)

## Comprendere il percorso del segnale

Consulta il [diagramma del percorso audio](../diagrams/signal-path.svg), [i tre motori di sintesi](../diagrams/engines.svg) e [l'organizzazione dei salvataggi di programmi e pattern](../diagrams/storage.svg).

**Schema generale:** sei voci condivise fra i motori di programma FM, VA e Pd → filtro per voce → chorus/phaser/tremolo condivisi → riverbero/delay/LOFI/DLY REV condivisi → uscite audio. L'implementazione originale ha alcune limitazioni specifiche dei motori e delle parti; consulta le sezioni dettagliate.

---

## Riferimento dettagliato (guida originale STROMBOLI 1.30, conservata)

> Il riferimento seguente è intenzionalmente mantenuto a partire dalla documentazione del progetto, invece di riscriverlo sulla base di supposizioni. I nomi originali dei file di release, le formulazioni sullo stato dei test e alcune descrizioni meno recenti dei menu degli effetti riguardano la **1.30**, non l'installer di manutenzione 1.30.1. In particolare, **DLY REV** è un'ulteriore scelta di FUNC+4/FX anche dove una lista storica non la riporta; **EnGn comprende anche Pd** quando una vecchia tabella cita soltanto FM/VA. Le note di rilascio attuali e l'addendum finale hanno la precedenza.

Patch beta del firmware per Korg volca fm2 (seconda generazione, con MIDI OUT), applicata al firmware ufficiale 1.12.
Indipendente e non ufficiale: non è una release Korg. Le versioni 1.21 e 1.22 sono state provate su un volca fm2 reale (novembre 2026); la 1.23 (correzione del livello del chorus, phaser più pronunciato, direzione di riproduzione e mutazione delle note) è stata verificata nell'emulatore; la 1.24 (ratchet, microtiming e swing, LOFI più sporco, ordine delle pagine) è stata verificata nell'emulatore (`verify_release.py`) e su un volca fm2 reale. Le versioni 1.25 (tre parti: split e layer), 1.26 (filtro e LFO per voce), 1.27 (forme d'onda degli operatori FM), 1.28 (EDIT esteso, motore VA), 1.29 (VA semplificato, etichette EDIT in stile Korg, motion degli effetti e del filtro salvati nel pattern, rotazione degli effetti con FUNC + 3 / 4, filtro per parte) e 1.30 (riverbero plate ampio e morbido: Fb = durata della coda, dt in LIBERO = smorzamento; SysEx STROMBOLI per gli editor, vedi `docs/SYSEX_STROMBOLI.md`; DLY REV, quarta scelta di FUNC + 4: eco sporco a 8 bit fino a 640 ms che entra nel riverbero, dt = tempo dell'eco, Fb = ripetizioni; motore Pd: EnGn = Pd, il VA con OP1 come oscillatore a distorsione di fase in stile Casio CZ, forme SA Sq PU rE, inviluppo OP4 = DCW; LED EDIT acceso nelle pagine FUNC + EDIT) sono state verificate soltanto nell'emulatore.

> **Solo per volca fm2** (seconda generazione, 2022: sei voci, MIDI IN e OUT su minijack TRS da 3,5 mm). Non è adatto al primo volca fm (2016: tre voci, solo MIDI IN DIN a 5 poli): il firmware è differente, non installarlo su quel modello.

Il pannello mostra in alcuni punti parole italiane; trovi un glossario alla fine.

> **I file WAV contengono dati: non riprodurli su casse o cuffie.** Collega l'uscita audio del computer esclusivamente all'ingresso **SYNC IN** del volca.

## Installazione: procedura originale 1.30 (controllare il nome della release 1.30.1)

1. Esegui il backup di pattern e programmi tramite SysEx.
2. Usa l'alimentatore oppure batterie nuove.
3. Facoltativamente, controlla i file con `VERIFICA_FILE.command` (macOS) o `VERIFICA_FILE.bat` (Windows).
4. Su Mac: attiva Non disturbare, disattiva gli effetti sonori, usa QuickTime Player con volume alto. Collega l'uscita cuffie a SYNC IN.
5. Accendi tenendo premuti **FUNC + PLAY**: sul display compare `uPdatE`.
6. Riproduci `01_INSTALLA_FM2_1_30.wav`: compare `SYS_000` … `SYS_100`, poi `End`.
7. Accendendo con REC premuto viene mostrata la versione **1.11**: è intenzionale (permette sempre di installare l'updater ufficiale Korg 1.12 sopra la beta). Per vedere la versione beta: FUNC + EDIT, OCTAVE + due volte (modalità GL), tasto 16: `BETA 1.30`.

Se compare `Err_xxxx`, riparti dal punto 5, controllando volume e notifiche.

**Ritorno all'originale:** riproduci `02_RIPRISTINA_ORIGINALE_1_12.wav` (ripristina Korg 1.12 byte per byte) oppure l'updater ufficiale Korg `volca_fm2_sys_112.wav`, con la stessa procedura. I pattern rimangono compatibili: il firmware Korg ignora i dati aggiuntivi.

## La pagina FUNC + EDIT

Tieni premuto **FUNC** e premi **EDIT** per aprire la pagina; **FUNC** oppure **EDIT** la chiudono. **OCTAVE +/−** passa da una modalità all'altra; lo **slider VELOCITY** imposta il valore; in alcune modalità il tasto **16** seleziona un'opzione. PLAY continua ad avviare e fermare l'esecuzione. Quando la pagina è aperta, il LED EDIT resta acceso.

Ordine delle modalità:

    P → C → GL → HU → OC → SC → tn → MOD → rt → rS → FX → dt → Fb → dr → Mu → rA → ti → CR → PA → Pb → PC → (ritorno a P)

Dalla 1.24 le pagine di modulazione (MOD, rt, rS) precedono quelle degli effetti (FX, dt, Fb), come nella catena audio: voci → chorus / phaser / tremolo → riverbero / delay (alimentato dal segnale modulato, sommato in mono) → uscita.

| Modalità | Display | Cosa imposta |
|---|---|---|
| P | `05 P050` | probabilità dello step selezionato (tasti 1–16 per scegliere lo step) |
| C | `05 C 1-2` | condizione dello step selezionato |
| GL | `GL P100` | probabilità dell'intero pattern; tasti 1–8 per i comandi rapidi, tasto 16 per la versione |
| HU | `HU 07` | humanize (velocity) 0–15 |
| OC | `OC 03` | ottava casuale 0–15 |
| SC | `SC MAG ON` | scala; tasto 16 = applicare la scala anche al sequencer (SEQ SI / SEQ NO) |
| tn | `tn REb` | tonica della scala |
| FX | `FX DELAY` | effetto: REVRB / DELAY / LOFI (salvato nel pattern) |
| dt | `dt 3-16` / `dt  257ms` | tempo del delay; tasto 16 = SYNC / LIBERO |
| Fb | `Fb 050 MO` | feedback del delay; tasto 16 = MONO / PING PONG |
| MOD | `PHASER` | modulazione al posto del chorus Korg: CHORUS / PHASER / TREMOLO (salvata nel pattern); tasto 16 = STEREO / MONO (phaser), PAN / MONO (tremolo) |
| rt | `rt 1-1` / `rt 2016ms` | velocità di phaser / tremolo (durata di un ciclo); tasto 16 = SYNC / LIBERO |
| rS / Fo | `rS 050  6` / `Fo 000` | risonanza del phaser (tasto 16 = 4 / 6 / 8 stadi) / forma del tremolo |
| dr | `dr AVANTI` | direzione del pattern: AVANTI / INDIET / PENDOL / CASO (salvata nel pattern) |
| rA | `05 r2 75C` | ratchet dello step selezionato: 1–4 colpi, probabilità, andamento (premi di nuovo il tasto dello step) |
| ti | `05 ti-12` / `SWING 58` | microtiming dello step selezionato −36…+36 tick; premi di nuovo il tasto dello step = swing del pattern |
| Mu | `Mu 030  3` | mutazione delle note nella scala 0–100%; tasto 16 = intervallo ±3 / ±7 gradi (salvato nel pattern) |
| CR | `CR OFF` | catena: OFF = catena Korg / ON = catena libera con registrazione; tasto 16 = REC AUTO / REC FISSO |

## Probabilità e condizioni degli step (P, C, GL)

- Ogni step ha una probabilità da 0 a 100%. Con 100% suona sempre, con 0% non avvia mai nuove note. La decisione è per step: un accordo viene suonato o saltato interamente. Uno step saltato mantiene la propria durata; le note tenute (TIE) vengono rilasciate normalmente.
- Le **condizioni** fanno suonare uno step solo in determinati passaggi del pattern: `1-2` nel primo di ogni due passaggi, `2-2` nel secondo di ogni due, `1-3` … `3-3`, `1-4` … `4-4`, `1ST` solo al primo passaggio dopo PLAY, `N1ST` in ogni passaggio tranne il primo. Ordine della decisione: mute/rest Korg → condizione → probabilità.
- **GL** ridimensiona tutte le probabilità del pattern: probabilità effettiva = probabilità dello step × GL / 100.
- **Comandi rapidi** in GL (tasti 1–8): 1 tutti gli step al 100%, 2 tutti al 75%, 3 tutti al 50%, 4 tutti al 25%, 5 valori casuali 25/50/75/100%, 6 copia probabilità e condizione dello step selezionato su tutti gli step, 7 disattiva tutte le condizioni, 8 reset (tutti al 100%, nessuna condizione, GL 100). Il tasto 16 mostra la versione beta.
- Le impostazioni vengono salvate nel pattern (salva normalmente con FUNC + MEMORY). Il firmware Korg ignora questi dati.

## HOLD

- **FUNC + OCTAVE +**: attiva/disattiva HOLD (`HOLD ON` / `HOLD OFF`). Funziona come un pedale sustain per tastiera e note MIDI; non trattiene le note del sequencer. Non viene salvato.
- **FUNC + OCTAVE −**: definisce cosa accade premendo un tasto su una nota tenuta: `T RIPARTE` (la riavvia; con l'arpeggiatore, un nuovo accordo sostituisce quello tenuto) oppure `T SPEGNE` (spegne quella nota). Utile per i drone senza arpeggiatore.

## Arpeggiatore

- La manopola **ARP TYPE** ha 17 posizioni: i 10 tipi Korg, poi `UPdn1`–`UPdn3` (su-giù su 1–3 ottave), `Conv` (convergente), `dIvr` (divergente), `PEdL` (pedale: la nota più bassa alternata alle altre), `Chrd` (accordo ripetuto).
- Il tipo viene salvato nel pattern. Nel firmware Korg, un pattern con una modalità nuova suona come Rise1.
- Le note dell'arpeggio vengono trasmesse su **MIDI OUT** (minijack TRS da 3,5 mm).

## Scale (SC, tn)

- **FUNC + SAVE**: scala attiva/disattiva (`SCALA ON` / `SCALA OFF`). Tastiera e note MIDI vengono corrette sulla nota più vicina della scala (in caso di parità, quella più alta). La registrazione memorizza la nota corretta.
- 15 scale: CROM (cromatica), MAG (maggiore), MIN (minore naturale), ARM (minore armonica), DOR (dorica), FRI (frigia), LID (lidia), MIS (misolidia), PMA / PMI (pentatonica maggiore / minore), BLU (blues), TON (toni interi), HIR (Hirajoshi), INS (In Sen), ARA (doppia armonica).
- **tn**: tonica, visualizzata con i bemolli (`REb` = Do♯/Re♭, `MIb`, `SOLb`, `LAb`, `SIb`; DO RE MI FA SOL LA SI = C D E F G A B), dato che il display non ha il simbolo del diesis.
- Tasto 16 nella pagina SC: `SEQ SI` corregge anche il sequencer durante la riproduzione (il pattern non viene modificato); `SEQ NO` lo lascia invariato.
- Impostazioni globali, non salvate: all'accensione scala disattivata, MAG, DO, SEQ NO.

## Humanize e ottava casuale (HU, OC)

- **HU** 0–15: variazione casuale della velocity ± 3 × livello sulle note del sequencer.
- **OC** 0–15: ogni nota del sequencer salta di un'ottava in alto o in basso con probabilità livello/15 (rimanendo nella scala).
- Impostazioni salvate nel pattern.

## Delay (FX, dt, Fb)

Il riverbero Korg rimane disponibile; al suo posto puoi scegliere un delay. Condividono la stessa memoria, quindi ne funziona soltanto uno alla volta.

- **FUNC + 4** (1.29): ruota OFF → `REVERB` → `DELAY` → `LOFI` → OFF (`FX    OFF`); il nome appare mentre tieni premuto FUNC, il LED del tasto 4 indica acceso/spento.
- **Livello**: il controllo del livello del riverbero Korg diventa il mix del delay (sul display `DELAY nnn` / `LOFI nnn`). Al massimo, l'eco è quasi forte quanto il suono diretto.
- **FX**: `REVRB` (riverbero Korg), `DELAY` (pulito a 16 bit: fino a 0,98 s in mono oppure 0,49 s per lato in ping-pong), `LOFI` (sporco a 8 bit: fino a 1,97 s in mono oppure 0,98 s per lato).
- **dt**: tempo del delay. Il tasto 16 passa da **SYNC** a **LIBERO** e viceversa.
  - SYNC segue il clock attivo (interno, SYNC IN o MIDI clock): `1-32`, `1-24` (terzina di sedicesimi), `1-16`, `1-12` (terzina di ottavi), `3-32` (sedicesimo puntato), `1-8`, `1-6` (terzina di quarti), `3-16` (ottavo puntato), `1-4`. Se, con un tempo lento, una divisione è troppo lunga per la memoria disponibile, viene dimezzata. Prima che il clock sia avviato per la prima volta, si assumono 120 BPM.
  - LIBERO: da 10 ms fino al massimo, mostrato in millisecondi (`dt  257ms`).
- **Fb**: feedback 000–100; il display mostra anche MO (mono) oppure PP (ping-pong). Tasto 16: **MONO** / **PING PONG** (prima ripetizione a sinistra, seconda a destra…).
- Le ripetizioni diventano un po' più scure a ogni passaggio, come in un tape delay; un limiter morbido tiene sotto controllo il feedback a 100. Cambiare il tempo durante l'esecuzione provoca uno scivolamento simile a quello del nastro. Cambiare FX oppure MONO/PING PONG provoca una dissolvenza, cancella la memoria e riparte senza clic (circa 10 ms).
- **LOFI è più sporco** (1.24): fruscio del nastro dentro il circuito di feedback (si accumula con le ripetizioni); in LOFI il feedback arriva a **120**: sopra 100 le ripetizioni crescono da sole (auto-oscillazione) e la saturazione a nastro le mantiene a un livello costante; riduci Fb per calmarle. DELAY mantiene 100 come massimo.
- **LOFI è un tape delay** (1.22): leggero wow (circa 0,5 Hz) e flutter (circa 7 Hz) sulle ripetizioni, progressivamente più scure e prive delle frequenze più basse (nessun rimbombo con feedback elevato), con saturazione morbida a nastro invece del limiter.
- Dalla 1.29 la scelta **FX** e tutte le impostazioni del delay vengono salvate nel **pattern** (WRITE oppure CR), condivise fra tutte le parti. Un pattern salvato con le versioni 1.21–1.28 recupera il tipo memorizzato; il resto parte da SYNC 3-16, tempo libero a metà corsa e feedback 50.

## Phaser e tremolo (MOD, rt, rS / Fo)

Sostituiscono il chorus Korg (uno alla volta, come il delay sostituisce il riverbero) e utilizzano i suoi controlli: **FUNC + 3** (1.29) ruota OFF → `CHORUS` → `PHASER` → `TREMOLO` → OFF; il **livello del chorus** (FUNC + manopola 7) diventa profondità/mix (sul display `PHASE nnn` / `TREMO nnn` invece di `CHORS nnn`). Accensione/spegnimento e livello vengono salvati nel pattern dal firmware Korg come avviene per il chorus.

> Corretto nella 1.23: dalla 1.16 alla 1.22, FUNC + manopola 7 arrivava a 116 per poi tornare a 013 (il codice ARP TYPE interferiva con il valore). Ora varia da 000 a 127 come nel firmware Korg.

- **MOD**: `CHORUS` (Korg, invariato), `PHASER`, `TREMOLO`. La scelta viene salvata nel pattern (con WRITE oppure automaticamente tramite CR) e cambia insieme al pattern, anche dentro una catena; i pattern Korg e quelli precedenti alla 1.22 partono da CHORUS. Il cambio di tipo effettua un fade-out (5 ms) e un fade-in del nuovo effetto (5 ms), senza clic. Tasto 16: **STEREO** / **MONO** con il phaser (STEREO: il canale destro è avanti di un quarto di ciclo, più ampio); **PAN** / **MONO** con il tremolo (PAN: sinistra e destra in opposizione, come il tremolo stereo di un Rhodes Suitcase).
- **PHASER**: in stile Rhodes, progettato per piano elettrico e timbri di lamelle/campane. Quattro, sei oppure otto stadi (tasto 16 nella pagina rS, predefinito sei) che spostano le attenuazioni tra circa 100 e 2400 Hz; con livello massimo il mix è metà effetto e metà diretto (notch più profondi). In MONO viene applicato un solo phaser alla somma dei due canali (metà carico CPU).
- **TREMOLO**: il volume pulsa; a livello massimo passa dal volume pieno al silenzio.
- **rt**: velocità espressa come durata di un ciclo. Tasto 16: **SYNC** / **LIBERO**. LIBERO: da 20000 ms (20 s) a 100 ms (`rt 2016ms`). SYNC: `1-16` (un sedicesimo), `1-8`, `1-4`, `1-2`, `1-1` (una battuta), `2-1`, `4-1` (quattro battute); segue il clock attivo e riparte con PLAY, così il movimento rimane allineato alla battuta.
- **rS** (phaser): risonanza 000–100; dalla 1.23 raggiunge valori molto più elevati (a 100 il phaser canta e fischia), con saturazione morbida di tipo analogico che controlla i picchi. Il numero di stadi appare alla fine (`rS 050  6`). **Fo** (tremolo): forma da 000 (morbida) a 100 (quasi acceso/spento). Con CHORUS le pagine mostrano `rt --` e `rS --`.
- Dalla 1.29 tipo, velocità, SYNC/LIBERO, STEREO/PAN, risonanza, stadi e forma sono salvati nel **pattern**; valori predefiniti: CHORUS, LIBERO circa 2 s, STEREO / PAN, risonanza 50, sei stadi, forma 0.
- **CPU:** il phaser STEREO a otto stadi insieme al riverbero è la combinazione più pesante del firmware. Se lo strumento produce clic o rallenta, scegli sei o quattro stadi oppure MONO.

## Direzione di riproduzione (dr) e mutazione delle note (Mu)

Entrambe vengono salvate nel pattern (con WRITE oppure automaticamente tramite CR); i pattern Korg e quelli precedenti alla 1.23 suonano AVANTI con Mu 000.

**dr** — direzione: `AVANTI` (normale, Korg), `INDIET` (all'indietro, 16 → 1), `PENDOL` (pendolo: un giro in avanti, uno all'indietro; gli step 1 e 16 vengono ripetuti al cambio di direzione), `CASO` (uno step casuale a ogni sedicesimo). I LED seguono lo step effettivamente suonato. Un giro rimane comunque di 16 step: catene, condizioni (1-2, 2-4…) e cambi di pattern restano allineati alla battuta. Il motion (movimenti delle manopole registrati) segue il tempo, non la direzione. Quando REC è attivo il pattern suona sempre in avanti, per consentire di registrare nella posizione giusta.

**Mu** — mutazione nella scala, in stile Turing Machine. `Mu 000`…`100` è la probabilità che uno step cambi nota ogni volta che viene suonato; il tasto 16 sceglie l'intervallo: `3` (fino a tre gradi della scala sopra o sotto) oppure `7` (fino a un'ottava), mostrato alla fine (`Mu 050  3`).

- Ogni volta che uno step viene suonato, con probabilità Mu riceve un nuovo spostamento casuale di −3…+3 (oppure −7…+7) gradi **rispetto alla propria nota originale nel pattern** (lo zero è incluso e riporta alla nota iniziale); lo spostamento rimane fino alla successiva mutazione di quello step, quindi la sequenza evolve lentamente.
- Le note mutate appartengono alla scala e alla tonica delle pagine SC / tn, anche quando la scala è disattivata. Le note di un accordo si spostano insieme.
- `Mu 000` blocca la sequenza nello stato corrente; riselezionando il pattern (o quando ritorna in una catena) vengono ripristinate le note originali.
- Il pattern non viene mai modificato: le note mutate vengono ascoltate, non salvate. Sono invece salvati Mu e l'intervallo.

## Ratchet (rA), microtiming e swing (ti)

Tutte queste impostazioni vengono salvate nel pattern (con WRITE oppure automaticamente tramite CR); nei pattern Korg e in quelli precedenti alla 1.24 sono tutte disattivate. Con tutto disattivato, il sequencer è identico al firmware Korg, tick per tick.

**rA — ratchet.** Come nelle pagine P e C, premi il tasto dello step e sposta lo slider. Tredici posizioni: un colpo, poi due, tre o quattro colpi con probabilità 25 / 50 / 75 / 100%. Il display mostra `05 r2 75C` (step 5, due colpi, 75%; niente indicazione per 100%). I colpi dividono uniformemente il sedicesimo (2 = trentaduesimi, 3 = terzine, 4 = sessantaquattresimi), ciascuno con gate proporzionalmente più breve. **Premi di nuovo il tasto dello step selezionato** per cambiare l'andamento del volume: `PARI` (tutti uguali, P), `CALA` (decrescendo, C), `CRESCE` (crescendo, S). Il ratchet agisce solo quando lo step viene suonato: probabilità, condizioni e step in mute funzionano come sempre; la probabilità del ratchet si aggiunge a quelle condizioni.

**ti — microtiming.** Seleziona uno step: lo slider lo sposta da −36 a +36 tick (un sedicesimo è lungo 72 tick): `05 ti-12` anticipato, `05 ti 20` ritardato. **Premi nuovamente il tasto dello step selezionato** per lo **swing** del pattern: da `SWING 50` (dritto) a `SWING 75`; ritarda il 2°, 4°, 6°… sedicesimo di ogni battuta (66 ≈ andamento terzinato) e si somma al microtiming degli step. Premendo un altro step torni al microtiming.

- Il primo step di un giro non può essere anticipato (il pattern successivo di una catena viene caricato sul confine della battuta).
- I colpi del ratchet vengono distribuiti nel tempo rimasto fino allo step successivo (se uno step è in ritardo, i suoi colpi sono più ravvicinati).
- Il motion non viene spostato. Con una direzione di riproduzione (dr), il microtiming segue lo step; lo swing segue la posizione nella battuta.

## Parti: split e layer (PA, Pb, PC)

La versione 1.25 rende il volca multitimbrico: fino a tre suoni differenti contemporaneamente.

| Parte | Suono |
|---|---|
| **A** | il programma che suoni e modifichi normalmente (manopole, EDIT, motion) |
| **b** | un programma del banco interno (1–64) |
| **C** | un altro programma del banco interno |

Ogni parte dispone di una zona di tastiera. Una nota attiva tutte le parti nella cui zona ricade: zone affiancate creano uno **split** (basso sotto, pad sopra), zone sovrapposte un **layer** (due o tre suoni sulla stessa nota); le due disposizioni possono essere combinate. Con b e C disattivate e A invariata, il volca si comporta esattamente come nella 1.24.

Tre pagine dopo CR: `PA`, `Pb`, `PC`. In ciascuna pagina i tasti 1–11 scelgono il parametro e lo slider ne imposta il valore; la prima lettera del display identifica la parte.

| Tasto | Display | Parametro |
|---|---|---|
| 1 | `Pr` | programma. b e C: `OFF` oppure 1–64 con inizio del nome (`b05 Disto`). A: `APr LIVE` |
| 2 | `Lo` | nota più bassa della zona (`bLo DO  4`) |
| 3 | `Hi` | nota più alta della zona |
| 4 | `Oc` | ottava, da −3 a +3 |
| 5 | `Pn` | pan, da `L7` (tutto a sinistra) a `R7`; `C` = centro |
| 6 | `LE` | livello, da 000 a 100 |
| 7 | `Vo` | voci: `--` = libere, oppure 1–6 |
| 8 | `Ch` | canali MIDI: `OFF` oppure canale della parte (`bCh 03`). Un unico interruttore per le tre parti |
| 9 | `dL` | velocity minima che la parte suona (0–127) |
| 10 | `dH` | velocity massima che la parte suona |
| 11 | `dF` | dissolvenza: `--` = passaggio netto, oppure 08 16 24 32 48 64 96 unità di velocity |

Le note vengono mostrate come DO RE MI FA SOL LA SI (C D E F G A B), con numero di ottava; `DO 4` è il Do centrale (nota MIDI 60). Lo slider percorre tutte le 128 note, un semitono per posizione. La parte b o C suona soltanto quando le è assegnato un programma; A suona sempre nella propria zona (per silenziarla, imposta Lo sopra Hi). Una nota fuori da tutte le zone non produce suono.

La tastiera del volca ha 27 tasti, da un Fa a un Sol: con OCTAVE nella posizione centrale va da `FA 3` a `SOL 5` (`DO 4` è l'ottavo tasto); ogni scatto di OCTAVE sposta la tastiera di un'ottava. Le zone rimangono fissate alle note.

**Zone di velocity e dissolvenze.** `dL` e `dH` definiscono la zona di velocity della parte: suona soltanto note con velocity compresa fra i due limiti (tastiera MIDI, sequencer, arpeggiatore; la tastiera del volca non è sensibile alla velocity). `dF` aggiunge una dissolvenza: vicino al bordo interno della zona (`dL` se maggiore di 1, `dH` se minore di 127), il suono sfuma nell'intervallo scelto invece di accendersi o spegnersi bruscamente. Esempio di crossfade da A a b: PA `dH 096`, `dF 32`; Pb `dL 064`, `dF 32`. Fra 64 e 96 suonano entrambe: una cala e l'altra cresce, con potenza approssimativamente costante. Una parte con livello zero non occupa alcuna voce.

**Canale MIDI per parte.** Tasto 8 (`Ch`) in una delle tre pagine, slider verso destra. Da MIDI IN, il canale del volca controlla la parte A, il successivo la parte b e quello seguente la C. Il canale 10 viene saltato (di norma riservato alla batteria): se il volca è sul 9, le parti sono su 9, 11 e 12; se è sul 16, diventano 16, 1 e 2. Quando i canali sono attivi, ogni parte suona sull'intera tastiera (Lo / Hi non si applicano alle note MIDI) e ha un proprio note-off, perciò la stessa nota può suonare su due parti. Sul canale di b o C: Program Change sceglie il programma della parte, CC 123 / 120 silenziano soltanto quella parte, modulation wheel e aftertouch agiscono soltanto sulle sue voci. Su questi due canali non ci sono sustain pedal, pitch bend o arpeggiatore (il pitch bend del canale volca agisce su tutte le voci) e le note non vengono trasmesse a MIDI OUT né registrate. Tastiera del volca, sequencer e arpeggiatore continuano a seguire le zone.

**Modulation wheel e aftertouch.** Il firmware Korg li ignorava. Ora la modulation wheel (CC 1) aumenta il vibrato (profondità dell'LFO sull'intonazione) e l'aftertouch di canale aumenta vibrato e tremolo (profondità dell'LFO sull'intonazione e sull'ampiezza), sommandosi alle regolazioni già presenti nel programma; velocità e forma d'onda sono quelle dell'LFO del programma. Un programma senza sensibilità all'intonazione ne riceve una media mentre il controller è sollevato; il tremolo si sente solo nei programmi i cui operatori hanno sensibilità all'ampiezza. Con i controller a zero, il suono è identico a prima. Funzionano anche senza attivare le parti.

**Voci.** Le voci totali rimangono sei, una per ogni suono di una nota: sei note con una parte, tre con due parti sovrapposte, due con tre. Quando servono più voci di quelle disponibili, vengono sottratte le più vecchie; la nuova nota suona sempre completa. `Vo` limita le voci di una parte: quando ne richiede un'altra, rilascia la propria nota più vecchia (come sollevando il dito) e non prende voci alle altre parti. Limiti che sommano a sei riservano le voci: 3 + 3, 2 + 4 (basso a due voci, accordi a quattro), 2 + 2 + 2, oppure 1 per una parte monofonica.

**Da sapere.** Manopole ed EDIT agiscono sulla parte A; le manopole ATTACK e DECAY agiscono su tutte le parti. Chorus / phaser / tremolo e riverbero / delay sono comuni a tutte le parti. Sequencer, arpeggiatore, tastiera e MIDI IN attivano le parti in base alla zona della nota. In UNISON il numero di voci per nota rimane quello della modalità UNISON. Il limite `Vo` non si applica alle note dell'arpeggiatore. Parti, zone di velocity e interruttore dei canali sono salvati nel pattern (WRITE oppure CR); nei pattern Korg e in quelli delle versioni precedenti le parti sono disattivate. Non ancora presente: crossfade fra parti tramite LFO.

## Filtro e LFO — 1.26, in EDIT dalla 1.29

Ogni voce dispone di un filtro a 12 dB (LP, bP, HP) con inviluppo, più due LFO. Le regolazioni sono parametri del programma, modificati in **EDIT** pagina A (vedi «EDIT e il programma») e salvati con SAVE. Con più parti, ciascuna usa il filtro del proprio programma (b e C: quello memorizzato nel banco); gli LFO del filtro sono quelli della parte A.

- **FUNC + TRANSPOSE**: cutoff (`CUTOF 000-127`); **FUNC + VELOCITY**: risonanza (`RESO 000-127`). Muovere uno dei due controlli con filtro disattivato attiva il passa-basso. MIDI: CC 74 cutoff, CC 71 risonanza. L'aftertouch apre il cutoff.
- **Motion del filtro** (1.29): con PLAY e REC attivi, i movimenti di cutoff e risonanza (FUNC + TRANSPOSE / VELOCITY, CC 74 / 71) vengono registrati sugli step come il motion Korg (il primo movimento riempie ogni step) e salvati nel pattern. Anche FUNC + 14 (motion clear) li cancella.
- Le pagine FL e LF sono state eliminate (1.29).
- **CPU:** il filtro è l'aggiunta più pesante (circa il 15% in più con sei voci, filtro e due LFO).

## Forme d'onda degli operatori (WAvE) — 1.27

Ogni operatore FM può utilizzare una di otto forme d'onda invece della sola sinusoide (come Yamaha TX81Z e DX11). In **EDIT** scegli l'operatore con OPERATOR +/−, ruota la manopola PROGRAM fino all'ultimo parametro, **WAvE** (dopo dEtU); lo slider VELOCITY sceglie la forma. Le voci che stanno suonando cambiano immediatamente. `3 WAvE db` significa operatore 3, forma db.

| Forma | Descrizione |
|---|---|
| `Si` | sinusoide (come sempre) |
| `HA` | mezza sinusoide (solo la metà positiva) |
| `34` | tre quarti di sinusoide |
| `PU` | impulsi di un quarto di sinusoide, due per periodo |
| `AL` | quarti di sinusoide alternati, uno positivo e uno negativo |
| `db` | una sinusoide intera a frequenza doppia, poi silenzio |
| `dA` | due semionde positive a frequenza doppia, poi silenzio |
| `Hb` | mezza sinusoide e una mezza onda a frequenza doppia |

Le forme modificano il suono soprattutto sui modulanti; sulle portanti, quelle con tratti di silenzio ricordano un organo o un impulso stretto. Sono salvate nel programma come gli altri parametri (salva normalmente il programma); cambiare programma senza salvare le fa perdere, come ogni modifica. Il SysEx programma Korg (backup, Sound Librarian) le conserva. Una voce DX7 importata via SysEx parte sempre con sei sinusoidi (il formato DX7 non prevede forme d'onda), quindi suona esattamente come prima; esportando verso Dexed o un DX7 queste forme vanno perse. Le parti b e C suonano le forme salvate nel programma del banco. Il processore lavora esattamente come con la sinusoide: le forme non richiedono ulteriore potenza. All'accensione il volca prepara una volta le tabelle (un quarto di millisecondo, prima che possa essere suonato qualcosa).

## EDIT e il programma — 1.29

EDIT Korg: premi EDIT per entrare, OPERATOR +/− sceglie l'operatore 1–6 oppure A (programma intero), la manopola PROGRAM sceglie il parametro e lo slider VELOCITY il valore; durante la modifica puoi suonare la tastiera; salva come sempre con SAVE. Etichette e valori seguono lo stile Korg: quattro lettere e 0–99 (`A CUtF 64`); 50 corrisponde allo zero quando serve un segno; un indicatore tra etichetta e valore significa «modificato rispetto al programma salvato».

Operatori 1–6: dopo i parametri Korg compare `WAvE` (forma d'onda). Pagina A, dopo il nome del programma:

| Etichetta | Regolazione |
|---|---|
| `EnGn` | motore: FM / VA / Pd |
| `FLtr` | filtro: OF (spento) LP bP HP |
| `CUtF` `rESo` | cutoff, risonanza |
| `EnvA` | quantità di inviluppo (sopra 50 apre, sotto 50 chiude) |
| `FAtK` `FdEC` `FSUS` `FrEL` | inviluppo del filtro: attacco, decadimento, sustain, rilascio |
| `FtrK` | key tracking (99 = completo) |
| `FvEL` | effetto della velocity sulla quantità di inviluppo |
| `L1Fr` | forma LFO 1: Si tr SU (dente di sega crescente) Sd (decrescente) Sq (quadra) SH (casuale) |
| `L1rt` | velocità (0,05–30 Hz) |
| `L1dP` | profondità |
| `L1to` | destinazione: Cu cutoff, rE risonanza, AM volume, XF crossfade tra parti A e b |
| `L1Sy` | sincronizzazione al tempo: OF / On |
| `L1dv` | con sync: un ciclo ogni 00=1 01=2 02=4 … 06=64 sedicesimi |
| `L2Fr` … `L2dv` | LFO 2 (la destinazione comprende anche L1 = velocità dell'LFO 1) |
| `GLId` `GLti` `GLcU` `dEPt` | glide (1.31): modo, tempo, curva, instabilità — vedi "Novità della 1.31" |

**Programma** (SAVE): parametri Korg, forme d'onda, motore, filtro e relativi LFO. I programmi salvati da Korg o da beta precedenti partono con filtro disattivato; un dump SysEx di programma Korg non include il filtro (che torna ai valori predefiniti), e nemmeno un'importazione DX7.

**Pattern** (WRITE, CR): oltre ai dati Korg, tutte le regolazioni degli effetti (tipi, sync, tempi, feedback, phaser e tremolo) e il motion del filtro. Il cambio di programma non modifica gli effetti.

## Motore VA — 1.29

EDIT pagina A, `EnGn` = VA. È un sintetizzatore a due oscillatori:

| Operatore | Funzione |
|---|---|
| OP1 | oscillatore 1 — WAvE `SA` dente di sega, `Sq` quadra, `PU` impulso, `tr` triangolare, `Si` sinusoide; rapporto/detune, livello, inviluppo |
| OP2 | oscillatore 2 — stesse forme |
| OP3 | sub / rumore — `S1` un'ottava sotto OSC 1, `S2` due ottave sotto, `no` rumore; livello = quantità |
| OP4 | PWM — ampiezza dell'impulso `PU`, con il proprio inviluppo |
| OP5 | intonazione di OSC 2 — il suo inviluppo alza OSC 2 fino a un'ottava |
| OP6 | non utilizzato (dalla 1.31.4 OPERATOR lo salta) |

ALGORITHM: 1 MIX, 2 SYNC (OSC 2 riparte con OSC 1), 3 RING, 4 FM (OSC 2 modula OSC 1), 5 SYNC+FM, 6 MIX con OSC 2 un'ottava sopra, 7 RING + SUB, 8 CROSS (OSC 1 modula OSC 2); dalla 1.31.5 la manopola ha solo queste 8 posizioni (i programmi salvati con 9–32 ripetono i modi, come prima). Il motore viene salvato nel programma; un'importazione DX7 è sempre FM; le parti b e C utilizzano il motore del proprio programma. VA richiede meno CPU di FM.

## Catena (CR)

Una sola pagina, **CR**. Con **CR OFF** il volca si comporta esattamente come nel firmware Korg (catena = intervallo fra due tasti). Con **CR ON** hai la catena libera e la registrazione mentre viene riprodotta. Non salvato: all'accensione CR OFF, REC AUTO. La catena stessa, come quella Korg, si perde spegnendo lo strumento. Passare da CR ON a OFF termina la catena libera; il pattern in esecuzione continua. (La 1.19 aveva tre pagine, CH, CC e CR: CH e CC sono state eliminate nella 1.21.)

**Catena libera (CR ON)**

- Tieni premuto MEMORY e premi i tasti dei pattern nell'ordine desiderato. Ripremere immediatamente lo stesso tasto equivale a una ripetizione. Esempio: 1, 1, 2, 1, 3 → suona 1 1 2 1 3, poi ricomincia.
- Il display mostra `CH05  P03`: cinque elementi nella catena, ultimo pattern aggiunto 3.
- Fino a 64 elementi, ciascuno ripetuto fino a 99 volte. Ogni nuova pressione di MEMORY avvia una nuova catena. Un tasto singolo = un pattern singolo. I LED mostrano i primi 16 pattern della catena.
- Un pattern ripetuto non viene ricaricato, quindi le modifiche manuali rimangono durante tutte le sue ripetizioni. STOP e PLAY da capo ritornano al primo elemento.
- Aggiungere pattern durante la riproduzione della catena non riavvia quello corrente: continua, poi la catena avanza alla fine del giro.

**Registrazione durante la catena (CR ON)**

- Puoi attivare e disattivare REC quando vuoi, anche mentre suona la catena e senza fermarla. Il pattern su cui hai registrato viene salvato nella propria posizione di memoria (come con WRITE), se è cambiato: quando la catena avanza, quando REC viene disattivato (manualmente o dopo un motion) e quando premi STOP. Senza REC non viene salvato nulla.
- **Attenzione:** questo sovrascrive i pattern salvati e non è annullabile. Prima esegui un backup SysEx.

**FUNC durante una catena (CR ON):** il firmware Korg ignora FUNC + tasti 1–16, FUNC + MEMORY (WRITE), FUNC + PLAY (ACTIVE STEP) e REC mentre suona una catena. Con CR ON funzionano come quando la catena non è attiva.

**Copia del pattern — FUNC + MEMORY (CR ON, REC attivo):** su un pattern vuoto della catena (senza note né motion), FUNC + MEMORY copia il pattern riprodotto precedentemente, con tutto il contenuto (note, motion, programma, parametri, effetti, probabilità, arpeggio, humanize, ottava casuale), e lo salva. Il display mostra `CPY 01-02`; la sequenza continua dallo stesso step. Su un pattern non vuoto, oppure senza REC, FUNC + MEMORY esegue il WRITE Korg.

**REC FISSO (pagina CR, tasto 16):** `REC AUTO` = comportamento Korg: dopo una registrazione motion, il volca esce da REC dopo un passaggio; `REC FISSO` = REC rimane attivo finché premi REC o STOP. Con REC FISSO, la pagina mostra `CR ON   F`.

## Program Change (MIDI IN)

Il volca riceve Program Change sul proprio canale MIDI e cambia programma (il suono), come fa la manopola PROGRAM; il pattern non cambia. PC 0–63 → programmi 1–64; PC 64–127 ripartono dal primo (64 = programma 1). Il Bank Select (CC 0 / CC 32) viene ignorato. Il firmware Korg ignora Program Change.

Condizioni:
- la ricezione MIDI dei messaggi (impostazione globale Korg `MDShrt`, **tasto 7**) deve essere attiva;
- la ricezione del Program Change (**tasto 10**, 1.31.3) deve essere attiva: `PrgCh  On`, LED acceso. Con `PrgCh Off` il volca ignora solo il Program Change: note, CC e tutto il resto arrivano normalmente. Utile con sequencer o DAW che inviano Program Change non voluti;
- un Program Change uguale al programma in uso viene ignorato (1.31.3).

**Impostazioni globali (menu all'accensione):** tieni premuto **FUNC** e accendi il volca; i tasti 1–9 sono le impostazioni Korg (spegnimento automatico, batterie, sync, tempo, MIDI clock, `MDShrt`, sync step, metronomo), il **tasto 10** è `PrgCh` (STROMBOLI). Premi **REC** per salvare e ripartire, **PLAY** per uscire senza salvare. Tornando al firmware Korg l'impostazione del tasto 10 viene ignorata; al primo salvataggio del menu globale con il firmware Korg si azzera (ricezione accesa).

Con i canali MIDI per parte accesi (tasto 8 `Ch` delle pagine PA/Pb/PC) il Program Change sui canali di b e C sceglie il programma della parte, come prima.

## Glossario delle parole sul pannello

| Display | Significato |
|---|---|
| `LIBERO` | libero (tempo del delay o velocità della modulazione non sincronizzati) |
| `PHASE nnn`, `TREMO nnn` | livello del phaser / tremolo (controllo del livello chorus Korg) |
| `rt`, `rS`, `Fo` | velocità, risonanza, forma |
| `dr`, `AVANTI`, `INDIET`, `PENDOL`, `CASO` | direzione: avanti, indietro, pendolo, casuale |
| `Mu` | mutazione |
| `rA`, `r2`, `PARI` / `CALA` / `CRESCE` (P / C / S) | ratchet, numero di colpi, andamento del volume: uguale / decrescente / crescente |
| `ti`, `SWING` | microtiming (tick), swing |
| `REC FISSO` / `REC AUTO` | REC resta attivo / REC termina da solo dopo un motion (Korg) |
| `CPY 01-02` | pattern 1 copiato sul pattern 2 |
| `SCALA` | scala |
| `SEQ SI` / `SEQ NO` | sequencer sì / no |
| `T RIPARTE` / `T SPEGNE` | il tasto riavvia / spegne la nota |
| `RESET ALL`, `COPY ALL`, `COND OFF`, `RANDOM`, `ALL 75` | comandi rapidi (GL) |
| `DO RE MI FA SOL LA SI` | C D E F G A B; `b` = bemolle |

---

## Addendum di manutenzione 1.30.1

### Comportamento del feedback DLY REV

DLY REV contiene una linea di eco sporco a 8 bit che alimenta il riverbero plate. Con valori di feedback inferiori a 100, l'arrotondamento numerico nel codice precedente poteva mantenere in circolo campioni negativi minuscoli molto dopo l'estinzione delle ripetizioni udibili. La correzione 1.30.1 consente alla coda di raggiungere il silenzio. L'effetto REVRB separato non utilizza questo percorso di feedback dell'eco e non è stato modificato.

### Avvertenza sul cambio di motore Pd

Fino alla 1.31.2 il Pd utilizzava il kernel di voce VA completo, con il primo oscillatore assegnato alle forme a distorsione di fase e l'inviluppo di OP4 che controlla la quantità DCW; sull'hardware il passaggio FM → Pd durante l'esecuzione e le impostazioni Pd cariche potevano far tremare il display o bloccare lo strumento. Le misure nell'emulatore indicavano un carico del 94–97% con filtro ed effetti. La **1.31.3** sostituisce quel kernel con un motore Pd proprio a due linee (circa 74–78% nelle stesse condizioni). La conferma sullo strumento è attesa dalle prove dell'utente.

### Che cosa viene salvato

**SAVE** memorizza le regolazioni del suono del programma (motore, forme d'onda degli operatori, filtro, LFO del filtro); **WRITE / registrazione CR** memorizza il comportamento del pattern e le regolazioni degli effetti condivisi. I dump SysEx standard Korg di programmi/pattern non includono necessariamente tutti i dati estesi di STROMBOLI; consulta la documentazione SysEx STROMBOLI separata per le procedure di backup complete.

### Che cosa non è incluso

SMART MORPH, FM1 LINK e altre idee discusse durante lo sviluppo **non sono implementate** in questa release.