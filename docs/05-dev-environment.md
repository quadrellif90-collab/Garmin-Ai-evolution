# Ambiente di sviluppo

## 1. Requisiti

- Connect IQ SDK **7.x o 8.x** (l'app dichiara `minApiLevel` 3.2.0, i device target sono ≥ 3.3).
- VS Code + estensione **Monkey C** (Garmin).
- Java 17 (richiesto dal toolchain SDK recente).
- Una **developer key** (`developer_key.der`): è la firma dell'app, va conservata e **mai** committata.

## 2. Installazione SDK

1. Scarica lo SDK da <https://developer.garmin.com/connect-iq/sdk/> e scompattalo in una cartella
   stabile (es. `~/connectiq-sdk`).
2. Aggiungi al PATH `~/connectiq-sdk/bin`.
3. Verifica:

```bash
monkeyc --version
connectiq --version
```

4. In VS Code: `Monkey C: Set SDK Path` → la cartella dello SDK.

## 3. Developer key

```bash
openssl genrsa -out developer_key.pem 4096
openssl pkcs8 -topk8 -inform PEM -outform DER -in developer_key.pem -out developer_key.der -nocrypt
```

`*.der` e `*.pem` sono in `.gitignore`. La chiave è legata all'app: se la perdi, perdi la
possibilità di aggiornare l'app sullo store con lo stesso id.

## 4. Build e simulatore

```bash
# build per un device
monkeyc -d edge1030plus -f datafield/monkey.jungle -o out/aievolution.prg -y developer_key.der

# build per più device (un prg per device, poi si impacchetta in .iq)
monkeyc -d edge1030plus -f datafield/monkey.jungle -o out/1030plus.prg -y developer_key.der
monkeyc -d edge1050    -f datafield/monkey.jungle -o out/1050.prg    -y developer_key.der

# simulatore
connectiq &
monkeydo out/aievolution.prg edge1030plus
```

Nel simulatore: `Simulation → Activity Data` per simulare potenza, FC e velocità; il pannello
`Fit Contributor` per verificare i campi scritti nel FIT.

## 5. Installazione sul device (sideload)

1. Collega l'Edge via USB (modalità archiviazione).
2. Copia il `.prg` in `GARMIN/APPS/` (crea la cartella se manca).
3. Scollega, riavvia il device.
4. Profilo attività → Schermate dati → nuova schermata a **un campo** → Connect IQ → *AI Evolution*.

In alternativa: build `.iq` e installazione via Connect IQ app / beta privata dello store.

## 6. Test da eseguire prima di ogni PR

```bash
python3 -m unittest discover -s coach/tests -v      # modello numerico
python3 -c "import xml.dom.minidom as m; [m.parse(f) for f in ['datafield/manifest.xml','datafield/resources/strings/strings.xml','datafield/resources/settings/settings.xml','datafield/resources/properties/properties.xml']]"
```

Sul simulatore: 3 layout (282×470, 246×322, 480×800), con e senza potenza, tema chiaro e scuro,
tap su numero/pagina/barra di stato. Su device: 20 min di registrazione con powermeter reale e
controllo del FIT prodotto.

## 7. Insidie note

- **Memoria**: 128 KB sui device target, 32 KB su alcuni watch. Non aggiungere buffer senza
  misurare.
- **`Activity.Info` è nullabile**: ogni campo va controllato prima dell'uso.
- **Tap sui data field**: la ricezione dei tap dipende dal device/firmware; verificare su
  1030 Plus e 1050 prima di costruirci l'interazione (S1.1).
- **FitContributor in un data field**: l'API è dichiarata disponibile per i data field, ma il
  percorso di creazione dei campi va verificato in simulatore (spike S4.1). Se non fosse
  percorribile, i metrici si salvano come campi sessione dal coach e non per secondo.
- **Meteo**: nessuna rete nel data field. Serve il companion o il forecast del device; su 1030
  la pagina meteo non esiste (parità con EdgePro).
- **Lingua**: le stringhe vanno nei file di risorse, mai inline.
