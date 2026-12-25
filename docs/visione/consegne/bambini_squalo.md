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
`FirmaLuce.attive`, `RegiaBambini.attiva`, `Girotondo.ombra_di_lei` (spento), `SqualoFiume.schiuma_illuminata`, `baffi_di_schiuma`, `branchie`, `FiumeArrivi.attivi`, `SqualoFiume.pose_a_contatto` (**spento**, vedi sotto). Le versioni 0.6.1 stanno in `assets_src/mascotte/scartati/` e `assets_src/bambini/scartati/`.

## File comuni o di altre squadre toccati
`sala_torre.gd`, `risalita_gioco.gd`, `fiume_arrivi.gd` (`dietro_la_chiusa`), `acqua_di_lei.gd`, `sala_sottomarino.gd`, `agnellino_scala.gd`, `mascotte_sala.gd`, `stato_storia.gd`, `catalogo.gd` e `registro.json` (generati; `tubo_colpo` aggiunto a mano nell'unione), `test_interni.gd`, `test_agnello_liberato.gd`.

## Difetti aperti, per la 0.8.0
1. **La mano sul bordo della ciambella** resta sospesa sopra il vinile, con la testa troppo fuori: spenta. L'arrivo c'è lo stesso (peso, unghie nel suono), ma lui non si vede. Va abbassata finché gli artigli toccano.
2. **Le unghie in cima alla chiusa** non si leggono negli scatti (troppo buio): spente.
3. **`test_squalo_strada` è rosso.** Prova i tre attacchi della 0.6.1, che ora decide `FiumeArrivi`; ma anche con `FiumeArrivi.attivi = false` restano 9 controlli falliti su 28 (non morde, e il giro finisce per tempo). La causa **non è trovata**: può essere del fiume nuovo o dello squalo. Prima prova da fare: rimettere `squalo_fiume.gd` e `fiume_arrivi.gd` di 640797fc e rilanciarlo.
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
- **CI**: `test_regia_bambini` non è ancora in un elenco di `tools/ci/elenco/`, quindi la CI non lo lancia.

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
| Deposito | la parete | `ParetePeluche`: `colonne`, `file`, `casella`; segnali `trovato`, `scappato`. Di serie 19 x 6 = 114, grandi come lui: coi 240 del documento sarebbero più piccoli e lui si riconoscerebbe subito |
| Stazione | l'appello | `QuadroAppello`: `corrente()`; 1,6 x 0,9 m, il dorso sul muro. L'interruttore lo fa la zona |
| Fiume | il bagnino di spalle | già montato: `innesti/fiume/40_bambini_squalo_in_fila.tscn`. Altrove: `SqualoDiSpalle`, vuole 0,85 m liberi da una parte |

**Il bagnino in fila.** È in coda per il fiume, di spalle, dove una transenna è caduta. Respira e le branchie si accendono; sotto i 2,6 m trattiene il fiato. Non si volta. Passato, se ti giri ti sorride; persa la vista, non c'è più. Una volta a partita. Per toglierlo: `BagninoInFila.attivo = false`.

**Prove:** `test_presenze_zone` 32, `test_bagnino_in_fila` 6, `test_regia_bambini` 12, in `tools/ci/elenco/bambini_squalo.toml`.

**Non provato:** nessun pezzo dentro la sua zona vera, tranne il bagnino; preset basso; costo su scheda vera; suoni mai ascoltati; il controllo di posizionamento non è stato rilanciato.
