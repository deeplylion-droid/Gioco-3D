class_name NastroRapide
extends Node3D
## Una cassetta di uccelli tropicali che gira da trent'anni dentro il totem. A ogni scatto del sole rallenta di un soffio: all'inizio
## sono pappagalli, alla fine sono uomini che si lamentano. Nel momento prima torna perfetta; quando il sole cade si pianta a metà di
## una parola. Il suono e il motorino sono di Audio.NastroUccelli: qui c'è solo chi gli dice a che ora siamo.

var zona: RapideGioco
var nastro: Audio.NastroUccelli
var _caduto := false


func prepara(z: RapideGioco) -> void:
	zona = z
	position = Vector3(19.9, 2.4, -6.2)


func _process(_delta: float) -> void:
	if zona == null or _caduto:
		return
	if zona.giro.fase > GiroRapide.Fase.BELLO:
		_caduto = true
		if nastro:
			nastro.cade()
		return
	if not zona.is_visible_in_tree():
		return
	if nastro == null:
		nastro = Audio.NastroUccelli.new()
		add_child(nastro)
	nastro.ora(0.0 if zona.giro.fase == GiroRapide.Fase.BELLO else zona.sole.ora())
