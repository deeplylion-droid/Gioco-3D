# Consegna: bambini e squalo

Scatti: `docs/visione/scatti/bambini-squalo/`.

## Che cosa c'è
- **Firme nel buio e ombra vera**: ogni bambino ha la sua luce; in ombre e lampi si vede com'è davvero. I quattro della balconata della torre ora ti guardano.
- **Il bagnino** (risveglio e fiume): costume, branchie accese dal fiato, palpebra nei morsi, spinte, soffio che appanna. Tempi in `mostro_squalo_A_rig.json`.
- **Cucù**, **faccia di cera** del cubo, **statue che fanno il tifo per lei**.
- **Il girotondo** coi quattro bambini nuovi (`Girotondo`): lo monta la squadra tunnel.
- **Arrivi nel fiume**: `SqualoFiume.posa / arriva / lascia`, coi nomi che usa `FiumeArrivi`. Accese le tre figure prima del bivio 3 (di spalle, di fronte, a braccia aperte).
- **Quando non li guardi** (`RegiaBambini`): il cubo sotto la doccia, i colpi nei tubi. Pezzi pronti ma **non ancora chiamati da nessuna zona**: li monta la squadra regista (`spogliatoi_doccia`).

## Interruttori per tornare indietro
`FirmaLuce.attive`, `RegiaBambini.attiva`, `Girotondo.ombra_di_lei` (spento), `SqualoFiume.schiuma_illuminata`, `baffi_di_schiuma`, `branchie`, `FiumeArrivi.attivi`, `SqualoFiume.unghie_alla_chiusa` (**spento**, vedi sotto). Le versioni 0.6.1 stanno in `assets_src/mascotte/scartati/` e `assets_src/bambini/scartati/`.

## File comuni o di altre squadre toccati
`sala_torre.gd`, `risalita_gioco.gd`, `fiume_arrivi.gd` (`dietro_la_chiusa`), `acqua_di_lei.gd`, `sala_sottomarino.gd`, `agnellino_scala.gd`, `mascotte_sala.gd`, `stato_storia.gd`, `catalogo.gd` e `registro.json` (generati; `tubo_colpo` aggiunto a mano nell'unione), `test_interni.gd`, `test_agnello_liberato.gd`.

## Difetti aperti, per la 0.8.0
1. ~~La mano sul bordo della ciambella~~: corretta il 25 dicembre e accesa. L'artiglio è agganciato alla ciambella vera, che pende: sta 6-7 mm dentro il vinile. Scatto: `mano_sulla_ciambella.jpg`.
2. **Le unghie in cima alla chiusa**: spente. Le mani restano in aria dietro la paratia e nel buio non si leggono: servono la posa rifatta sulla lamiera vera e una luce.
3. ~~`test_squalo_strada` rosso~~: verde (28 su 28) con la correzione della squadra fiume, 7a8c0ba8.
4. Le tre figure davanti sono piccole e in parte coperte dalla lancia; quella a braccia aperte quasi non si vede.

## Non verificato
Preset basso, costo sulla scheda vera, metriche del buio per le scene mie, controllo di posizionamento, ascolto dei suoni (mai sentiti da nessuno), girotondo fuori dalla stanza di prova, `test_torre_ingresso` (vuole un renderer vero), l'agnellino che beve (senza test).

## Non fatto
Punti 10, 11 e «il bambino ti disegna»; impronte e pozzetta; riflessi veri nelle vasche; fischio visibile nella sala al buio; pollice della statua animato.

## Richieste delle altre squadre non soddisfatte
Arrivate mentre lavoravo, ma lette solo dopo la consegna.

- **Racconto** (`finale_culla.gd`): ci sono `per_mano` e `tende_lo_zoccolo`. **Mancano** `BambinoCoro.crea(chi)`, `spegni_faccia` e le clip `passo_di_lato`, `giu`, `giu_fermo`, `al_posto`, `posto_fermo`, `batte_materasso`, `infila_bracciolo`, `chiude_le_dita`; `testa_su` non è una clip di tutti e sei. Le mani stanno a passo 0,66 m, non alla misura chiesta (0,98 m fra un bambino e l'altro): da accordare.
- **Tunnel** (`partitura_finale.gd`): `per_mano`, `tende_lo_zoccolo`, `guarda_qui` e la lanterna GLB ci sono; il montaggio insieme non è provato.
- **Direttore creativo**: l'ombra vera con la testa a cubo che si piega sul soffitto e cinque o sei tentacoli staccati; il bracciolo arancione dell'agnellino. Non fatti.
- **Collaudo**: nel girotondo le ombre si fondono e hanno i bordi seghettati; verde e viola col viso nero; i sei corpi con altezze e inclinazioni troppo uguali; due riquadri del bagnino quasi neri; nella balconata pose e distanze troppo uguali; il foglio blu che fa da aureola al cubo. Aperti.

# 0.8.0: i pezzi per le zone nuove

In `godot/scripts/creature/zone/`. Nessuno è nel gruppo «bambini»: lei può venire. Piedi nell'origine, faccia verso +Z. Scatti: `pezzi_zone_nuove.jpg`, `bagnino_in_fila_foglio.jpg`.

| Zona | Pezzo | Come si usa |
|---|---|---|
| Rapide | il cubo alla catena | `BambinoCatena` (modello vero; `alto` = la carrucola, `rotta()`), oppure la sagoma piatta `assets/models/bambini/zone/sagome_catena.png` al posto di `rap_bimbo`: canale R tira, G in piedi; misure in `sagome_catena.json` |
| Rapide | l'agnellino con la sua ombra | `Presenze.agnellino_con_ombra(genitore, posto)`, poi `gesto(&"saluta")`. In `agnellino_rapide.gd` l'ombra non può muoversi: `set_process(false)` ferma anche le animazioni, che qui vanno avanti a mano |
| Rapide | la seconda preda: due orecchie sull'orlo | un agnellino con `Presenze.crea(..., &"agnellino", &"inclina_testa")` dietro il bordo. **Provato solo in stanza finta** |
| Vasca dello show | i quattro veri in platea | `PubblicoVero`: `metti([4 Transform3D sui sedili])`, `musica(true/false)`. Sono rosso, verde, viola e blu del coro |
| Vasca dello show | il cubo in cabina | `Presenze.crea(self, &"cubo", &"manovella", posto)` al posto del cilindro |
| Deposito | il ladro | `LadroTessera`: `ruba(strada)`, `corri(strada)`, `via()`; segnali `presa`, `arrivato` |
| Deposito | la parete | `ParetePeluche`, vedi sotto. Di serie 19 x 6 = 114, grandi come lui (confermato dal direttore creativo) |
| Stazione | l'appello | `QuadroAppello`: `corrente()`; 1,6 x 0,9 m, il dorso sul muro. L'interruttore lo fa la zona |
| Fiume | il bagnino di spalle | già montato: `innesti/fiume/40_bambini_squalo_in_fila.tscn`. Altrove: `SqualoDiSpalle`, 0,90 m veri da una parte, contando le braccia |

**Il bagnino in fila.** È in coda per il fiume, di spalle, sul lato destro della corsia (posizione della squadra della strada, 0001c7e4: in mezzo ci si incastrava): si passa dritti, a sinistra. Si è fatto largo: la transenna caduta alla sua destra è scostata e le due in piedi, prima e dopo, sono aperte a cerniera (lo fa l'innesto, solo se lui c'è). Accanto a lui restano 90 cm veri, dalla pelle al ferro. Respira e le branchie si accendono; sotto i 2,6 m trattiene il fiato. Non si volta, non si sposta. Se gli spari l'acqua gli scorre addosso e respira più forte, basta. Passato, se ti giri ti sorride; persa la vista, non c'è più. Una volta a partita. Per toglierlo: `BagninoInFila.attivo = false`.

**La sedia vuota.** Al suo posto, quando non c'è più, resta la sua sedia alta che dondola ancora: dal molo ci si volta e la si vede in fondo alla fila (20 m: è piccola, va cercata; da metà fila è forte). Sotto gli 8 m si ferma. Altri posti lontani in vista dal molo non ce ne sono (`tests/collaudo/sonda_sedia_fiume.gd`). Per toglierla: `BagninoInFila.con_la_sedia = false`. Scatto: `sedia_vuota.jpg`.

**La parete dei peluche.** All'inizio sono tutti uguali, con gli occhi accesi, anche lui (al suo posto c'è un sosia). Ti avvicini sotto i 4,5 m, ti volti, riguardi: i suoi sono spenti. Guardandolo in faccia per un secondo respira, salta giù e i peluche del buco cadono. Col getto chiude gli occhi e resta lì. Se te ne vai oltre i 7 m senza guardare, dietro di te cade un peluche solo, e il buco è già aperto. Quindi si finisce sempre.
- `buco` (Rect2i, in caselle): quali cadono; lui sta lì dentro, e finché ci sono un corpo solido chiude il passaggio. Segnale `aperto(da_solo)`. Dopo un caricamento: `gia_aperta()`.
- **Nel muro vero** (`sala_premi.gd`, montata dai tecnici): 11 colonne per 4 file = 44, caselle da 61,5 x 105,5 cm. Scatti: `parete_nel_deposito.jpg`. Difetti del collaudo corretti il 25 dicembre: i ripiani passavano nelle teste perché un agnellino seduto è più alto delle vecchie caselle da 80 cm; adesso nessun legno ne tocca uno, nemmeno a testa girata, e le file non si compenetrano. Peluche e lui sono al 90%, e lui torna grande mentre salta. Prima li reggeva la coda, ora poggiano col sedere e la coda resta schiacciata. `parete_regole.jpg` è di prima di queste correzioni.
- Se te ne vai da solo si apre anche il tappo del buco (`aperto(true)` -> `SalaPremi._andato_da_solo`): prima si restava chiusi nella sala.
- Costo: 14.000 triangoli l'uno nelle prime due file, 3.000 sopra, circa 370.000 in tutto; 2 chiamate. Mai misurato su scheda vera.

**Prove:** `tests/squadre/bambini_squalo/test_parete_deposito.gd` 10 (nel deposito vero), `test_presenze_zone` 40, `test_bagnino_in_fila` 9, `test_risalita` 18 (il controller vero gli passa accanto), `test_regia_bambini` 12, in `tools/ci/elenco/bambini_squalo.toml`.

**Test aggiornati al gioco nuovo:** `test_bambino_acquari` 25 e `test_acquari` 86 spengono il deposito (il lettore resta spento finché la tessera non è stata rubata e ripresa: quello lo prova `test_deposito`); `test_bambini_sfuggita` 61 sa che nella stazione l'agnellino sparisce dietro il muro del quadro. Il gioco non è cambiato.

**Non provato:** nessun pezzo dentro la sua zona vera, tranne il bagnino (anche col preset basso); costo su scheda vera; suoni mai ascoltati.

**Posizionamento** (giro iniziale e `risalita_arrivo`, su `lavoro/ottanta` del 25 dicembre): l'unico caso mio è il corpo del bagnino come «ingombro», perché sta apposta in mezzo alla strada. L'ho messo fra i «voluti» citando la richiesta del direttore creativo; rilanciato nella posizione definitiva, non dà più casi miei. Resta rosso per 40 casi nuovi di altre squadre (risalita 29, sala 10, tecnici 1). Gli altri stati non li ho lanciati.
