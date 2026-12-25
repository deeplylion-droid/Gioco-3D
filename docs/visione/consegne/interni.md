# Interni: consegna (0.8.0)

## La riga del tempo
Misurata col cronometro automatico (`godot/tests/squadre/interni/cronometro_interni.gd`: passo 1,9 m/s, soste per guardare), non con una
persona. Chi si ferma di più la allunga. Nell'elenco **B** è solo bellezza.

| Secondo | Che cosa succede | Che cosa si prova |
|---|---|---|
| 0 | Il corridoio si torce, da sotto la porta arriva una lama d'acqua con una paperella | vertigine |
| 5-10 | L'oblò sotto il mare, la luce che passa **(B)** | meraviglia |
| 12 | Una striscia di carta che viene via | mani, gioco |
| 21 | Le porte delle cabine respirano col mare | inquietudine |
| 25 | Giri il volantino; quando ti volti, al posto del mucchio c'è un cigno di asciugamano | dubbio |
| 39 | La porta storta: due grandi che dormono, e sul comodino una foto | sollievo, poi no |
| 55 | Te ne vai, e lui adesso guarda la porta | freddo |
| 60 | La maniglia chiusa: qualcuno la prova dall'altra parte | qualcuno c'è |
| 63-73 | La biancheria, le pile tutte uguali, la figura arancione a metà **(B)** | «quello sono io» |
| 74-79 | I rubinetti si chiudono uno alla volta, verso di te | attesa |
| 80 | Cinque gocce, cinque note; l'ultima stona | sorriso storto |
| 88-98 | Gli armadietti con le targhette a cera; l'omino sulla balena **(B)** | tenerezza |
| 96-101 | Lo specchio: sei di schiena sulla panca. Ti volti: vuota | brivido |
| 108 | L'armadietto sbatte | sobbalzo piccolo |
| 113-123 | La tana, la lanterna dei pesci **(B)** | calore |
| 126 | Il regalo si scarta | festa |
| 131 | Ti volti e i braccioli non ci sono più | «c'erano» |
| **134** | **I sei sulla panca** | **lo spavento, muto** |
| 141 | La lampada muore, resta la medusina accesa | buio bello |
| 151 | Il pulsante dietro il vetro rotto; dentro la sala, «Le orme dentro le tue» (regista) | caccia |
| 158 | Il guardiano di asciugamano adesso guarda te | freddo |
| 165-167 | La serranda si inceppa, otto dita la tengono | gratitudine, orrore |

Il vuoto più lungo fra due eventi del gioco è di 20 s (dalle note delle docce allo specchio), e lì ci sono le targhette da guardare.

## Lo spavento unico: i sei sulla panca
Nello specchio ce n'erano sei, e la panca era vuota. Esci dallo stanzino con la pompa in spalla: il neon è spento, dalla panca cade la goccia
stonata. Ti volti e ci sono sei sagome. Il neon prova ad accendersi: un lampo, di schiena; un altro, i cappucci si stanno girando insieme; il
terzo, ti guardano, e dentro è nero. Poi gli asciugamani cadono vuoti: mucchi stropicciati, qualche lembo che pende dalla panca, e un cappuccio che
resta mezzo in piedi. Nessun urlo, nessuna figura addosso alla camera. Chi non si volta li trova già a terra.
`scripts/interni/sei_sulla_panca.gd`; si spegne con `acceso = false`.

## I semi del racconto (`scripts/interni/semi_racconto.gd`)
- Trentadue targhette a cera sugli sportelli (uno è senza anta). L'omino arancione copre una coda di balena: bagnato, scivola giù.
- I braccioli arancioni sono appesi accanto allo zaino; spariscono quando ti volti.
- La Polaroid 1 sul comodino si guarda e basta: non è fra le sedici.

## Acceso dalla 0.8.0 (`interni.gd`)
`regalo_attivo`, `vaschetta_muore`, `serranda_cade`. Ognuno si spegne da solo. La serranda non cade se una Polaroid degli interni è ancora lì.
