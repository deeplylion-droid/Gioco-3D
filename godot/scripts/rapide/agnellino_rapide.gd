class_name AgnellinoRapide
extends Node3D
## L'imbonitore: piccolo, in mezzo al disco del sole, che saluta. La sua ombra attraversa la spiaggia e arriva ai tuoi stivali, ed è
## quella vera: la testa aperta. Poi corre via lungo le pozze, sempre a sette metri, e pesta l'acqua per chiamare lei. Non è nel
## gruppo «bambini»: è l'unico che non la tiene lontana (DECISIONI: l'agnellino in vista ti attira mentre lei arriva).

const STRADA := [Vector2(38.6, 5.4), Vector2(37.2, 8.4), Vector2(36.4, 12.6), Vector2(36.9, 15.2), Vector2(37.8, 18.2), Vector2(39.3, 20.2)]
const CORSA := 3.4
## Davanti al disco visto dal bivio, a sette metri dal sole e otto da te, sulla spiaggia piana: più vicino al sole l'ombra era una macchia
## larga quattro volte lui. Col sole a 1,8 l'ombra si ferma a metà; a 0,95 ti arriva agli stivali.
const CONTROSOLE := Vector2(37.6, 4.7)

enum Fase { NASCOSTO, SOLE, CORRE, ASPETTA, ANDATO }

var zona: RapideGioco
var bambino: Bambino
var fase := Fase.NASCOSTO
var _t := 0.0
var _i := 0
var _anim: StringName = &""
var _peluche: ShaderMaterial


func prepara(z: RapideGioco) -> void:
	zona = z
	bambino = (load("res://scenes/creature/bambino_agnello.tscn") as PackedScene).instantiate() as Bambino
	add_child(bambino)
	bambino.remove_from_group(&"bambini")
	var calmo := bambino.get_node("Calmo") as Node3D
	var vero := bambino.get_node("Rivelato") as Node3D
	calmo.visible = true
	vero.visible = true
	for m in calmo.find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for m in vero.find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_sbiadisci(calmo)
	metti_nel_sole()
	bambino.visible = false


## Niente rosa acceso e niente luce sua, che sono di lei: un peluche sbiadito. Il modello e la sua firma negli altri posti restano com'erano.
func _sbiadisci(calmo: Node3D) -> void:
	for m: MeshInstance3D in calmo.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var orig := m.mesh.surface_get_material(i) as BaseMaterial3D
			if orig == null or orig.albedo_texture == null:
				continue
			_peluche = ShaderMaterial.new()
			_peluche.shader = load("res://assets/rapide/shader/peluche_sbiadito.gdshader")
			_peluche.set_shader_parameter(&"colore_tex", orig.albedo_texture)
			_peluche.set_shader_parameter(&"normale_tex", orig.normal_texture)
			m.set_surface_override_material(i, _peluche)


func metti_nel_sole() -> void:
	bambino.position = Vector3(CONTROSOLE.x, zona.guscio.a_terra(CONTROSOLE.x, CONTROSOLE.y, 2.0), CONTROSOLE.y)
	_guarda(PiantaRapide.scoglio("F0"))
	_suona_anim(&"fermo")


func _guarda(p: Vector3) -> void:
	bambino.rotation.y = atan2(p.x - bambino.position.x, p.z - bambino.position.z)


func _suona_anim(n: StringName) -> void:
	if _anim != n:
		_anim = n
		bambino._anima(n, 0.25)


func _process(delta: float) -> void:
	if zona == null or zona.sole == null or fase == Fase.ANDATO:
		return
	var p := zona.piedi()
	if p == Vector3.INF:
		return
	_t += delta
	controluce()
	match fase:
		Fase.NASCOSTO:
			if zona.progresso >= 3 and p.x > 20.0:
				bambino.visible = true
				fase = Fase.SOLE
				_t = 0.0
		Fase.SOLE:
			if zona.progresso < 4:
				_t = 0.0
				return
			_suona_anim(&"inclina_testa" if _t > 1.2 else &"fermo")
			# il sole scende di quasi un metro: l'ombra ti sale addosso
			if _t > 3.6:
				zona.sole.scendi_a(0.95)
			if _t > 5.2 or p.distance_to(bambino.position) < 6.0:
				fase = Fase.CORRE
				_i = 0
		Fase.CORRE:
			_suona_anim(&"corsa")
			var q: Vector2 = STRADA[_i]
			var v := Vector2(q.x - bambino.position.x, q.y - bambino.position.z)
			if v.length() < 0.15:
				_i += 1
				if _i >= STRADA.size():
					fase = Fase.ANDATO
					bambino.visible = false
					Audio.suona(&"passo_agnellino", bambino, -6.0, 1.2)
					return
				if _i in [2, 4]:
					fase = Fase.ASPETTA
					_t = 0.0
				return
			var passo := v.normalized() * minf(CORSA * delta, v.length())
			bambino.position += Vector3(passo.x, 0, passo.y)
			bambino.position.y = lerpf(bambino.position.y, zona.guscio.a_terra(bambino.position.x, bambino.position.z, bambino.position.y + 1.0), 0.3)
			bambino.rotation.y = lerp_angle(bambino.rotation.y, atan2(v.x, v.y), minf(delta * 9.0, 1.0))
			if fmod(_t, 0.33) < delta:
				Audio.suona(&"passo_agnellino", bambino, -8.0, randf_range(0.95, 1.1))
		Fase.ASPETTA:
			# si volta, e pesta l'acqua: la chiama
			_guarda(p)
			_suona_anim(&"inclina_testa")
			if fmod(_t, 1.7) < delta and _t < 6.0:
				SensoDiLei.rumore(bambino.global_position, 0.6, &"zoccolo", 0.4)
				Audio.suona(&"passo_acqua", bambino, -2.0, 1.4)
				zona.chiama_a(bambino.position)
			if Vector2(p.x - bambino.position.x, p.z - bambino.position.z).length() < 6.5 or _t > 25.0:
				fase = Fase.CORRE


## Il filo caldo sul bordo del pelo: quanto sole c'è, e da che parte.
func controluce() -> void:
	if _peluche:
		_peluche.set_shader_parameter(&"sole", Vector3(1.0, 0.36, 0.07) * 0.8 * zona.sole.forza * (1.0 - zona.sole.notte))
		_peluche.set_shader_parameter(&"verso_sole", (zona.sole.luce.global_position - bambino.global_position).normalized())
