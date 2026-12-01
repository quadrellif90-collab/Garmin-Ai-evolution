# Dati Garmin e privacy

## 1. Quali dati, da dove

| Dato | Fonte | Accesso | Note |
| --- | --- | --- | --- |
| Potenza, FC, cadenza, GPS, quota per secondo | FIT dell'uscita | Garmin Connect **personal API token** (pull) o upload manuale | è il dato che serve al modello |
| Best effort, CP/W′, durability | calcolati dal coach | locale | derivati, non raccolti |
| Peso, VO2max, FTP, zone | profilo Garmin / impostazioni | manuale o API | usati come prior del fit |
| HRV, Body Battery, Training Readiness | Garmin Health API (solo programmi business) | **non in v1** | richiede accordo partner: fuori scope |
| Temperatura core | sensore CORE accoppiato all'Edge | live sul device | non passa dal servizio |

Il **personal API token** di Garmin Connect è pensato per i propri dati: si genera in
Garmin Connect → Settings → Personal API Token, è in sola lettura e si può revocare. Non è
pensato per distribuire un prodotto a terzi: per quello serve il programma Garmin Connect
Developer (Activity API/Health API), che è un accordo commerciale e va valutato in M6/M7.

## 2. Architettura dei dati

```
FIT (tuo)  ──►  coach locale (tuo)  ──►  profilo JSON  ──►  settings sul tuo device
```

- Il servizio gira dove decidi tu (portatile, NAS, VPS tuo). Default: `127.0.0.1`.
- Nessun upload verso servizi nostri: non esiste un backend proprietario in v1.
- Nessuna telemetria di default. Se in M7 si introduce una telemetria opt-in, sarà esplicita,
  disattivabile e documentata con esattamente i campi raccolti.

## 3. Cosa scrive il device

Solo **FIT developer fields** dentro il file dell'uscita: W′bal, CP stimata, CHO g/h, heat
strain, durability, α1. Restano nel tuo FIT e quindi nel tuo Garmin Connect, come qualsiasi
campo nativo. Nessun campo contiene identificativi personali.

## 4. GDPR, in pratica

- **Base giuridica**: dati di salute trattati su richiesta dell'interessato, in locale.
- **Minimizzazione**: si leggono solo i campi necessari al fit; niente email, niente contatti.
- **Diritto alla cancellazione**: cancellare la cartella del coach cancella tutto; i FIT restano
  su Garmin Connect e sono gestiti lì.
- **Portabilità**: profilo in JSON leggibile, senza formati proprietari.
- **Sicurezza**: token in variabile d'ambiente o file con permessi 600, mai nei log, mai nel repo.

## 5. Regole di sviluppo (non negoziabili)

1. Nessuna chiave o token in codice, commit, screenshot o issue.
2. Nessun dato reale di un rider nei test: si usano ride sintetiche o FIT anonimizzati.
3. Nessun invio a terzi (LLM inclusi) dei FIT senza consenso esplicito e documentato.
4. Se in futuro si aggiunge un LLM per i suggerimenti, il modello riceve solo feature aggregate
   (CP, W′, g/h, heat strain), mai il file FIT grezzo né dati identificativi.
