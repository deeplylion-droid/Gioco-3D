extends RefCounted
## Quello che il tunnel del viaggio sottomarino ricorda per tutta la partita, senza dipendenze (GameState lo azzera
## con una partita nuova senza nominare SalaSottomarino: nominarla da un autoload compila all'avvio tutta la sua catena
## di preload, vedi forme_tenute.gd).

## Vero dopo la prima volta che il giocatore respinge una carica di lei nel tunnel: finché è falso la carica ha la
## finestra lunga (SalaSottomarino.carica_finestra_prima). Chi muore alla prima carica riparte con la finestra lunga
## (scelta del coordinatore del 15 novembre: «vale finché il giocatore non l'ha respinta una prima volta»).
static var prima_respinta_fatta := false

## La prima volta di lei fuori dal vetro e l'occhio dell'abisso (SceneTunnel): una volta a partita.
static var fuori_vista := false
static var occhio_visto := false
## La volta che ti supera sott'acqua e ti aspetta davanti (MosseTunnel): una a partita.
static var davanti_visto := false
## Il filamento che ti supera sotto il pelo, verso il portello (MareEntra): una volta a partita.
static var filo_visto := false


## Una partita nuova (GameState.reset_progress).
static func azzera() -> void:
	prima_respinta_fatta = false
	fuori_vista = false
	occhio_visto = false
	davanti_visto = false
	filo_visto = false
