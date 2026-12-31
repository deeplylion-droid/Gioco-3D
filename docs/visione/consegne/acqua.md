# Consegna: acqua

## Dentro, acceso
- **I cinque stati** (`LinguaAcqua`): calma, c'è, arriva, specchio, esce. In tutte le `WaterBody`, a tutti i preset.
- **Onde vive**: le stesse che disegnano le caustiche; le creste lasciano passare più luce. Il pelo pende con la nave.
- **La luce di lei è nell'acqua** (volume rosa) e sui muri esce in vene. Intorno a lei l'acqua si vela.
- **Vasca d'arrivo, vasche dei bimbi, sala pompe** (`stile_3_scura`): verde trasparente. **Piscina** (`stile_2_torbida`): resta torbida, ma
  verde e senza le chiazze di sporco grigie.
- ~~Vene di luce chiara su muri e soffitti intorno alle vasche~~: tolte il 31 dicembre (0.9.2), l'autore non le vuole («levali e basta»). Anche quelle della luce di lei: esce sui muri piena, senza disegno.
- Le 12 masse d'acqua più vicine; cubemap rifatta quando cambiano le luci (`WaterManager.rifai_riflessi`).
- `SchizzoTuffo`: gocce e corona che rifrangono, al posto di capsule grigie. Lo usa la fossa: lì non è ancora stato riguardato.

- **Nell'acqua succede prima** (`DoppioAcqua`, secondo treno): per tutto l'avviso il riflesso la mostra già, capovolta, e sopra
  l'acqua non c'è nessuno. Solo dove lei esce intera, col giocatore entro 9 m, mai nelle pozze opache. Una copia senza script sullo
  strato 11, una SubViewport (480x270, 720x405 o 960x540 secondo il preset) accesa solo durante l'avviso.

## Dentro, spento o da collegare
- `UscitaBagnata.attiva` (lenzuolo d'acqua, onde, gocciolio): falso di serie, la resa non è finita.
- `acqua_corrente.gdshader` con `acqua_canale.tres` e `acqua_bassa_veloce.tres`: ricette per tunnel e torre.
- `distanza_vetro` in `underwater_post` e `water_surface`: per il menu. La rifrazione è `rifrazione_vetro`; il menu la tiene a 1 e la fa nel suo vetro.

## Come si torna indietro
- `DoppioAcqua.attivo = false`; `LinguaAcqua.attiva = false`; `onde_forza = 0` negli stili.
- Stili della 0.6.1: `godot/proposte/acqua/stile_3_scura_prima.tres` e `stile_2_torbida_prima.tres`.

## Scelte approvate toccate
- Piscina: «resta torbida com'è». È ancora torbida (il fondo non si vede oltre la riva), ma colore e sporco sono cambiati.
- Verdi delle vasche della sala: più chiari.

## Non misurato
Costo su scheda vera, memoria e disegni prima e dopo.

## Per la 0.8.0, nell'ordine del collaudo (24 dicembre)
1. **Piscina:** via l'orlo nero a riva (sembra un buco nel pavimento); deve riflettere le luci rosse che ha sopra. Oggi non lo fa: dalla
   spiaggia le pareti della vasca coprono le lampade, quindi serve una lampada in vista dell'acqua (con luce) o un riflesso forzato.
2. **Pompe da calma:** riguardarla con la luce nuova di tecnici, poi decidere.
3. **Il riflesso di lei:** via il contorno a puntini chiari su braccia e capelli; meno nitido, deve tremare con l'acqua anche nel fiato.
4. **Pezzetti bianchi sull'acqua** vicino al bordo: meno e trasparenti. La causa non è ancora trovata.
5. **La scala, tappa E:** getto più trasparente e rotto verso la fine; impatto con gocce che curvano e macchia lucida; il riverbero parte dalla
   tanica, cala con la distanza e si piega sugli scalini.

Chiesti da altre squadre: passi di luce in `wet_surface` e `lei_battito` su bagliore e scia (luce); cresta di schiuma a 6,5 m/s e forza
della miccia (tunnel). Poi l'uscita bagnata, la fossa e le pozze da riguardare, il costo su una scheda vera.

# 0.8.0

- **La mappa delle acque.** Gli shader tengono 48 masse (erano 12) e non le girano più: una mappa di 128 x 128 m dice a ogni punto quali lo
  coprono, di regola una lettura al posto di 12. Provata contro il conto esatto su 20000 punti. Fino a 4 acque una sopra l'altra.
- **Piscina:** le lampade rosse si specchiano in scie (`riflesso_alto` nello stile), via l'orlo nero (`riva_chiara`).
- **L'acqua ricorda** (`RicordoAcqua.passa(massa, verso)`): un'onda sola, e dietro la piscina specchia la sala com'era, accesa, con Jilly e sei
  bambini seduti sul bordo, un posto vuoto. La luce di allora sale sulle mattonelle. L'onda dopo se lo riprende: circa 9 secondi in tutto. Una volta
  sola, quando lo decide la regia; se arriva lei si spegne in un secondo e mezzo. L'acqua si distende ma non si ferma: ferma vuol dire lei.
  Dalla spiaggia si legge in un secondo: sei sagome scure contro l'oro, il posto vuoto, sopra un palloncino arancio che dondola (lo disegna lo shader).
  La festa si sente da sotto il pelo, dal pezzo di vasca che ricorda; 0,4 s dopo la fine un bambino ride alle spalle di chi guarda (non se è arrivata lei).
  Costo: una cubemap (BC7) e una luce senza ombra, solo mentre passa. Si ricuoce con `godot/tools/cuoci_ricordo_acqua.gd`.
- **Quanto pesa l'acqua** (vasca d'arrivo, preset alto, renderer software: contano i rapporti e il rumore è di circa il 10%): il pelo è circa un quinto
  del fotogramma. SSR da 40 a 28 passi. Il resto (dispersione, vene, qualità) sta dentro il rumore: su scheda vera non è misurato.
- **Il getto è acqua, non vernice:** le strisce azzurre erano le gocce piene della prima versione (`water_droplet.tres`), ora rifrangono. Il nucleo è vetro
  a fili, bianco solo dove si sfalda, e verso la fine si strozza. L'impatto: da 1.000 schizzi a 420 e da 140 lame a 24, gocce corte che ricadono ad arco. Litri, tempi e portata
  non sono cambiati. L'acqua di lei tiene la sua luce propria.
- **Il riflesso di lei** trema sempre un poco e ha perso il contorno a puntini.
- **Corretto** (917f260b): la luce media delle vene poteva uscire negativa e faceva macchie nere sui muri.
- **Vasche bassissime:** la riva è larga al massimo metà dell'acqua che c'è (`alta`, la scrive WaterBody), così la schiuma non copre più il fondo piatto
  di una vaschetta. Confronto in `080_vasche_basse.jpg` (dietro prima, davanti adesso); banco `tests/collaudo/banco_acque_basse.gd`.
- **Il getto al buio** dice dove cade: gli schizzi e la corona dell'impatto hanno una luce minima (`minimo`) che conta solo dove intorno è quasi nero, più
  forte nel colpo d'arrivo. In una stanza illuminata vale zero. `080_getto_al_buio.jpg`: sopra prima, sotto adesso (vicino e lontano).
- **Preset basso guardato:** ricordo (`080_ricordo_basso.jpg`), piscina, getto normale al buio e getto con l'acqua di lei.
- **Il boccaporto del deposito in basso** non è più una lastra nera: le acque senza cubemap usano la SSR leggera (12 passi) anche nel preset basso. Vale
  anche per camera stagna, sottomarino e acquari, che non ho riguardato. `080_boccaporto_basso.jpg`: sopra prima, sotto adesso.
- **La riva della piscina a onde:** la gobba scura davanti al disco blu non era la griglia. Il disco di mosaico era fra i materiali trasparenti (alfa con
  antialiasing, dall'importazione) e l'acqua, che rifrange quello che è già disegnato, non lo vedeva: nero col bordo tagliato. Ora è una superficie
  bagnabile come le mattonelle (`ritaglio` in `wet_surface`, `RITAGLIATI` in `WetSurfaceConverter`): si vede sotto il pelo, sfuma, prende la fascia
  bagnata. Le grate con l'alfa hanno lo stesso difetto se finiscono sott'acqua: non toccate. `080_riva_prima_dopo.jpg`.
