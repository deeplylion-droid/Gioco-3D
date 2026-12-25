# Stallo sul caricamento di «Continua», 25 dicembre 2026

Come si riproduce (4 core, llvmpipe, Godot 4.7.2, 081b = 946fe322):

    RISOLUZIONE=640x360 ATTESA_FERMO=900 SCATTI=<cartella> PRESET=basso LIMITE_MB=29000 \
    XDG_DATA_HOME=<cartella dati> LOG=<log> bash tools/scatto_sicuro.sh \
    res://tests/griglia/riparti_due_modi.gd sala_pompe

Con `INTERA=1` si prova il modo vecchio (`CodaSala.anche_ripartenze = false`).
È fermo se la CPU del processo non cresce più: `ps -o etime,time -p $(pgrep -x godot)` due volte, a 60 s.
Tracce: `gdb -p <pid> -batch -ex "thread apply all bt 22"` (l'eseguibile non ha simboli).

Dalle tracce: il mutex 0x7f201a4e8ea0 lo aspettano i WorkerThread 0, 1, 3 e il thread principale.
Il WorkerThread 2 è passato oltre nella stessa funzione (0x3ed98e9 gli altri, 0x3ed991d lui) e aspetta su una condizione:
da qui l'ipotesi che il mutex lo tenga lui e che aspetti un lavoro che nessun worker è libero di fare.

## Prove
