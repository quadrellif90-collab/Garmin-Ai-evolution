# Architettura

## 1. Vincoli che guidano il design

1. **Un data field Connect IQ non ha rete.** Niente HTTP, niente API Garmin: può solo leggere
   `Activity.Info`, i sensori accoppiati, le impostazioni sincronizzate e scrivere campi FIT.
2. **1 Hz, 128 KB, batteria.** Il calcolo deve stare in pochi millisecondi per frame; niente
   allocazioni nel loop; buffer preallocati.
3. **Il profilo atleta cambia lentamente** (giorni/settimane), i numeri live cambiano ogni
   secondo. Sono due problemi diversi e vanno tenuti separati.

Da qui la divisione in tre pezzi.

## 2. Componenti

```
┌──────────────────────────── EDGE (Monkey C) ────────────────────────────┐
│  Activity.Info + sensori (potenza, FC, cadenza, GPS, radar, Di2/AXS)     │
│        │                                                                 │
│        ▼                                                                 │
│  Engine (1 Hz)  ── ring buffer 30 min, NP/TSS/MMP, W'bal ODE, zone       │
│        │                                                                 │
│        ├──► Renderer (8 pagine, temi, tap zones)  ──►  schermo           │
│        └──► FitFields (campi developer per secondo) ──►  file FIT        │
│                                                                          │
│  Config ◄── Connect IQ settings (sync dal telefono) ◄── profilo atleta vN │
└──────────────────────────────────┬───────────────────────────────────────┘
                                   │ FIT / sync
                                   ▼
┌──────────────────────────── AI COACH (Python, self-host) ────────────────┐
│  ingest: FIT scaricati (Garmin personal API token o upload manuale)      │
│  fit:    CP/W' 3 parametri, durability, fueling, heat, DFA-a1            │
│  store:  profilo JSON versionato + changelog + confidence                │
│  out:    settings Connect IQ (via companion o export) + workout targets  │
└──────────────────────────────────────────────────────────────────────────┘
```

## 3. Ciclo a 1 Hz (device)

```
compute(info):
  1. lettura grezza        potenza, velocità, FC, cadenza, quota, distanza, tempo
  2. filtri               media 3/10/30 s; scarta null e spike > 2500 W
  3. accumulatori         kJ, NP (media 30 s ^4), TSS, tempo in zona, MMP
  4. modello              W'bal ODE, ETA, durability, fueling, heat
  5. snapshot             struct immutabile letto dal renderer

onUpdate(dc):
  solo disegno: nessun calcolo, nessuna allocazione
```

Regola: **`onUpdate` non calcola**. Se un valore è troppo costoso per `compute`, si calcola ogni
5 s e si interpola.

## 4. Memoria (budget Edge, 128 KB)

| Struttura | Dimensione | Costo stimato |
| --- | --- | --- |
| Potenza 30 min a 1 Hz | 1800 float | ~14 KB |
| FC + velocità + cadenza | 3 × 1800 | ~22 KB |
| MMP (12 durate, running) | 12 × 2 | trascurabile |
| Nastro 10 min per il disegno | 600 | ~5 KB |
| Profilo salita (40 campioni di quota) | 40 | ~0.2 KB |
| Font e stringhe | — | ~20 KB |
| Codice + stack | — | ~40 KB |
| **Totale** | | **~100 KB** |

Se sfora: decimazione a 1 valore/2 s per i grafici lunghi, mai più buffer.

## 5. Profilo atleta: contratto

```json
{
  "version": 7,
  "generated_at": "2026-12-01T06:00:00Z",
  "confidence": 0.82,
  "source_rides": 12,
  "cp_w": 287,
  "wprime_j": 21400,
  "pmax_w": 1180,
  "ftp_w": 271,
  "zones": [{ "name": "Z1", "low": 0, "high": 149 }],
  "durability_index": 0.94,
  "cho_max_g_h": 108,
  "heat_acclimatized": false,
  "vo2max_ml_kg_min": 61.2,
  "weight_kg": 72.0
}
```

Regole:
- il device **non** calcola il profilo completo: lo riceve, lo mostra ("profilo v7") e lo usa.
- **FTP, CP e W′ a 0 nelle impostazioni significano "stima automatica", non zero watt**: il
device li deriva dall'uscita in corso (`Engine._updateProfile()`), li aggiorna mentre i best
effort migliorano e li usa per zone, TSS, W′bal e fueling. Un valore manuale (o quello
spinto dal coach) vince sempre sulla stima; se non c'è né l'uno né l'altra restano i default
(250 W, 20 kJ). Dettaglio delle formule: [03-science.md](03-science.md) §1.1.
- ogni campo ha un fallback manuale nelle impostazioni: se il servizio non gira, l'app funziona
  identica a EdgePro, con il profilo stimato a bordo.
- il profilo è immutabile e versionato; rollback = ripubblicare la versione precedente.

## 6. Dove vivono le verità

| Dato | Verità | Copia |
| --- | --- | --- |
| Potenza, FC, GPS, quota | FIT originale | ring buffer device (30 min) |
| CP, W′, zone, durability | profilo JSON del coach | impostazioni su device |
| Metrici calcolati live | device (per secondo) | FIT developer fields |
| Storico e changelog | coach (SQLite/JSON) | — |

## 7. Errori e degradazione

- Sensore assente → valore `--`, mai zero (zero falsa le medie).
- Servizio coach non raggiungibile → si resta sull'ultimo profilo, con età visibile.
- FIT non valido → scartato e registrato, mai parsato "a metà".
- Batteria bassa (<15%) → grafici disattivati, resta il numero grande.

## 8. Sicurezza

- Nessuna credenziale sul device; il token Garmin sta solo nel servizio, in variabile d'ambiente.
- Nessun dato personale in chiaro nei log; il FIT resta dell'utente.
- Il servizio ascolta su localhost di default; esposizione in rete = scelta esplicita con auth.
