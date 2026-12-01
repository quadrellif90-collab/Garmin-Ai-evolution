# ADR 0002 – Offline-first, profilo atleta versionato

**Stato**: accettato (M0)

## Contesto
Il valore aggiunto e un modello fisiologico che si aggiorna dai dati Garmin. Un data field non
ha rete, e non vogliamo che il campo smetta di funzionare se il servizio di analisi e spento.

## Decisione
1. Il device e **autosufficiente**: con FTP e W′ inseriti a mano funziona identico a EdgePro.
2. Il profilo calcolato dal coach arriva come **impostazioni sincronizzate**, ha un numero di
   versione e una data; il device mostra quale profilo sta usando.
3. Il coach gira **in locale**, senza backend proprietario, e conserva ogni versione del profilo
   con changelog e metrica di confidenza.

## Conseguenze
- Serve un passaggio manuale o un companion per portare il profilo sul device (sync Connect IQ).
- I dati live e i dati di profilo restano separati: un profilo vecchio non corrompe le metriche.
- Rollback banale: si ripubblica la versione precedente, senza toccare l'app.
