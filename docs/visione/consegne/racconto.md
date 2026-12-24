# Racconto

## A. I segni e le notti vere (24 dicembre)
Come si usano: `godot/scripts/racconto/LEGGIMI.md`. Scatti veri: `docs/visione/scatti/racconto/A_segni.jpg`. Test: `tests/squadre/racconto/test_notti_vere.gd`.
- Decisioni: la sesta targhetta ripassata di fresco è il sorriso del cubo, che non ha contrassegno. Treccia e fiocco raschiate con le unghie. Nel disegno
  a colori mancano treccia, fiocco e balena e c'è la testa quadrata: sei.
- Le notti si contano una volta per partita: se passa mezzanotte, muro e riepilogo dicono lo stesso numero. Orologio assurdo: il giorno della build.
- Entrano 5 MB in memoria video, nessuna luce, un disegno per segno. File comuni toccati: nessuno.

## B. La foto nera
`FotoNera` (`scripts/racconto/foto_nera.gd`), montata nella sala da `innesti/sala/50_racconto_foto.tscn`. Cresce con `LuceDiLei.vicinanza` oltre 0,5, col
tetto della tappa (la zona la legge da `LutViva.nome`); chi si nasconde non resta indietro di più di due tappe; si salva coi checkpoint; una partita
nuova riparte dal nero. Immagine resa dal motore con la barca e la stanza vere (`tests/squadre/racconto/rendi_foto.gd`, poi
`assets_src/finale/foto_nera.py`): la gente ai lati è mossa e in ombra, senza visi. Stadi: `B_foto_nera_stadi.jpg`.
**Manca:** la seconda foto (seconda partita) e la foto fra le dita al risveglio (`apertura`: `PrimaInquadratura.nuova()`). **Indietro:** `FotoNera.accesa = false`.

## C. Il finale «Tutti giù per terra»
`scripts/game/finale_culla.gd`, dodici fasi, ognuna si spegne con `FinaleCulla.spente`. Dal portello (`SalaSottomarino.finale_culla`) e da F9 «Finale, passo per
passo». 90 s; chi non si sdraia arriva in fondo in 117 s. Scatti: `C_finale.jpg`.
- Scelte: chi gioca sta a 4,1 m dal portello e non a 3,2 (fino a 3 m la stanza è un corridoio). Durante «giù tutti» gli occhi vanno da soli all'ombra piccola: è l'unica cosa che
  nessuno deve perdere. L'occhio nella luna è l'iride della medusa. Nell'ultimo buio la mano di lei non si vede: si riaccende il segno al polso.
- Finché il coro dei bambini non c'è, i quattro colorati sono il cubo e l'agnellino in prestito, con le pose fatte da codice (`PosaCoro`).
- **Luci:** due omni/spot con ombra insieme al massimo (lanterna, lampada della barca; il flash quando le altre sono spente), una rosa senza ombra. **Memoria:** 9 MB.
- **Indietro:** `finale_culla = false` ridà il finale della 0.6.1.
- File di altri toccati: `sala_sottomarino.gd` (una chiamata e una funzione, da `tunnel`), `menu_prova.gd` (una voce F9), `test_finale_tunnel.gd` (una riga).

## D. Sala e tecnici
- Flotta: `innesti/sala/30_racconto_flotta.tscn`, 118 bianche e una arancione al posto dei fogli. **Manca:** che galleggino nella piscina al blackout.
- Torta di sale: `TortaDiSale.nuova()`, il posto lo dà `sala`. Muro delle notti: `MuroNotti.nuovo(largo, alto)`, il muro lo dà `tecnici`.
- **Manca:** le orme nei cinque posti.

## Secondo treno (24 dicembre, 22:25)
- Soffitto rifatto: 298 disegni a grappoli, di misure e inclinazioni diverse, uno sopra l'altro. Nella luna c'è l'iride della medusa, scura: si scopre dopo.
- L'ombra piccola ha cinque anni: testa grande e piegata, una mano alzata. Per terra 34 barchette con la prua al vetro tondo. Due bambini si sporgono dentro la barca.
- Prima dei tre colpi le gocce sugli occhi si fermano, e al terzo vengono verso di te; dopo il flash resta l'impronta sul nero (`post-camera`).
- Dieci suoni di sintesi in `audio/finale/`: valgono solo finché il catalogo non ha lo stesso nome.
- `test_finale_portello.gd`: dal portello vero al titolo, coi muri misurati.
