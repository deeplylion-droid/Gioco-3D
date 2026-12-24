# Aggiungere un test alla CI

I test della «Build del gioco» stanno qui, non in `build.yml`. **Ogni squadra ha il suo file**: `tools/ci/elenco/<squadra>.toml`.
Crealo se non c'è, e aggiungi un blocco:

```toml
[[test]]
nome = "La nave che respira (un angolo solo, cose appese, fulmine)"
file = "test_nave.gd"
```

Basta questo: `file` è dentro `godot/tests/`. La CI sceglie da sola in quale lavoro parallelo eseguirlo.

Facoltativi:

| Chiave | Vale |
|---|---|
| `fps` | `--fixed-fps`: 60 se non scrivi niente, `0` per il tempo vero |
| `argomenti` | gli argomenti dopo il nome del test, `"nuovo"` |
| `ambiente` | variabili, `{ TORRE_TEMPI = "1" }` |
| `vulkan` | `true`: col renderer vero (llvmpipe, 320x180); rosso anche con un `ERROR: BUG` del motore |
| `vietato` | testi che non devono comparire nell'uscita, `["SCRIPT ERROR"]` |
| `limite_minuti` | 25 se non scrivi niente: oltre, il test viene fermato ed è rosso |
| `thread` | quanti thread ha il pool di Godot |
| `subito` | `true`: controllo di pochi secondi, fatto subito dopo l'importazione, prima di tutti gli altri |
| `comando` | un comando bash, al posto di `file` |

Prima di consegnare, dalla radice del repository:

```bash
python3 tools/ci/test.py controlla          # l'elenco è scritto bene e nessun test_*.gd è rimasto fuori
python3 tools/ci/test.py esegui nave        # esegue qui i test col nome o il file che contiene «nave» (prende da solo il lucchetto)
```

- Un `godot/tests/**/test_*.gd` che non è in nessun elenco ferma la CI: se non deve girare, va in `fuori_dalla_ci.txt` col motivo.
- Un test deve reggersi da solo: in CI parte coi dati dell'utente vuoti e in qualunque ordine. Due comandi che si passano qualcosa
  (come «Continua dopo un crash vero») stanno in un solo blocco, con `comando`.
- Un test sopra i 10 minuti allunga la CI di tutti: dividilo in parti, come il controllo di posizionamento.
- `tools/ci/tempi.json` (quanto dura ogni test, per dividerli bene) lo tiene la squadra tecnica: non toccarlo.
