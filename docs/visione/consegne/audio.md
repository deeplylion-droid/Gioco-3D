# Audio: «La settima nota»

Branch `lavoro/audio-nave`. Il documento della visione è `reparti/audio.md`; qui c'è quello che è diventato gioco, e che cosa ho cambiato.

## Che cosa sente il giocatore
- **Il silenzio ha un padrone.** Quando lei smette, in 0,12 s smette tutto: la nave, la pioggia, l'eco. Cade una goccia dalla tua manica. Poi la mano.
- **Ogni stanza ha una voce.** La tempesta è piena solo sotto la cupola; nel corridoio è un filo, sotto coperta un colpo nello scafo. Un suono dietro
  un muro è scuro, dietro una porta arriva dalla porta, alle tue spalle si gira.
- **La nave geme con un respiro solo**, al fine corsa del rollio, da punti veri delle pareti: circa 50 gemiti in venti minuti, prima circa 200 rumori a caso.
- **La firma.** Ogni volta che lei arriva: *mi re re si sol*, e il *si* che muore. A 6 metri canta, a un metro è solo fiato. La settima non c'è, mai.
- **Canta dal primo secondo.** Sotto la pioggia, dal titolo in poi, a bocca chiusa. Quando il mare trattiene il fiato la pioggia tace, e la voce c'è già.
- Passi col loro pavimento, scarpe che si asciugano, il tuo fiato che scopri quando ti fermi. Nel tunnel le sue mani sulle pareti, che cadono sui tuoi passi.

## I numeri
Dal Master registrato, nelle stanze del banco (`tests/audio/banco_suono.gd`, `banco_lei.gd`), prima del volume generale:

| | prima | adesso |
|---|---|---|
| sotto coperta, fermo | −21 | −43 |
| in sala, sotto la pioggia | −21 | −30 |
| il «silenzio» prima che esca | −22 | sotto −55 (di solito sotto −90) |
| dal silenzio al colpo | 10 LU | sempre oltre 30 |
| lei a 6 m · a 1,2 m | più forte da vicino | −23 · −34, e l'aria sale |
| il canto sotto la pioggia: udibile a pioggia piena · a −18 dB | | 0% · 86% del tempo |

Peso: `godot/audio` da 17 a 43 MB nel repository; i 12 cicli in WAV si comprimono in QOA all'importazione. Processore, su questa macchina senza
scheda: `Audio._process` nella sala da 0,40 a 0,66 ms a fotogramma (`tests/audio/misura_costo.gd`); la mistura non l'ho rimisurata, il reparto dava il 16% di un nucleo
con 48 lettori. GPU: niente. Prima e dopo da ascoltare: `scatti/audio/`.

I numeri del «prima» sono quelli del reparto, sulla 0.6.1.

## Scelte cambiate, e come si torna indietro
- **I −20 dB del 18 ottobre** sono diventati missaggio: generale di serie al 70% (−9 dB), fondo molto più basso, colpi più alti. I volumi salvati
  prima ripartono da qui. Opzioni nuove: «Come ascolti» (Cuffie, Casse, Notte) e «Colpi attenuati». Indietro: `--audio-vecchio`.
- **La sigla del titolo** non arriva più all'ultimo do. Indietro: `SETTIMA = True` in `genera_musica.py`; il file è in `assets_src/audio/scartati/settima/`.
- **Il canto del 15 novembre** resta quando lei è lontana; quando arriva c'è la firma. Indietro: `Audio.acqua.firma = false`.
- **Il tamburo del 28 ottobre** nel tunnel sono le sue mani. Indietro: `Audio.Statua.ritmo_mani = false`.
- La ninna nanna del fiume stonava di un quarto di tono e quasi suonava giusta: ora è mezzo tono pieno.
- Il documento chiedeva scatole e varchi scritti a mano: li ho sostituiti con raggi e col nome del pavimento. Nessuna zona nuova deve mettere niente, solo una riga in `stanze.json`.

## File comuni toccati
`tools/ci/elenco/audio.toml` (i test nuovi), `lingue/testi.csv` (cinque righe), `tests/test_audio.gd`, `test_regista_api.gd`, `test_canto_prima.gd`, `test_inseguimento_suoni.gd`,
`tools/setup_ambiente.sh` (soundfile), `scenes/risalita/risorse_stanze.json` (due nomi).

## Che cosa manca, detto chiaro
- Ultimo treno: ci sono i suoni della partitura del finale e il canto lontano a 89,7 sul rollio. La ninna nanna della morte (`ninna_nanna`, del
  regista) non è ancora agganciata al rollio, lo scivolo della torre e il mare fuori dal tunnel restano com'erano.
- **Nessuno l'ha ascoltato.** Le misure dicono che i suoni sono puliti, intonati e al loro posto; se fanno paura lo dicono solo delle orecchie. I più a rischio: il
  sussurro all'orecchio, il respiro del giocatore, le risatine, le voci dei bambini.
- I copioni (`copioni.json`) sono scritti e provati, ma ognuno parte solo quando la squadra della scena chiama `Audio.copione(...)`.
- L'acqua di lei nella tanica che canticchia prima di lei parte insieme alla firma, non mezzo secondo prima: serve un segnale in anticipo da jilly-mente.

## 0.8.0, seconda tranche
- **Rapide**: `Audio.NastroUccelli` (la cassetta che rallenta col sole, si pianta alla caduta, riparte coi tamburi), `sole_scatto`, `sole_cade` (1,4 s), `cratere_apre`, `onda_gola` (il fronte arriva a 4,2 s), `scaglia_tela`, `bimbo_fiato_corto`. Li deve agganciare la squadra della zona.
- **Deposito**: `Audio.ContaLei` (10 note in 12 s, 8 in 8, 6 in 5; segnali `nota(k)` e `finita`); l'ultima è `lei_conta_ultima`, la nota giusta. Stanza audio «deposito».
- **Lei in mezzo secondo** (`assets_src/audio/misura_mezzo_secondo.py`): la voce è presa per lei 80 volte su 82, il corpo 46 su 91; il 30% dei suoni degli altri somiglia ai suoi. È un confronto di somiglianza, non un ascolto. Da qui la regola: nessun attacco senza la firma prima.
- **Zone poco mosse**: pompe, pozze e raccordo, che su 7 s sembravano piatte, su 48 s si muovono di 9-10 LU.
- **Non provato**: nessun suono nuovo è stato ascoltato da una persona, né sentito dentro la sua zona.
