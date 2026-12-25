# Aggiungere un test alla CI

I test della «Build del gioco» non si scrivono più in `build.yml`. Due modi:

**1. Il più semplice: metti il file in `godot/tests/squadre/<squadra>/test_<cosa>.gd`.** La CI lo trova da sola. Se serve
un'opzione, una riga fra le prime 40 del file, con le chiavi della tabella qui sotto:

```gdscript
## CI: {"nome": "La nave che respira", "fps": 0, "vulkan": true}
```

**2. Per un test già in `godot/tests/`, o con più comandi:** un blocco in `tools/ci/elenco/<squadra>.toml`, un file per squadra:

```toml
[[test]]
nome = "La nave che respira (un angolo solo, cose appese, fulmine)"
file = "test_nave.gd"
```

`file` è dentro `godot/tests/`. La CI sceglie da sola in quale lavoro parallelo eseguirlo.

Facoltativi:

| Chiave | Vale |
|---|---|
| `fps` | `--fixed-fps`: 60 se non scrivi niente, `0` per il tempo vero |
| `argomenti` | gli argomenti dopo il nome del test, `"nuovo"` |
| `ambiente` | variabili, `{ TORRE_TEMPI = "1" }` |
| `vulkan` | `true`: col renderer vero (llvmpipe, 320x180); rosso anche con un `ERROR: BUG` del motore |
| `vietato` | testi che non devono comparire nell'uscita, `["SCRIPT ERROR"]` |
| `limite_minuti` | 10 se non scrivi niente (o quattro volte il suo tempo solito, se è di più): oltre, il test viene fermato ed è rosso |
| `thread` | quanti thread ha il pool di Godot |
| `subito` | `true`: controllo di pochi secondi, fatto subito dopo l'importazione, prima di tutti gli altri |
| `da_zero` | `true`: parte senza nessuno shader già compilato, come un PC nuovo |
| `crollo_in_chiusura` | il motivo, a parole: se il motore si interrompe (codice 134) dopo un `RISULTATO` senza falliti, è un avviso e non un rosso. Solo senza schermo (col renderer vero resta rosso) e per i casi già studiati (docs/tecnico/codice_134.md) |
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
