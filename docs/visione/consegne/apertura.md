# Consegna: apertura 0.8.1 (25 dicembre 2026)

Foglio: `docs/visione/scatti/apertura/081_televisore_scarpe.jpg` (riga 1 a sinistra e riga 4 a sinistra: com'era prima).
1. **Il televisore che si spegne** (`scripts/apertura/spegnimento_tele.gd`): dopo la foto nera apri gli occhi con la testa girata verso di lui, a
   mezzo metro e a fuoco. Il solo vetro è il 22% della larghezza. L'ultima immagine dello spot si schiaccia in riga, poi in punto; il suo riflesso
   sul bagnato (`riflesso_televisore.gdshader`, vale in tutti i preset) muore con lei. Suono `televisore_spegne`. Poi un battito di ciglia e comincia
   lo squalo, com'era. Il televisore ora sta accanto al contorno, contro il muro nord, dove lo squalo non passa mai; il cavo attraversa il corridoio.
   Dalla foto nera ai comandi 24,8 s (erano 23,3). Ritorno: `SpegnimentoTele.acceso = false`.
2. **Le scarpe**: meno emissione, la macchia di contatto del coordinatore, e un filo di luce calda radente solo sulle tue, con l'ombra anche nel basso.

---

# Consegna: apertura 0.8.0 (25 dicembre 2026)

Fogli: `docs/visione/scatti/apertura/080_tappa_a.jpg`, `080_tappa_b.jpg`, `080_spot.jpg`.

## Che cosa c'è di nuovo per chi gioca
1. **Apri gli occhi e il televisore si sta spegnendo**: un punto bianco che muore sotto il pelo dell'acqua, l'impronta di una manina sul
   vetro, e dietro lui che arriva. È quello dello spot: qualcuno te l'ha trascinato accanto (`scripts/apertura/televisore.gd`).
2. **Il cavo arancione** va dal televisore lungo il muro, sotto il cancelletto, dietro le panche, fino alla presa della tana. Lì c'è il
   rettangolo pulito nella polvere, dove il televisore stava prima.
3. **Le orme piccole** (`orme_bagnate.gd`) e il contorno a pastello si leggono al primo sguardo.
4. **Le scarpe** (`scarpe.gd`): sotto i sei teli della panca (`SeiSullaPanca`, interni) sei paia di stivaletti, un colore per bambino, e in
   fondo il tuo, arancione. Fin lì cammini scalzo. E: ti siedi, te le infili; muoversi fa alzare subito. Chi non le vede se le ritrova ai piedi.
5. **Lo spot** ha i semi: il bagnino che preme sul petto di un manichino da soccorso, i sei cappellini e la sedia vuota, i quattro fotogrammi in cui si voltano. Dopo che
   lei ti ha preso una volta, la settima sedia è occupata (`seconda_volta.gd`, `user://apertura.cfg`).
6. **La traversata**: colonne una diversa dall'altra, luci che muoiono quando passa l'acqua e tornano in fila, la bambola che guarda in su prima
   dell'onda, i sei sul bordo in controluce e poi solo le loro impronte col posto vuoto in mezzo, le medusine nella pozza.
   Il lampo è uno solo, di `SogliaSala`: la traversata parte dalla sua fine. Il preset basso ha la stessa scena, più leggera.

## Tempi (misurati da `test_primo_minuto`)
Dalla foto nera ai comandi 23,3 s (tetto 35). Il tratto più lungo in cui niente si muove o suona: 1,1 s (tetto 4).

## Lo spot
Le inquadrature nuove sono girate dentro il set vero dello spot approvato (la sala della v0.6.1), con la sua luce e le sue ombre:
`tools/spot/set_061/gira.sh`, montaggio `tools/spot/semi_spot.py`. 1280×720, denoise leggero, Theora q5,2, circa 17 MB a file; la grana la mette `vhs.gdshader`.
Il primo tentativo, con le figure montate sopra, è in `assets_src/spot/scartati/figure_montate/`.

## Come si torna indietro
`TelevisoreTrascinato.acceso = false` · `ScarpeInFila.scalzo = false` · `PrologoFoto.acceso = false` · `RipresaRisveglio.accesa = false` ·
`Traversata.traversata = 1` (solo il mare) o `0` · lo spot di prima è `assets_src/spot/spot_060.ogv`, da ricopiare su `assets/spot/spot.ogv`.

## File di altri toccati
- `addons/audio/audio.gd`: `scalzo`, e il passo che cambia suono.
- `scripts/spot/lettore_spot.gd`: quale dei due video; `assets/spot/spot.ogv` rimontato (`tools/spot/semi_spot.py`).
- `scripts/interni/risveglio_squalo.gd`: contorno e orme.
- `scripts/ui/disegni_comandi.gd`: il disegno di «Infilati le scarpe» (`assets_src/apertura/disegna_scarpe.py`).

## Prove
Zona: `test_interni`, `test_primo_ingresso`, `test_squalo_viola`, `test_mani`. Squadra (`tests/squadre/apertura/`): copione, traversata, soglia,
primo minuto, seconda volta, scarpe. Posizionamento degli interni senza casi nuovi e senza eccezioni mie.
Lo squalo non tocca mai il televisore: il posto è scelto sullo spazio che la sua pelle spazza in tutta la scena.

## Che cosa manca, e che cosa non è verificato
- Conti degli interni sopra il tetto: 411 disegni (405) e 33 shader (30). Miei sono sei disegni (televisore, vetro, cavo con la presa, stampo, due
  di scarpe) più i due delle orme: serve un tetto di 412 e 34, da decidere col coordinatore e con interni.
- Mai misurata su una scheda vera: tutti gli scatti sono di llvmpipe, e quelli della sala vengono dalla sala ridotta.
- Gli scatti della traversata nel preset alto sono di prima dell'unione con ottanta; quelli del basso di dopo.
- I sei cuscini e il videoregistratore nella tana, del documento, non ci sono.
- Foglio B, ultima riga: coi sei presenti le impronte si vedono già solo perché le mette il banco; nel gioco compaiono a traversata finita.

---

# Consegna precedente, 0.7.0 (24 dicembre 2026)

## Che cosa c'è di nuovo per chi gioca
1. **La prima immagine del gioco**: nel nero, la tua mano sinistra nuda con una Polaroid nera, 4,1 s (`scripts/apertura/prologo_foto.gd`,
   sull'inquadratura di racconto `PrimaInquadratura`, la stessa con cui il gioco finisce).
2. **Il risveglio montato**: il nastro che ti lascia il polso (mani), l'occhio nell'acqua (post-camera, `ripresa_risveglio.gd`), il bagnino che
   preme tre volte e soffia (bambini-squalo). Le curve della ripresa partono da quando lui smette di premere (`annusa_da`).
3. **Dov'eri steso** resta il contorno a pastello arancione, e da lì orme bagnate piccole nella direzione in cui andrai.
4. **La traversata** (`scripts/apertura/traversata.gd`): la prima volta nella sala, dopo il lampo da nord e il silenzio. Il muro d'acqua, il vetro
   coperto, le otto colonne, la sua campana e i nove nastri, sei note, mezzo secondo di niente, il nastro che volta la bambola verso di te.
   Mai un comando tolto. Una volta per partita (salvata). Suono: un file solo, di sintesi (`tools/apertura/suono_traversata.py`).

## Tempi
Tutti in `scripts/apertura/copione_apertura.gd`. La traversata è una funzione del tempo, `vai_a(t)`: uguale ogni volta.

## Come si torna indietro
`PrologoFoto.acceso = false` · `RipresaRisveglio.accesa = false` · `Traversata.traversata = 1` (solo il mare) o `0` (niente).

## File di altri toccati
- `scripts/game/sala_principale.gd`: una riga, `SogliaApertura.monta(self)`.
- `scripts/player/mani_risveglio.gd`: aspetta la fine del prologo (due righe).
- `scripts/player/interactor.gd` e `scripts/risalita/risalita_gioco.gd`: solo per risolvere le unioni. Nel corridoio del fiume la lampada
  rossa in fondo resta ferma, perché la scena del bambino la deve spegnere; le altre due girano come prima.
- `ripresa_risveglio.gd` è copiato tale e quale da `lavoro/post-camera`; il resto di quel ramo non è unito qui (si scontra con le schermate di
  morte del regista: lo decide il coordinatore).

## Prove
`tests/apertura/test_copione.gd`, `test_traversata.gd`; scatti: `scatti_prologo.gd`, `scatti_mano_foto.gd`, `scatti_traversata.gd`.

## Che cosa manca, e che cosa non è verificato
- **Non fatti, per la 0.8.0**: lo spot nuovo coi semi e la settima sedia, il vetro spento del televisore, le scarpe, il cavo arancione, i sei
  bambini sul bordo durante la traversata, la bambola che guarda in su prima dell'onda, le tre cose cambiate dopo.
- Gli scatti della traversata sono della sala montata per parti, prima di passare dal banco di `RegiaLuce` (due schede: mare e lei). Nella sala
  intera la logica è provata (`test_soglia`), l'aspetto no: va guardato su una scheda vera.
- Mai misurata su una scheda vera. Il preset basso non ha ancora una versione più leggera.
- Le orme piccole ci sono ma nello scatto non si leggono: da rinforzare.
- Il controllo di posizionamento non è stato rilanciato sul contorno e sulle orme (disegni a terra, senza collisione).
- Su llvmpipe, ridimensionando la finestra durante la traversata, compaiono macchie nere e bianche: causa non trovata, da provare su una scheda vera.
- Il colpo di camera dell'ultimo morso è 2 cm invece di 3 (`ripresa_risveglio.gd`): col bagnino superava i 5 cm per fotogramma del test.
