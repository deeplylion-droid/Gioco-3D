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
Scivolo: `succede(cosa, dove)` con toc, plastica (a ogni giunto), vuoto, tonfo, ride. I suoni non ci sono ancora: li mette audio.

**La cupola nell'acqua.** `assets/shaders/sala/cupola_riflessa.gdshaderinc` calcola il riflesso della cupola in uno specchio qualsiasi della
sala, senza sonde: respira e guarda con lei. Il materiale va registrato con `Campana.aggiungi_specchio`.

**Il banco delle cartoline.** `tools/cartoline_sala.sh accendi [opzioni]`, poi `ordina "scatto 1_soglia:lampo"`, poi `spegni`. La sala vera, senza la
logica di gioco. Opzioni e stati in testa a `godot/tests/cartoline_sala.gd`; punti in `cartoline_sala.json`.
Spegnere sempre con `spegni`: se si uccide Godot, l'Xvfb orfano tiene il lucchetto del render.

## 0.8.0: la sala si attraversa quattro volte

Una cosa sola per volta, piccola, mai annunciata: la vede chi torna. Si cambia sempre fuori vista, alle spalle o a porta chiusa.

| Passaggio | Quando | Che cosa è cambiato | Il pensiero che lascia |
|---|---|---|---|
| 1. L'andata | dalla serranda alla piscina | niente: è il «prima». Quattro cose si fanno vedere bene sulla strada: la statua di lei girata verso la vasca, la fila di sdrai, la palma caduta, la paperella gigante sul bordo | |
| 2. Il ritorno al buio | dal magazzino, dopo il risveglio | ha riordinato: sdrai in catasta col cordone, fogli in pila, palma in piedi, piscina piena | «Qualcuno ha messo a posto» |
| 3. Tra gli acquari | la prima volta che si torna indietro da un acquario | la paperella gigante, che guardava la vasca, guarda te; e dove eri fermo a versare c'è una barchetta di carta | «Mi stava dietro» |
| 4. Verso il portone | a miscuglio riuscito, col portone che si apre | dalla pila dei fogli manca la paperella: è sulla soglia del portone, asciutta, girata verso la torre | «Sa dove vado» |
