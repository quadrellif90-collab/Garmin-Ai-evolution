# Roadmap e workflow

Otto milestone, ognuna con step numerati, output verificabile e **gate di uscita**: si passa
alla successiva solo quando il gate è verde. Le milestone corrispondono a issue GitHub con
label `milestone:*` e a un blocco di checklist nel corpo.

## Regole di ingaggio

- **Branch**: `main` protetta, lavoro su `feat/mN-descrizione`, merge solo via PR.
- **Commit**: Conventional Commits (`feat:`, `fix:`, `docs:`, `test:`, `chore:`).
- **Definition of Done** di ogni step: codice + test/documentazione + build CI verde +
  verifica sul simulatore o su device reale. Nessuno step è "fatto" perché il codice esiste.
- **Ogni nuova formula** entra con: riferimento bibliografico in `docs/03-science.md`,
  test numerico in `coach/tests/`, e nota su limiti/assunzioni.
- **Nessuna regressione di parità**: la matrice in `docs/01-product-spec.md` è il contratto.
- **Cadenza**: una milestone per volta, demo a fine milestone, retro di 15 minuti.

---

## Workflow per step

Ogni step è una iterazione chiusa in sé, con lo stesso ciclo. Né il ciclo né il gate si
saltano: un passo senza verifica non è finito, solo scritto.

1. **Issue** – una per step, titolo `S<m>.<n> – <cosa>`, corpo con la riga di roadmap, il
   criterio di accettazione e cosa resta fuori. Label `step` + `milestone:mN` + area.
2. **Branch** – `feat/m<n>-s<m>.<n>-<slug>` da `main` aggiornata.
3. **Codice + test** – implementazione; se cambia una formula, test numerico in
   `coach/tests/`; documentazione nella stessa PR (`docs/01`–`06`, README, CHANGELOG).
4. **Verifica locale** – simulatore con debugger per il layout, `python3 -m unittest` per il
   modello, build per il device di riferimento (`edge1030plus`).
5. **PR** – template compilato con "come provarlo" (device + passi); CI verde (modello, XML,
   11 device, typecheck strict); una review.
6. **Merge** – squash su `main`, branch cancellata, issue chiusa con il link al commit.
7. **Demo** – 15 minuti: screenshot del simulatore nei tre formati (282×470, 246×322,
   480×800) e, se lo step tocca i numeri, il confronto con la fonte (GoldenCheetah,
   intervals.icu o i test).
8. **Rilascio** – a gate verde: note scritte a mano in `docs/releases/<tag>.md`, tag
   `v0.x.y`, workflow `beta`, verifica dei `SHA256SUMS`.

Regole del ciclo:

- **Uno step per PR.** Se lo step non ci sta, si spezza in step nuovi *prima* del codice.
- **La roadmap è la verità**: se il codice fa una cosa che qui non è scritta, o si aggiunge
  lo step o si toglie il codice.
- **Nessuna PR senza un modo di provarla**: simulatore, device o test numerico.
- **1 step = 1 sessione**; demo a fine milestone; retro con una sola decisione (continuare,
  spezzare, rimandare).

### Label delle issue

| Label | Significato |
| --- | --- |
| `step` | una riga di questa roadmap |
| `milestone:mN` | milestone di appartenenza |
| `ui` / `ux` / `science` / `platform` | area toccata |
| `parity` | porta una funzione di EdgePro |
| `beyond` | funzione che EdgePro non ha |
| `new-evidence` | studio nuovo da valutare (`docs/03` §9) |

## Stato attuale

| Pezzo | Stato | Verificato con |
| --- | --- | --- |
| Toolchain, CI, flusso di release | verde | CI, 11 `.prg`, `SHA256SUMS` |
| Motore 1 Hz (NP, TSS, W′bal, CHO/fat, durability, CP/W′ stimati) | pronto | `coach/tests`, simulatore |
| Pagine Ride / Effort / Lap / Analysis | pronte | simulatore, 3 formati |
| Shell UX: layout per device, rail pagine, badge sensori, tint di zona, grafico per tile | pronto (S1.6) | da verificare in S1.7 |
| Pagine Weather / Body / Workout / Bike | reali; `--` dove la piattaforma non espone (CORE, batteria deragliatore, L/R) | simulatore |
| Valori disponibili | 50 | `docs/06` §2 |

---

## M0 – Fondamenta e toolchain
*Obiettivo: poter compilare, firmare e installare un data field vuoto su un Edge 1030 Plus.*

| Step | Cosa | Output | Accettazione |
| --- | --- | --- | --- |
| S0.1 | Repo, struttura, branch flow, template issue/PR | questo repo | `main` protetta, PR template |
| S0.2 | SDK Connect IQ + developer key + build script | `scripts/build.sh` | `monkeyc` produce un `.prg` per `edge1030plus` |
| S0.3 | Matrice device e profili schermo | `core/DeviceProfile.mc` | 4 famiglie di layout (282×470, 246×322, 480×800, 420×600) |
| S0.4 | CI: test Python + build Monkey C (SDK in cache) | `.github/workflows/ci.yml` | job verde su PR |
| S0.5 | ADR 0001/0002, palette e tipografia | `docs/adr/*` | decisioni scritte, non implicite |

**Gate M0**: build CI verde; `.prg` installato su Edge 1030 Plus e visibile come campo dati;
screenshot del simulatore nei tre formati.

---

## M1 – Core data field e parità pagine 1–4
*Obiettivo: l'esperienza EdgePro sulle pagine che si usano il 90% del tempo.*

| Step | Cosa | Accettazione |
| --- | --- | --- |
| S1.1 | Motore di rendering: frame, font scalati, zone di tap, temi | tap su numero/pagina/tema funzionano su 1030 Plus e 1050 |
| S1.2 | Settings v1 (properties + settings.xml) | modifiche dal telefono arrivano al device al sync |
| S1.3 | **Ride**: numero grande (potenza/velocità/FC), due secondari, 4 tile con mini-grafico | 40+ valori selezionabili, nessun `--` con sensori presenti |
| S1.4 | **Effort**: nastro potenza 10 min, W'balance, card salita (profilo, pendenza, VAM, m) | W'bal coerente con GoldenCheetah ±1 kJ |
| S1.5 | **Lap** e **Analysis**: confronto lap precedente, tempo in zona, best 5 s/2/5/20 min, NP, TSS, lavoro, dislivello | NP/TSS identici a intervals.icu su 10 ride |
| S1.6 | **Shell UX**: layout unico per device, rail delle pagine, badge sensori `P`/`H`/`S`/`II`, tint di zona, grafico per tile | nessuna sovrapposizione su 246×322 e 480×800; 4 tile con 4 storie diverse |
| S1.7 | Verifica S1.6 sul simulatore nei tre formati, screenshot per la demo | nessun testo troncato; rail e badge leggibili |
| S1.8 | **Tema**: device, dark, light, `auto` che segue night mode, `sun` da alba/tramonto | `sun` cambia entro 1 min dal tramonto; fallback senza GPS |
| S1.9 | Modalità sole e contrasto: coppie verificate, testo minimo 12 px, degrado con batteria < 15% | contrasto ≥ 4.5:1 su ogni testo; grafici spenti sotto 15% |
| S1.10 | **Cockpit**: header fisso (numero, secondari, zona) e pagina sotto; `layout` cockpit/pagina intera | nessuna pagina copre i valori in alto; 8 pagine nella regione sotto |

**Gate M1**: 4 pagine fluide a 1 Hz; memoria < 100 KB; batteria Δ < 2%/h rispetto a un campo
nativo; nessun crash in 10 h di registrazione; nessuna sovrapposizione di testo nei quattro
formati.

---

## M2 – Parità completa (pagine 5–8) e impostazioni avanzate
*Obiettivo: nessuna funzione di EdgePro manca.*

| Step | Cosa | Accettazione |
| --- | --- | --- |
| S2.1 | **Weather**: vento relativo alla direzione, raffiche, pioggia, prossime 6 h (Open-Meteo via companion, fallback forecast device) | Edge 1030 mostra `--` come da specifica; 1040+ dati reali |
| S2.2 | **Body**: CHO/fat da potenza, piano mangia/bevi, reminder, temperatura CORE e heat strain | reminder ogni 200/300/400 kJ o 15/20/30 min |
| S2.3 | **Workout**: target grande, push/ease, tempo in target, step successivo, alert 5/10/15 s | pagina comparsa solo con workout strutturato attivo |
| S2.4 | **Bike**: Di2/AXS/eTap, marcia, cross-chain, bilanciamento L/R, batterie; radar margin; formato rapporti | 3 formati rapporti, nessuna sovrapposizione con radar Varia |
| S2.5 | Valori mancanti della parità: calorie, max, %FTP, zone come valore, tempo in movimento, batteria, odometro; empty state e degrado | 40+ valori elencati in `docs/06` §2 disponibili |
| S2.6 | Edge 1060 nel manifest (quando le definizioni device lo contengono) + screenshot Store | build degli 11 device verde, nessun testo troncato |
| S2.7 | Alert workout con beep 5/10/15 s (`Attention.playTone`, guardia `has :playTone`) | banner + beep solo con target attivo; nessun beep senza target ✓ |

**Gate M2**: matrice di parità **funzionale** verificata su 1030 Plus, 1040, 1050, 840; le
funzioni che la piattaforma non espone sono elencate in `docs/06` §8 e mostrano `--`, non un
numero finto.

---

## M3 – Motore scientifico v2
*Obiettivo: i numeri sono migliori di quelli di EdgePro, non solo uguali.*

| Step | Cosa | Accettazione |
| --- | --- | --- |
| S3.1 | CP/W' a 3 parametri (con Pmax) + intervallo di confidenza; zone derivate da CP | fit stabile su 10 ride; R² > 0.97 sulla curva potenza-durata |
| S3.2 | W'bal ODE con τ dinamico (Skiba & Clarke 2021 / Pugh 2022) + ETA e "matches" residui | MAE < 1 kJ vs modello di riferimento; nessun valore negativo |
| S3.3 | **Durability index**: P5min fresca vs P5min dopo X kJ; fatigue resistance su potenza media tardiva | calcolo riproducibile dal FIT, mostrato in Analysis |
| S3.4 | Fueling v2: ossidazione CHO/fat da potenza+VO2, limite 90–120 g/h, ratio 1:0.8, piano borraccia | CHO g/h e fat g/h monotoni con l'intensità; piano idrico coerente col sudore |
| S3.5 | Calore: heat strain index, penalità di pacing, stato di acclimatazione | nessun allarme sotto 38.5 °C core; penalità 3–8% documentata |
| S3.6 | Spike DFA-α1 (RR via ANT+/BLE) con correzione artefatti; fallback HRV mattutino | α1 stabile su 2 min; soglie 0.75/0.50 confrontate con VT1/VT2 |
| S3.7 | CdA live (steady-state/virtual elevation) + VAM e pendenza | round-trip numerico < 3% su dataset sintetico |
| S3.8 | Intervalli di confidenza nel profilo e in Analysis, con età del profilo visibile | IC mostrato; il numero puntuale non nasconde l'incertezza |
| S3.9 | VO2max stimato da CP e potenza (solo per fueling), dichiarato come stima | errore dichiarato; nessun uso clinico né diagnosi |
| S3.10 | Profilo altimetrico della salita nella card Effort (ring di quota, 60 punti) | profilo leggibile su 246×322; nessun campione inventato ✓ |

**Gate M3**: validazione numerica su 10 ride reali contro GoldenCheetah/intervals.icu;
documento `docs/03-science.md` completo di riferimenti e limiti.

---

## M4 – Auto-apprendimento (il "si aggiorna da solo")
*Obiettivo: chiudere il loop dati → modello → device.*

| Step | Cosa | Accettazione |
| --- | --- | --- |
| S4.1 | FIT developer fields: W'bal, CP stimata, CHO g/h, heat strain, durability, α1 | campi visibili in Garmin Connect come grafico per secondo |
| S4.2 | **AI Coach service** (self-host): ingest FIT da upload (API personale come opzione), ricalcolo profilo, backtest | **fatto**: `aicoach/fit.py`, `store.py`, `cli.py`; profilo da ≥ 3 ride, MAE dichiarato ✓ |
| S4.3 | Push profilo: settings sync Connect IQ (+ companion Mobile SDK) | il device mostra "profilo vN – aggiornato il …" |
| S4.4 | Loop notturno con changelog, confidence e rollback | logica pronta (`rollback_if_worse`, `history.jsonl`); automazione notturna con S4.3 |

**Gate M4**: profilo aggiornato entro 24 h da 3 ride, senza toccare il device; nessun dato
personale verso terzi; log delle versioni consultabile.

---

## M5 – Beta chiusa e test sul campo

| Step | Cosa | Accettazione |
| --- | --- | --- |
| S5.1 | Beta privata Connect IQ (20 rider: 1030+, 1040, 1050, 840) | installazione e trial senza attriti |
| S5.2 | Matrice di test memoria/batteria/crash + log | 0 crash su 100 h, batteria nel budget |
| S5.3 | Localizzazione IT/EN (+ DE/FR/ES) | nessuna stringa troncata sui formati piccoli |
| S5.4 | Tuning leggibilità: sole diretto, guanti, radar, casco | test sul campo con 5 rider, feedback raccolto |

**Gate M5**: 0 crash/100 h, batteria nel budget, feedback beta con NPS ≥ 40, bug critici chiusi.

---

## M6 – Release 1.0

| Step | Cosa | Accettazione |
| --- | --- | --- |
| S6.1 | Store assets: descrizione, video 90 s, screenshot per device | materiali approvati, nessun marchio Garmin improprio |
| S6.2 | Licenza e prezzo (trial 7 giorni + una tantum, unlock offline) | flusso di acquisto testato end-to-end |
| S6.3 | Privacy policy, termini, canale di supporto | documenti pubblici, email di supporto attiva |
| S6.4 | Store review e pubblicazione | app pubblica, changelog 1.0.0 |

**Gate M6**: release pubblica, review superata, procedura di supporto rodada su 10 ticket.

---

## M7 – Dopo la release: scienza continua

| Step | Cosa | Accettazione |
| --- | --- | --- |
| S7.1 | "Science Watch": monitoraggio letteratura, template issue `new-evidence` | revisione trimestrale calendarizzata |
| S7.2 | Telemetria opt-in e backtest su coorte | dashboard con errore del modello per fascia di atleta |
| S7.3 | Roadmap 1.x: running, Forerunner/fenix, integrazione allenamenti | priorità decise su dati d'uso |

**Gate M7**: almeno un ciclo trimestrale chiuso con decisione documentata (adottare/scartare).
