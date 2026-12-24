# La griglia

Trenta domande sì o no: `tools/griglia/domande.json` (il perché: `docs/visione/reparti/ricerca.md`, 3.1). Le risposte sono in `docs/griglia/<zona>.json`, i voti in `TABELLA.md`. La tiene la squadra collaudo: chi ha costruito una zona non le risponde.

## Per una squadra: provarsi da sola prima di consegnare
```
python3 tools/griglia/griglia.py misura <cartella di scatti> --foglio foglio.jpg     # verde = buio leggibile e non cieca
bash tools/griglia/scatta.sh <parte> <cartella> [viste|cartoline]                      # le viste della griglia, preset alto
```
Le parti: interni, sala, acquari, tecnici, risalita, torre, inseguimento, sottomarino. Le viste (`viste.json`) sono punti della strada camminata da `test_strada.gd`, nel verso in cui si va, e **non si spostano fra una build e l'altra**: il «prima» è in `docs/griglia/prima_061/`. Una zona nuova aggiunge le sue, con nomi nuovi.

## Regole
- **Soglie.** Pronta: 8 su 10 con tutte le eliminatorie (2, 8, 14, 20, 21, 26) sì. Con un'eliminatoria no il voto si ferma a 5. Una domanda senza prova conta no.
- **Un sì ha una foto o un numero, una data e una firma.** Le misure le firma `misura`; quelle a scatto la giuria cieca; quelle giocate cinque persone vere, e finché non ci sono restano «mai provate».
- **Il «voluto» lo scrive solo l'autore del gioco.**
- **Una misura non è un giudizio.** Uno scatto che passa le soglie e sembra di un gioco economico è bocciato lo stesso, e si scrive perché.
- **Passare accendendo la luce non vale**: se il riempimento da solo passa, la zona è bocciata (`luce.md`, 3.2).

## La giuria cieca
Cinque agenti nuovi, senza contesto, che vedono solo l'immagine, con un nome che non dice niente. Rispondono: che posto è, dove andresti, che cosa ti preoccupa, che cosa si ripete, qual è la cosa più bella, se sembra un gioco curato o economico. `tools/griglia/giuria.py` prepara il mazzo (in ordine diverso per ogni giurato, con dentro immagini di controllo buone) e raccoglie i voti. Le risposte intere stanno in `docs/griglia/giuria/`.

## Taratura
`griglia.py taratura`: delle 12 immagini buone (`buone.json`) 12 passano il buio e 11 anche la miniatura. La 3 (due tinte) **non** è tarata su di loro: il corridoio e il tornello che l'autore ha approvato il 15 ottobre, e il fiume A, hanno una tinta sola oltre il 90%.

## I tetti
`godot/assets/regia/tetti.json` e `godot/tests/test_tetti.gd` contano il diario di una partita. `docs/griglia/diario/0.6.1.csv` è ricostruito a mano, non camminato, e deve uscire rosso.
