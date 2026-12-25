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
| Prova (dal progetto, preset basso) | Cache degli shader | Esito |
|---|---|---|
| 081b, «Continua», sala a pezzi | parziale | si ferma caricando la sala |
| 081b, «Continua», sala intera (modo vecchio) | parziale | si ferma caricando la sala |
| 081b, partita nuova dalla schermata di caricamento | vuota | si ferma caricando la sala |
| 0.8.0 (57c0d2ec), «Continua» | vuota | si ferma caricando; prova debole, la copia aveva errori d'importazione |
| 081b, «Continua», sala a pezzi | piena (218 MB) | passa quel punto |

I due tentativi nel tunnel della 081a non erano andati avanti nemmeno in 15 e 19 minuti: probabile stessa causa, senza tracce.

Ipotesi: lo stallo viene dalla compilazione degli shader da zero nel pool durante il caricamento. Non è confermata.
Gli export hanno `shader_baker` acceso. La prova giusta per chi gioca è `primo_avvio` della Prova su Vulkan (export, cartella dati vuota).

## Dopo la correzione (081c, 2b73985a), dal progetto, cartella dati vuota

| Prova (`passa_caricamento.gd`) | Esito |
|---|---|
| «Continua» col tasto Invio, sala_pompe | caricamento passato, 234 s |
| Partita nuova dalla schermata di caricamento | caricamento passato, 144 s |

Una corsa per caso. La causa l'ha trovata il coordinatore: `docs/tecnico/thread/LEGGIMI.md`, quinta regola.
La prova della 0.8.0 qui sopra era in una copia coi modelli non importati: non vale.
Scatti a confronto fra ripartenza vecchia e nuova: non fatti, la memoria finisce (13 GB più 16 di swap) prima dell'apertura.
