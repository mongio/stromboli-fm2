# Riverbero "lush" (1.30)

Il tipo REVRB non usa più il riverbero Korg (`0x1460`): al suo posto `fx_plate` (ITCM), un plate alla
Dattorro (1997).

- 2 allpass di diffusione in ingresso, poi due rami incrociati: allpass modulato (LFO triangolare ~0,6 Hz,
  ±8 campioni, i due rami in quadratura), linea di ritardo, passa basso di smorzamento, decadimento, allpass,
  linea. 4 prese d'uscita per lato (stereo vero).
- Gira a 25 kHz (metà frequenza, come il delay), sullo stesso buffer di 48 KB: un anello di 16384 campioni a
  16 bit (puntatore unico, stile FV-1), dimensioni 0,714 × quelle di Dattorro. Il lavoro è diviso sui due
  frame della coppia: ingresso + ramo sinistro, poi ramo destro + uscite.
- Pagine: **Fb** = durata della coda (decadimento 0,70–0,97; 50 ≈ 4–5 s, 100 molto lunga); **dt** in LIBERO =
  smorzamento degli acuti (0 brillante, 127 scuro). Livello e acceso/spento come prima (FUNC + manopola 9,
  FUNC + 4); si salva nel pattern.
- Processore (cicli stimati per campione, media): FM con riverbero 3486 (con quello Korg 3494); caso peggiore
  VA tutto acceso + filtro + LFO + phaser 8 + riverbero 4072 (con quello Korg 4081). Picco del frame più
  pesante 4424.

## DLY REV (tipo 3)
Quarta scelta di FUNC + 4 e della pagina FX. Eco a 8 bit senza interpolazione (sporca), a 25 kHz, fino a 640 ms
(16000 byte dopo i 32 KB del riverbero), che entra nel riverbero; uscita = riverbero + eco. dt = tempo (SYNC o
LIBERO, oltre 640 ms dimezzato), Fb = ripetizioni; coda del riverbero fissa (decadimento 60, smorzamento 64), con
il suo stato a parte (`PLATE2`, in fondo al buffer degli effetti `0x20035980`). Processore: caso peggiore VA tutto acceso + filtro + LFO +
phaser 8 + DLY REV 4135 cicli stimati (limite vero 4311).
