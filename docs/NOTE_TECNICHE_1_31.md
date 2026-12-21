# Note tecniche 1.31: glide, DRIFT e dEPt

## Dove sta l'intonazione

Ogni operatore Korg suona l'intonazione `record +8 + r6`, in unità logaritmiche (`1 << 24` = un'ottava): `record +8` è l'intonazione dell'operatore calcolata all'avvio della voce (rapporto, detune, nota), `r6` è lo scarto della voce (pitch EG + LFO di intonazione) calcolato a ogni campione nel ciclo delle voci ITCM `0x10DA` (il pitch EG sta in `[ip+0x20]`, l'LFO si somma a `0x1212`). VA e Pd usano lo stesso codice (`va_body`).

## Glide nel ciclo delle voci (costo zero)

- Il ciclo `0x11C6..0x1215` (80 byte, 24 istruzioni) è riscritto al suo posto dal builder: stessa lunghezza, stesso numero di istruzioni, stesso lavoro, in più `r6 += G` con `G = [ip+0x18]` (scarto di glide della voce).
- Lo spazio viene da due costanti codificate più corte: `mov.w r4,#1; lsl.w r4,r4,#24` → `mov.w r4,#0x1000000`; `mov.w r0,#1; sub.w r3,r5,r0,lsl #23` → `sub.w r3,r5,#0x800000`. Nessun salto Korg entra nella zona (solo il `bhs` interno, ricalcolato).
- I byte `+0x18..+0x1F` dell'intestazione della voce non sono mai letti né scritti da Korg (prova con valori sentinella: audio identico, valori intatti). `+0x18` = G, `+0x1C` = D (coefficiente di decadimento). Con il glide spento restano 0: la RAM è identica a Korg (le prove della 1.14 confrontano la RAM con la 1.12).

## Decadimento e drift nell'interrupt (solo quando serve)

- Il literal ITCM `0x0238` della chiamata di modulazione (dalla 1.22 `0x2061` = `mod_audio`) punta allo stub `GL_ISR` (ITCM `0x174C`, riempimento FF originale) **solo mentre una voce scivola o deriva**: lo imposta `gl_on`, lo rimette `gl_tick` alla fine di un giro senza voci attive. Con il glide spento il costo è zero.
- `GL_ISR`: conta i campioni (stato `0x3890 +0`) e ogni 4 campioni chiama `gl_tick`, poi salta a `mod_audio` come prima (r0, r1 passano intatti; r2, r3, r12 sono liberi nel punto di chiamata).
- `gl_tick`: una voce per chiamata (ogni voce ogni 24 campioni, circa 2 kHz): `G -= G·D >> 32`. Glide finito a 2 cent: G = 0, oppure con dEPt il decadimento lento del drift (`D = 5150870`, τ ≈ 0,4 s) e una spinta casuale ad ogni giro (processo di Ornstein-Uhlenbeck, ampiezza `dEPt·296`).
- Tabella `gl_dtab` (100 valori): `D = 2^32 (1 − e^(−24/τ))`, `τ = T/3` a 50 kHz, `T = 5 ms · 600^((t−1)/98)` (tempo per arrivare); GLti 0 = nessun glide.

## Avvio della nota (gl_on)

- Chiamato da `multi_gain` (SRAM, BL a `0x0020E79E`, dopo ogni avvio di voce Korg e dopo `filt_start`) con la voce e la nota (`note << 8`).
- Blocco del programma della voce: parte A = `ext_live`, parti b e C = `ext_bank` del programma della parte (`MULTI + parte·16`).
- Note per parte (stato `0x3890 +0x10`): ultima e precedente. Stessa nota mentre un'altra voce la tiene (voci per nota, unison) = stesso evento: parte dalla nota prima.
- ON: `G = (nota di partenza − nota) · 2^24 / 3072`. LEGATO: solo se un record voce (`0x2000330C + i·0x34`, stato 1) tiene un'altra nota. DRIFT: G casuale, ±1 semitono a dEPt 50.
- Curva SP: `D · 12 / max(1, semitoni)`. Con dEPt e ON/LEGATO: D ± fino al 39%.
- dEPt > 50: scarto casuale di `record +8` di ogni operatore, fino a ±30 cent.
- PRNG xorshift32 (stato `0x3890 +4`), mescolato con il contatore dei campioni a ogni nota.

## Blocco del programma

Byte 37 GLId, 38 GLti, 39 GLcU, 40 dEPt. Versione del blocco invariata (1): i byte 37–46 erano sempre 0, quindi i blocchi vecchi valgono glide spento e un blocco con il glide è valido anche per la 1.30.1.

## Spazio

- Blob `src/fm2_131_glide.S` nella coda libera della sezione ff12, copiata dal caricatore a `0x20006000` (dati Korg fino a `0x2000EF27`): `0x2000EF40..0x2000FFF0` (circa 1,5 KB usati su 4,2). Nessun riferimento alla coda nel firmware (come per la coda di ff13 usata dalla 1.22).
- I descrittori EDIT del blocco (`ext_desc`, `ext_names`, `ext_name_at`) sono stati spostati qui dall'SRAM (piena), con le quattro voci nuove: GLId GLti GLcU dEPt dopo L2dv (limite del passo Korg `0x3D` → `0x41`).
- Stato in ITCM `0x3890..0x38FF` (112 byte), stub in ITCM `0x174C`.
- CC 5 / 65: `midi_multi` chiama `gl_cc` dopo i CC 74 / 71.

## Carico del processore (emulatore, istruzioni + 2 × salti)

| Caso | 1.30.1 | 1.31 glide spento | 1.31 dEPt 99 su 6 voci |
|---|---|---|---|
| Pd tutto acceso, filtro, 2 LFO, phaser 8, riverbero | 4131 / 4408 | uguale | 4156 / 4477 |
| Pd come sopra, DLY REV | 4193 / 4478 | uguale | 4218 / 4531 |
| VA SYNC+FM, DLY REV | 4136 / 4484 | uguale | 4162 / 4523 |
| FM, DLY REV | 4032 / 4291 | uguale | 4057 / 4364 |

(media / picco del singolo campione). I picchi della 1.30.1 superano già il budget di 4311 su singoli campioni nei casi più pesanti: da tenere presente per i blocchi Pd.

## 1.31.1: motore Pd più leggero

Prova sullo strumento (1.31): Pd con il filtro acceso si blocca anche senza effetti, FM e VA no. Profilo nell'emulatore, 6 voci, filtro acceso: la stima (istruzioni + 2 × salti) dava Pd 4039 contro VA 3843, ma per campione il Pd eseguiva anche **7 UDIV** (fino a 12 cicli ciascuna sul Cortex-M7) e **216 istruzioni dalla SRAM** (VA: 0), costi che la stima non conta.

- Nuovo `pd_itcm` in ITCM `0x1D10..0x1DFF` (240 byte, spazio libero dopo lo stato della catena); `va_osc` ci salta con `ldr pc, =0x1D11` al posto di `0x20016561`. Il `pd_osc` della 1.30 resta nell'SRAM, inutilizzato.
- Ogni forma diventa una sola divisione `0,5 · num / den`: SA `x < m`: `x / m`, altrimenti `(x + 1 − 2m) / (1 − m)`; Sq `min(u, m)` (+ `m` nella seconda metà) `/ m`; PU `2x / m` o 0; rE senza divisione (finestra applicata dopo il coseno condiviso).
- Divisione con reciproco: `n = den << clz`, `R = pd_rtab[n >> 22]` (512 parole nel blob glide, `2^40 / i`), risultato `(num · R >> 32) << (clz − 7)`. Esatta per DCW 0; altrove al massimo +0,26 % alle ginocchia della fase, dove il coseno è piatto (audio: differenze da −50 a −85 dB, rE identica).
- Profilo dopo: 0 istruzioni SRAM e 0 UDIV nell'oscillatore Pd; stima per campione quasi uguale (4045 con il filtro), il guadagno sul processore vero sono divisioni e accessi SRAM tolti.

## 1.31.1: motore Pd più leggero

Prova sullo strumento (1.31): Pd con il filtro acceso si blocca anche senza effetti, FM e VA no. Profilo nell'emulatore, 6 voci, filtro acceso: la stima (istruzioni + 2 × salti) dava Pd 4039 contro VA 3843, ma per campione il Pd eseguiva anche **7 UDIV** (fino a 12 cicli ciascuna sul Cortex-M7) e **216 istruzioni dalla SRAM** (VA: 0), costi che la stima non conta.

- Nuovo `pd_itcm` in ITCM `0x1D10..0x1DFF` (240 byte, spazio libero dopo lo stato della catena); `va_osc` ci salta con `ldr pc, =0x1D11` al posto di `0x20016561`. Il `pd_osc` della 1.30 resta nell'SRAM, inutilizzato.
- Ogni forma diventa una sola divisione `0,5 · num / den`: SA `x < m`: `x / m`, altrimenti `(x + 1 − 2m) / (1 − m)`; Sq `min(u, m)` (+ `m` nella seconda metà) `/ m`; PU `2x / m` o 0; rE senza divisione (finestra applicata dopo il coseno condiviso).
- Divisione con reciproco: `n = den << clz`, `R = pd_rtab[n >> 22]` (512 parole nel blob glide, `2^40 / i`), risultato `(num · R >> 32) << (clz − 7)`. Esatta per DCW 0; altrove al massimo +0,26 % alle ginocchia della fase, dove il coseno è piatto (audio: differenze da −50 a −85 dB, rE identica).
- Profilo dopo: 0 istruzioni SRAM e 0 UDIV nell'oscillatore Pd; stima per campione quasi uguale (4045 con il filtro), il guadagno sul processore vero sono divisioni e accessi SRAM tolti.

## 1.31.2: EDIT in tondo

Tre sostituzioni al loro posto nel codice Korg (SRAM copiata, stesse dimensioni), al posto dei limiti che fermavano il passo:
- `0x20012982` (PARAMETER, pagina A 0x16..0x41): `cmp r1,#0x41; it gt; movgt r1,#0x16; cmp r1,#0x16; it lt; movlt r1,#0x41`.
- `0x20012996` (PARAMETER, operatori 0x00..0x16): `cmp r1,#0x16; itt hi; asrhi r1,r1,#31; andhi r1,r1,#0x16` (−1 → 0x16, 0x17 → 0).
- `0x200129B8` (OPERATOR +/−, 0..6): `cmp r1,#6; itt hi; asrhi r1,r1,#31; andhi r1,r1,#6`.
L'impostazione diretta dell'operatore (`0x200129A4`) resta con i limiti Korg.

## 1.31.3: Pd leggero, Program Change

**Carico del Pd.** Prova sullo strumento (1.31.2): il Pd fa tremare il display girando ALGORITHM e si blocca con impostazioni cariche o passando da FM a Pd. Profilo nell'emulatore (6 voci, filtro con due LFO, stima istruzioni + 2 × salti, budget 4311 cicli a 50 kHz): Pd 4071 (94%), con chorus e riverbero 4202 (97%); VA 3869 / 3999. ALGORITHM sposta poco (3600–4100). Il Pd usava `va_simple` intero (OP4, OP5, OSC 2, OSC 1, OP3 sub/rumore, modi) più `pd_itcm`.

- Nuovo kernel `pk_kernel` in ITCM `0x1774..0x17FF` (FF originale dopo `gl_isr`; 132 byte): `va_env` di OP4 → DCW (`sl`, max 1<<24); `va_body` di OP2 (record 4) e, se acceso, forma Pd (record 1..4 → 5..8) o `va_sin` (record 5); `va_body` di OP1 (record 5) → `pd_itcm`; RING se `modo & 3 == 2` (modi 2 e 6) `w1 × w2 >> 24`, altrimenti `w1 + w2`; ritorno `0x123A`. Puntatori in `r9` (`ip` = r12 è la voce).
- Selettore `pk_sel` in ITCM `0x1F90..0x1FFF` (FF dopo i testi 1.17): il BL a `0x0020DFA8` va qui invece che all'ingresso `0x209C`; byte 110 con bit 7 e 6 → `pk_kernel` (`0x1775`), altrimenti `va_kernel_of`.
- `alg_kernel` (ALGORITHM con note che suonano) rimette `pk_kernel` in Pd; `wave_fix` riconosce `pk_kernel` come motore VA/Pd.
- Profilo dopo: Pd 3210 (74%), con chorus e riverbero 3341 (78%); `v131/cpu` Pd con DLY REV media 3316, picco 3575 (VA 4136 / 4484). OSC 1 da solo (OP2 a 0): uscita identica campione per campione alla 1.31.2.

**Program Change.** Impostazioni globali Korg: una parola a 16 bit in `0x2001D098` (letta da `0x2001354C(&w, 0)`, valida se `0x20002D9C+0xA0`, predefinita `0x61`), bit 0..8 = tasti 1..9; il menu all'accensione con FUNC (`0x20012390`) maschera con `ubfx #0,#9`, ammette i tasti con la maschera `0x1FF`, mostra il testo con `0x20010798` e salva con `0x20013570` quando si preme REC. `0x00205CA8(n)` legge il bit n a runtime.
- Bit 9 = Program Change **spento** (così ogni parola salvata finora vale «acceso»). Nel menu il bit appare invertito, quindi il LED 10 è acceso con On come gli altri.
- `0x200123AC` `ubfx r5,r5,#0,#9` → BL `gm_read` (`ubfx #0,#10`, `eor #0x200`); `0x2001241C` maschera `0x1FF` → `0x3FF`; `0x20012448` BL `0x20010798` → `gm_text` (tasto 10: `PrgCh Off` / `PrgCh  On`); `0x2001249A` BL `0x20013570` → `gm_save` (`eor #0x200`).
- `midi_in` (flash) chiama `pc_apply` (SRAM) al posto di `0x200133A4`: bit 9 acceso → ignora; programma uguale a `[0x20002A08]` → ignora; altrimenti `0x200133A4(0x20002A08, n, 1)` come prima.
- Firmware Korg 1.12 con il bit 9 acceso: la maschera a 9 bit lo nasconde e lo azzera al primo REC del menu.
- Prove `verify_1313.py`: menu (Korg invariato, tasto 10, LED, REC / PLAY, tasto 7 con il bit 9), Program Change (acceso, spento con le note che suonano, impostazioni mai lette = acceso, stesso programma ignorato, altro canale).

## 1.31.4: forme CZ, rumore, OPERATOR che salta

- **Forme.** Il setter `WAvE` in Pd ammette 0..7 su OP1 e OP2 (`pd_wave_max` 7 7 0 0 0 0); `wave_voice` limita i record OSC di Pd a 8 (OSC1 = forma + 6, OSC2 = forma + 1). `pd_itcm` (ITCM 0x1D10, ora 212 byte) manda le forme ≥ 3 a `px_ext` (ITCM 0x3B04, FF dopo la tabella del phaser): rE (finestra 1 − x, come la 1.30), r2 (finestra 2x / 2(1 − x), minimo 1), r3 (finestra min(1, 2(1 − x))), tutte con la fase risonante di rE; dS e SP in `py_ds_sp` (ITCM 0x198C, FF dopo i nomi CR): dS fase x + d (frac(2x) − x), continua a metà periodo; SP fase 0,5 x / m fino a 2m (m come SA), poi 0 (cos = 1). Ritorni a `p2_cos` / `p2_div`. OSC2 usa le stesse forme (record 1..8 → 5..12, niente più `va_sin`).
- **Rumore.** `pk_kernel` legge il record di OP3 (+0x194): se spento salta tutto; altrimenti `va_env` di OP3 e `pk_noise` (ITCM 0x1F90): xorshift32 in `NOISE_STATE` 0x3870 (buco libero dopo lo stato del filtro), offset di fase = rumore × min(inviluppo, 1) / 2 (fino a 1/4 di periodo), sommato alla fase di lettura di entrambe le linee (non alla fase memorizzata). Mix in `pk_mixer` (0x1F90+). `pk_sel` spostato a 0x3DC8 (allineato alla parola: i pool di letterali lo richiedono).
- **Assemblaggio.** `assemble_itcm_131` fa due passate: ogni sezione ha il suo posto (`ITCM_131_AT`) e riceve gli indirizzi delle altre (`P2_DIV`, `P2_COS`, `PK_NOISE`, `PK_MIX`, `PX_DS_SP`).
- **OPERATOR.** `0x200129B4` (`ldrb r3,[r0,#4]; add r1,r3`) → `op_step` nel blocco del glide: maschera per motore (VA bit 5 = OP6, Pd bit 4 e 5 = OP5 e OP6), passi singoli in tondo come la 1.31.2 saltando gli operatori mascherati, poi lo store nativo 0x200129A4. Tabelle dei nomi e dei massimi delle forme spostate nel blocco del glide (SRAM piena): `GL_VA_WAVE_*`, `GL_PD_WAVE_*`; in Pd OP3 `no`, OP4 `dC`, OP5–6 `--`.
- **Carico** (stima, 6 voci, filtro, 2 LFO): Pd due linee 3306 (77%), con effetti 3437 (80%); con rumore 3649 / 3780 (85 / 88%); r3 + r3 + rumore 3739 / 3870 (87 / 90%, picco 4153); VA tutto 3911 / 4042.
- **Prove** `verify_1314.py`: forme (record, DCW 0 = seno per SA Sq PU dS SP, 8 forme diverse a DCW aperto, centroide che sale, livello), OSC2 (record), rumore (OP3 cambia il suono, alza il fondo spettrale, spento = deterministico), OPERATOR (giri FM / VA / Pd avanti e indietro, partenza da un operatore escluso), nomi in EDIT. Con OP3 spento e forme 0..3 l'uscita è identica campione per campione alla 1.31.3.

## 1.31.5: modi Pd, ALGORITHM limitato

- **Manopola.** Il setter Korg dell'algoritmo `0x20014AF0` (r0 = manopola 0..31, chiamato dal pannello `0x20012CD0` e dal motion `0x20012CB6`; `cmp r0,#0x1f; push {r3-r7,lr}`) → `alg_limit` nel blocco del glide: in VA r0 = r0 × 8 / 32 (modi 0..7), in Pd r0 × 4 / 32 (0..3), in FM invariato; poi le due istruzioni sostituite e ritorno a `0x20014AF4`. Il display mostra il valore salvato + 1.
- **Modi Pd** (`modo & 3` nel record 0 della voce, `+0xA4`): 0 MIX, 1 OCT (la fase di lettura della linea 2 raddoppiata: un'ottava sopra, continua perché le forme leggono 24 bit), 2 RING (come prima: 2 e 6), 3 N2 (il rumore di OP3 non si somma alla fase della linea 1). Costo: un paio di istruzioni per linea, circa 60 cicli con 6 voci (Pd due linee 3366 = 78%, r3 + r3 + rumore + effetti 3930 = 91%, picco 4213).
- **Compatibilità:** VA legge `algoritmo & 7` come prima; Pd RING (3, 7, 11…) resta RING, MIX dei vecchi valori 1, 5, 9… resta MIX; 2, 6, 10… diventano OCT, 4, 8, 12… N2.
- **Prove** `verify_1315.py`: manopola (FM 32 posizioni identiche al Korg, VA 8, Pd 4 su tutta la corsa, bit del motore intatti), OCT (linea 2 a 264 Hz invece di 132 Hz, linea 1 identica), N2 (linea 1 identica senza rumore, linea 2 con rumore), RING 2 = 6, modo 4 = MIX.

## 1.31.6: PARAMETER salta i parametri non usati

- **Hook** all'ingresso del passo PARAMETER Korg `0x20012978` (`ldrb r2,[r0,#4]; cmp r2,#6`, r0 = stato EDIT `0x20002A08`, r1 = passo) → `par_step` nel blocco del glide: stesso giro della 1.31.2 (operatori 0x00..0x16, pagina A 0x16..0x41), saltando i bit di `pm_mask`, poi gli store Korg `0x20012958` / `0x20012968`. Le patch della 1.31.2 a `0x20012982` / `0x20012996` restano ma non vengono più raggiunte.
- **`pm_mask`** (r2 = operatore 0..5, 6 = A → r4): FM 0; VA OP3 `0x3C0000` (OSCM FreC FrEf dEtU, 0x12..0x15), VA OP4/OP5 e Pd OP3/OP4 `0x7C0000` (anche WAvE 0x16), A `0x100` (FdbK, 0x16 + 8). Gli operatori-inviluppo leggono solo `va_env` (EG, livello, AMS a `+0xC`), mai l'intonazione del record; il feedback c'è solo nei kernel FM.
- **`op_step`**: dopo il nuovo operatore, se il parametro corrente (`[r0+2]`) è mascherato va a OLvL 0x11, con `[r0+5] = 0xFF`, `[r0+6] = 0` come lo store Korg.
- **Prove** `verify_1316.py`: giro completo avanti e indietro per ogni motore e operatore (FM 23 / 44, VA OP3 19, OP4-5 18, Pd OP3-4 18, A 43), display dopo il giro, OPERATOR su un parametro mascherato.

## 1.31.7: pattern a blocchi (SysEx STROMBOLI tipo 4)

- Motivo: la Zoom L6max perde i SysEx lunghi dal MIDI IN verso l'USB (pezzi da 256 byte; dopo un invio USB non concluso entro 100 ms il suo firmware 1.10 resta "occupato" finché non si stacca l'USB). I programmi (~170 byte) passano, il dump Korg del pattern (2196 byte) no.
- Richiesta `F0 7D 53 54 01 02 04 slot blk F7` (slot 0..15, blk 0..15) → risposta `F0 7D 53 54 01 01 04 slot blk [120 byte impacchettati 7 in 8] F7`, 148 byte. Sorgente: banco RAM `[ROOT] + slot * 0x780 + blk * 120`, la stessa del dump Korg 0x4C (`0x20013FA4` riempie il suo buffer con `0x200134D0`).
- Codice: `sx_message` (blocco SRAM) accetta il tipo 4 solo come richiesta (dati tipo 4 ignorati, blocco mancante ignorato) e chiama `sx_chunk` nel blocco del glide (spostato in `sx_send` nella 1.31.8, vedi sotto). `sx_chunk`: pompa occupata (bit 0x10 di `0x20002E60+0x14`) = scarta, copia 120 byte in `0x2001D126`, intestazione di 9 byte con `0x20015379`, dati con la pompa Korg `0x20013DF5` (impacchettati, F7 in fondo).
- Editor: casella "pattern a blocchi" (localStorage), `reqPatternBlocks`: 16 richieste, attesa 1 s, 3 tentativi per blocco.
- Prove `verify_1317.py`: tre slot, 16 blocchi ciascuno = banco, 148 byte, nessun byte di stato dentro, richieste fuori campo ignorate, dati tipo 4 ignorati, sorgente del dump Korg uguale, richiesta tipo 2 e dump Korg ricevuto dopo i blocchi.

## 1.31.8: tipo 4 fuori dalla zona della pila

- Sullo strumento la 1.31.7 non rispondeva: `sx_chunk` stava a `0x2000FF6C–0x2000FFF0`, in cima alla sezione ff12 copiata a `0x20006000`, dove scende la pila principale (MSP iniziale `0x20010000`, letterale a logico `0x700`). L'emulatore non la usa, quindi le prove passavano.
- Ora il tipo 4 è dentro `sx_send` (blocco SRAM, fine `0x2001B020`): r2 = blocco, intestazione di 9 byte per il tipo 4 (`sx_header` allungato di 4 byte), sorgente `[ROOT] + slot * 0x780 + blk * 120`. `GLIDE_LIMIT` abbassato a `0x2000FF70`: sopra c'è la pila.
- Editor: tastiera su schermo e Program Change (`0xC0 | canale, programma - 1`).

## 1.31.9: risposte STROMBOLI dal ciclo MIDI

- Prova di Mario con la U-24 e MIDI Monitor: arrivano i dump Korg, nessuna risposta STROMBOLI (nemmeno tipo 0/1/2); la ricezione STROMBOLI funziona (filtro inviato e sentito). Fino alla 1.31.8 `sx_message` chiamava `sx_send` dentro la ricezione del byte F7 (hook 0x200146EC); sullo strumento non esce nulla, nell'emulatore sì.
- Ora `sx_message` segna solo la richiesta in `sx_header` (+9 tipo + 1, +10 num, +8 blocco). Hook a 0x200141A8 (prima istruzione del poll MIDI Korg, `PUSH.W {r3-r11,lr}`) → `sx_poll_v` (SRAM) → voce +20 della tabella del blocco in flash → `sx_poll`: se c'è una richiesta e la pompa è libera (bit 0x10 di `0x20002E60+0x14`) chiama `sx_send`, poi esegue il PUSH spostato e torna a 0x200141AC. Stesso percorso dei dump Korg.
- Prove: nell'emulatore il poll butta il dump in corso se il byte `0x20001DB0` (letto da 0x200153F0 → 0x2021C1) è 0; le prove lo mettono a 1 come sullo strumento, dove i dump Korg partono da lì. `verify_1317`: blocchi, richieste ignorate, dump Korg 0x1C reale uguale ai blocchi, richiesta Korg e STROMBOLI di fila (entrambe con risposta). `verify_129`: risposte STROMBOLI dal poll, nessuna risposta dentro la ricezione.
- Spazio: SRAM fino a 0x2001B030 (limite 0x2001B040), blocco in flash fino a 0x20FFCC (limite 0x20FFF0).
