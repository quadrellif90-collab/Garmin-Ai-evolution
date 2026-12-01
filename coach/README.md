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

## Test

```bash
cd coach
python3 -m unittest discover -s tests -v
```

I test coprono: recupero di CP/W′ da dati sintetici, deplezione e ricostituzione di W′bal,
NP/TSS, MMP, ossidazione dei substrati con controllo di plausibilità energetica, heat strain,
durabilità, round-trip del CdA, DFA-α1 su rumore bianco, costruzione del profilo.
