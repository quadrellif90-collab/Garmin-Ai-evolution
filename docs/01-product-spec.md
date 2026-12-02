# Specifica di prodotto e matrice di parità

Riferimento di parità: **EdgePro – Ride by Effort** (datacycling, Connect IQ Store id
`cf275488-4461-441d-9627-bc7d78571a37`, v1.5.0). La nostra app punta alla **parità funzionale**
su tutte le funzioni elencate e poi a superarla con il livello scientifico (M3) e
l'auto-apprendimento (M4). Dove la piattaforma non espone il dato (workout strutturato, CORE,
bilanciamento L/R, batteria Di2, raffiche) la funzione mostra `--` e resta dichiarata in
[docs/06 §8](06-ui-ux-audit.md#8-dove-edgepro-è-ancora-avanti): **non è parità 1:1**.

## 1. Modello d'uso

Data field a schermo intero, inserito in una schermata a **un solo campo**, aggiornato a 1 Hz.
Tre gesti, nessun menu sul device durante la corsa:

| Gesto | Effetto |
| --- | --- |
| Tap sul numero grande | cicla la metrica del numero grande (potenza / velocità / FC) |
| Tap sulla metà inferiore sinistra/destra | pagina precedente / successiva (in cockpit gira la pagina sotto) |
| Tap sulla barra di stato | tema scuro ↔ chiaro (o segue alba/tramonto) |
| Pulsante Lap | nuova frazione; la pagina Lap confronta con la precedente |

### 1.1 Barra di stato

| Zona | Cosa mostra |
| --- | --- |
| Sinistra | nome della pagina; accanto, i badge di ciò che manca |
| Centro | rail delle pagine: una tacca per pagina, quella corrente piena |
| Destra | ora, batteria del device, versione del profilo (`v7`) |

Badge: `P` potenza assente, `H` FC assente, `S` velocità/GPS assente, `II` timer in pausa
(auto-pause o stop). Compaiono solo dopo i primi 5 s, così l'avvio non sembra un guasto.

### 1.2 Zona come colore

La pagina Ride tinge lo sfondo col colore della zona corrente (14% su tema scuro, 8% su tema
chiaro) e mostra il chip `Z4`: l'intensità si legge di lato prima di leggere il numero, senza
ridurre il contrasto del testo (≥ 4.5:1). Ogni tile ha il proprio mini-grafico, non uno
condiviso: la tile che mostra la cadenza disegna la cadenza.

### 1.3 Cockpit: i valori restano in alto

Due layout, scelti nelle impostazioni (`Display → Layout`):

| Layout | Cosa cambia |
| --- | --- |
| **Cockpit** (default) | Numero grande, due secondari e chip di zona restano fissi in alto; la pagina gira **sotto**, senza coprirli. |
| **Pagina intera** | La pagina occupa tutto lo schermo, come EdgePro; il numero grande è nella pagina. |

In cockpit il tap sul numero grande cicla la metrica, il tap in basso a sinistra/destra gira la
pagina sotto, il tap sulla barra di stato cambia tema: il valore in alto non si perde mai,
nemmeno su Analysis o Weather. La regione della pagina è `DeviceProfile.contentTop/contentH`,
unica per tutte le pagine, così nessuna pagina può disegnare sopra i valori.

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
- Card salita corrente: pendenza, VAM, metri saliti e **profilo altimetrico** disegnato dai
  campioni di quota (un punto ogni 5 s, nessun punto inventato, docs/03 §10).

### 2.3 Weather *(Toybox.Weather, sync dal telefono)*
- Vento relativo alla direzione di marcia: coda (verde), testa (rosso), traverso (giallo).
- Raffiche, probabilità di pioggia, prossime 3 ore, temperatura e umidità.
- Sorgente: `Toybox.Weather` (condizioni correnti + previsioni orarie). Un device o una
  corsa senza sync mostrano `--`: il data field non ha rete.
- Raffiche e batteria del deragliatore non sono esposte: `--`.

### 2.4 Lap
- Tempo, potenza, velocità, distanza della frazione corrente confrontati con la precedente.

### 2.5 Analysis
- Tempo in zona, migliori potenze 5 s / 2 min / 5 min / 20 min, NP, TSS, dislivello, lavoro.
- I best 2/5/20 min sono gli stessi punti usati per stimare CP e W', e sotto quei valori compaiono CP e W': si legge sia il risultato del fit sia i punti che lo alimentano.
- Accanto a CP e W' un suffisso dice l'origine del numero: `man` = inserito nelle impostazioni (o spinto dal coach), `auto` = stimato a bordo dal fit, `def` = default (250 W / 20 kJ) usato finché il fit non è possibile. Un valore impostato a mano non si confonde con uno calcolato.

### 2.6 Body
- Carboidrati e grassi ossidati dalla potenza.
- Quanto mangiare e bere per ora + reminder (ogni 200/300/400 kJ o 15/20/30 min), misura borraccia.
- Temperatura corporea CORE e heat strain: `--` senza API del sensore (EdgePro li ha con CORE
  accoppiato, [docs/06 §8](06-ui-ux-audit.md#8-dove-edgepro-è-ancora-avanti) E2).

### 2.7 Workout
- Compare solo con un target impostato (target manuale: il workout strutturato del device non è
  leggibile da un data field, [docs/06 §8](06-ui-ux-audit.md#8-dove-edgepro-è-ancora-avanti) E1).
- Target in grande, push/ease, tempo in target, step successivo.
- Anteprima del target successivo a 5/10/15 s dalla fine, popup o pagina intera, con **beep**
  (`Attention` con guardia `has :playTone`), una volta per step.

### 2.8 Bike
- Compare con Di2, SRAM AXS o eTap accoppiato: marcia, drivetrain con avviso cross-chain,
  bilanciamento L/R (powermeter dual-side ANT+), batterie.
- Indici, denti e rapporto sono reali da `Activity.Info`; bilanciamento L/R e batteria del
  deragliatore mostrano `--` (non esposti a un data field, [docs/06 §8](06-ui-ux-audit.md#8-dove-edgepro-è-ancora-avanti) E3).
- Formato rapporti: denti (50:14), numero marcia (22), pignone (4/12).

## 3. Valori disponibili (40+)

Tempo, tempo in movimento, distanza, velocità, velocità media, velocità max, potenza, potenza
3/10/30 s, potenza media, NP, IF, TSS, kJ, kcal, dislivello, pendenza, VAM, altitudine,
temperatura, FC, FC media, FC max, %FC max, zona FC, zona potenza, %CP, cadenza, cadenza media,
W′ balance, W′ residuo %, CP, W′, durabilità, carboidrati g/h, grassi g/h, carboidrati totali,
liquidi mL/h, sodio mg/h, vento, vento relativo, pioggia %, umidità, percepita, marcia,
rapporto, batteria device, odometro, ora.

## 4. Impostazioni (parità)

| Gruppo | Voci |
| --- | --- |
| Numero principale | valori inclusi, ordine, smoothing 3/10/30 s |
| Pagine | on/off per pagina, valori delle tile (lista di 50+) |
| Workout | target, durata step, popup o pagina |
| Body | reminder kJ, misura borraccia, carboidrati g/h target |
| Zone | CP da profilo device o manuale, W′, FC max |
| Unità | temperatura C/F, vento km/h / mph / m/s |
| Display | dark, light, auto (alba/tramonto), numero colorato nel tema chiaro |
| Rapporti | denti / numero / pignone |
| Radar | margine laterale per non coprire i numeri con la barra Varia |
| Meteo | sorgente `Toybox.Weather`, unità vento |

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
| Edge 1060 | 480×800 | 128 KB | layout grande (quando le definizioni device lo contengono) |
| Edge Explore 2 | 282×470 | 128 KB | senza pagina Workout |

Fuori scope v1: Forerunner e fenix (M7), Edge 130/520/530/830 se memoria/touch lo consentono.

## 7. Non obiettivi v1

- Navigazione, mappe, corsi.
- Analisi post-ride dentro l'app (resta nel servizio `coach/`).
- Account cloud proprietario: il servizio è self-host.
