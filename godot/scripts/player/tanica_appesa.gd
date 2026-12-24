class_name TanicaAppesa
extends Node3D
## La pompa posata: la lancia vera col suo tubicino, appesa per la cinghia (origine dove tocca il gancio, pende verso
## -Y, circa 45 cm). Dentro c'è l'acqua di lei, sempre: se la tua era chiara o finita, è quella del canale.
##   var t := giocatore.water_pack.copia_appesa(); gancio.add_child(t)
##   t.batti(1.0)          # un colpo da dentro: sussulta, si accende di rosa e cala in 0,6 s, e si sente «toc»
##   t.bussa(3, 2.0)       # tre colpi, uno ogni 2 s
##   t.muori()             # si spegne di colpo e non batte più

const CALA := 0.6
const SCALA := 0.68
## Quanta luce resta fra un colpo e l'altro.
const BRACE := 0.05

var forza := 0.0
var viva := true
var _acqua: ShaderMaterial
var _luce: OmniLight3D
var _t := 0.0
var _corpo: Node3D


func prepara(scena: PackedScene, litri: float, capienza: float) -> void:
	name = "TanicaAppesa"
	_corpo = Node3D.new()
	add_child(_corpo)
	var l := scena.instantiate() as Node3D
	var lan := l.find_child("LanternaViva", true, false)
	if lan:
		lan.get_parent().remove_child(lan)
		lan.free()
	# la punta in giù
	l.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5).scaled(Vector3.ONE * SCALA), Vector3(0, -0.62 * SCALA, 0))
	_corpo.add_child(l)
	_luce = OmniLight3D.new()
	_luce.light_color = LanternaViva.LUCE
	_luce.omni_range = 4.5
	_luce.omni_attenuation = 1.3
	_luce.light_energy = 0.0
	_luce.light_bake_mode = Light3D.BAKE_DISABLED
	_corpo.add_child(_luce)
	_luce.position = Vector3(0.0, -0.2, 0.2)
	var g := l.find_child("Indicatore", true, false) as ReservoirGauge
	ready.connect(func() -> void:
		# (in mano ha la profondità schiacciata e il suo strato: qui è una cosa del mondo)
		_del_mondo(l)
		if g:
			g.fill = clampf(maxf(litri, 3.0) / capienza, 0.0, 1.0)
			_acqua = g.materiale_dell_acqua()
			_acqua.set_shader_parameter(&"clip_vicino", 1.0)
			_acqua.set_shader_parameter(&"viva", 1.0)
			_mostra())


static func _del_mondo(n: Node) -> void:
	var gi := n as GeometryInstance3D
	if gi:
		Strati.metti(gi, 1)
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var mi := n as MeshInstance3D
		if mi and mi.mesh:
			for k in mi.mesh.get_surface_count():
				var m := mi.get_active_material(k) as BaseMaterial3D
				if m and m.use_z_clip_scale:
					var d := m.duplicate() as BaseMaterial3D
					d.use_z_clip_scale = false
					if mi.material_override:
						mi.material_override = d
					else:
						mi.set_surface_override_material(k, d)
	for c in n.get_children(true):
		_del_mondo(c)


func batti(quanto := 1.0) -> void:
	if not viva:
		return
	forza = clampf(quanto, 0.0, 1.0)
	_t = 0.0
	Audio.suona(&"tanica_bussa", global_position, linear_to_db(maxf(quanto, 0.05)))


func bussa(volte: int, ogni := 2.0) -> void:
	for i in volte:
		get_tree().create_timer(ogni * i, false).timeout.connect(batti)


func muori() -> void:
	viva = false
	forza = 0.0
	_mostra()


func _process(delta: float) -> void:
	_t += delta
	forza = move_toward(forza, 0.0, delta / CALA)
	# il colpo viene da dentro: uno scatto, poi pende
	var s := forza * forza
	_corpo.rotation = Vector3(sin(_t * 31.0) * 0.05 * s, 0.0, sin(_t * 23.0 + 0.6) * 0.07 * s)
	_corpo.position.y = 0.012 * s * absf(sin(_t * 40.0))
	_mostra()


func _mostra() -> void:
	var l := (BRACE + (1.0 - BRACE) * forza) if viva else 0.0
	if _luce:
		_luce.light_energy = 3.2 * l
	if _acqua:
		_acqua.set_shader_parameter(&"luce_viva", 1.6 * l)
