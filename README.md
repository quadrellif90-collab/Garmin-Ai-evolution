# Garmin AI Evolution

Un data field Connect IQ per Garmin Edge che porta su una sola schermata tutto quello che
conta durante l'uscita: numeri leggibili a colpo d'occhio, stato fisiologico in tempo reale
e un profilo atleta che si aggiorna da solo con i tuoi dati.

Nasce come alternativa *scientificamente aggiornata* a [EdgePro – Ride by Effort](https://edgepro.bike):
ne riproduce l'esperienza (8 pagine, 40+ valori, impostazioni da telefono), ne corregge il
modello fisiologico (Critical Power al posto del solo FTP, W'balance a equazione differenziale,
durabilità, fueling e calore) e aggiunge il pezzo che oggi manca: **il campo impara dai tuoi
dati Garmin invece di aspettare che tu inserisca FTP e W' a mano**.

## Stato

| Fase | Stato |
| --- | --- |
| M0 – Fondamenta, toolchain, CI | toolchain e CI verdi |
| M1 – Core data field e parità pagine Ride/Effort/Lap/Analysis | scaffold pronto |
| M2 – Parità pagine Weather/Body/Workout/Bike | backlog |
| M3 – Motore scientifico v2 (CP 3 parametri, W'bal ODE, durabilità, DFA-a1) | backlog |
| M4 – Auto-apprendimento (FIT fields + AI Coach service) | backlog |
| M5 – Beta chiusa su strada | backlog |
| M6 – Release 1.0 su Connect IQ Store | backlog |
| M7 – Aggiornamenti scientifici continui | backlog |

Dettaglio di step, criteri di accettazione e gate di uscita: [ROADMAP.md](ROADMAP.md).

## Cosa c'è dentro

Tre componenti, ognuno con un compito preciso:

1. **`datafield/`** – l'app Monkey C che gira sull'Edge. Disegna, calcola a 1 Hz, non fa rete
   (un data field non ha accesso a internet: è un vincolo della piattaforma, non una scelta).
2. **`coach/`** – il motore "AI": legge i FIT delle tue uscite, stima CP/W', durabilità,
   fueling e calore, produce un profilo atleta versionato. Gira dove vuoi tu (self-host).
3. **Connect IQ settings + FIT developer fields** – il ponte fra i due: il profilo scende
   sul device come impostazioni, i metrici calcolati risalgono nel FIT per il ricalcolo.

Nessun dato esce dal tuo controllo: vedi [docs/04-data-privacy.md](docs/04-data-privacy.md).

## Struttura del repository

```
datafield/            app Connect IQ (Monkey C)
  manifest.xml        device supportati, permessi
  resources/          stringhe, impostazioni, valori di default
  source/             App, View, engine di calcolo, pagine
coach/                motore di analisi (Python, zero dipendenze obbligatorie)
  aicoach/model.py    CP/W', W'bal, NP/TSS, substrati, calore, durabilita, CdA, DFA-a1
  tests/              test di riferimento numerici
docs/                 specifica, architettura, scienza, dati/privacy, ambiente di sviluppo
ROADMAP.md            milestone, step, criteri di accettazione
```

## Quickstart sviluppatore

Requisiti: JDK 21, Connect IQ SDK **9.2.0** (verificato), le definizioni device (non sono nello zip
dell'SDK), una developer key. VS Code + estensione Monkey C sono opzionali, servono solo per il
simulatore con debugger.

```bash
# 1. definizioni device (una volta sola, ~95 MB, sha256 verificato)
bash scripts/fetch-devices.sh

# 2. chiave di firma (una volta sola)
openssl genrsa -out developer_key.pem 4096
openssl pkcs8 -topk8 -inform PEM -outform DER -in developer_key.pem -out developer_key.der -nocrypt

# 3. build per Edge 1030 Plus
monkeyc -d edge1030plus -f datafield/monkey.jungle \
        -o out/aievolution.prg -y developer_key.der

# 4. build per tutti i device del manifest (11 Edge)
CONNECTIQ_SDK_DIR=~/connectiq-sdk bash scripts/build.sh

# 5. simulatore
connectiq &
monkeydo out/aievolution.prg edge1030plus

# 6. test del motore di analisi
python3 -m unittest discover -s coach/tests -v
```

Dettagli, insidie e sideload su device: [docs/05-dev-environment.md](docs/05-dev-environment.md).

## Provarla sul tuo Edge (USB)

Non serve compilare nulla: il workflow [`beta`](.github/workflows/beta.yml) produce un `.prg`
per ognuno degli 11 Edge dichiarati nel manifest.

1. GitHub → **Actions** → workflow **beta** → *Run workflow* (oppure scarica gli asset da
   **Releases**, se esiste un tag `v*`: lì il download non richiede login).
2. Apri l'artefatto `aievolution-dev-<sha>` e prendi il file del tuo device
   (es. `edge1030plus.prg` per un Edge 1030 Plus).
3. Collega l'Edge via USB in **archiviazione di massa** e copia il `.prg` in `GARMIN/APPS/`.
4. Smonta, riavvia, poi profilo attività → Schermate dati → campo unico → Connect IQ →
   *AI Evolution*.

Passo-passo con percorsi per macOS/Windows/Linux e cosa fare se il campo non compare:
[docs/05-dev-environment.md §6](docs/05-dev-environment.md#6-installazione-sul-device-sideload).

## Documenti

- [Specifica di prodotto e matrice di parità con EdgePro](docs/01-product-spec.md)
- [Architettura](docs/02-architecture.md)
- [Base scientifica e formule](docs/03-science.md)
- [Dati Garmin e privacy](docs/04-data-privacy.md)
- [Ambiente di sviluppo](docs/05-dev-environment.md)
- [ADR 0001 – data field Monkey C](docs/adr/0001-monkey-c-data-field.md)
- [ADR 0002 – offline-first, profilo versionato](docs/adr/0002-offline-first-profile.md)

## Licenza

**Source-available, non open source.** Il codice è pubblico solo per trasparenza e valutazione:
nessun diritto d'uso viene concesso. Sono vietati, senza autorizzazione scritta, copia, modifica,
redistribuzione, incorporazione in altri prodotti, uso commerciale e creazione di opere derivate;
sono consentiti la lettura del repository, la citazione breve con attribuzione e l'installazione
dei `.prg` pubblicati per uso personale e non commerciale. Testo completo:
[LICENSE](LICENSE).
