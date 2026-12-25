class_name Presenze
## I bambini pronti da mettere nelle zone della 0.8.0: fanno una cosa sola, in un posto, e non sono nel gruppo «bambini» (non tengono
## lontana lei). Piedi nell'origine (seduti: il piano del sedile), faccia verso +Z.
##
##   Presenze.crea(self, &"cubo", &"manovella", posto)          il cubo dietro il seguipersona
##   Presenze.crea(self, &"viola", &"seduto_dondola", posto)    uno del coro in platea
##   Presenze.agnellino_con_ombra(self, posto)                  l'agnellino che saluta, e l'ombra è quella aperta

const SCENE := {&"cubo": "res://scenes/creature/bambino_cubo.tscn", &"agnellino": "res://scenes/creature/bambino_agnello.tscn",
		&"rosso": "res://scenes/creature/bambino_coro_rosso.tscn", &"verde": "res://scenes/creature/bambino_coro_verde.tscn",
		&"viola": "res://scenes/creature/bambino_coro_viola.tscn", &"blu": "res://scenes/creature/bambino_coro_blu.tscn"}


## [param chi]: vedi [constant SCENE]. [param clip]: un'animazione di Bambino.CICLICHE o GESTI.
static func crea(genitore: Node, chi: StringName, clip: StringName, posto := Transform3D.IDENTITY) -> Bambino:
	var b := (load(SCENE[chi]) as PackedScene).instantiate() as Bambino
	b.name = "Presenza_%s" % chi
	b.modalita = Bambino.Modalita.OSSERVA
	b.reazione = Bambino.Reazione.NESSUNA
	b.distanza_fuga = 0.0
	b.gira_il_corpo = false
	b.segue_con_la_testa = false
	b.inclina_ogni = 0.0
	b.tiene_lontana = false
	b.libera_quando_sparisce = false
	b.transform = posto
	genitore.add_child(b)
	b.remove_from_group(&"bambini")
	b.gesto(clip, 0.0)
	return b


## Piccolo davanti a una luce bassa, saluta; dietro di lui, per terra, l'ombra ha i tentacoli. Serve una luce con ombra che gli stia alle
## spalle: la fa il modello aperto, che non si vede (Bambino.ombra_vera).
static func agnellino_con_ombra(genitore: Node, posto := Transform3D.IDENTITY) -> Bambino:
	var b := crea(genitore, &"agnellino", &"fermo", posto)
	b.ombra_vera = true
	b._mostra(false)
	b.fine_gesto(0.0)
	return b


## La posizione nel mondo della mano ([param quale]: "Left" o "Right") del modello che si vede.
static func mano(b: Bambino, quale := "Right") -> Vector3:
	for sk: Skeleton3D in b.get_child(0).find_children("*", "Skeleton3D", true, false):
		var i := sk.find_bone(quale + "Hand")
		if i >= 0:
			return sk.global_transform * sk.get_bone_global_pose(i).origin
	return b.global_position
