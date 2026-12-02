# Base scientifica

Ogni formula usata nel codice ha qui il riferimento, l'assunzione e il limite. Se una formula non
è in questo documento, non entra nel prodotto.

## 1. Critical Power e W′

Modello a 2 parametri (Monod & Scherrer):

```
P(t) = W′ / t + CP
```

Fit lineare di P su 1/t sui best effort da 2–20 min. Modello a 3 parametri (Morton), usato in M3
perché descrive anche gli sforzi brevissimi:

```
t = W′ / (P − CP) + W′ / (CP − Pmax)
```

**Perché CP e non FTP**: FTP è la potenza (quasi) sostenibile per ~1 h, un proxy pratico; CP è
l'asintoto del modello e W′ la capacità sopra CP. Le zone derivate da CP sono più stabili e non
dipendono da un test di 20 o 60 minuti.

**Limiti**: CP/W′ assumono capacità finita e recupero modellabile; sotto i 2 minuti il modello a
2 parametri perde validità, da qui Pmax nel modello a 3.

### 1.1 Profilo a bordo: 0 = stima automatica

Su un data field Connect IQ non si può leggere l'FTP del profilo Garmin né lo storico FIT: la
piattaforma non espone queste API. Per non obbligare a inserire i numeri a mano, **FTP, CP e W′
a 0 nelle impostazioni significano «stimami», non zero watt**. Il motore li ricava dall'uscita in
corso e li aggiorna da solo mentre i best effort migliorano:

```
FTP    = 0.95 · best20min                      (Coggan)
CP, W′ = fit lineare di P su 1/t sui best 2, 5 e 20 min
```

Il fit è lo stesso `P = CP + W′/t` del coach (`aicoach.model.critical_power_2p`) e viene
applicato solo se il risultato è plausibile: CP 50–600 W, W′ 3–40 kJ, r² ≥ 0.9. Device e
coach usano gli stessi tre punti, 2, 5 e 20 min (`PROFILE_DURATIONS` in
`coach/aicoach/model.py`, `Engine._fitCp` sul device), quindi il profilo stimato a bordo e
quello calcolato dai FIT descrivono la stessa curva. Il legame è tenuto da
`coach/tests/test_fit_cp.py`, che confronta le due implementazioni sugli stessi punti,
verifica che `build_profile` usi gli stessi punti del device e che il device usi ancora
120/300/1200 s.

Precedenza dei valori, per ogni grandezza: **impostazione manuale > stima > default**
(250 W di FTP/CP, 20 kJ di W′). Quindi un valore inserito a mano, o quello spinto dal coach,
vince sempre; se non c'è nulla da stimare (uscita troppo corta) restano i default.

Non derivabili dalla potenza e quindi lasciati manuali: peso e VO2max (nessuna pagina del device
li usa oggi), FC massima e di soglia.

## 2. W′ balance

Modello integrale (Skiba et al. 2012), riferimento per la validazione:

```
W′bal(t) = W′ − Σ W′exp(u) · e^(−(t−u)/τ)
τ = 546 · e^(−0.01 · DCP) + 316        DCP = CP − potenza media sotto CP
W′exp(t) = max(0, P(t) − CP)
```

Modello differenziale, usato in tempo reale (Skiba & Clarke 2021; Pugh et al. 2022):

```
se P > CP:   W′bal ← W′bal − (P − CP) · Δt
altrimenti:  W′bal ← W′ − (W′ − W′bal) · e^(−Δt/τ)
```

**Perché l'ODE**: il modello integrale ha bisogno di tutta la storia e non è calcolabile a bordo;
l'ODE è incrementale, ricostituisce più lentamente quando W′bal è quasi pieno e non produce
valori negativi se clampato a 0. τ si aggiorna con la potenza media di recupero (DCP).

**Numeri guida**: W′ 15–25 kJ per un amatore allenato; τ 300–600 s. W′bal < 1.5 kJ = capacità
anaerobica praticamente esaurita (soglia usata per l'avviso "matches").

Riferimenti:
- Skiba & Clarke, *IJSPP* 16(11):1561, 2021 — https://journals.humankinetics.com/view/journals/ijspp/16/11/article-p1561.xml
- Rassegna CP/W′ e ricostituzione — https://pmc.ncbi.nlm.nih.gov/articles/PMC7552657
- Pugh et al., *Eur J Appl Physiol*, 2022/2025 — https://link.springer.com/article/10.1007/s00421-025-05912-0

## 3. NP, IF, TSS

```
NP   = ( media_30s( P^4 ) )^(1/4)
IF   = NP / FTP
TSS  = (s · NP · IF) / (FTP · 3600) · 100
```

Usati per parità con EdgePro e per confronto con intervals.icu. Con CP disponibile, in M3
mostriamo anche TSS stimato su CP e la componente sopra CP ("W′ speso").

## 4. Substrati: carboidrati e grassi

Dalla potenza si stima il consumo di ossigeno (efficienza meccanica lorda 20–22%):

```
VO2 [L/min] ≈ P [W] · 0.0137        (≈ 21% di efficienza)
```

Poi le equazioni di Frayn (usate da Jeukendrup nella sua rassegna):

```
CHO [g/min] = 4.55 · VCO2 − 3.21 · VO2
FAT [g/min] = 1.67 · (VO2 − VCO2)
```

VCO2 viene stimato da un RER che cresce con l'intensità (%VO2max o %CP), clampato 0.82–0.99.
**Perché non la forma con il termine −1.77**: quella variante di Jeukendrup porta i grassi a
zero (e poi negativi) sopra RER ≈ 0.87, e in quel punto i due tassi non ricostruiscono più
l'energia spesa. Le equazioni di Frayn restano chiuse nel range fisiologico: a 250 W con 21% di
efficienza danno ~3.1 g/min di CHO e ~0.5 g/min di grassi, coerenti con ~800 kcal/h.

**Limite**: senza calorimetria indiretta è una stima; l'errore tipico è ±10–15%. Va mostrata
come intervallo, non come numero esatto, e corretta dal profilo (VO2max, peso, efficienza).

**Intake**: la letteratura recente consente 90–120 g/h con miscele glucosio:fruttosio 1:0.8
(trasportatori multipli), con adattamento gastrico progressivo. Il piano borraccia parte da
60–80 g/h e sale con la durata e con lo storico dell'atleta.

**Piano borraccia (aritmetica, non fisiologia)**: il volume orario è una quota del target
di carboidrati (`liquid mL/h = 0.6 · target g/h`, 500 mg di sodio per litro), il tempo alla
prossima borraccia è `misura_borraccia / liquid mL/h` in minuti e il contatore è
`ore · liquid / misura`. Sono numeri di pianificazione: il tasso di sudorazione vero non è
derivabile dalla potenza e resta un valore manuale.

## 5. Calore

- **Heat strain**: indice normalizzato sulla temperatura core (soglia 38.5 °C, tetto 40 °C),
  con cardiac drift come secondo segnale quando manca il sensore CORE.
- **Penalità di pacing**: 3–8% di potenza a parità di costo fisiologico con core 38.5–39.5 °C;
  l'acclimatazione riduce la penalità e abbassa la soglia di sudorazione.
- **Acclimatazione**: stimata da esposizioni ripetute al caldo (≥60 min/giorno per 5–10 giorni),
  non da una singola uscita.

Riferimenti: consensus IOC sul caldo (Racinais et al., 2019); Périard et al., revisione
termoregolazione e prestazione; letteratura sulla validità della temperatura core intestinale
(CORE).

## 6. DFA-α1

Scaling exponent α1 della Detrended Fluctuation Analysis su intervalli RR:

```
α1 = 0.75  → VT1 (soglia aerobica)
α1 = 0.50  → VT2 (soglia anaerobica)
```

Richiede battito-per-battito, finestra 2 min, correzione degli artefatti (filtro su RR
fisiologici e rimozione di ectopie). Implementazione Python in `coach/aicoach/model.py`
(`dfa_alpha1`), spike on-device in S3.6 perché l'accesso agli RR via ANT+/BLE su Edge va
verificato device per device.

Riferimenti: Rogers et al. 2021 (validazione α1); validazione su donne, *Eur J Appl Physiol*
2022 — https://link.springer.com/article/10.1007/s00421-022-05050-x

## 7. Durability / fatigue resistance

```
Durability Index = P5min dopo X kJ / P5min fresco
```

Con X tipico 1500–3000 kJ secondo durata e livello. Un indice < 0.90 indica che la potenza
tardiva cala più del previsto: serve pacing conservativo e più fueling. È una metrica giovane
(2023–2024), quindi va etichettata come sperimentale e confrontata solo con sé stessa.

## 8. CdA stimato

Da potenza, velocità, pendenza e vento, in condizione quasi stazionaria:

```
P = 0.5 · ρ · CdA · v³ + Crr · m · g · v + m · g · sin(θ) · v + m · a · v
CdA = (P − Crr·m·g·v − m·g·sin(θ)·v) / (0.5 · ρ · v³)
```

ρ corretto per quota (densità dell'aria), θ dalla pendenza GPS. Alternativa più robusta:
virtual elevation (Chung), usata nel backtest del coach e non a bordo.

**Limiti**: vento reale sconosciuto, raffiche, frenate, curve → il valore è valido solo su
tratti rettilinei a potenza costante. Va mostrato con un indicatore di qualità del dato.

## 9. Come entra una nuova evidenza

1. Issue `new-evidence` con studio, numerosità, popolazione, effetto.
2. Se l'effetto è applicabile al ciclismo su strada e riproducibile → formula + test numerico.
3. Se cambia un default (es. intake massimo), si versiona il profilo e si documenta il cambio.
4. Se è solo marketing di uno studio singolo → si archivia con motivazione.

## 10. Profilo altimetrico della salita (visualizzazione, non modello)

Non è una formula nuova: è il disegno dei campioni di quota che il motore già riceve.
Un campione ogni 5 s per la salita corrente, in un anello di 40 punti, con minimo e massimo
per scalare il grafico. Regole, perché resti un dato e non una decorazione:

- nessun campione inventato: se la quota non è disponibile, il punto non c'è e la linea si
  interrompe (come i grafici delle tile);
- il grafico parte solo con almeno 2 campioni, altrimenti la card resta senza profilo;
- la quota viene dal barometro o dal GPS del device, la stessa di `totalAscent`: non si
  ricostruisce da potenza e velocità.

Riferimento di prodotto: EdgePro disegna lo stesso profilo; il nostro lo rende con i campioni
grezzi e senza smoothing, così un strappo si vede invece di essere spianato.
