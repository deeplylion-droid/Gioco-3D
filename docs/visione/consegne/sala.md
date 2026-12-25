# sala: la guida per le altre squadre

Tutto da codice o da GLB nuovi: i GLB della sala non si toccano (li usa anche lo spot). Ogni pezzo si spegne da solo.

| Cosa | File | Come si comanda | Indietro |
|---|---|---|---|
| Luna che respira, cupola che respira, occhio al portone | `scripts/game/campana.gd` (`Gioco/Campana`) | `comanda(&"sotto" / &"fuori" / &"trattiene" / &"")`; `accesa` 0-1; `esala()`; `aggiungi_specchio(materiale)` | `attiva = false`, `occhio = false` |
| Soglia, tredici secondi | `scripts/game/soglia_sala.gd` (`Gioco/SogliaSala`) | `comincia()` da chi chiude la porta; se nessuno la chiama parte entrando | `attiva = false` |
| Due scivoli, cinque palme | `scripts/game/cielo_sala.gd` (`CieloSala`) | `luce_nel_rosso(metri, quanto)`, `luce_nel_turchese(...)`, `acqua_negli_scivoli(quanta)` | `attivo = false` |
| Lei arriva dallo scivolo | `scripts/game/arriva_dallo_scivolo.gd`, condotto da `LeiSalaAlBuio` | `comincia(acqua, pelo)`, `sopra_di_te(acqua, poi)`, `passo(delta)` | `ArrivaDalloScivolo.gioco = false` (nei test è spento) |
| Ha riordinato, flotta, piscina piena | `scripts/game/ordine.gd` (`Gioco/Ordine`) | da solo al blackout; `disfa()` | `attivo`, `piena` |
| Vetrate | `assets/shaders/sala/acquario_vivo.gdshader`, `scripts/game/vetrate.gd` (`Gioco/Vetrate`) | seguono livello e colore degli acquari | `AcquarioVetro.vivo = false`, `attive = false` |
| Dieta | `scripts/game/dieta_sala.gd` | `DietaSala.escluse` per tipo | `DietaSala.attiva = false` |

**Segnali per l'audio.** Campana: `respiro(scende)`, `primo_respiro`, `spenta`, `ultimo_respiro(s)`, `occhio_si_apre`, `occhio_ti_trova`,
`occhio_si_chiude`, `occhio_chiuso` (all'occhio: silenzio). Soglia: `tempo(nome)` con porta, eco, lampo, neon, lampione, silenzio, fine.
Scivolo: `succede(cosa, dove)` con nero, toc, plastica (a ogni giunto), vuoto, tonfo, ride. **Dal 25 dicembre (0.8.0):**
- **il nero è vero** (`ArrivaDalloScivolo.nero`): le cinque rosse sulle uscite, le otto basse (`RossaBassa*`) e i loro vetri si spengono per due
  secondi, restano al 10% mentre lei scende e tornano in 1,8 s quando ha riso. Prima il tubo era già tutto rosso e lei non si vedeva
  (`scatti/sala/lei_nel_nero.jpg`, il primo riquadro è com'era; `lei_nello_scivolo.jpg`);
- **si sente** (`ArrivaDalloScivolo.suoni`): i suoni c'erano già ma nessuno ascoltava il segnale. Relè nel nero, giunto e gorgoglio che la segue, plastica
  che flette a ogni giunto, niente alla bocca, tuffo, e dopo mezzo secondo le due note. Volumi scelti a tavolino: nessuno li ha ancora ascoltati;
- **il tubo risponde**: sparandoci contro (rosso o turchese) dopo che lei è arrivata, dopo due secondi da dentro bussano due volte. Due volte al più per
  caricamento, mai mentre lei è addosso. I tubi ora suonano da plastica cava sotto il getto (`Materie`: `scivolo`), prima da piastrella.

**Vetrate e acquari vivi: accesi dal 25 dicembre** (`Vetrate.gioco`, `AcquarioVetro.vivo`), visti nel motore in verde, torbido, blu e giallo, con la luna e al
buio (`scatti/sala/vetrate_accese.jpg`: in alto a sinistra il miscuglio com'era, a destra com'è). Il verde si legge meglio, il torbido è scuro come prima.

**La cupola nell'acqua.** `assets/shaders/sala/cupola_riflessa.gdshaderinc` calcola il riflesso della cupola in uno specchio qualsiasi della
sala, senza sonde: respira e guarda con lei. Il materiale va registrato con `Campana.aggiungi_specchio`.

**Il banco delle cartoline.** `tools/cartoline_sala.sh accendi [opzioni]`, poi `ordina "scatto 1_soglia:lampo"`, poi `spegni`. La sala vera, senza la
logica di gioco. Opzioni e stati in testa a `godot/tests/cartoline_sala.gd`; punti in `cartoline_sala.json`.
Spegnere sempre con `spegni`: se si uccide Godot, l'Xvfb orfano tiene il lucchetto del render.

## 0.8.0: la fluidità

| Cosa | File | Indietro |
|---|---|---|
| Ombre che non si rifanno per niente; luna e lampo disegnano solo la sala; lampade delle stanze spente da lontano | `scripts/game/ombre_ferme.gd` (`Gioco/OmbreFerme`) | `OmbreFerme.attive = false` |
| I muri della sala coprono quello che sta dietro | `scripts/game/muri_che_coprono.gd` (`Gioco/MuriCheCoprono`) | `MuriCheCoprono.attivi = false` |
| L'acqua che nessuno tocca non si calcola | `addons/acqua/scripts/water_ripple_sim.gd` | `WaterRippleSim.riposa = false` |

**L'ingresso a pezzi.** `scripts/game/anticipo_sala.gd` prepara file e calcoli durante la schermata; `coda_sala.gd` fa entrare un ramo per fotogramma e poi i pezzi in
fila. Chi costruisce tanto nel suo `_ready` scrive `CodaSala.fai(self, _pezzo)`; chi aspettava la zona finita `CodaSala.dopo(self, _cosa)` al posto di `call_deferred`.
Solo in una partita nuova: chi continua entra intero (lo stato salvato si rimette subito). Indietro: `AnticipoSala.acceso = false`. Misura:
`tests/squadre/sala/misura_ingresso.gd rami`. Collisioni leggere: `tools/genera_forme_sala.gd`.

**Regole imparate.** Mai `GI_MODE_DYNAMIC` su cose grandi o sparse: il motore ridisegna quel pezzo di volume da sei lati a ogni fotogramma. Niente ombre
dalle particelle. Chi si anima nel vertice (TIME) fa rifare a ogni fotogramma l'ombra di ogni lampada che lo tocca: `OmbreFerme.ferma(radice)`. Le lampade
dei GLB senza raggio arrivano a 4.096 m.

**Strumenti** (in `tests/squadre/sala/`, l'uso è in testa a ognuno): `misura_fotogramma` (triangoli e disegni veri, un gruppo alla volta; con `--gpu-profile`
il motore dice quanto dura ogni passo), `chi_muove_le_ombre`, `chi_vede_la_luna`, `niente_sparisce` (ogni oggetto un colore, stessa vista con e senza occlusori).

## 0.8.0: la sala si attraversa quattro volte

Una cosa sola per volta, piccola, mai annunciata: la vede chi torna. Si cambia sempre fuori vista, alle spalle o a porta chiusa.

| Passaggio | Quando | Che cosa è cambiato | Il pensiero che lascia |
|---|---|---|---|
| 1. L'andata | dalla serranda alla piscina | niente: è il «prima». Quattro cose si fanno vedere bene sulla strada: la statua di lei girata verso la vasca, la fila di sdrai, la palma caduta, le due paperelle grandi sul fondo asciutto | |
| 2. Il ritorno al buio | dal magazzino, dopo il risveglio | ha riordinato: sdrai in catasta col cordone, fogli in pila, palma in piedi (la piscina si riempie dopo la fossa, da sola: RicordoSala, di acqua; `OrdineSala.piena` resta spento) | «Qualcuno ha messo a posto» |
| 3. Tra gli acquari | la prima volta che si torna indietro da un acquario | le due paperelle in piedi vicino alla riva, girate verso la cupola, sono girate verso di te; e dove eri fermo a versare c'è una barchetta di carta | «Mi stava dietro» |
| 4. Verso il portone | a miscuglio riuscito, col portone che si apre | dalla pila dei fogli manca la paperella: è sulla soglia del portone, asciutta, girata verso la torre | «Sa dove vado» |

Mai con lo sguardo a meno di 60° da quello che cambia, mai a meno di 5 m (`RitorniSala`, `Gioco/Ritorni`; indietro: `RitorniSala.attivi = false`).
Scatti: `docs/visione/scatti/sala/quattro_passaggi.jpg`.
