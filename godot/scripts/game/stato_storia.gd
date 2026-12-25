extends RefCounted
## Quello che la storia della build 0.5.0 ricorda per tutta la partita (come stato_lei.gd per la regola di lei): le cose
## che succedono una volta sola. Senza dipendenze, così GameState.reset_progress() lo azzera con un preload.

## L'agnellino ha già riempito di nuovo un colore nella stanza delle pozze (AgnellinoPozze).
static var agnellino_pozze := false
## Il giocatore si è già portato la mano all'orecchio mentre lei cantava (PauraMani).
static var mano_orecchio := false


static func azzera() -> void:
	agnellino_pozze = false
	mano_orecchio = false
	# (la faccia di cera del cubo e la sua fiducia, visione «bambini e squalo», 6)
	preload("res://scripts/creature/faccia_cera.gd").azzera()
	preload("res://scripts/creature/regia_bambini.gd").azzera()
