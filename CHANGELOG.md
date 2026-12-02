# Changelog

Le note di ogni release sono scritte a mano in `docs/releases/<tag>.md` e pubblicate con la Release
dal workflow [`beta`](.github/workflows/beta.yml). Questo file è solo l'indice: la fonte è il file del
tag.

| Release | Note |
|---|---|
| [v0.2.0](https://github.com/quadrellif90-collab/Garmin-Ai-evolution/releases/tag/v0.2.0) | [docs/releases/v0.2.0.md](docs/releases/v0.2.0.md) — 8 pagine reali, 50 valori, cockpit, 5 lingue, profilo salita, beep, coach FIT/store/CLI, Edge 1060 |
| [v0.1.3](https://github.com/quadrellif90-collab/Garmin-Ai-evolution/releases/tag/v0.1.3) | [docs/releases/v0.1.3.md](docs/releases/v0.1.3.md) — `SHA256SUMS` in ogni Release, verifica del download nel README |
| [v0.1.2](https://github.com/quadrellif90-collab/Garmin-Ai-evolution/releases/tag/v0.1.2) | [docs/releases/v0.1.2.md](docs/releases/v0.1.2.md) — README in stile NOOP: download diretto per device, indice, flusso di release |
| [v0.1.1](https://github.com/quadrellif90-collab/Garmin-Ai-evolution/releases/tag/v0.1.1) | [docs/releases/v0.1.1.md](docs/releases/v0.1.1.md) — installazione via USB riscritta, note di release obbligatorie |
| [v0.1.0](https://github.com/quadrellif90-collab/Garmin-Ai-evolution/releases/tag/v0.1.0) | [docs/releases/v0.1.0.md](docs/releases/v0.1.0.md) — prima beta installabile via USB |

## Come aggiungere una release

1. Scrivi `docs/releases/<tag>.md` con le modifiche e le istruzioni per chi scarica.
2. Committa e pusha su `main`; la CI deve essere verde.
3. Pusha il tag `v<major>.<minor>.<patch>`: il workflow compila i 12 Edge, scrive `SHA256SUMS`
   con i digest dei `.prg`, allega tutto e crea la Release con le note del file.
4. Aggiungi la riga in questo indice.

Il controllo `scripts/check-release-notes.sh` verifica che il file esista, non sia vuoto e sia
committato nell'albero del tag.
