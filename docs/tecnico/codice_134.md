# Il codice 134 all'uscita («corrupted size vs. prev_size»)

Squadra tecnica, notte del 24-25 dicembre, sulla 0.7.0. Il gioco ha finito, il `RISULTATO` è scritto, e mentre Godot smonta il
motore glibc trova la memoria rovinata e interrompe il processo. Il messaggio cambia («in fastbins», «while consolidating»,
«double free or corruption»). gdb: thread principale, dentro la pulizia finale, dopo il gioco.

## Due casi diversi

**1. Tasti (lavoro/ottanta): trovato e corretto (994012ed).** `Input.joy_connection_changed.connect(func(...): Tasti._di_chi = -1)`.
Una funzione anonima che non usa `self` appartiene allo script e non a un nodo: resta collegata a `Input` oltre la chiusura degli
script. `test_lingua`: 134 cinque volte su cinque; tolta la riga, pulito; rimessa, di nuovo 134. La CI lo vieta
(`tools/ci/fondamenta.py`).

**2. La 0.7.0: causa non trovata.** Si vede in «posizionamento, parte 2», in `test_uscita`, e due volte in «Primo uso degli
effetti», che gira col renderer vero: quindi non si può dire che sia solo il renderer finto.

**Aggiunta del 25 dicembre (coordinatore).** Il bug del renderer finto è scritto nel sorgente di Godot 4.7.2: `RID_Owner` senza protezione
fra i thread (`crash_renderer_finto.md`). Una lista libera rotta rovina il mucchio della memoria, e l'abort arriva dove capita, anche alla
chiusura: è la spiegazione più semplice di tutti i 134 senza schermo, ma non dei due visti con Vulkan. Adesso l'involucro della CI li
riconosce in ogni prova senza schermo già finita verde (`PROVA FINITA: verde`, `tests/run.gd`): la chiave `crollo_in_chiusura` qui sotto
resta e non serve più aggiungerla ad altri test.

### Come si riproduce

La sala portata allo stato «forme_accese» di `controllo_posizionamento.gd` e chiusa subito, senza fare i controlli: 19 secondi.
Il crollo dipende da come si dispone la memoria, quindi serve una statistica: una prova sola non dice niente.

| Cosa | Crolli |
|---|---|
| a01fb4a8, com'è | 5 su 12 |
| 1b9c1f5d più la correzione di `dati_gi.gd` | 1 su 10 |
| a01fb4a8, tutti i caricamenti fatti subito, senza thread | 7 su 14 |
| a01fb4a8, con lo strumento che legge le variabili statiche e non tocca niente (controllo) | 4 su 24 |
| lo stesso, svuotandole tutte prima di uscire (78 in 125 classi con `class_name`) | 2 su 24 |
| lo stesso, svuotando solo `Preferenze` | 1 su 9 |
| lo stesso, svuotando solo `Superfici` | 1 su 9 |
| a01fb4a8, senza le cache di glibc (`tcache_count=0`, `mxfast=0`) | 1 su 5 |
| con gdb, che tiene fissi gli indirizzi | 0 su 2 |
| la sala chiusa prima dello stato «forme_accese» | 0 su 1 |

### Cosa si può dire

- **Non sono i caricamenti nel thread**: senza thread crolla lo stesso.
- **Non sono, da sole, le variabili statiche** delle classi con `class_name`: svuotate tutte, crolla ancora. La differenza col
  controllo (2 contro 4 su 24) può essere un caso. Non sono state provate quelle degli script senza `class_name`.
- La chiusura con `Game.esci` al posto di `quit()` non cambia niente (parte 2 intera: 134 prima e dopo).
- Il passaggio da 5 su 12 a 1 su 10 NON vuol dire che `dati_gi.gd` c'entrasse: anche un codice che non tocca niente, come lo
  strumento di controllo, fa scendere la frequenza.
- valgrind (memcheck) sullo stesso caso: 0 scritture o letture sbagliate. Ma lì i thread girano uno alla volta, gli indirizzi sono
  altri, e la torre in caricamento era stata troncata dopo 30 secondi: non assolve nessuno.
- **Non è dimostrato che sia il renderer finto.** «Primo uso degli effetti» gira in Vulkan e l'ha dato due volte (giri 51684088186
  e 51683052597). Lì il sospetto era `foto_del_luogo.gd`, un compito con una funzione anonima mai aspettato: corretto, e da
  allora non si è più visto, ma i giri sono pochi.

### Cosa si è fatto

- Nel gioco esportato il processo si chiude di netto quando tutto è sul disco (`Game.uscita_netta`): la pulizia dove capita il
  crollo non gira, quindi il giocatore non lo vede. È una rete di sicurezza, non una correzione.
- Nella CI è un avviso solo per «posizionamento, parte 2» e `test_uscita`, solo senza schermo, solo dopo un esito tutto verde e
  solo con uno di quei messaggi. Con lo schermo, con un altro codice o in un altro test resta rosso.

### Da dove ripartire

1. Un Godot 4.7.2 compilato con `use_asan=yes` e i simboli: dice il punto esatto alla prima volta. È la strada giusta.
2. Dividere a metà lo stato «forme_accese» (nodi liberati prima di uscire), almeno 15 prove per parte e sempre col suo controllo.
3. Le variabili statiche degli script senza `class_name`, e le funzioni anonime collegate a oggetti che non sono nodi.
