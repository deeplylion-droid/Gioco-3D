class_name FenicotteriRapide
extends Node3D
## Nella pozza in fondo alla spiaggia ci sono cinque fenicotteri di plastica, bianchi di sale. Quando lei ci passa sotto diventano
## rosa. Dalla cengia, un minuto dopo, sono sei, e uno è del colore giusto: è il suo braccio. Nessuno lo indica mai.

const FERMO := &"fermo"

var zona: RapideGioco
var uccelli: Array[Node3D] = []
var materiali: Array[ShaderMaterial] = []
var sesto := false
var fatto := false
## Dopo il giro: tutti del colore giusto.
var tutti_rosa := false
var _posto := Vector3.ZERO
var _t := 0.0
var _yaw := 0.0
var _apre := -1.0


func prepara(z: RapideGioco) -> void:
	zona = z
	var c: Vector3 = PiantaRapide.pozze()[&"D2"]["centro"]
	var s := load("res://assets/rapide/fenicottero.glb") as PackedScene
	var tex: Texture2D = null
	# [angolo, raggio, gira, alto, pende]
	for q in [[200.0, 0.62, 40.0, 1.0, 0.03], [250.0, 0.80, -25.0, 1.06, -0.05], [20.0, 0.75, 160.0, 0.97, 0.06], [95.0, 0.72, 215.0, 1.03, 0.0], [140.0, 0.86, 100.0, 0.94, -0.04]]:
		var u := s.instantiate() as Node3D
		add_child(u)
		var a := deg_to_rad(q[0])
		u.position = c + Vector3(cos(a) * 2.1 * q[1], -0.30, sin(a) * 2.1 * q[1])
		u.scale = Vector3.ONE * q[3] * 1.12
		u.rotation = Vector3(q[4], deg_to_rad(q[2]), q[4] * 0.7)
		var m := u.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		if tex == null:
			tex = (m.get_active_material(0) as BaseMaterial3D).albedo_texture
		var mt := ShaderMaterial.new()
		mt.shader = load("res://assets/rapide/shader/fenicottero.gdshader")
		mt.set_shader_parameter(&"tex", tex)
		m.material_override = mt
		materiali.append(mt)
		uccelli.append(u)
	_posto = c + Vector3(-0.35, 0, 0.25)


func _process(delta: float) -> void:
	if zona == null or zona.sole == null:
		return
	# rosa quando la sua luce è sotto di loro
	var l: Vector4 = zona.luce_adesso()
	for i in uccelli.size():
		var k := clampf(l.w - 0.45, 0.0, 0.5) * 2.0 * clampf(1.6 - Vector2(l.x - uccelli[i].position.x, l.z - uccelli[i].position.z).length() * 0.7, 0.0, 1.0)
		if tutti_rosa:
			k = 0.8
		var ora: float = materiali[i].get_shader_parameter(&"rosa") if materiali[i].get_shader_parameter(&"rosa") != null else 0.0
		materiali[i].set_shader_parameter(&"rosa", move_toward(ora, k, delta * 1.5))
	var p := zona.piedi()
	if p == Vector3.INF:
		return
	if not sesto and not fatto and p.y > 0.6 and p.z > 5.5 and p.z < 9.0 and zona.libera_scena():
		# (si mette in posa quando nessuno guarda la pozza)
		if not Vista.vede_punto(zona.to_global(_posto + Vector3.UP * 0.6)):
			sesto = true
			_t = 0.0
			_yaw = _verso(p)
	if sesto:
		_t += delta
		a_braccio(p, delta)
		var via := p.z > 15.5 or p.z < 3.0
		if via and not Vista.vede_punto(zona.to_global(_posto + Vector3.UP * 0.6)):
			chiudi()
		elif _apre < 0.0 and Vector2(p.x - _posto.x, p.z - _posto.z).length() < 4.0:
			_apre = 0.0
		if _apre >= 0.0:
			_apre += delta
			if _apre > 3.0:
				chiudi()


func _verso(p: Vector3) -> float:
	return atan2(p.x - _posto.x, p.z - _posto.z)


func chiudi() -> void:
	sesto = false
	fatto = true
	_apre = -1.0
	zona.chiudi_scena()


## Il braccio che fa il fenicottero: avambraccio dritto, polso piegato, dita unite a becco. Gira piano dietro di te; ogni tanto beve.
func a_braccio(p: Vector3, delta: float) -> void:
	_yaw = rotate_toward(_yaw, _verso(p), deg_to_rad(25.0) * delta)
	var o := zona.global_position
	var via := Vector3(sin(_yaw), 0, cos(_yaw))
	var beve := smoothstep(0.0, 1.2, fmod(_t, 9.0) - 5.0) * (1.0 - smoothstep(0.0, 1.0, fmod(_t, 9.0) - 7.0)) if _apre < 0.0 else 0.0
	var apre := smoothstep(0.0, 0.7, _apre) if _apre >= 0.0 else 0.0
	var giu := smoothstep(1.6, 2.8, _apre) if _apre >= 0.0 else 0.0
	var pelo := _posto.y
	var testa := _posto + via * lerpf(0.16, 0.42, beve) + Vector3.UP * (lerpf(0.98, 0.16, beve) - 1.6 * giu)
	var dita := (via * 0.75 + Vector3.DOWN * lerpf(0.66, 1.4, beve)).normalized().slerp((via * 0.4 + Vector3.UP).normalized(), apre)
	zona.luce_di_scena(Vector3(_posto.x, pelo - 0.5, _posto.z), 0.26 * (1.0 - giu), 0.6)
	zona.lei.mostra(true)
	zona.lei.fenicottero(o + testa, dita, (Vector3.DOWN * 0.7 - via).normalized().slerp(via, apre), via, o + Vector3(_posto.x, pelo, _posto.z), lerpf(0.16, 0.0, apre))
	zona.lei.illumina(o + Vector3(_posto.x, pelo + 0.5, _posto.z), via, 0.75 * (1.0 - giu))
	zona.lei.luce.light_color = Color(1.0, 0.36, 0.56)
