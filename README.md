# Garmin AI Evolution

<p align="center"><b>Il tuo Edge. I tuoi dati. I tuoi numeri. Sul device, offline, senza cloud.</b></p>

<p align="center">
  <a href="https://github.com/quadrellif90-collab/Garmin-Ai-evolution/actions/workflows/ci.yml"><img alt="CI" src="https://github.com/quadrellif90-collab/Garmin-Ai-evolution/actions/workflows/ci.yml/badge.svg"></a>
  <a href="https://github.com/quadrellif90-collab/Garmin-Ai-evolution/actions/workflows/beta.yml"><img alt="beta" src="https://github.com/quadrellif90-collab/Garmin-Ai-evolution/actions/workflows/beta.yml/badge.svg"></a>
  <a href="https://github.com/quadrellif90-collab/Garmin-Ai-evolution/releases/latest"><img alt="Ultima release" src="https://img.shields.io/github/v/release/quadrellif90-collab/Garmin-Ai-evolution?style=flat-square&label=release&color=E8B84B"></a>
  <img alt="Device" src="https://img.shields.io/badge/device-12%20Edge-E8B84B?style=flat-square">
  <img alt="Dati" src="https://img.shields.io/badge/data-on--device%20%C2%B7%20offline-E8B84B?style=flat-square">
  <a href="LICENSE"><img alt="Licenza: source-available" src="https://img.shields.io/badge/license-source--available-6B737B?style=flat-square"></a>
</p>

<p align="center">
  <a href="#download">⬇&nbsp;Download</a> ·
  <a href="#verifica-del-download">🔐&nbsp;Verifica</a> ·
  <a href="#installazione-sul-tuo-edge">🔧&nbsp;Installazione</a> ·
  <a href="#pagine">📊&nbsp;Pagine</a> ·
  <a href="ROADMAP.md">🗺&nbsp;Roadmap</a> ·
  <a href="#release-e-aggiornamenti">📦&nbsp;Release</a> ·
  <a href="#documenti">📄&nbsp;Documenti</a> ·
  <a href="#licenza">⚖&nbsp;Licenza</a>
</p>

Un data field Connect IQ per Garmin Edge che porta su una sola schermata tutto quello che
conta durante l'uscita: numeri leggibili a colpo d'occhio, stato fisiologico in tempo reale e
un profilo atleta che si aggiorna da solo con i tuoi dati.

Nasce come alternativa *scientificamente aggiornata* a [EdgePro – Ride by Effort](https://edgepro.bike):
ne riproduce l'esperienza (8 pagine, 40+ valori, impostazioni da telefono), ne corregge il
modello fisiologico (Critical Power al posto del solo FTP, W'balance a equazione differenziale,
durabilità, fueling e calore) e aggiunge il pezzo che oggi manca: **il campo impara dai tuoi dati
Garmin invece di aspettare che tu inserisca FTP e W' a mano**.

## Indice

- [Download](#download)
- [Verifica del download](#verifica-del-download)
- [Installazione sul tuo Edge](#installazione-sul-tuo-edge)
- [Cosa fa](#cosa-fa)
- [Pagine](#pagine)
- [Stato](#stato)
- [Struttura del repository](#struttura-del-repository)
- [Sviluppo](#sviluppo)
- [Release e aggiornamenti](#release-e-aggiornamenti)
- [Documenti](#documenti)
- [Dati e privacy](#dati-e-privacy)
- [Licenza](#licenza)

## Download

`.prg` già compilati, uno per Edge. Si scaricano dalle **Releases** senza SDK, senza compilare e
senza login: prendi il file del tuo modello, copialo in `GARMIN/APPS/` e riavvia il device.

<p>
  <a href="https://github.com/quadrellif90-collab/Garmin-Ai-evolution/releases/latest"><img alt="Ultima release" src="https://img.shields.io/github/v/release/quadrellif90-collab/Garmin-Ai-evolution?style=flat-square&label=ultima%20release&color=E8B84B"></a>
  <a href="https://github.com/quadrellif90-collab/Garmin-Ai-evolution/actions/workflows/beta.yml"><img alt="beta" src="https://github.com/quadrellif90-collab/Garmin-Ai-evolution/actions/workflows/beta.yml/badge.svg"></a>
</p>

| Garmin Edge | File | Note |
|---|---|---|
| **Edge 1030 Plus** | [`edge1030plus.prg`](https://github.com/quadrellif90-collab/Garmin-Ai-evolution/releases/latest/download/edge1030plus.prg) | Device di riferimento: build CI + typecheck **strict**. |
| **Edge 1060** | [`edge1060.prg`](https://github.com/quadrellif90-collab/Garmin-Ai-evolution/releases/latest/download/edge1060.prg) | Compilato e verificato in CI. |
| **Edge 1050** | [`edge1050.prg`](https://github.com/quadrellif90-collab/Garmin-Ai-evolution/releases/latest/download/edge1050.prg) | Compilato e verificato in CI. |
| **Edge 1040 / 1040 Solar** | [`edge1040.prg`](https://github.com/quadrellif90-collab/Garmin-Ai-evolution/releases/latest/download/edge1040.prg) | Compilato e verificato in CI. |
| **Edge 840** | [`edge840.prg`](https://github.com/quadrellif90-collab/Garmin-Ai-evolution/releases/latest/download/edge840.prg) | Compilato e verificato in CI. |
| **Edge 850** | [`edge850.prg`](https://github.com/quadrellif90-collab/Garmin-Ai-evolution/releases/latest/download/edge850.prg) | Compilato e verificato in CI. |
| **Edge 830** | [`edge830.prg`](https://github.com/quadrellif90-collab/Garmin-Ai-evolution/releases/latest/download/edge830.prg) | Compilato e verificato in CI. |
| **Edge 1030** | [`edge1030.prg`](https://github.com/quadrellif90-collab/Garmin-Ai-evolution/releases/latest/download/edge1030.prg) | Compilato e verificato in CI. |
| **Edge 550** | [`edge550.prg`](https://github.com/quadrellif90-collab/Garmin-Ai-evolution/releases/latest/download/edge550.prg) | Compilato e verificato in CI. |
| **Edge 540** | [`edge540.prg`](https://github.com/quadrellif90-collab/Garmin-Ai-evolution/releases/latest/download/edge540.prg) | Compilato e verificato in CI. |
| **Edge 530** | [`edge530.prg`](https://github.com/quadrellif90-collab/Garmin-Ai-evolution/releases/latest/download/edge530.prg) | Compilato e verificato in CI. |
| **Edge Explore 2** | [`edgeexplore2.prg`](https://github.com/quadrellif90-collab/Garmin-Ai-evolution/releases/latest/download/edgeexplore2.prg) | Compilato e verificato in CI. |

> **Un solo file, quello del tuo modello.** Un `.prg` compilato per un altro Edge viene ignorato dal
device, senza messaggi di errore. Il nome del file nella Release è esattamente quello della tabella.
>
> **Firma effimera.** Il `.prg` è firmato con una chiave generata al volo nel job di build: basta per
> l'installazione via USB, non serve e non consente di pubblicare sul Connect IQ Store.
>
> **Prima di un tag** il workflow [`beta`](.github/workflows/beta.yml) compila tutti e 12 i device e
> lascia i file nell'artefatto `aievolution-dev-<sha>` (nome del tag per una run su tag). Se la Release
> non c'è ancora, scarica da **Actions → beta → artefatto**.
>
> **Senza un tag, subito**: ogni push su `main` fa girare [`ci`](.github/workflows/ci.yml), che compila
> i 12 Edge e allega i `.prg` all'artefatto `prg` della run: **Actions → ci → artefatto** (serve
> l'accesso GitHub, come per le Release).

## Verifica del download

Ogni Release allega anche [`SHA256SUMS`](https://github.com/quadrellif90-collab/Garmin-Ai-evolution/releases/latest/download/SHA256SUMS),
con l'hash SHA-256 di ogni `.prg` di quella Release. Metti il file e il `SHA256SUMS` nella stessa
cartella e controlla **prima** di copiare sull'Edge:

```bash
sha256sum -c SHA256SUMS          # Linux / Git Bash
shasum -a 256 -c SHA256SUMS      # macOS
```

Ogni riga dell'elenco è `hash  nomefile`: il comando ricalcola l'hash dei file presenti e stampa
`OK` per ognuno. Se stampa `FAILED` o dice che un file manca, riscarica quel `.prg`: non copiarlo
sul device. Gli hash sono quelli della Release, non cambiano tra due download dello stesso asset.

## Installazione sul tuo Edge

1. Verifica il digest (sezione sopra), poi copia in `GARMIN/APPS/` il `.prg` del tuo modello (tabella
   sopra), **non** in `GARMIN/Apps/NewFiles`.
2. Smonta il disco in modo sicuro, scollega il cavo e riavvia l'Edge.
3. Profilo attività → **Schermate dati** → schermata con **un campo** → *Connect IQ* → **AI Evolution**.
4. Se il campo non compare, il `.prg` è nel posto sbagliato o è compilato per un altro modello.

Procedura completa con percorsi per macOS/Windows/Linux e problemi noti:
[docs/05-dev-environment.md §6](docs/05-dev-environment.md#6-installazione-sul-device-sideload).

## Cosa fa

Tre componenti, ognuno con un compito preciso:

1. **`datafield/`** – l'app Monkey C che gira sull'Edge. Disegna, calcola a 1 Hz, non fa rete
   (un data field non ha accesso a internet: è un vincolo della piattaforma, non una scelta).
2. **`coach/`** – il motore "AI": legge i FIT delle tue uscite, stima CP/W', durabilità,
   fueling e calore, produce un profilo atleta versionato. Gira dove vuoi tu (self-host).
3. **Connect IQ settings + FIT developer fields** – il ponte fra i due: il profilo scende
   sul device come impostazioni, i metrici calcolati risalgono nel FIT per il ricalcolo.

## Pagine

| Pagina | Cosa mostra |
|---|---|
| **Ride** | Numero grande a scelta, colore di zona, due secondari e 4 tile con mini-grafico. |
| **Effort** | Nastro degli ultimi 10 minuti, **W′ balance** in joule con recupero, card salita (profilo, pendenza, VAM, metri). |
| **Lap** | Frazione corrente contro la precedente, tempo in zona. |
| **Analysis** | Best 5 s / 2 / 5 / 20 min, NP, TSS, lavoro, dislivello. |
| **Weather** | Vento relativo alla direzione, raffiche, pioggia, prossime 6 h da `Toybox.Weather` (sync dal telefono). |
| **Body** | CHO/fat da potenza, piano mangia/bevi, reminder, temperatura CORE (`--` senza sensore). |
| **Workout** | Target grande, push/ease, tempo in target, step successivo (target manuale). |
| **Bike** | Di2/AXS/eTap, marcia, cross-chain, bilanciamento L/R, batterie. |

**Layout** (impostazioni `Display → Layout`): **Cockpit** (default) tiene numero grande, due
secondari e zona **fissi in alto** e gira la pagina **sotto**, senza coprirli; **Pagina intera**
fa occupare tutto lo schermo alla pagina, come EdgePro. In cockpit il tap sul numero cicla la
metrica, il tap a sinistra/destra sotto gira la pagina, il tap sulla barra cambia tema.

Accanto a **CP** e **W′** un suffisso dice da dove viene il numero: `man` = inserito a mano o dal
coach, `auto` = stimato a bordo, `def` = default finché la stima non è possibile.

## Copertura

| Cosa | Conteggio | Dove |
| --- | --- | --- |
| Pagine | 8 (Weather, Workout e Bike compaiono solo con il dato) | `datafield/source/pages/` |
| Valori | 50, una sola tabella per numero, tile, FIT e impostazioni | `core/Values.mc` |
| Impostazioni | 28 voci, tile come lista di 50 valori, 5 lingue | `resources/settings/settings.xml` |
| Lingue | eng, ita, deu, fra, spa (`name()` da `Rez.Strings`) | `resources-*/strings/` |
| Device | 12 Edge | `manifest.xml` = `scripts/build.sh` |
| Test | 6 suite: modello, parità, FIT, store | `coach/tests/` |

## Stato

| Fase | Stato |
| --- | --- |
| M0 – Fondamenta, toolchain, CI | toolchain e CI verdi |
| M1 – Core data field e parità pagine Ride/Effort/Lap/Analysis | 8 pagine + 50 valori + cockpit + profilo salita (S1.6, S1.10, S3.10) |
| M2 – Parità pagine Weather/Body/Workout/Bike | 8 pagine; Workout manuale + beep, CORE/L-R/raffiche/batteria Di2 = `--` |
| M2.5 – Dove EdgePro è avanti | [docs/06 §8](docs/06-ui-ux-audit.md#8-dove-edgepro-è-ancora-avanti): E1–E12 |
| M3 – Motore scientifico v2 (CP 3 parametri, W'bal ODE, durabilità, DFA-a1) | backlog |
| M4 – Auto-apprendimento (FIT fields + AI Coach service) | coach FIT/store/CLI/backtest fatti; push profilo + FIT developer fields in M4 |
| M5 – Beta chiusa su strada | backlog |
| M6 – Release 1.0 su Connect IQ Store | backlog |
| M7 – Aggiornamenti scientifici continui | backlog |

Dettaglio di step, criteri di accettazione e gate di uscita: [ROADMAP.md](ROADMAP.md).

## Struttura del repository

```
datafield/            app Connect IQ (Monkey C)
  manifest.xml        device supportati, permessi
  resources/          stringhe, impostazioni, valori di default
  source/             App, View, engine di calcolo, pagine
coach/                motore di analisi (Python, zero dipendenze obbligatorie)
  aicoach/model.py    CP/W', W'bal, NP/TSS, substrati, calore, durabilita, CdA, DFA-a1
  aicoach/fit.py      lettore FIT (potenza, FC, cadenza, velocita, quota, distanza)
  aicoach/store.py    profilo versionato, changelog, rollback
  aicoach/cli.py      build/backtest offline da riga di comando
  tests/              test numerici + parita impostazioni/device/lingue
docs/                 specifica, architettura, scienza, dati/privacy, ambiente di sviluppo
  releases/           note di release scritte a mano, una per tag
ROADMAP.md            milestone, step, criteri di accettazione
CHANGELOG.md          indice delle release, con link alle note
```

## Sviluppo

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

# 4. build per tutti i device del manifest (12 Edge)
CONNECTIQ_SDK_DIR=~/connectiq-sdk bash scripts/build.sh

# 5. simulatore
connectiq &
monkeydo out/aievolution.prg edge1030plus

# 6. test del motore di analisi
python3 -m unittest discover -s coach/tests -v
```

Dettagli, insidie e sideload su device: [docs/05-dev-environment.md](docs/05-dev-environment.md).
Preferisci compilare da solo invece di scaricare il `.prg`? Stessa procedura, §5.

## Release e aggiornamenti

Ogni modifica al repository — funzionalità, correzione o solo documentazione — esce come **una
release**, con note scritte a mano e `.prg` allegati. Il flusso è sempre lo stesso:

1. **Note**: scrivi `docs/releases/<tag>.md` (es. `docs/releases/v0.1.2.md`) con cosa cambia e cosa
   deve fare chi scarica.
2. **Commit + push**: committa codice, test e note su `main`. La CI ([`ci.yml`](.github/workflows/ci.yml))
   deve essere verde: test del modello, XML delle risorse, build di tutti i 12 device.
3. **Tag**: pusha `v<major>.<minor>.<patch>`. Il workflow [`beta`](.github/workflows/beta.yml) fa
   checkout dell'albero taggato, ricompila i device, scrive `SHA256SUMS` e allega i `.prg` e il file
   alla Release con `--notes-file docs/releases/<tag>.md`.
4. **Verifica**: Release pubblicata con 12 `.prg` + `SHA256SUMS` e note uguali al file; link del
   README che puntano a `releases/latest`.
5. **Link**: aggiorna l'indice in [CHANGELOG.md](CHANGELOG.md) e i link interni toccati dalla modifica.

Regole:

- Se `docs/releases/<tag>.md` manca, è vuoto o non è committato nell'albero del tag, il job **fallisce**
  prima di creare la Release: niente Release con il solo *Full Changelog*.
- Lo script [`scripts/check-release-notes.sh`](scripts/check-release-notes.sh) è l'unica fonte della
  regola e si può lanciare prima del push: `bash scripts/check-release-notes.sh v0.1.2`.
- L'hook [`.githooks/pre-push`](.githooks/pre-push) controlla i tag prima che partano.
- Il workflow di un tag resta **congelato** alla versione del tag: una run su `v0.1.0` esegue il
  `beta.yml` di quel commit. Le correzioni valgono per i tag successivi.
- Dalla pagina GitHub non si modificano le note "a mano": il rerun del tag le riporta al file.

## Documenti

- [Specifica di prodotto e matrice di parità con EdgePro](docs/01-product-spec.md)
- [Architettura](docs/02-architecture.md)
- [Base scientifica e formule](docs/03-science.md)
- [Dati Garmin e privacy](docs/04-data-privacy.md)
- [Ambiente di sviluppo](docs/05-dev-environment.md)
- [ADR 0001 – data field Monkey C](docs/adr/0001-monkey-c-data-field.md)
- [ADR 0002 – offline-first, profilo versionato](docs/adr/0002-offline-first-profile.md)
- [Audit UI/UX, parità con EdgePro e piano dei miglioramenti](docs/06-ui-ux-audit.md)
- [Roadmap e gate di uscita](ROADMAP.md)
- [Indice delle release](CHANGELOG.md)
- [Note della v0.2.0](docs/releases/v0.2.0.md) · [v0.1.3](docs/releases/v0.1.3.md) · [v0.1.2](docs/releases/v0.1.2.md) · [v0.1.1](docs/releases/v0.1.1.md) · [v0.1.0](docs/releases/v0.1.0.md)

## Dati e privacy

Il data field non ha rete: legge solo `Activity.Info`, i sensori accoppiati e le impostazioni
sincronizzate dal telefono. Il coach gira dove lo avvii tu e i FIT non escono dal tuo controllo.
Nessun account, nessuna telemetria, nessun dato verso terzi: vedi
[docs/04-data-privacy.md](docs/04-data-privacy.md).

## Licenza

**Source-available, non open source.** Il codice è pubblico solo per trasparenza e valutazione:
nessun diritto d'uso viene concesso. Sono vietati, senza autorizzazione scritta, copia, modifica,
redistribuzione, incorporazione in altri prodotti, uso commerciale e creazione di opere derivate;
sono consentiti la lettura del repository, la citazione breve con attribuzione e l'installazione
dei `.prg` pubblicati per uso personale e non commerciale. Testo completo:
[LICENSE](LICENSE).

AI Evolution è un progetto indipendente, non affiliato a Garmin. Non è un dispositivo medico: i
numeri sono stime da metodi pubblicati, non consigli clinici.
