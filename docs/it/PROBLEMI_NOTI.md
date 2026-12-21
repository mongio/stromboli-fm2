# STROMBOLI 1.31.9 — Problemi noti e diagnosi

## Freeze o flickering nel passaggio FM → Pd

**1.31.3: motore Pd nuovo, provato sullo strumento: nessun blocco (20/12/2026).** 1.31.4: forme CZ e rumore, Pd sempre sotto il VA (al massimo 90% con tutto acceso). Prova sulla 1.31.2: girando ALGORITHM in Pd il display trema, con impostazioni cariche il volca si blocca. Nell'emulatore il Pd con filtro lavorava al 94% (97% con effetti). La 1.31.3 dà al Pd un motore proprio a due linee (74%, 78% con effetti), sotto il VA. Storia precedente:

**Stato fino alla 1.31.2: aperto.** Il blocco è stato osservato su uno strumento reale con **alcuni** preset FM, soprattutto mentre suonano tasti o pattern. Le correzioni del motore PD presenti nei sorgenti 1.30.1 non dimostrano che il freeze residuo sia risolto. Precauzione: interrompere PLAY, rilasciare le note e cambiare motore a voci inattive. Se il Volca si blocca, spegnere e riaccendere ed evitare di ripetere lo stesso passaggio durante l'esecuzione.

Da verificare in successive indagini: conversione dei dati delle voci attive, indici delle forme d'onda, carico massimo CPU con effetti e polifonia. Prova sullo strumento (1.31): il Pd con il filtro acceso si blocca anche senza effetti; con FM e VA no. Causa trovata: l'oscillatore Pd della 1.30 girava dalla SRAM e faceva una divisione per campione e per voce, costi che la stima dell'emulatore non vede. La 1.31.1 lo sposta nell'ITCM senza divisioni (da provare). Il sovraccarico non era una causa dimostrata, ma nelle prove della 1.31 (emulatore, stima istruzioni + 2 × salti) le combinazioni più pesanti già presenti nella 1.30.1 superano il budget di 4311 cicli su singoli campioni: sei voci Pd con tutti gli operatori, SYNC+FM, filtro con due LFO, phaser a 8 stadi e riverbero arrivano a picchi di circa 4400 cicli (media 4131); con DLY REV media circa 4190 e picchi circa 4480; VA con DLY REV picchi circa 4480.

## DLY REV continua a suonare a volume quasi nullo

Il difetto era presente nella 1.30 ed è stato confermato risolto sulla 1.30.1 provata sul Volca reale. Era legato all'arrotondamento dei campioni negativi nel feedback a 8 bit. Se si ripresenta, verificare di aver installato **il WAV effettivo della 1.30.1**, non quello della precedente 1.30. Il riverbero REVERB indipendente non presenta lo stesso percorso di feedback.

## Errore di aggiornamento WAV

Usare esclusivamente volca fm2 seconda generazione; alimentatore o pile nuove. Eseguire il backup dei programmi e pattern. Accendere tenendo **FUNC + PLAY**, collegare il lettore audio a **SYNC IN**, disattivare notifiche, equalizzazione, normalizzazione ed elaborazioni audio. In caso di `Err_xxxx`, ripetere dall'aggiornamento. I WAV sono dati: non riprodurli su casse o cuffie.

## Click o rallentamenti con gli effetti

La guida originale segnala come particolarmente pesante la combinazione phaser stereo a 8 stadi + riverbero. Provare 6/4 stadi o MONO; non è una dimostrazione che il freeze Pd dipenda dal carico.

## Backup SysEx incompleto

I dump Korg standard non includono necessariamente tutti i blocchi di estensione STROMBOLI. Consultare [la specifica SysEx](../SYSEX_STROMBOLI.md) per il backup completo e l'ordine dei messaggi.

## Segnalazione di un bug

Annotare programma/pattern iniziale, motore, note suonate, numero di voci, effetti attivi, PLAY/STOP, sequenza di comandi e riproducibilità dopo riavvio. Conservare il preset problematico.

## Risposte STROMBOLI (1.29–1.31.9)

Sullo strumento il volca riceve i messaggi STROMBOLI (l'invio dall'editor funziona) ma le sue risposte non arrivano al computer, con nessuna interfaccia (prova con Zoom U-24 e MIDI Monitor, 21/12/2026). L'editor legge quindi solo la parte Korg e usa i default per filtro, LFO, effetti, glide, probabilità e il resto; la lettura dei pattern a blocchi non funziona. La 1.31.9 sposta le risposte nel ciclo MIDI del firmware: non basta. In corso.
