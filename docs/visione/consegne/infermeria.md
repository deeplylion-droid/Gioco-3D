# Infermeria e pozze: consegna (24 dicembre)

## Nella 0.7.0
- **La vetrata**: tolto un colore, la stanza perde la sua luce; i neon muoiono con qualunque colore, così non dicono la soluzione. Ritorno: `VetrataPozze.attiva`.
- **La sala d'attesa** con la riga di marea, lo schermo lungo con le lastre e la porta in due tempi. Ritorno: `SalaAttesa.attiva`, `infermeria_gioco.marea`, `due_tempi`.
- **La morte «La visita»** (causa `medusa_sotto`).
- Le soluzioni non cambiano: 4-1-7; turchese, viola, arancione. Niente settima sedia (DECISIONI).

Correzioni del 24 sera (controllo di posizionamento): cestino contro il muro e con la sua collisione; l'agnellino è seduto sopra la seggiolina,
davanti allo schienale, con le gambe stese; il tubo dello schermo scende sul bordo di sopra della cassetta del pulsante.

File di altre squadre toccati: `death_sequence.gd` (`_visita`), `game_state.gd` (`presa_dolce`), `audio.gd` (niente stinger per `medusa_sotto`),
`catalogo.gd`, `acqua_di_lei.gd` (`causa_mano`), `negatoscopio.gd`.

## Nella 0.8.0 (branch `lavoro/infermeria`)
Che cosa vede il giocatore:
- **Il tuo turno** (`turno_infermeria.gd`, `TurnoInfermeria.attivo`): sopra lo schermo un quadretto chiama i pazienti coi loro disegni, e un campanello. Scappato
  l'agnello, la sua sedia resta vuota sotto una lucina, col tuo biglietto: l'omino arancione. Il quadretto passa gli altri e si ferma su di te. Se ti siedi (E): ti
  chiamano ancora, manca la luce, piedini, un cerotto che si strappa. Torna la luce: garza sull'occhio, la bambola del medico sulle tue ginocchia, il tuo cuore che
  accelera. Ti alzi muovendoti. Una volta sola, facoltativo. La sedia è quella dell'agnello: nessuna settima sedia, ma **sedersi è l'undicesimo gesto**, confermato dal
  coordinatore il 25 dicembre.
- **Ti ricovera** (`ricovero_infermeria.gd`, `attivo`): le prime tre prese nelle pozze ti svegli sul lettino. Prima: tenda chiusa, ombra vera dell'agnello, la tua
  mano la scosta, l'orsetto è guarito. Seconda: le seggioline intorno al letto. Terza: la garza. Poi si riparte dalle pozze. Checkpoint invariato.
- **Il fonendoscopio** (`orecchio_infermeria.gd`, `ascolto`): nove posti da ascoltare. L'agnello: il cuore accelera a 3 s, a 6,5 s scappa.
- **Passa sotto la grata, la cassaforte risponde** (`pozzetto_infermeria.gd`, `passa_sotto`, `risponde`).
- **Specchio, pianola, mosca cieca, applauso, mano tesa** (`gesti_pozze.gd`, un interruttore per cosa). I passi sul grigliato adesso suonano da grata e lei li sente.
- **La mano sul soffitto** (`mano_soffitto.gd`, `ManoSoffitto.attiva`): l'ombra enorme della mano di lei nella luce delle pozze. Va a tentoni dove nuota lei; quando ti cerca
  attraversa la stanza e si ferma sopra di te. Dove un colore è stato tolto non si vede. È solo un disegno nello shader: la presa non cambia.
- **Preset basso**: le pozze sono uguali all'alto; nella sala d'attesa un riempimento fa le veci del rimbalzo della luce, che lì manca (pazienti e schedari erano quasi neri).

File di altri toccati: `death_sequence.gd` (il letto prima di TiRimetteAPosto), `stato_lei.gd` (`ricoveri`), `disegni_comandi.gd` («Ascolta», «Siediti»),
`cassaforte_rotelle.gd` (segnale `girata`), `controllo_posizionamento.gd` (stati `infermeria_turno`, `infermeria_ricovero`), `test_presa_vera.gd` (il giro in barca dura 125 s).

Non provato: la ripartenza vera dopo la presa dalla sala intera (il ricovero è provato dalla scena di morte, con l'infermeria da sola); i millisecondi su una
scheda vera; i suoni a orecchio.

Lasciati fuori per decisione del coordinatore: le caustiche che trattengono il fiato, le osservazioni del collaudo sulla vetrata (scacchiera, fondo e riflesso
dell'acqua, neon che illuminano, muri più neri). Mai cominciati: il rosa aspirabile a enigma risolto, il cartello «vietato correre».
