# AI Coach (analysis side)

Legge le potenze delle uscite, stima il modello dell'atleta e produce il **profilo versionato**
che il data field usa come impostazioni.

Stato attuale: modelli e test pronti, ingest FIT in M4. Oggi le funzioni lavorano su array di
potenza a 1 Hz, così i test non dipendono da file reali e non c'è nessun dato personale nel repo.

## Uso

```python
from aicoach.model import build_profile, normalized_power, wprime_balance_ode

power = [...]                      # 1 Hz, watts
profile = build_profile([power], ftp_w=280.0, weight_kg=72.0)

print(profile.cp_w, profile.wprime_j, profile.confidence)
print(profile.to_dict())           # JSON pronto per le impostazioni Connect IQ
```

Da riga di comando, con i FIT delle tue uscite (offline, nessun account):

```bash
cd coach
python3 -m aicoach build --fit ~/rides --out profile.json --store profile/
python3 -m aicoach backtest --profile profile/profile-v2.json --fit ~/rides
```

`build` scrive `profile-vN.json` immutabile e una riga in `profile/history.jsonl`; se il
backtest peggiora, `rollback_if_worse` dice di non pubblicare il profilo (S4.4). Il lettore
FIT è in `aicoach/fit.py` (nessuna dipendenza), il negozio versionato in `aicoach/store.py`.

## Test

```bash
cd coach
python3 -m unittest discover -s tests -v
```

I test coprono: recupero di CP/W′ da dati sintetici, deplezione e ricostituzione di W′bal,
NP/TSS, MMP, ossidazione dei substrati con controllo di plausibilità energetica, heat strain,
durabilità, round-trip del CdA, DFA-α1 su rumore bianco, costruzione del profilo. In più
`test_settings_parity.py` blocca la deriva fra codice e telefono: chiavi di `Values.mc` =
picker delle tile, device del manifest = `scripts/build.sh`, pagine = interruttori, lingue =
`resources-<lang>`.

## Cosa arriva in M4

- ingest: lettura dei file FIT caricati a mano, con API personale Garmin come opzione.
  **Fatto**: `aicoach/fit.py` (record: potenza, FC, cadenza, velocità, quota, distanza).
- store: profilo JSON versionato, con changelog e ripristino. **Fatto**: `aicoach/store.py`.
- cli: un solo comando build con cartella di input e file di output. **Fatto**: `cli.py`.
- backtest: confronto delle metriche a bordo con quelle calcolate dal FIT. **Fatto**:
  `python3 -m aicoach backtest` (MAE su 2/5/20 min).
- push: profilo nelle impostazioni Connect IQ. Resta in M4 (serve il companion o
  l'esportazione manuale del JSON).

Regole: nessuna dipendenza obbligatoria, nessuna rete per impostazione predefinita, nessun
dato personale nei test.
