# Chiamare un oggetto liberato chiude il gioco

Trovato il 25 dicembre 2026 dalla prova delle scale della torre, che cadeva sempre nello stesso punto.

## Che cosa succede

In Godot 4.7.2, chiamare una **funzione di script** su un oggetto già liberato fa cadere il processo (`handle_crash: Program crashed with signal 11`). Non esce un errore e il gioco non continua: si chiude di colpo. Provato con un progetto di trenta righe, anche con la variabile senza tipo e dentro una lambda.

| Che cosa si fa su `x` liberato | Risultato |
|---|---|
| `x.funzione_di_script()` | **il processo cade** |
| `x.proprieta`, `x.proprieta = v` | errore di script, la funzione si interrompe |
| `x.funzione_del_motore()`, `x.has_method(...)`, `x.call(&"...")` | errore di script |
| `x is Tipo`, `x as Tipo` | errore di script |
| `if x`, `x != null`, `x == null`, `x and x.funzione()` | funziona, vale come protezione |
| `is_instance_valid(x)` | funziona, vale come protezione |

Dopo `queue_free()` l'oggetto è ancora vivo fino alla fine del fotogramma: lì la chiamata va.

## Dove conta

- **Dopo un `await`**, quando chi aspetta sopravvive a quello che chiama: autoload, funzioni statiche, `RefCounted`, nodi sotto la radice (caricamento, dissolvenza, scena di morte). Se si ricarica il livello mentre aspettano, il giocatore, lei e i bambini di prima sono liberati.
- **In `_process`** di chi tiene un riferimento a qualcosa che un altro libera.
- **Nei test**: chi prova a lungo in una scena dove si può morire. La scena si ricarica e `p` non è più il giocatore.

Un nodo del livello che dopo l'attesa chiama un altro nodo dello stesso livello è al sicuro quando si cambia scena: se è stato liberato anche lui, la sua funzione non riprende.

## La regola

Dopo ogni attesa, prima di chiamare una funzione su un oggetto che un altro può liberare: `if not is_instance_valid(x): return`.

## Il controllo

`strumenti/chiamate_liberate.py` (branch `lavoro/coordinatore`) cerca le chiamate senza protezione dopo un `await`. Il 25 dicembre ne trova 8 fra chi sopravvive al livello, guardate una per una e tutte a posto (aspettano un segnale dell'oggetto stesso, o sono strumenti di prova), e 114 fra i nodi dello stesso livello.
