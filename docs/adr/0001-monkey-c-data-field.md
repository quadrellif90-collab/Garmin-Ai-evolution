# ADR 0001 – Data field Monkey C, non app/widget

**Stato**: accettato (M0)

## Contesto
Dobbiamo mostrare metriche live su un Edge, con parita funzionale rispetto a un data field
esistente, e la possibilita di convivere con le schermate native su un Edge 1030 Plus.

## Decisione
Implementiamo un'app Connect IQ di tipo **datafield** in Monkey C, a schermo intero, aggiornata
a 1 Hz da `compute(info)`, disegnata in `onUpdate(dc)`.

## Alternative scartate
- **Widget**: non si integra in una schermata dati, richiede uscire dalla registrazione.
- **Watch app**: sostituisce la UI del device, perde navigazione e campi nativi.
- **App Android/iOS companion**: non e visibile durante la corsa sul manubrio.
- **Campo "semplice" (`SimpleDataField`)**: un solo valore, niente pagine o grafici.

## Conseguenze
- Nessun accesso di rete: meteo e profilo atleta passano da impostazioni/companion.
- Vincoli di memoria (128 KB) e batteria: buffer preallocati e nessun calcolo in `onUpdate`.
- Il prodotto e vincolato alla piattaforma Connect IQ e ai device dichiarati nel manifest.
