extends Node3D
## I disegni di racconto sui muri delle zone degli altri (innesto). A colori sei, in bianco otto. Le coordinate sono quelle del mondo, sui muri
## misurati con tests/squadre/racconto/sonda_muri.gd: lisci, liberi, col centro fra 70 e 80 cm da terra.
## [disegno, centro, normale, scala, quadro che si bagna (m); Vector2.ZERO: a colori, si vede sempre]
const MURI := {
	&"fiume": [
		[&"colori_sei", Vector3(-6.4, -4.6, 75.03), Vector3(-1, 0, 0), 1.0, Vector2.ZERO],
		# (stava accanto alla porta del personale, e lì adesso c'è il palco del labirinto: era finito sotto la griglia. Sta sul muro est
		# dell'approdo, a destra della scala che sale al labirinto)
		[&"bianco_letti", Vector3(-30.7, -4.65, 61.35), Vector3(0, 0, -1), 0.58, Vector2(1.30, 0.90)],
		[&"bianco_corde", Vector3(-4.16, -4.6, 48.2), Vector3(0, 0, 1), 1.0, Vector2(1.90, 1.20)]],
	&"torre": [
		[&"bianco_riga", Vector3(36.64, -19.2, -4.0), Vector3(0, 0, -1), 0.92, Vector2(1.90, 1.50)]],
}

@export var zona := &"fiume"


func _ready() -> void:
	for m: Array in MURI[zona]:
		var n: Node3D
		if m[4] == Vector2.ZERO:
			n = Node3D.new()
			n.name = "Disegno_" + String(m[0])
			var q := Contrassegni.quadro(Contrassegni.texture_disegno(m[0]), Contrassegni.misura_disegno(m[0]) * float(m[3]), Rect2(0, 0, 1, 1), "Pastelli")
			n.add_child(q)
			add_child(n)
			n.global_transform = Transform3D(Basis.looking_at(-(m[2] as Vector3), Vector3.UP), m[1])
		else:
			var p := PastelloBianco.new()
			p.name = "Pastello_" + String(m[0])
			p.disegno = m[0]
			p.misura = PastelloBianco.misura_di(m[0]) * float(m[3])
			p.quadro = m[4]
			add_child(p)
			# (il suo foglio sta a 6 mm dal nodo: 2,5 mm dentro, così è appoggiato al muro)
			p.global_transform = Transform3D(Basis.looking_at(-(m[2] as Vector3), Vector3.UP), (m[1] as Vector3) - (m[2] as Vector3) * 0.0025)
