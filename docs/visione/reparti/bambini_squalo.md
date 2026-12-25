# I bambini, lo squalo, le mascotte

Reparto `bambini_squalo`, 24 dicembre 2026, sulla versione 0.6.1. I percorsi dei file sono quelli del repository.
**Taglie.** S: solo codice e posizioni su cose che ci sono già. M: anche un'animazione, uno shader o una texture. L: più animazioni o modelli, e una scena. I millisecondi sono tetti da rispettare, non misure fatte. **(N)** vuol dire zona nuova.

## 1. Diagnosi

Abbiamo due facce spaventose che nessuno ha mai visto, e quelle che si vedono sono lontane, piatte o al buio.

1. **Le facce vere non compaiono mai.** Ogni bambino ha due modelli: `Calmo`, quello che si vede, e `Rivelato`, il cubo spaccato pieno di occhi gialli e l'agnellino con l'occhio unico (`docs/proposte/bambini/render/`). Il secondo è in memoria a ogni apparizione, ma `Bambino.rivela()` (`scripts/creature/bambino.gd:543`) non la chiama nessuno.
2. **Il cubo non si incontra.** In fondo al corridoio del fiume è alto una trentina di pixel su 540 e chiaro quasi quanto il muro, 21 contro 18 su 255 (`docs/proposte/bambini_sfuggita/corridoio_fiume.jpg`). E compare solo dopo che lei, all'oblò, è stata vista e se n'è andata (`_pronto`, `bambino_sfuggita.gd:171`): l'autore l'ha incontrato la prima volta alla 0.3.19.
3. **L'agnellino è un adesivo rosa.** L'emissione (`energia = 1.6`, `bambino_agnello.tscn:28`) cancella lana e cuciture: muso a 164 su 255, muro accanto a 9 (`docs/report/agnellino_luminoso/2_da_vicino.jpg`).
4. **Il finale è nero.** I quattro bambini dietro sono sotto 1 su 255 (`docs/proposte/finale_bambini/v7_guarda_con_te/02b_posa_finale.jpg`): ne vedi due, non sei. E sono copie dei due davanti (`sala_sottomarino.gd:1677`), mentre il foglio che ti porgono ne mostra altri quattro: rosso, verde, viola con la gonna, blu.
5. **Nella torre ti danno le spalle.** I quattro della balconata restano nella posa di partenza di `si_gira`, col corpo voltato di 180 gradi (`sala_torre.gd:771`): il lampo illumina quattro schiene. L'ho letto nel codice, va confermato con `tests/collaudo/scatti_lampo_torre.gd`.
6. **Lo squalo del fiume è un uovo che sorride in un anello di carta.** La schiuma non riceve luce: 97 su 255 sopra un'acqua a 2 (`docs/proposte/storia_fiume/squalo_fermo/scia_rotta/fermo_buio_attacco_3m.jpg`). I tre attacchi sono identici e tutti alle spalle: nello scatto in corsa `corsa_squalo_2_attacco_0.jpg` l'inquadratura del giocatore, durante l'attacco, è su una roccia.
7. **Lo squalo dell'apertura è animato bene ma anonimo.** Il parco ha già una mascotte squalo: la statua coi calzoncini rossi e il pollice in su, accanto alla sedia del bagnino. Niente li lega, e nello scatto con cui fu scelto il posto la statua è nera (`docs/proposte/mascotte/posti/squalo_2_bordo_est.jpg`).
8. **I bambini sono muti e non reagiscono.** Nel catalogo dei suoni hanno i passi e poco altro: né una risata né un respiro. Se li bagni non succede niente, perché non hanno un `WaterHitbox`.

## 2. La visione

> Al buio non vedi mai un corpo. Vedi una griglia turchese, due buchi neri in una macchia rosa, cinque tagli che respirano. Impari a riconoscerli in mezzo secondo. Poi un lampo ti mostra che cosa c'è intorno a quella luce, e scopri che il più gentile è il più mostruoso. Nessuno di loro ti vuole male. Uno ti vuole fuori, uno ti vuole dentro, uno ti salva dall'acqua ogni volta, anche quando non vuoi. Alla fine si prendono tutti per mano, e c'è un posto vuoto.

Le cartoline che escono da qui: l'ombra coi tentacoli dietro un bambino che sorride, l'occhio fra gli zoccoli, i cinque tagli rosa nel nero, il pollice storto dello squalo, il cerchio col posto vuoto.

| Chi | Al buio è | Come si muove | Che suono fa | A che gioca | Che cosa vuole |
|---|---|---|---|---|---|
| **Il cubo** | una griglia turchese: le fughe delle piastrelle | all'asciutto come sul fondo del mare: passi lenti, braccia che galleggiano | acqua che sciaborda dentro la testa, pastello che gratta | disegna, si rifà la faccia, ti copia se ti accucci | che tu te ne vada: vuole bene a lei e ha paura per te |
| **L'agnellino** | una macchia rosa con due buchi neri: i bottoni | su due zampe se lo guardi, su quattro se no | lana zuppa, risatina, fischietto | cucù, «acqua, fuochino» | che tu resti: è il preferito di lei e vuole un fratello |
| **I quattro** (rosso, verde, viola, blu) | sagome, senza luce | per mano, lo stesso passo nello stesso istante; si piegano mezzo secondo prima dell'onda | canticchiano la sigla, uno è stonato | girotondo | che il posto vuoto sia occupato |
| **Il bagnino** (lo squalo) | cinque tagli rosa per lato: le branchie | a terra si trascina, in acqua è dritto e veloce | fiato bagnato, bava | salvataggio | tirarti fuori dall'acqua |
| **Le statue** | niente | si voltano solo se non le guardi | vetroresina che scricchiola | pollice su, pollice giù | guardare lei |

**Tre leggi, che propongo per tutto il gioco.**
1. **Ombre, riflessi, lampi e disegni del cubo dicono la verità.** Alla luce ferma i bambini sono chiusi. Aperti si vedono solo lì, e le tre volte in cui scelgono loro di mostrarsi: il cucù nel tunnel, l'occhio nella bocca del delfino, la mano sul vetro.
2. **Non compaiono: erano già lì.** Stanno fermi al buio da quando la zona si carica, ed è la luce ad arrivare dopo. Spariscono solo dietro un angolo o nel buio.
3. **Nessuno di loro attacca.** Ogni spavento è un gioco da bambini, o un lavoro del parco, fatto nel momento sbagliato.

**Due precisazioni sui pilastri.** Il turchese è solo del cubo, non di tutti i bambini: l'agnellino e il bagnino sono dalla parte di lei, e hanno il suo rosa. E alla regola «mai un bambino insieme a lei» chiedo due sole eccezioni: da lontano, mentre pettina l'agnellino (9), e da vicino, col vetro in mezzo (11).

**La lingua dei segni pastello.**
- Firme: il cubo il suo quadratino turchese, con la faccia che ha in quel momento; l'agnellino uno zoccolo rosa; i quattro una manina del loro colore.
- Vero o falso: nei fogli del cubo l'agnellino ha un occhio solo (nel foglio del finale è già così). Nei suoi, l'agnellino si disegna con due bottoni.
- Strada: omino e barca arancioni, per di qua. Riga turchese bassa sul muro, lì è asciutto. Medusa che sorride, da quell'acqua lei può uscire. Tre trattini turchesi, fermati.
- Freschezza: cera lucida, briciole e pastello per terra vogliono dire che è passato da poco e ti guarda.

| L'arco: dove | Chi | Che cosa succede (numero dell'intervento) |
|---|---|---|
| Risveglio, stanzino | bagnino | ti preme sul petto, ti soffia in bocca, quasi ti morde (3); poi il cartello del soccorso e il terzo gancio senza fischietto |
| Docce; sala accesa; sala pompe | cubo; statua; i quattro | una testa quadrata nel vapore (9); il pollice è su (7); un girotondo nel monitor (9) |
| Scala C2 | agnellino | mezzo cucù, poi il tuffo nel buco e la catena di oggi (4) |
| Rapide (N), show (N) | agnellino e cubo; i quattro | lui batte le zampe di là dall'acqua, il turchese segna gli scogli asciutti; loro sono il pubblico (7) |
| Corridoio e fiume lento | cubo; bagnino | la lanterna e l'ombra (2); tre passaggi, il salvataggio, il pollice (8) |
| Disegni falsi (N), magazzino (N) | agnellino | lo specchio mostra chi ha attaccato il foglio; «acqua, fuochino» (10); l'occhio nella bocca del delfino (7) |
| Sala al buio | statue, agnellino, cubo | il pollice è giù (7); chi fischia adesso si vede (4); il cubo scappa più tardi (6) |
| Torre, tunnel | i quattro; agnellino | due lampi (2); il cucù con l'occhio davanti all'unica strada (4) |
| Stazione (N), finale | cubo e lei; tutti | il bambino a secco (11); il girotondo col posto vuoto (5) |

## 3. Interventi, in ordine di importanza

**Come si dividono.** Tre squadre insieme: bambini (1 e 2, poi 4 e 6, che li usano), bagnino (3, poi 8), scene (7 e 9, poi 5). 10 e 11 vanno con le loro zone. Se c'è posto solo per tre cose: 2, 4 e 3, che rendono di più per quello che costano.
**Tetti del reparto.** 1 ms nel gioco normale, 3 nel finale. Circa 45 MB di texture in più in tutto il capitolo, meno di 10 nella sala.

### 1. Le firme nel buio · L · prima build
- **Si vive.** In fondo è tutto nero. A 14 metri, all'altezza di un bambino, c'è una griglia di righe turchesi grande come una scatola da scarpe. Resta ferma tre secondi, poi si piega di lato. A quattro metri la luce cala e capisci: sono le fughe di una testa di piastrelle.
- **Luce.** `AgnelloFluorescente` diventa `FirmaLuce` per tutti: maschera, colore, respiro, energia piena oltre 8 m e al 35% sotto i 4, così da vicino si vedono i materiali. Cubo: maschera delle fughe. Agnellino: resta il pelo a chiazze rosa scelto dall'autore, con l'energia da 1,6 a 0,45, più forte sui bordi e lungo le cuciture (la maschera `proposte_fluo/calmo_cuciture.png` c'è già); i bottoni non brillano mai. Squalo: branchie accese dal fiato, col rosa di lei.
- **Regola di gioco.** Già oggi, se vedi un bambino, lei non esce (`bambino_in_vista`, `acqua_di_lei.gd:315`). La rendiamo leggibile. Finché la griglia del cubo è accesa sei al sicuro; quando il regista vuole far venire lei, prima si spegne la griglia, in 0,3 s, e solo da lì il cubo smette di tenerla lontana. L'agnellino non protegge mai.
- **Pelle e passi.** `shaders/creature/bagnato.gdshaderinc` con tre shader: piastrelle e muta, peluche, squalo. Acqua che cola lungo il corpo (serve una UV2 con l'altezza, fatta in Blender), due bozzi che si spostano sotto la stoffa dell'agnellino (1,5 cm), tentacoli mossi sui vertici. In `bambini_animazioni.py`: `cammina_sul_fondo`, e `corsa_a_quattro` solo oltre 15 m. Il segnale `passo` lascia un'impronta di calzare o di zoccolo, che asciuga in 35 s.
- **Dettagli vivi.** I cirripedi sulla testa del cubo si chiudono quando passi i quattro metri. Le alghe gli ondeggiano verso l'alto, come se fosse sott'acqua. Sotto l'agnellino fermo cresce una pozzetta, da 10 a 45 cm in 20 secondi.
- **Costo e rischio.** 0,5 ms con una creatura vicina, 2 MB di maschere. Il rosa dell'agnellino può sembrare lei: lo evitano i due buchi, l'energia bassa e il fatto che non sta mai in acqua.
- **Prova.** `scatti_firme.gd`, a 14 e a 3 m in una stanza nera: a 14 m si contano almeno 4 righe, 2 buchi, 5 tagli; a 3 m sul muso dell'agnellino chiaro e scuro stanno almeno 3 a 1.
- **Tocca** l'agnellino luminoso del 18 ottobre: resta, meno piatto. **Indietro:** un interruttore per creatura, materiali vecchi tenuti.

### 2. La verità sta nelle ombre e nei lampi · M · prima build
- **Si vive, corridoio del fiume.** Lei si stacca dall'oblò e resta il buio. Un secondo. Clic: in fondo si accende una lanterna da campeggio, per terra. Il cubo è lì davanti e sorride. Era lì da prima. Sul muro la sua ombra è alta due metri, e dalla testa le escono tentacoli che si muovono piano. Lui inclina la testa. Poi corre via, e la lanterna resta accesa davanti al disegno. Se non hai guardato lei, il clic arriva lo stesso quando sei a 12 metri: così lo incontrano tutti.
- **Si vive, torre.** Lampo, 0,12 s: quattro bambini per mano ti guardano. Buio, 0,08 s. Secondo lampo, 0,22 s: gli stessi quattro, aperti. Buio. Non c'è nessuno.
- **Si fa.** `Bambino.ombra_vera`: il modello Calmo si vede e non fa ombra, il Rivelato fa solo ombra (`SHADOWS_ONLY`, già usato in `oblo_lei.gd:491`). Hanno lo stesso scheletro e `_process` li anima già insieme. Le funzioni che cercano il modello visibile (`_piede_basso`, `_tempo_della_corsa`) devono chiedere quello mostrato. La lampada rossa in fondo resta spenta finché la lanterna non si accende. `lampo_di_verita(s)` si collega a `Tempesta.lampo` e al secondo colpo di `SalaTorre.lampo()`; nella torre anche `reazione = NESSUNA`. Riflessi nelle vasche: due strati liberi (`1 << 9` e `1 << 10`), uno visto solo dalla camera del riflesso (`water_planar_reflection.gd:34`), l'altro solo dal giocatore.
- **Costo e rischio.** Una luce con ombra in più, solo in quel punto; di modelli nuovi c'è solo la lanterna. L'ombra deve esserci anche col preset basso (`grafica_priorita_ombra` a 0). Sui pavimenti bagnati il riflesso è quello dello schermo e resta chiuso: la legge vale per vasche e specchi. Con l'opzione «riduci i lampi» il colpo è uno solo, più lento, già con le facce aperte.
- **Prova.** Scatto a 6 m: l'ombra coi tentacoli supera quella del cubo chiuso di almeno l'8% dell'area. A scena finita, fuori dal cerchio della lanterna, il corridoio ha la luminosità di oggi.
- **Tocca** «luce di adesso» nel corridoio del fiume (30 ottobre) e il cubo che compare solo se hai visto lei (29 ottobre). **Indietro:** `ombra_vera = false`.

### 3. Il bagnino: lo squalo dell'apertura · L · prima build
- **L'idea, mai detta nel gioco.** Lo squalo mascotte è il bagnino del parco, ed è ancora in servizio: ti ha tirato fuori dall'acqua e prova a farti respirare. La prima volta sembra che ti mangi.
- **Si vive.** Da 0 a 2,4 s è buio, e a ogni fiato cinque tagli rosa per lato si accendono e si spengono: a 2,8 metri, a 1,7, a 0,6. Nel primo lampo vedi un grande occhio azzurro da cartone; nel terzo è vernice che si sfoglia intorno a un occhio vero, nero. Luce. Una mano ti preme sul petto, tre volte, e a ogni colpo ti esce acqua dalla bocca. Poi ti annusa e cade la bava, come oggi. Apre la bocca e ti soffia dentro: la vista si appanna. Poi l'istinto: i morsi di oggi, e nella pausa a fauci aperte la mano sul petto trema, perché si trattiene. Lei chiama, lui obbedisce.
- **Dopo.** Sul pavimento una scia d'acqua larga un metro va dalla porta tagliafuoco a dove eri sdraiato. Nello stanzino, un cartello a tre disegni: lo squalo tira fuori un bambino, ascolta il petto, gli soffia in bocca. E dei cinque ganci dei fischietti il terzo è già vuoto.
- **Si fa.** `mostro_anim.py`: `ANTICIPO` da 3,0 a 4,9 e le tre spinte fra `LUCE` e i fiuti; i tempi passano dal JSON e `risveglio_squalo.gd` li legge. Il braccio è lungo 1,04 m e il petto è a circa 1,45 dalla spalla: serve il busto chino, come quando annusa. Aspetto: scaglie di vernice azzurra e occhio dipinto cotti sulla texture (dalla `statua_squalo_A_nuova`), calzoncini rossi strappati, salvagente incastrato sulla spalla, cordino senza fischietto, palpebra bianca che copre l'occhio nel morso, forma `labbra_giu` che toglie il sorriso.
- **Costo e rischio.** Circa 6.000 triangoli e 4 MB in più. Rischio di tono: i pezzi del costume si vedono solo nei lampi e in controluce.
- **Prova.** `test_interni` (camera ad almeno 0,24 m dalla pelle in ogni fotogramma) e scatti a 0,6, 1,3, 2,1, 3,0 e 7,0 s.
- **Tocca** la scena approvata fra il 21 ottobre e l'8 novembre: tutti i tempi forti restano, 1,9 s in più. **Indietro:** il GLB e il JSON di oggi in `scartati/`.

### 4. Cucù · M · prima build
- **Si vive, tunnel.** Lei canta 15 metri dietro di te. A 32 metri, sulla banchina, l'agnellino ti saluta con lo zoccolo. A 25 si copre gli occhi con le zampe, e sopra il canto senti una risatina. A 14 le apre: sotto c'è un occhio solo, grande quanto il muso, e ti sta già guardando. Mezzo secondo. Si infila nella galleria bassa. È l'unica strada asciutta: a guado c'è lei. Devi entrare dietro a lui.
- **Il gioco si impara prima.** Sulla scala C2 fa solo metà: si copre, ride, si scopre, due bottoni. Poi il tuffo di oggi. Nella sala al buio, quando fischia (`LeiSalaAlBuio.fischiato`), lo vedi per 0,6 s: macchia rosa, due buchi, il fischietto numero tre.
- **Si fa.** Animazioni `saluta`, `si_copre`, `coperto`, `si_scopre`, `soffia`: le zampe sono corte, quindi testa china di 20 gradi e braccio allungato del 15%. Lo scambio Calmo-Rivelato avviene a muso coperto; una forma `chiuso` sul Rivelato fa aprire la spaccatura in 0,45 s, coi punti che saltano. `BambinoSfuggita` prende lo stato CUCU, a distanze e non a tempo; il posto è quello di `_bambino_galleria()`.
- **Costo e rischio.** Quasi niente in GPU. Attenzione: un bambino in vista tiene lontana lei, quindi quando fischia deve essere sparito prima che lei parta, o escluso dalla regola.
- **Prova.** Otto fotogrammi dagli occhi di chi corre; un test controlla che lo scambio avvenga solo a muso coperto e che gli zoccoli stiano a meno di 2 cm dagli occhi.
- **Tocca** «l'agnellino non si vede mai mentre ostacola» (15 novembre). La girata svelta di C2 non cambia. **Indietro:** `cucu = false`.

### 5. Il girotondo: il finale · L · prima build
- **Si vive.** Il portello è chiuso, ti giri: buio, e la griglia turchese a due metri. Clic, la lanterna. Sei bambini a semicerchio davanti a te, e sulle pareti sei ombre troppo grandi e sbagliate. Il cubo ti porge il foglio, la camera scende sul disegno, come oggi. Poi, ed è nuovo, risale. Si sono presi tutti per mano. Il cerchio è aperto solo dalla tua parte, fra il cubo e l'agnellino, e l'agnellino tende lo zoccolo verso di te. Sul muro, sopra di loro, una settima ombra che non ha un corpo apre le braccia, e i suoi nastri scendono uno su ogni mano: il disegno che hai appena visto. La lanterna si spegne. Al buio, una manina di lana bagnata prende la tua. Fine del capitolo.
- **I quattro.** Il corpo in muta del cubo e quattro facce diverse, come nel foglio: rosso, un secchiello rovesciato in testa; verde, il coccodrillo gonfiabile sgonfio come cappuccio; viola, una bambina con la maschera da sub e un ombrello trasparente coi nastri attaccati, vestita da lei; blu, la testa di gommapiuma del delfino, la stessa che hai visto nel magazzino. Gli stessi quattro stanno sulla balconata della torre.
- **Si fa.** `scenes/creature/bambino_coro.tscn`, `bambini_finale` riscritto, animazioni `per_mano` e `tende_lo_zoccolo`, due fasi nuove in `_dopo_lo_schianto()`. La lanterna è una OmniLight con ombra a terra in mezzo a loro; lei è una `MedusaAffacciata` tutta `SHADOWS_ONLY`. I muri sono a 3,2 m di lato e a 9,5 m di fondo: le ombre arrivano al soffitto.
- **Costo e rischio.** Fino a 3 ms, solo qui; 17 MB di texture. Rischio: due mani che non si toccano davvero.
- **Prova.** `mostra_finale_per_controllo` con le fasi nuove: facce ad almeno 18 su 255 (oggi quasi zero), mani a meno di 3 cm fra loro.
- **Tocca** il finale del 15 novembre (foglio, silenzio e gesto restano), «quattro sagome coi due modelli», «lei se n'è già andata»: c'è solo la sua ombra. **Indietro:** `finale_girotondo = false`.

### 6. La faccia di cera · M · prima build
- **Si vive.** Il sorriso del cubo è disegnato col pastello, e lui lo rifà: ogni volta che lo rivedi è un po' diverso. Se lo spruzzi (tutti ci proveranno), in meno di mezzo secondo la faccia cola: gli occhi diventano due righe nere, la bocca scivola via. Si ferma. Si tocca il punto dove c'era il sorriso. Ti dà le spalle e se ne va camminando, non correndo. La volta dopo la faccia è storta, rifatta in fretta. Chi l'ha fatto una volta non lo rifà.
- **La fiducia.** Oggi la distanza a cui scappa è fissa, posto per posto. Adesso scappa a 9 metri, poi a 7,5, poi a 6, poi a 4,5; se lo bagni ne aggiunge 3. Così nel finale, quando resta fermo a due metri, te lo sei guadagnato. Se ti accucci da lontano, si accuccia anche lui.
- **L'agnellino bagnato** invece beve: alza le braccia sotto il getto, si gonfia, brilla il doppio per 8 secondi e ride. Se c'è acqua profonda vicino, lei arriva. Si impara in una volta sola.
- **Si fa.** La faccia cotta nella texture si toglie clonando le piastrelle vicine. Al suo posto un quadrato di 34 cm sull'osso della testa, con `faccia_cera.gdshader` e un atlante di otto facce, che cambia solo quando `visibile_da` è falso. Un `WaterHitbox` sulla testa. La fiducia sta in `stato_storia.gd` e si salva coi checkpoint.
- **Costo e rischio.** 3 MB. Rischio: che sembri crudeltà. È acqua di un gioco da piscina, lui non grida e non cade.
- **Prova.** `test_faccia_cera.gd`: nessun cambio dentro l'inquadratura, faccia sciolta dopo 0,4 s di getto, distanza di fuga giusta; un foglio con le otto facce a 3 m.
- **Tocca** la faccina approvata, che resta la numero uno. **Indietro:** faccia fissa e bersaglio del getto spento.

### 7. Le statue fanno il tifo per lei · M · prima build
- **Si vive.** Prima del blackout la statua del bagnino ha il pollice in su, e un faretto rotto ai suoi piedi la fa finalmente vedere. Quando torni al buio il pollice è giù, il polso è crepato e c'è polvere bianca sul piedistallo. E le tre statue non guardano più dove guardavano: sono voltate verso l'acqua in cui sta lei. Smetti di guardarle e alle tue spalle qualcosa scricchiola.
- **Nel magazzino** la testa di gommapiuma del delfino è dove è oggi, contro il muro. Dietro la rete nera della bocca c'è un occhio rosa grande come un pugno. Ti segue per due secondi, poi si ritira. Nello show (N) nove teste siedono in platea: cinque sono vuote, quattro dondolano a tempo con la sigla.
- **Si fa.** `MascotteSala`: `statua_squalo_A_giu.glb` con le stesse texture (mano tagliata al polso e girata in Blender), mostrata col blackout. Le statue ruotano di 35 gradi al massimo, in 0,5 s, solo fuori dall'inquadratura da 1,2 s, verso `punto_luce`. Bocca del delfino aperta in Blender, con l'occhio e lo sguardo di `_aggiorna_occhio`.
- **Costo e rischio.** Una mesh in più e nessuna texture: la sala regge. Mai una statua che cammina o un piedistallo vuoto.
- **Prova.** Scatti prima e dopo; un test controlla che non girino mai in vista. Controllare anche perché negli scatti di oggi la statua non si vede accanto alla sedia (`sala_accesa_01.jpg`, g009_n).
- **Tocca** i posti del 19 ottobre: restano, cambia l'orientamento al buio. **Indietro:** `statue_voltate = false`.

### 8. Tre passaggi: il bagnino nel fiume · L · subito dopo, insieme all'acqua nuova del fiume
- **Primo.** Cinque tagli rosa si accendono sotto l'acqua nera, dietro di te. Ti superano a un metro, sulla destra. Si spengono. Non succede altro.
- **Secondo.** La pinna arriva di fronte, controcorrente, e tu le vai incontro. A sei metri l'acqua si gonfia e si apre una bocca a pelo d'acqua. Il getto in avanti frena la ciambella e gli colpisce il muso: lo stesso gesto. Lui va sotto, la ciambella si alza di 14 cm e senti la schiena strisciare contro la plastica.
- **Terzo.** Quattro artigli si chiudono sul bordo, accanto al tuo ginocchio. La gomma stride, la ciambella si ferma. Un occhio piccolo sale a 60 cm e ti guarda. Non apre la bocca: tira.
- **Se ti prende, ti salva.** Nero, tre lampade che ti passano sopra, bolle, un braccio intorno al petto. Sei di nuovo sulla ciambella, all'imbarco. Al bordo della luce c'è lui in piedi, l'acqua alle ginocchia, la testa piegata: controlla che respiri. All'approdo, per tutti: la ciambella accelera da sola, spinta da sotto. Se dalla scaletta ti volti, lui alza un pollice storto. Come la statua.
- **Si fa.** `SqualoFiume`: stati PASSA, FRONTE, MANO, SPINGE, SALUTA e un numero di turno; la guida ha già `avanti()`. `FiumeLento.sobbalza()` dentro `_metti_ciambella`. Animazioni in `squalo_fiume.py`. Le mani hanno un osso solo: servono due forme, `stretta` e `pollice`. Schiuma che riceve luce. Per la prima build basta una toppa S: schiuma illuminata e branchie sotto il pelo.
- **Costo, rischio, prova.** 0,4 ms. Da rifare i 27 controlli di `test_squalo_strada.gd`. Scatto dalla ciambella per ogni passaggio, a 6 e a 3 m.
- **Tocca** «solo pinna e scia» e i tre attacchi (15 novembre). Morte contata, due morsi al massimo e paratie ferme restano. **Indietro:** `turni_nuovi = false`.

### 9. Quello che fanno quando non li guardi · M · prima build
- **Docce.** Le docce si aprono da sole, come oggi. Nel vapore, sotto l'ultima, c'è qualcuno di piccolo con la testa quadrata, girato verso il muro, e l'acqua gli rimbalza addosso. Il neon salta per 0,3 s. Restano le impronte fino a una grata che oscilla.
- **Monitor della sala pompe.** Quattro bambini per mano intorno alla vasca di lei. Distogli lo sguardo e il cerchio ha girato di un quarto. La quinta volta sono fermi, voltati verso la telecamera, e nel cerchio c'è un buco. È il finale, mostrato 40 minuti prima.
- **La pettinata (con jilly_mente).** La prima volta nella sala al buio, da venti metri: lei è appoggiata al bordo della fossa, di spalle, canticchia e pettina con le dita la lana dell'agnellino. Lui ti vede per primo. Fischia.
- **I tubi rispondono.** Spari tre colpi su un tubo e dopo un secondo qualcuno, dall'altra parte, batte tre volte. Al massimo tre volte a partita. **Infermeria:** il cavallo a dondolo si muove quando torni dalla cassaforte.
- **Si fa.** `RegiaBambini`: un elenco di posti, gesti e condizioni, riusando `BambinoSfuggita`. Quando succedono lo decide il regista. Per il monitor bastano cinque immagini da 320×240 al posto dell'unica di oggi (`monitor_crt.gd`), fatte nel motore.
- **Costo, rischio, prova.** Quasi niente; il rischio è esagerare. Un test simula dieci giri e controlla che non ci siano due presenze entro 3 minuti. **Indietro:** ogni posto ha il suo interruttore.

### 10. «Acqua, fuochino, fuoco» e gli specchi · L · con le zone nuove
- **Si vive, magazzino.** L'agnellino ti ha nascosto la tessera in una di nove casse e gioca: batte le zampe piano se sei lontano, svelto se sei vicino. Due volte dice il vero. La terza batte sempre più svelto mentre scendi dai bancali verso il pavimento allagato. Guarda la sua ombra sul muro: lui batte verso una cassa, l'ombra ne indica un'altra.
- **Si vive, disegni falsi.** Agli incroci ci sono specchi tondi da corridoio. Dietro l'angolo, nello specchio, l'agnellino è aperto e tiene ancora il nastro in mano. Giri l'angolo: due bottoni, un saluto.
- **Si fa.** Il modello che fa ombra riceve un'altra animazione (`indica`). `SpecchioAngolo`: SubViewport 256×256 a 15 immagini al secondo, solo entro 10 m, con lo strato dei riflessi. Lei è `AcquaDiLei` nel modo MANO, dove dall'acqua escono solo il braccio e i tentacoli; qui l'agnellino non deve tenerla lontana.
- **Costo, rischio, prova.** 0,4 ms per lo specchio acceso. Rischio: ombra non capita, quindi il primo giro la fa vedere bene. Prova con dieci partite simulate e uno scatto per cassa. **Tocca** le due idee di zona approvate: ci entra dentro.

### 11. Il bambino a secco e la mano sul vetro · L · con la stazione
- **Si vive.** Chiudi la grata, silenzio. Sulla panca c'è il cubo, piegato in due: la griglia è quasi spenta, la testa è bianca di sale. Dentro quel cubo c'era acqua di mare. Spari nella crepa in cima e il turchese risale riga per riga. A testa piena si alza, si ridisegna il sorriso e va all'oblò. Lei è dietro il vetro. Lui ci appoggia il guanto, lei la mano, sulla sua. Quattro secondi. Poi si gira verso di te, ed è aperto. Si richiude, e ti apre la porta. Nel secondo tratto lei parte più tardi: ha visto che cosa hai fatto.
- **Si fa.** Animazioni `seduto_vuoto`, `si_ridisegna`, `mano_sul_vetro`; riempimento come una turbina; `ObloLei` nella posa «schiacciata». Lo scambio Calmo-Rivelato avviene mentre ci dà le spalle.
- **Costo, rischio, prova.** 0,5 ms. Non soffre: si spegne come una lanterna senza olio. Sequenza di sei scatti. **Tocca** «mai un bambino insieme a lei»: è la seconda delle due eccezioni.

## 4. L'idea che nessuno si aspetta: il bambino ti disegna

Fra una zona e l'altra trovi un foglio del cubo, e non dice dove andare: racconta quello che hai fatto tu. L'omino arancione in bocca al bagnino, con due croci, se ti ha preso due volte. L'omino che spruzza un quadratino senza faccia, se l'hai lavato. Tutto il foglio blu, se hai sparato cento litri. Al terzo foglio ci sei tu di spalle, davanti a un foglio, e dietro di te una pecora con un occhio solo. Ti giri: due bottoni, a tre metri. Quello del finale è il disegno di oggi coi tuoi segni sopra: una crocetta per ogni morte, e la faccia del cubo come gliel'hai lasciata. Si salva come immagine, e quasi nessuno avrà lo stesso: è quello che la gente pubblicherà, e il motivo per rigiocare.
- **Si fa.** `DiarioDiCera` (statico come `stato_storia.gd`, salvato coi checkpoint) ascolta `player_died`, `morso_dallo_squalo`, i getti, le Polaroid. `FoglioVivo` estende `DisegnoBambino`: compone circa 70 figure a pastello su carta in una SubViewport 768×1024, una volta sola mentre la zona si carica, poi la copia in una texture con le mipmap. Figure fatte con `assets_src/scarabocchi/pastello.py`, mai con l'IA.
- **Costo e prova.** L, 20 MB per cinque fogli, niente in GPU. `test_foglio_vivo.gd` inventa 24 partite e salva 24 fogli da guardare. Può entrare nella prima build con tre fogli. I disegni approvati restano dove sono.

## 5. Asset nuovi

- **Da cose che ci sono:** secchiello, maschera da sub, coccodrillo sgonfio, testa del delfino, salvagente, fischietto, cavallo a dondolo; `statua_squalo_A_nuova` per la vernice; tutti i Rivelati.
- **Blender:** lanterna da campeggio, ombrello a cupola coi nastri, calzoncini strappati, polso girato della statua, bocca del delfino, specchio convesso, forme `chiuso`, `labbra_giu`, `stretta`, `pollice`.
- **Animazioni:** cubo `cammina_sul_fondo`, `si_tocca_la_faccia`, `accucciato`, `seduto_vuoto`, `si_ridisegna`, `mano_sul_vetro`; agnellino `corsa_a_quattro`, `saluta`, `si_copre`, `coperto`, `si_scopre`, `soffia`, `batte_le_zampe`, `indica`, `tende_lo_zoccolo`; i quattro `per_mano`; bagnino le tre spinte, il soffio, `fronte`, `mano`, `spinge`, `in_piedi`, `pollice`.
- **Texture:** maschere delle fughe e delle branchie, otto facce di cera, cartello del soccorso a tre disegni, impronte di calzare e di zoccolo, scia d'acqua, cinque immagini del monitor, 70 figure a pastello.
- **Suoni, di sintesi come gli altri (la gola di `genera_canto_sigla.py`, più corta):** acqua nella testa del cubo, fiato e bolle, lana strizzata, sei risatine, punti che saltano, coro che canticchia con uno stonato, zampe che battono, tubi che rispondono, mano sul petto, soffio, branchie, gomma stretta, vetroresina, la manina nel finale.

## 6. Che cosa mi serve dagli altri

- **apertura:** i miei tempi dentro la vostra scena; se fate un prima, che sia lui che ti trascina per un braccio. **menu:** dopo il primo incontro il cubo siede ai piedi della statua, di spalle.
- **zone:** posti già pensati per i bambini in rapide, show, disegni falsi, magazzino, stazione. **racconto:** le impronte di oggi sono piedi nudi a cinque dita (`impronta_sx.png`), ma il cubo ha i calzari: o si correggono, o sono di un settimo bambino, cioè tu. Nello spot VHS, quattro secondi di mascotte squalo che insegna il soccorso.
- **luce:** faretto della statua, lanterna gialla come segno di riparo, il viola del richiamo che vira nel rosa di lei. **atmosfera:** il rollio letto mezzo secondo prima, per i quattro.
- **acqua:** nel fiume, rigonfiamento di 12 cm, schiuma che riceve luce, luce sotto il pelo. **materiali:** un solo «bagnato» per creature e ambienti. **post_camera:** appannamento, tre spinte nette sul petto, camera tirata di 3 cm.
- **jilly_corpo:** posa «apre le braccia coi nastri giù», mano sul vetro. **jilly_mente:** `vicinanza` e `punto_luce` sempre letti, e la scena in cui pettina l'agnellino. **regista:** i posti di `RegiaBambini`, mai due entro 3 minuti.
- **audio:** i suoni qui sopra, nello spazio e bassi. **mani:** lo zoccolo che ti prende la mano, la ciambella afferrata. **meccaniche:** getto sui bambini; se nello zaino hai l'acqua rosa, agnellino e bagnino ti vedono da più lontano.
- **interfaccia:** il foglio finale nel riepilogo, con «salva». **tecnica:** riscaldamento degli shader nuovi. La sala carica già i due bambini per un momento spento (`sala_principale.tscn:1047`): li riuso, quindi zero memoria in più.

## 7. Trappole

1. Niente statua che scende dal piedistallo e niente piedistallo vuoto: l'autore l'ha già scartato come troppo simile a un altro gioco.
2. Niente «un due tre stella» né mostri che avanzano quando non li guardi: è di altri giochi. Qui quando non guardi cambiano posa, non ti prendono.
3. Niente animazioni a scatti: l'autore ha chiesto più volte movimenti morbidi. Fa paura quale movimento fanno, non come balbetta.
4. Mai dolore: bagnati non gridano, non cadono, non sanguinano.
5. Non spiegare il bagnino né gli occhi nel cubo. Solo indizi, nessuna didascalia.
6. Ogni faccia aperta si vede per meno di due secondi. Il cucù si fa due volte in tutto, e con l'occhio una sola.
7. Mai farli sparire in vista: l'autore se n'è accorto subito nel tunnel.
8. Ogni luce nuova sta sotto i 3,5 m, con la luminosità della zona misurata prima e dopo: l'autore ha già segnalato tre volte zone schiarite per sbaglio.
9. L'agnellino mai dentro l'acqua, il cubo mai rosa da fuori: se le firme si mescolano, il linguaggio non serve più.
10. Niente parole e niente voci di bambini veri: solo sintesi, piano, da lontano.
