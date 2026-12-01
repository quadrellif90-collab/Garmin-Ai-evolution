# Specifica di prodotto e matrice di parità

Riferimento di parità: **EdgePro – Ride by Effort** (datacycling, Connect IQ Store id
`cf275488-4461-441d-9627-bc7d78571a37`, v1.5.0). La nostra app deve arrivare a **parità 1:1**
su tutte le funzioni elencate e poi superarla con il livello scientifico (M3) e
l'auto-apprendimento (M4).

## 1. Modello d'uso

Data field a schermo intero, inserito in una schermata a **un solo campo**, aggiornato a 1 Hz.
Tre gesti, nessun menu sul device durante la corsa:

| Gesto | Effetto |
| --- | --- |
| Tap sul numero grande | cicla potenza / velocità / FC (insieme e ordine configurabili) |
| Tap sulla metà inferiore sinistra/destra | pagina precedente / successiva |
| Tap sulla barra di stato | tema scuro ↔ chiaro (o segue night mode / tramonto) |
| Pulsante Lap | nuova frazione; la pagina Lap confronta con la precedente |

## 2. Pagine

### 2.1 Ride
- Numero grande: potenza 3 s / velocità / FC, colore di sfondo in base alla zona.
- Gli altri due valori restano visibili sotto, in piccolo.
- 4 tile configurabili, ognuna con il proprio mini-grafico.
- Chip di zona colorato + colonna laterale con la zona corrente.
- **Parità**: 4 tile scelte fra 40+ valori; smoothing 3/10/30 s.

### 2.2 Effort
- Nastro degli ultimi 10 minuti di potenza, colorato per zona.
- **W′ balance**: joule residui sopra CP, con recupero esponenziale.
- Card salita corrente: profilo altimetrico, pendenza, VAM, metri saliti.

### 2.3 Weather *(non disponibile su Edge 1030)*
- Vento relativo alla direzione di marcia: coda (verde), testa (rosso), traverso (giallo).
- Raffiche, probabilità di pioggia, prossime 6 ore.
- Sorgente: Open-Meteo via companion, forecast del device, o entrambi; unità km/h, mph, m/s.

### 2.4 Lap
- Tempo, potenza, velocità, distanza della frazione corrente confrontati con la precedente.

### 2.5 Analysis
- Tempo in zona, migliori potenze 5 s / 2 min / 5 min / 20 min, NP, TSS, dislivello, lavoro.
- I best 2/5/20 min sono gli stessi punti usati per stimare CP e W', e sotto quei valori compaiono CP e W': si legge sia il risultato del fit sia i punti che lo alimentano.
- Accanto a CP e W' un suffisso dice l'origine del numero: `man` = inserito nelle impostazioni (o spinto dal coach), `auto` = stimato a bordo dal fit, `def` = default (250 W / 20 kJ) usato finché il fit non è possibile. Un valore impostato a mano non si confonde con uno calcolato.

### 2.6 Body
- Carboidrati e grassi ossidati dalla potenza.
- Quanto mangiare e bere per ora + reminder (ogni 200/300/400 kJ o 15/20/30 min), misura borraccia.
- Temperatura corporea CORE e heat strain con sensore CORE accoppiato.

### 2.7 Workout
- Compare solo con un allenamento strutturato in corso.
- Target in grande, push/ease, tempo in target, step successivo.
- Anteprima del target successivo a 5/10/15 s dalla fine, popup o pagina intera, con beep.

### 2.8 Bike
- Compare con Di2, SRAM AXS o eTap accoppiato: marcia, drivetrain con avviso cross-chain,
  bilanciamento L/R (powermeter dual-side ANT+), batterie.
- Formato rapporti: denti (50:14), numero marcia (22), pignone (4/12).

## 3. Valori disponibili (40+)

Tempo, tempo in movimento, distanza, velocità, velocità media, velocità max, potenza, potenza
3/10/30 s, potenza media, NP, potenza normalizzata della frazione, IF, TSS, kJ, kcal,
dislivello, pendenza, VAM, altitudine, temperatura, FC, FC media, FC max, %FC max, zona FC,
zona potenza, cadenza, cadenza media, bilanciamento L/R, W′ balance, W′ residuo %,
carboidrati g/h, grassi g/h, liquidi mL/h, sodio mg/h, temperatura core, heat strain,
wind speed, wind direction relativa, raffiche, pioggia %, batteria Di2/AXS, marcia,
batteria device, ora, odometro.

## 4. Impostazioni (parità)

| Gruppo | Voci |
| --- | --- |
| Numero principale | valori inclusi, ordine, smoothing 3/10/30 s |
| Pagine | on/off per pagina, valori delle tile |
| Workout | anticipo alert off/5/10/15 s, popup o pagina, beep |
| Body | reminder kJ/min, misura borraccia, carboidrati g/h target |
| Zone | FTP da profilo device o manuale, W′, zone potenza |
| Display | dark, light, segue device, segue luce solare, numero colorato nel tema chiaro |
| Rapporti | denti / numero / pignone |
| Radar | margine laterale per non coprire i numeri con la barra Varia |
| Meteo | sorgente, unità vento |

## 5. Cosa aggiungiamo noi

| Novità | Perché | Dove si vede | Step |
| --- | --- | --- | --- |
| CP e W′ stimati dal profilo, zone da CP | FTP orario è un proxy; CP/W′ è il modello fisiologico | Analysis, Effort | S3.1 |
| W′bal ODE con τ dinamico + ETA e "matches" | il modello integrale non è realtime e ignora l'intensità di recupero | Effort | S3.2 |
| Durability index e fatigue resistance | la prestazione tardiva conta più del best assoluto | Analysis | S3.3 |
| Fueling con limite 90–120 g/h, ratio 1:0.8, piano borraccia | la letteratura recente ha alzato i limiti di intake | Body | S3.4 |
| Heat strain + penalità di pacing + stato di acclimatazione | caldo reale, non solo temperatura core | Body | S3.5 |
| DFA-α1 in tempo reale (soglie 0.75/0.50) | soglie aerobica/anaerobica senza test di laboratorio | nuovo valore + Analysis | S3.6 |
| CdA stimato live | aero quantificato in corsa | nuova pagina/tile | S3.7 |
| Profilo atleta auto-aggiornato | oggi FTP e W′ si inseriscono a mano | barra di stato + settings | M4 |
| FIT developer fields | i nostri metrici restano nel file e alimentano il modello | Garmin Connect | S4.1 |

## 6. Device supportati (v1)

| Famiglia | Risoluzione | Data field memory | Note |
| --- | --- | --- | --- |
| Edge 1030 / 1030 Plus / Bontrager | 282×470 | 128 KB | target primario (test su strada) |
| Edge 1040 / 1040 Solar | 282×470 | 128 KB | 64 colori, palette semplificata |
| Edge 1050 / 1060 | 480×800 | 128 KB | layout grande, font device |
| Edge 840 | 246×322 | 128 KB | niente %FTP sopra il numero |
| Edge 540 / 550 | 246×322 / 420×600 | 128 KB | layout compatto |
| Edge 850 | 420×600 | 128 KB | layout medio |
| Edge Explore 2 | 282×470 | 128 KB | senza pagina Workout |

Fuori scope v1: Forerunner e fenix (M7), Edge 130/520/530/830 se memoria/touch lo consentono.

## 7. Non obiettivi v1

- Navigazione, mappe, corsi.
- Analisi post-ride dentro l'app (resta nel servizio `coach/`).
- Account cloud proprietario: il servizio è self-host.
