# Audit UI/UX e piano di parità

Analisi del campo dati contro il riferimento di parità **EdgePro – Ride by Effort**
(Connect IQ Store `cf275488-4461-441d-9627-bc7d78571a37`, sito https://edgepro.bike, 4.99 €
una tantum per Edge, prova 7 giorni, 8 pagine, 40+ valori) e contro il nostro stesso codice.

**Metodo**: lettura della scheda Store, del sito (home, pagine, dispositivi, recensioni,
prezzo), di `datafield/source/**` e dei documenti. Tutto ciò che segue sulla nostra app è
verificato nel codice (con riga), non provato su device: la verifica sul simulatore è il
passo S1.7 (vedi §7).

Fonti del riferimento, per non attribuirgli funzioni che non ha:

- 8 pagine: Ride, Effort, Weather, Lap, Analysis, Body, Workout, Bike.
- 3 gesti: barra di stato = tema, numero grande = cicla potenza/velocità/FC,
  tap in basso a sinistra/destra = pagina precedente/successiva.
- 4 tile per pagina, ognuna con il proprio mini-grafico; ogni valore è sostituibile,
  ogni pagina si può spegnere dal telefono.
- Workout compare da solo con un allenamento strutturato; Bike compare da solo con
  Di2/AXS/eTap accoppiato; su Edge 1030 la pagina Weather non c'è.
- Device: 1060, 1050, 1040, 1030 (anche Plus e Bontrager), 850, 840, 550, 540, Explore 2.

## 1. Parità, pagina per pagina

| Pagina EdgePro | Contenuto | Nostro stato | Step |
| --- | --- | --- | --- |
| Ride | numero grande, 4 tile con grafico, colore di zona | reale; tile e numero ci sono, grafico per tile da S1.6 | S1.3 ✓, S1.6 |
| Effort | nastro 10 min, W′bal, card salita (profilo, pendenza, VAM, metri) | reale; manca il profilo altimetrico della salita | S1.4 ✓, S3.2 |
| Weather | vento relativo, raffiche, pioggia, prossime 6 h | reale (Toybox.Weather, raffiche non esposte → `--`) | S2.1 ✓ |
| Lap | lap corrente contro il precedente | reale | S1.5 ✓ |
| Analysis | tempo in zona, best 5 s/1/5/20 min, NP, TSS, dislivello, lavoro | reale, con in più CP/W′ e la loro origine (`man`/`auto`/`def`) | S1.5 ✓, S3.1 |
| Body | CHO/fat da potenza, piano mangia/bevi, reminder, CORE e heat strain | reale; CORE non esposto → `--` | S2.2 ✓ |
| Workout | target grande, push/ease, tempo in target, step successivo | reale con target manuale: un data field non legge il workout del device | S2.3 ✓ |
| Bike | Di2/AXS/eTap, marcia, cross-chain, bilanciamento L/R, batterie | reale (indici e denti da Activity.Info); L/R e batteria deragliatore non esposti → `--` | S2.4 ✓ |

Manifest: 11 device verificati; **Edge 1060** entra quando le definizioni device dell'SDK lo
contengono (l'API Garmin lo elenca, il set installato in CI no): `manifest.xml` e
`scripts/build.sh` devono restare identici, e la build lo controlla.
Non aggiunti perché la piattaforma non li espone a un data field, e mostrati come `--`:
raffiche, batteria del deragliatore, bilanciamento L/R, temperatura CORE.

## 2. Valori: 18 su 40+

Oggi `RidePage._value()` sa formattare 18 chiavi (`datafield/source/pages/RidePage.mc:150-170`):
tempo, distanza, kJ, cadenza, potenza 3 s, velocità, FC, NP, TSS, dislivello, pendenza,
VAM, W′bal, CHO, fat, velocità media, FC media, durability.

Mancano alla parità (in ordine di quanto si usano):

| Valore | Perché serve | Step |
| --- | --- | --- |
| calorie (kcal), tempo in movimento, max velocità / potenza / FC | lettura di fine uscita e confronto | S2.5 ✓ |
| %CP, zona FC / zona potenza come valore, W′ residuo % | chi non ha il colore davanti | S2.5 ✓ |
| liquidi mL/h, sodio mg/h, carboidrati totali, percepita | pagina Body | S2.2 ✓ |
| vento (velocità, direzione relativa), pioggia %, umidità, temperatura | pagina Weather | S2.1 ✓ |
| marcia, denti, rapporto, cross-chain | pagina Bike | S2.4 ✓ |
| batteria device, odometro, ora, CP, W′, IF, durata | tile e barra di stato | S2.5 ✓ |

## 3. Difetti UI/UX trovati nel codice

Trovati leggendo il codice; la colonna "ora" dice se S1.6 li chiude.

| # | Sintomo | Causa nel codice | Ora |
| --- | --- | --- | --- |
| D1 | il mini-grafico passa sopra al valore della tile | `_sparkline` parte a `y + 14`, stessa riga del valore: `RidePage.mc:111-114` | chiuso |
| D2 | tutte e 4 le tile mostrano lo stesso grafico (potenza) | un solo nastro per tutte e quattro: `RidePage.mc:118-121` + `Engine.tape` | chiuso |
| D3 | non si sa quante pagine ci sono né dove si è | nessun indicatore: `AiEvolutionView.mc:88-108` | chiuso |
| D4 | un sensore assente sembra un numero vero | `--` senza badge, e a inizio uscita sembra un guasto: `AiEvolutionView.mc:88-108` | chiuso |
| D5 | auto-pause non si vede: i numeri si fermano e basta | nessun campo di pausa nel motore: `Engine.mc:130-189` | chiuso |
| D6 | posizioni a frazioni fisse, non per device | `0.06 / 0.30 / 0.37 / 0.45` in `RidePage.mc:44,51,65,93`; `0.20` in `EffortPage.mc:42-43` | chiuso (helper `DeviceProfile`) |
| D7 | colori del tema scritti dentro le pagine, non nella palette | `0xE7E5E4/0x1C1917/0xD6D3D1/0x292524` in `RidePage.mc:103,107`, `EffortPage.mc:33,47,80`, `AnalysisPage.mc:93`, `LapPage.mc:55` | chiuso (`Palette.tile/line`) |
| D8 | la zona non si vede di lato: solo una barra da 6 px | `RidePage.mc:20-22` | chiuso (tint 8-14%) |
| D9 | tema "auto" è sempre scuro | `Config.load` non guarda l'ora | chiuso: `auto` segue alba/tramonto (GPS + `Weather.getSunrise/getSunset`) |
| D10 | tema "By daylight" (3) caricato ma mai calcolato | nessuno spegne la luce al tramonto | chiuso: opzione rimossa, `auto` fa il lavoro |
| D11 | i nomi pagina sono scritti a mano, non localizzati | `RidePage.name()` ecc. restituiscono stringhe fisse; `strings.xml:4-11` non è usato | **aperto** → S5.3 |
| D12 | su 246×322 le 5 righe dei totali in Analysis si stringono | `AnalysisPage.mc:104`: `lineH` senza controllo di altezza minima | chiuso (guardia) |
| D13 | il tap non dà conferma, cambia e basta | `AiEvolutionView.mc:113-128` | parziale: rail e numero cambiano subito, nessuna animazione (impossibile senza timer) |
| D14 | niente "empty state": pagina senza dati = pagina vuota | risolto: ogni pagina senza dati mostra `--` con la ragione | chiuso |
| D15 | batteria bassa: nessun declassamento | specificato in `docs/02` §7, non implementato | **aperto** → S1.9 |

## 4. Miglioramenti proposti

Ordinati per rapporto impatto/sforzo. "Impatto" è quanto si sente in sella, non quanto è
divertente scriverlo.

| # | Miglioramento | Impatto | Sforzo | Step |
| --- | --- | --- | --- | --- |
| M1 | Layout unico per device (helper in `DeviceProfile`), niente frazioni magiche | alto: nessuna sovrapposizione da 246×322 a 480×800 | basso | S1.6 ✓ |
| M2 | Rail delle pagine + badge `P`/`H`/`S`/`II` nella barra di stato | alto: si sa dove si è e cosa manca | basso | S1.6 ✓ |
| M3 | Grafico per tile (una storia per tile, non una per tutte) | alto: il grafico dice qualcosa | medio | S1.6 ✓ |
| M4 | Tint di zona sullo sfondo con contrasto conservato | alto: l'intensità si legge di lato | basso | S1.6 ✓ |
| M5 | Tema: device, dark, light, `auto` da alba/tramonto | alto: alba e tramonto sono metà delle uscite | medio | S1.8 ✓ |
| M6 | Ordinamento del numero grande dalle impostazioni, con ciclo a 2-3 valori | medio | basso | S1.7 |
| M7 | Modalità sole: palette ad alto contrasto, testo minimo 12 px | alto d'estate | basso | S1.9 |
| M8 | Empty state e degradazione: `--` con badge, grafico spento senza dati | medio | basso | S2.5 |
| M9 | Pagina Weather (Toybox.Weather + previsioni orarie, `--` senza sync) | alto con vento | alto | S2.1 ✓ |
| M10 | Pagina Body (CHO/fat, piano borraccia, CORE) | alto sulle lunghe | medio | S2.2 ✓ |
| M11 | Pagina Workout (target, push/ease, tempo in target, step) | alto in allenamento | medio | S2.3 ✓ |
| M12 | Pagina Bike (Di2/AXS, marcia, cross-chain, L/R) | medio | medio | S2.4 ✓ |
| M13 | Screenshot per lo Store nei 3 formati, nessun testo troncato | necessario al rilascio | basso | S2.6 |
| M14 | Numeri con separatore decimale locale e unità scelte (km/mi) | medio | basso | S2.5 |
| M15 | **Cockpit**: valori fissi in alto, pagina sotto (`DeviceProfile.contentTop`) | alto: mai perdere il numero mentre si cambia pagina | medio | S1.10 ✓ |

## 5. Oltre EdgePro: dove vinciamo

EdgePro chiede FTP e W′ a mano (o li lascia ai suoi default). Noi stimiamo dal vivo e
possiamo fare meglio dei suoi numeri con la letteratura recente. Già dentro: CP/W′ stimati a
bordo (`Engine._updateProfile`), W′bal differenziale con τ dinamico, durability, CHO/fat.
Da aggiungere, in ordine di valore:

| Novità | Perché è meglio | Rischio | Step |
| --- | --- | --- | --- |
| CP a 3 parametri (con Pmax) + intervallo di confidenza | il modello a 2 parametri sbaglia sotto i 2 min; l'intervallo dice quanto fidarsi | fit instabile con pochi punti → si mostra solo con r² e IC | S3.1 |
| W′bal con τ che dipende dalla potenza di recupero | τ fisso sovrastima il recupero dopo sprint duri | nessuno: stessa ODE, un termine in più | S3.2 |
| Durability index mostrato in Analysis e FIT | è la metrica che decide la gara lunga, EdgePro non ce l'ha | giovane (2023-24): va etichettata sperimentale | S3.3 |
| Fueling v2 con limite 90-120 g/h e piano borraccia | i limiti vecchi (60 g/h) sono superati | adattamento gastrico individuale | S3.4 |
| Heat strain + penalità di pacing | il caldo reale non è la temperatura core | serve CORE per la verità, deriva cardiaca come ripiego | S3.5 |
| DFA-α1 con soglie 0.75/0.50 | soglie aerobica/anaerobica senza test | RR via ANT+/BLE da verificare device per device | S3.6 |
| CdA stimato con indicatore di qualità | aero quantificato in corsa | valido solo su tratti rettilinei a potenza costante | S3.7 |
| VO2max stimato da CP e potenza, dichiarato come stima | rende coerente il fueling e la zona | errore ±10%: mai come valore clinico | S3.9 |
| Profilo auto-aggiornato con backtest e rollback | oggi FTP/W′ si inseriscono a mano | nessun rollback = fiducia persa | S4.2-S4.4 |

Regola: una novità entra solo se è **ripetibile dal FIT** e ha un test numerico in
`coach/tests/`; altrimenti resta in `docs/03` come idea.

## 6. Cosa non fare

- **Non aggiungere pagine senza il gate M1**: 8 pagine con dati sbagliati sono peggio di 4 giuste.
- **Non copiare il prezzo**: la licenza del progetto è source-available e i `.prg` sono gratis;
  un trial/unlock non ha senso finché non c'è un canale di vendita deciso (M6).
- **Non mostrare un numero senza provenienza**: ogni stima porta il suffisso `man`/`auto`/`def`.
- **Non animare a 30 fps**: il data field aggiorna a 1 Hz e `onUpdate` non calcola; una
  animazione richiederebbe un timer e memoria che non abbiamo (128 KB).
- **Non aggiungere un sensore obbligatorio**: senza CORE, senza radar, senza Di2 il campo
  deve restare completo.

## 7. Prossimi tre passi

1. **Verifica** – simulatore nei tre formati (282×470, 246×322, 480×800) delle otto pagine:
   cockpit, profilo salita, beep, nessuna sovrapposizione, rail e badge leggibili; poi PR e merge.
2. **Scienza v2** – S3.1/S3.2 (CP 3 parametri con IC, W′bal con τ dinamico) con test
   numerici, poi S3.3–S3.7; le nuove evidenze passano da `new-evidence` (§9 di docs/03).
3. **Prodotto** – Store page, video 90 s, FAQ e supporto (S6.1–S6.4): le funzioni che la
   piattaforma non espone restano dichiarate in §8 e non si fingono.

Il ciclo di lavoro (issue → branch → codice/test → verifica → PR → merge → demo → rilascio),
le label e i gate sono in [ROADMAP.md](../ROADMAP.md) §"Workflow per step".

## 8. Dove EdgePro è ancora avanti

Controllo onesto, fatto sul sito EdgePro (pagine, dispositivi, prezzo, recensioni), sulla sua
scheda Store e sul nostro codice: **"parità 1:1" era una semplificazione**. Le funzioni sotto
non sono pari, e per alcune la piattaforma non ci dà i dati.

| # | EdgePro | Noi | Possiamo chiudere? |
| --- | --- | --- | --- |
| E1 | Pagina **Workout** dal workout strutturato del device, che compare da sola all'inizio dell'allenamento | solo target manuale dalle impostazioni, pagina comparsa con target > 0 | **no** con un data field: Connect IQ non espone il workout. Futuro: companion che spinge i target come impostazioni (M4), da verificare |
| E2 | **CORE** + heat strain reali con sensore accoppiato | `CORE --`, nessun heat strain | **no**: nessuna API sensore per la temperatura core in un data field |
| E3 | **Bilanciamento L/R** e **batteria Di2/AXS** nella pagina Bike | `L/R` e batteria deragliatore `--`; indici e denti sì | **no**: `Activity.Info` non li espone |
| E4 | **Raffiche** nel meteo | solo velocità e direzione relativa del vento, prossime 6 h | **no**: `Weather` non ha le raffiche |
| E5 | **Profilo altimetrico della salita** nella card Effort | pendenza, VAM, metri e dislivello; **profilo disegnato** con i campioni di quota (S3.10) | **pari**: `Engine.climbProfile` + `EffortPage` |
| E6 | **Alert 5/10/15 s** prima del target del workout (beep/popup) | banner "STEP DONE" + **beep** con `Attention` (S2.7) | **pari**: `Tones.stepDone` con guardia `has :playTone` |
| E7 | Design "lo stesso su ogni Edge, dimensionato per ogni schermo" con typography curata | layout derivato (`DeviceProfile`), non ancora verificato sui tre formati | **sì**: è la verifica S1.7/S1.10 |
| E8 | **Trial 7 giorni + 4,99 €** una tantum per Edge, sblocco dall'app Garmin Connect, **trasferimento licenza** al nuovo Edge | licenza source-available, `.prg` gratuiti, nessun canale di vendita | **decisione di prodotto**, non tecnica: M6 |
| E9 | **Store page, recensioni, video 90 s, FAQ, supporto** (`support@`, Q&A) e base installata | repo pubblico, nessuna scheda Store | **sì come processo**: S6.1–S6.4 |
| E10 | **DE/FR/ES** e nomi pagina localizzati | eng/ita/deu/fra/spa da `resources-<lang>`, `name()` da `Rez.Strings` | **pari**: `Page.title` + test `LanguageTest` |
| E11 | 8 pagine sempre disponibili, ognuna accendibile dal telefono | 8 pagine, ma Weather/Bike/Workout compaiono solo con il dato (auto page) | **pari** dopo S1.10; il resto dipende da E1–E3 |
| E12 | Numeri di **40+** valori con picker dal telefono | 50 valori, picker sì, ma alcuni restano `--` (E2–E4) | **pari** sui valori disponibili |

**Regola**: ciò che dipende dalla piattaforma (E1–E4) non si finge mai. Si mostra `--`, si scrive
qui perché, e si riapre solo se Garmin pubblica l'API o se un companion può fornire il dato.
Ciò che dipende da noi (E5–E7, E9–E12) è roadmap, non marketing.

**Cosa resta davvero nostro** (e non è poco): profilo CP/W′ che impara dalla corsa, W′bal
differenziale, durability, FIT developer fields, cockpit con valori fissi, `--` onesto con badge,
offline e senza account. EdgePro resta più avanti su integrazione col device (workout, sensori),
sul design rifinito e sul prodotto (store, licenza, supporto): sono le prossime milestone, non
quelle già fatte.
