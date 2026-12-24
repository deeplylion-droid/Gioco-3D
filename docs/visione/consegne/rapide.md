# Consegna: le rapide (il tramonto finto)

Branch `lavoro/rapide`. La zona è una scena sola, `scenes/rapide/rapide.tscn`, costruita dal codice in coordinate R (origine sulla
soglia della porta nuova; mondo = 9,4 + x; −5,425 + y; 52,96 + z). La pianta è `assets_src/rapide/pianta.py` → `assets/rapide/pianta.json`,
la stessa per la roccia, gli shader, il gioco e i test.

## Che cosa cambia rispetto a `docs/visione/reparti/rapide.md`

| Scelta | Perché | Come si torna indietro |
|---|---|---|
| Il bacino nord è una laguna sola (70 cm, senza fondo sotto il traghetto) al posto delle pozze A e B | il sole ci si specchia fra gli scogli, e «il pavimento è lava» si capisce da solo | tabella `ta`/`qa` in `assets_src/rapide/roccia.py` |
| Nella laguna il bagnato si misura in altezza: 50 cm sopra il pelo, poi il sale. R3 è tutto sotto la riga | con l'acqua attorno a ogni scoglio la distanza in pianta li faceva tutti bagnati | `laguna.mano` nella pianta |
| Il sole è largo 7,8 m, non 5 | da 34 m, cinque metri erano una moneta | `SoleFinto.DISCO` |
| Il canale del giro esce più a est | tagliava la pozza B | `corsa` nella pianta |
| Il giro dura 28 s più 19 di nastro, non 24 | la vista gira al più a 58° al secondo invece di 68 | costanti in testa a `giro_rapide.gd` |
| Dopo la spinta il gommone esce all'indietro: la vedi rimpicciolire nella bocca del vulcano, poi si gira | è l'inquadratura più bella della scena, e la camera non si muove da sola | `dentro` in `GiroRapide.metti` |

## I file

- `pianta_rapide.gd` pianta e regola (`bagnato()`); `guscio_rapide.gd` scenografia; `rapide_gioco.gd` zona, tappe, salvataggio, ripartenze 81-87.
- `sole_finto.gd`; `lezione_sale.gd`; `traghetto_rapide.gd`; `agnellino_rapide.gd`; `fenicotteri_rapide.gd`; `gola_rapide.gd`; `giro_rapide.gd`.
- `lei_rapide.gd` e `braccia_di_lei.gd`: le mani di lei su un punto preciso sopra qualunque animazione (due ossa risolte a mano, dita e palmo).
  Riutilizzabile: `braccia.porta(&"R", punto, dita, palmo)` e `braccia.peso[&"R"]`.
- `innesto_rapide.gd`: un nodo da mettere nell'origine della sala; carica nel thread dal blackout, `AttesaZone` &"rapide", libera dopo il giro.
- Shader in `assets/rapide/shader/`: il cielo è una funzione sola, letta dalla tela e dal riflesso.
- Strumenti: `tools/rapide_roccia.sh` (rifà la roccia in 45 s), `tools/scatti_rapide.sh`, `tools/film_rapide.sh`, `tools/rapide_prova.sh`.

## File comuni toccati

`tests/controllo_posizionamento.gd` (una riga in `ZONE`), `tools/ci/elenco/rapide.toml` (nuovo). Nient'altro.
`addons/grafica/lente/gradi.json` (due gradi nuovi, «tramonto» e «rapide_notte»: file della post-camera).

## Stato alla pausa (24 dicembre)

- Test senza schermo: strada 25, scene 17, giro 17, ripartenze 17, tutti verdi. Dopo quel giro sono cambiate solo la misura e la quota delle griglie
  della gola, un capo delle lucine e il riempimento del tramonto: i quattro test non sono stati rilanciati su questi ritocchi.
- **Posizionamento: nessun caso aperto** nella zona `rapide`, nello stato iniziale (2 controlli ok, 0 falliti). Gli stati notte, allagata e dopo il giro
  **non sono stati controllati**.
- Scatti in `docs/visione/scatti/rapide/`: `cartolina_1.jpg` (tramonto, prima del grado «tramonto»), `foglio_giro_e_giorno.jpg` (il giro ripreso
  col giocatore seduto, più quattro viste a posa fissa). Sono precedenti agli ultimi ritocchi di luce.
- La zona **non è ancora nella sala**: `innesto_rapide.gd` è scritto e si compila, ma non è mai stato provato.
- Costo letto sul renderer software a 1280x720: 67-227 chiamate, 0,6-2,0 milioni di triangoli a vista (il documento ne prevedeva 0,9). Mai misurato su
  una scheda vera.

## Non fatto o non verificato

- L'ombra aperta dell'agnellino sui piedi del giocatore: il codice c'è, negli scatti non si è mai vista.
- Il rosa (tinta 300-350) nelle viste di giorno: 0,01% nella cartolina 1; 1,9% al bivio e 0,9% sulla cengia nelle prime prove, mai rimisurato. Manca il test.
- I tre lampi col bambino alla catena (lo shader è pronto, nessuno li chiama), il nastro degli uccelli, le scaglie di tela, i lapilli, i due fogli a pastello,
  il tubo che gorgoglia, la seconda preda «Ce l'hai», «riduci movimento».
- La gola era quasi nera: il riempimento è salito da 1,1 a 1,6, senza uno scatto dopo.
- I suoni sono quelli del catalogo, riusati; mai ascoltati.

## I primi tre passi per riprendere

1. Riprendere `lavoro/stupore`, rilanciare i quattro test, rifare gli scatti (`tools/scatti_rapide.sh`) e misurarli con `misura_luce.py`, gola e tinta rosa per prime.
2. Aggiungere al controllo di posizionamento gli stati notte, allagata e dopo il giro; poi il collaudo dagli occhi del giocatore.
3. Coi tecnici: porta in L1, porta in T, paratia su F2, `InnestoRapide` nella sala; provare caricamento, `AttesaZone` e liberazione.
