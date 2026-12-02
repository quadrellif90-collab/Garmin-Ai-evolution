# Ambiente di sviluppo

Tutto quello che segue è stato eseguito, non copiato dalle guide: la build qui descritta
produce `out/edge1030plus.prg` con exit code 0.

## 1. Requisiti

| Componente | Versione verificata | Note |
|---|---|---|
| JDK | Temurin 21.0.13.1+2 | tarball portabile, nessun root |
| Connect IQ SDK | 9.2.0 | `minApiLevel` del manifest è 3.2.0 |
| Libreria device | archivio `devices.tar.gz` (§3) | **non** è dentro lo zip dell'SDK |
| `openssl` | qualsiasi | per la developer key |

## 2. SDK senza SDK Manager

L'elenco ufficiale degli SDK è un JSON pubblico, quindi l'SDK si scarica senza login:

```bash
curl -s https://developer.garmin.com/downloads/connect-iq/sdks/sdks.json
```

Da lì si ricava l'URL diretto (per la 9.2.0):

```
https://developer.garmin.com/downloads/connect-iq/sdks/connectiq-sdk-lin-9.2.0-2026-06-09-92a1605b2.zip   (~213 MB)
```

Lo zip contiene `bin/monkeyc`, `bin/api.mir`, `bin/api.db`, il simulatore, i sample e la documentazione,
**ma non le definizioni dei device**: con il solo zip ogni build muore con

```
ERROR: Invalid device id specified: 'edge1030plus'.
```

Le definizioni (`compiler.json` + `simulator.json` + risorse per device) stanno in
`~/.Garmin/ConnectIQ/Devices/<device>/` e normalmente le scarica l'SDK Manager da
`https://api.gcs.garmin.com/ciq-product-onboarding/devices`, endpoint autenticato (401 senza login).
Il manager Linux è un binario GTK che richiede `libsecret-1.so.0` e un display.

## 3. Libreria device da un archivio pubblico

Per una macchina headless (container, CI) l'alternativa è un archivio pubblico già usato dai
progetti Connect IQ su GitHub:

```bash
bash scripts/fetch-devices.sh       # scarica, verifica sha256 ed estrae in ~/.Garmin/ConnectIQ/Devices
```

Sorgente e hash sono fissati nello script:

```
https://raw.githubusercontent.com/DuckSoft/setup-connectiq-actions/main/devices.tar.gz   (~95 MB)
sha256 329ebb68bf55a07d86cda993a1381b20f7fc786eba059737abbf1d72778d2feb
```

L'archivio contiene 20 famiglie Edge (`edge1030`, `edge1030plus`, `edge1040`, `edge1050`, `edge840`,
`edge530`, `edge540`, `edge550`, `edge850`, `edge830`, `edgeexplore2`, …) e tutte le altre famiglie.
`edge1060` non è presente: il manifest non lo dichiara finché l'archivio non lo include (il compilatore
rifiuterebbe l'intero packaging per quel device).

## 4. Developer key

```bash
openssl genrsa -out developer_key.pem 4096
openssl pkcs8 -topk8 -inform PEM -outform DER -in developer_key.pem -out developer_key.der -nocrypt
```

Produce un `.der` da ~2,3 KB. `*.der` e `*.pem` sono in `.gitignore`: la chiave è legata all'app, se la
perdi non puoi più aggiornare la stessa app sullo store.

## 5. Build

```bash
monkeyc -d edge1030plus -f datafield/monkey.jungle -o out/aievolution.prg -y developer_key.der
# BUILD SUCCESSFUL

bash scripts/build.sh               # tutti i device del manifest, un .prg ciascuno
```

I file aggiunti via API GitHub sono 644: se il bit di esecuzione manca, fai una volta
`chmod +x scripts/*.sh` dopo il clone.

`scripts/build.sh` accetta `CONNECTIQ_SDK_DIR`, `CIQ_DEVELOPER_KEY`, `OUT_DIR` e `DEVICES`.
La build (typecheck `-l 1`) passa su tutti i device dichiarati — edge1030, edge1030plus, edge1040,
edge1050, edge840, edge830, edge540, edge550, edge850, edge530, edgeexplore2 — e passa anche in
modalità strict (`-l 3`) su edge1030plus.

Simulatore:

```bash
connectiq &
monkeydo out/edge1030plus.prg edge1030plus
```

Nel simulatore: `Simulation → Activity Data` per potenza, FC e velocità; il pannello `Fit Contributor`
per i campi scritti nel FIT.

## 6. Installazione sul device (sideload)

Il `.prg` non va inviato da nessuna parte: è un file e basta. Due strade, entrambe senza
SDK sul computer.

### 6.1 Prendere un `.prg` già compilato da GitHub

Il workflow [`beta`](../.github/workflows/beta.yml) compila tutti e 12 gli Edge del manifest e
pubblica i binari. Non serve autenticarsi per compilarli, ma per scaricare l'artefatto sì
(GitHub richiede il login anche sui repository pubblici).

1. Repository → tab **Actions** → workflow **beta** → *Run workflow* (branch `main`).
2. A fine run apri l'artefatto `aievolution-dev-<sha>` e scarica lo zip: contiene un `.prg`
   per device (`edge1030.prg`, `edge1030plus.prg`, `edge1040.prg`, …).
3. Prendi solo il file del tuo Edge. Se il nome non è ovvio: Edge 1030 Plus → `edge1030plus.prg`,
   Edge 1040 → `edge1040.prg`, Edge 1050 → `edge1050.prg`, Edge 840 → `edge840.prg`,
   Edge 530 → `edge530.prg`, Edge 540 → `edge540.prg`, Edge 550 → `edge550.prg`,
   Edge 830 → `edge830.prg`, Edge 850 → `edge850.prg`, Edge Explore 2 → `edgeexplore2.prg`.
4. Verifica il digest prima di copiare: ogni Release allega anche `SHA256SUMS`. Nella cartella dei
   download, con il `.prg` e il `SHA256SUMS`:

   ```bash
   sha256sum -c SHA256SUMS          # Linux / Git Bash
   shasum -a 256 -c SHA256SUMS      # macOS
   ```

   `OK` per il tuo file: puoi installarlo. `FAILED` o file mancante: riscarica, non copiare sul device.

Se il repository ha una release (tag `v*`, es. `v0.1.0`), i `.prg` e il `SHA256SUMS` sono allegati
direttamente alla pagina **Releases** e si scaricano senza login: `Releases → v0.1.0 → Assets`.

> La firma del `.prg` prodotto dalla CI è fatta con una chiave effimera generata nel job.
> Per l'installazione via USB non viene verificata e va benissimo; conta solo per pubblicare
> la stessa app sul Connect IQ Store, che richiede la developer key custodita dal proprietario.
> Ogni copia di un nuovo `.prg` con lo stesso `id` sostituisce la versione precedente sul device.

### 6.2 Copiare sul device

1. Collega l'Edge al computer con il cavo USB. Sul device compare la richiesta di modalità:
   accetta **Archiviazione di massa** (non "Caricamento" né MTP).
2. Si monta come un disco: `/Volumes/GARMIN` su macOS, `E:\` (o altra lettera) su Windows,
   `/media/<utente>/GARMIN` su Linux.
3. Apri `GARMIN/APPS/` e copia il `.prg` lì dentro. Se `APPS` non esiste, creala.
4. Smonta in modo sicuro ed espelli il disco, poi scollega il cavo.
5. Riavvia l'Edge (tieni premuto il tasto di accensione finché non si spegne).
6. Profilo attività → **Schermate dati** → schermata con **un campo** → *Connect IQ* → **AI Evolution**.
   Su un campo già esistente si può anche sostituire il campo: *Connect IQ* compare nell'elenco
   dei campi solo dopo il riavvio del device, non prima.

Se il campo non appare: il `.prg` deve stare in `GARMIN/APPS/` (mai in `GARMIN/Apps/NewFiles`,
che è la coda di Garmin Express) e il modello nel manifest deve corrispondere al device — un
`.prg` di Edge 1030 Plus su un Edge 530 viene ignorato senza messaggi.

### 6.3 Alternativa: compilare qui e copiare

Chi ha già l'ambiente del §1-§4 compila in locale e copia lo stesso file:

```bash
DEVICES="edge1030plus" bash scripts/build.sh   # -> out/edge1030plus.prg
```

## 7. Test prima di ogni PR

```bash
cd coach && python3 -m unittest discover -s tests -v
python3 -c "import xml.dom.minidom as m; [m.parse(f) for f in ['datafield/manifest.xml','datafield/resources/strings/strings.xml','datafield/resources/settings/settings.xml','datafield/resources/properties/properties.xml','datafield/resources/drawables/drawables.xml']]"
bash scripts/build.sh
```

Sul simulatore: i tre layout (282×470, 246×322, 480×800), con e senza potenza, tema chiaro e scuro,
tap su numero/pagina/barra di stato. Su device: 20 minuti con powermeter reale e controllo del FIT.

## 8. Insidie verificate compilando

Queste non sono supposizioni: ognuna è un errore che il compilatore 9.2.0 ha prodotto davvero.

- **Namespace del manifest**: deve essere `xmlns:iq="http://www.garmin.com/xml/connectiq"`.
  Con `garmin.com/xml/connectiq` la build fallisce con `Cannot find the declaration of element 'iq:manifest'`.
- **Launcher icon**: obbligatoria. Serve un PNG in `resources/drawables/` **e** il file
  `resources/drawables/drawables.xml` con `<bitmap id="LauncherIcon" filename="launcher_icon.png"/>`;
  il solo PNG non basta (`A bitmap resource matching the provided launcher icon can't be found`).
- **Tipi base**: `Number`, `Float`, `String`, `Array`, `Boolean`, `Dictionary` si risolvono solo con
  `import Toybox.Lang;` in cima a ogni file. Senza quell'import il compilatore dice
  `Cannot resolve type 'Number'` su ogni firma. `import` non accetta alias (`as`): per un alias serve
  `using`, che è la forma legacy; conviene importare il modulo e usare il nome pieno
  (`Application.Properties.getValue`).
- **`String.split` non esiste**: la divisione su virgola va scritta a mano
  (`Config._split` usa `toCharArray()`).
- **Tap**: `DataField.onTap` non esiste. I tap arrivano a un `WatchUi.BehaviorDelegate` restituito da
  `AppBase.getInitialView()` come secondo elemento (`[view, delegate]`). Il delegato non deve dichiarare
  `getInitialView() as Array` (vuole il tipo esatto della classe base): si lascia inferire.
- **`ClickEvent`**: espone `getCoordinates()` (una `[x, y]`), non `getX()`/`getY()`.
- **Lap**: `Activity.Info` non ha `currentLap`; il giro si intercetta con `DataField.onTimerLap()`
  (`onTimerLap2(trigger)` da 5.2.2).
- **Tempi in millisecondi**: `elapsedTime` e `timerTime` sono in ms; `dt` va ricavato da `timerTime`
  così pausa e auto-pausa non gonfiano kJ, NP e W'bal.
- **`Activity.Info` è nullabile**: `info has :campo` non restringe il tipo. Va letto in una locale,
  controllato e poi castato (`var raw = (info has :currentPower) ? info.currentPower : null;`),
  altrimenti il typecheck segnala `Null` a ogni uso.
- **`Math.exp` non esiste** e `Math.pow` restituisce `Double or Float`: serve `.toFloat()` per
  assegnarlo a un campo `Float`.
- **Settings**: `settingConfig` accetta solo `type` ∈ list/boolean/numeric/alphaNumeric/phone/email/url/date/password/array,
  `min`, `max`, `maxLength`, `readonly`, `required`, `errorMessage`. `step` **non** esiste e
  `type="string"` non è valido (si usa `alphaNumeric`). Una `list` accetta solo valori numerici:
  un'impostazione a scelta multipla va modellata come numero e mappata nel codice (`Config._themeName`).
- **Costanti condivise**: i `const` vanno a livello di modulo (`core/AppConstants.mc`); un `const` di
  classe non è raggiungibile come `Engine.TAPE` dagli altri file.
- **`onSettingsChanged`**: sui data field non scatta nel simulatore; la view ricarica le properties
  in `onShow()`.
- **Memoria**: 128 KB sui device target. I buffer del motore (1800 + 600 campioni) sono i più pesanti:
  misurarli prima di aggiungerne.
- **Meteo**: nessuna rete nel data field; serve il companion o il forecast del device.

## 9. Note di release per un tag

Il job `attach the .prg to the release` del workflow [`beta`](../.github/workflows/beta.yml) pubblica la
Release a partire da un file scritto a mano, non dal changelog generato da GitHub:

```
docs/releases/<tag>.md        # es. docs/releases/v0.1.0.md
```

1. Scrivi le note in `docs/releases/<tag>.md`, con lo stesso nome del tag che stai per pushare.
2. Committa il file **prima** di pushare il tag: il job fa checkout dell'albero taggato, quindi un file
   committato dopo il tag non esiste in quella run.
3. Pusha il tag: il workflow compila tutti i device, scrive `SHA256SUMS`, allega i `.prg` e il file
e crea la Release con `--notes-file`.

Il controllo è in [`scripts/check-release-notes.sh`](../scripts/check-release-notes.sh) e si può lanciare prima
del push:

```bash
bash scripts/check-release-notes.sh v0.1.1   # exit 0 se esiste, non è vuoto e è committato
bash scripts/check-release-notes.sh          # usa il tag su HEAD
```

Lo script lo usano anche il job `beta` e un hook pre-push, quindi la regola sta in un solo posto. Per
attivare l'hook una volta per clone (i file aggiunti via API sono 644):

```bash
git config core.hooksPath .githooks
chmod +x .githooks/pre-push
```

L'hook guarda solo i tag del push (`refs/tags/*`, salta le cancellazioni) e ferma il push quando lo script
esce con errore. Anche il job `beta` esegue lo stesso script sull'albero del tag.

Se il file manca o è vuoto (0 byte) lo script esce con errore e il job **fallisce** prima di chiamare `gh`,
con un'annotazione che dice quale file scrivere e committare. Non viene creata nessuna Release: niente più
Release con il solo *Full Changelog* per una dimenticanza. Anche il rerun su un tag che ha il file passa
`--notes-file`, quindi il file è l'unica fonte delle note e `--generate-notes` non viene più usato: se
modifichi le note dalla pagina GitHub, il rerun del tag le riporta al contenuto del file.

**Il workflow di un tag resta congelato alla versione del tag.** Una run su un tag esegue il
`.github/workflows/beta.yml` presente in quel commit, non quello di `main`: il rerun di `v0.1.0` gira con la
logica che c'era al tag, quindi non vede le modifiche fatte dopo. Le correzioni agli step valgono solo per i
tag creati da lì in avanti; per applicarle a un tag già pubblicato bisogna spostare il tag su un commit che
contiene il workflow nuovo, portandosi dietro anche le note di quel tag.

Con un dispatch manuale (`Run workflow`) lo step è saltato: compila e produce l'artefatto, senza Release.

`v0.1.0` è l'esempio nel repo: [`docs/releases/v0.1.0.md`](releases/v0.1.0.md) è il corpo pubblicato su
quella Release. Per il prossimo tag crea `docs/releases/v0.1.1.md` (o il nome del tag) e committalo prima del
push.
