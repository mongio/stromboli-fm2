# SysEx STROMBOLI (1.30)

Messaggi per l'editor: portano le parti STROMBOLI che i dump Korg non portano. ID 0x7D (non commerciale).

```
F0 7D 53 54 01 cmd type num [dati] F7
```

- `53 54` = "ST", `01` = versione del formato.
- `cmd`: `01` dati, `02` richiesta (il volca risponde con un messaggio `01`).
- `type`:
  - `00` blocco del programma nello slot `num` (0–63, 0 = programma 1)
  - `01` blocco del programma in uso (`num` = 0); suona subito
  - `02` blocco del pattern nello slot `num` (0–15)
  - `03` blocco del pattern in uso (`num` = 0); suona subito
  - `04` (1.31.7, solo richiesta) pattern Korg dello slot `num` (0–15) a blocchi: `F0 7D 53 54 01 02 04 num blk F7`,
    blk 0–15; risposta `F0 7D 53 54 01 01 04 num blk [120 byte impacchettati] F7` (148 byte). I 16 blocchi in fila
    sono i 1920 byte del dump Korg 0x4C. Per le interfacce che perdono i SysEx lunghi (Zoom L6max).
- `dati`: il blocco impacchettato 7 su 8 come nei dump Korg (un byte con i bit alti, poi fino a 7 byte).
- Blocco del programma, 48 byte: `0 'S'  1 versione 1  2–11 filtro  12–17 LFO 1  18–23 LFO 2  24–36 riservati, 37 GLId 38 GLti 39 GLcU 40 dEPt (glide, 1.31: 0 nei blocchi più vecchi = glide spento), 41–46 0
  47 controllo = (somma 0..46) ^ 0xA5`.
- Blocco del pattern, 52 byte: `0 'P'  1 versione 1  2–6 FX  7–14 MOD  15 flag motion  16–31 taglio per step
  32–47 risonanza per step  48–50 0  51 controllo = (somma 0..50) ^ 0x5A`.
- Un blocco con segno, versione o controllo sbagliati viene ignorato. Scritto in uno slot, il blocco va in
  flash con il salvataggio Korg (il gruppo viene segnato da salvare); se lo slot è quello in uso suona subito.
- Motore e forme d'onda sono già nei byte del programma Korg (dump Korg di programma), quindi per un programma
  completo: prima il dump Korg del programma, poi il blocco STROMBOLI dello stesso slot (il dump Korg riporta il
  blocco ai default). Lo stesso per i pattern.
- Richiesta mentre il volca sta già inviando un dump: ignorata (l'editor riprova).
