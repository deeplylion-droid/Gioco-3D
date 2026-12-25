class_name Corpo
extends Node3D
## Il corpo del giocatore visto da dentro: due braccia, la lancia che pesa, il segno di lei al polso.
## Sta sotto Head/Camera3D di player.tscn e lavora dopo WaterPack (che mette la lancia in mira): da lì la porta nella
## posizione del momento e fa seguire le mani. Non tocca né il getto né la mira.
##
## Per le altre squadre, l'uso è questo (tutto facoltativo, tutto si interrompe con lascia()):
##   var c := Corpo.di(player)
##   c.mano(Corpo.SINISTRA).vai(nodo_o_trasformazione, &"aperta", 0.35)   # la mano va lì e ci resta attaccata
##   c.mano(Corpo.SINISTRA).lascia(0.4)                                   # torna giù
##   c.lancia(Corpo.Lancia.APPESA)                                        # mani libere
##   c.segno_vai(0.8, 0.2) / c.segno_lampo(1.0, 0.5) / c.segno_riposo()
##   c.attacca(camera) / c.stacca()                                       # filmati con un'altra camera
## Il documento con le misure e le pose è docs/visione/consegne/mani_api.md.

enum { SINISTRA, DESTRA }
enum Lancia { AUTO, MIRA, RIPOSO, CORSA, UNA_MANO, APPESA }

signal lancia_cambiata(stato: int)

const MODELLI := ["res://assets/models/corpo/mano_sinistra.glb", "res://assets/models/corpo/mano_destra.glb"]
const MAT := "res://assets/models/corpo/"
## Il centro dell'impugnatura, nelle coordinate della lancia (punta nell'origine, avanti -Z).
const IMPUGNATURA := Vector3(0.0028, -0.235, 0.49)
## Le posizioni della lancia: dove sta l'impugnatura rispetto alla camera e di quanto è girata (gradi: giù, a sinistra, sul fianco).
const POSTI := {
	Lancia.RIPOSO: [Vector3(0.262, -0.270, -0.46), Vector3(-27.0, 22.0, 17.0)],
	Lancia.CORSA: [Vector3(0.215, -0.305, -0.45), Vector3(-16.0, 56.0, 10.0)],
	Lancia.UNA_MANO: [Vector3(0.300, -0.300, -0.42), Vector3(-34.0, 10.0, 26.0)],
	Lancia.APPESA: [Vector3(0.420, -0.620, -0.05), Vector3(-70.0, 0.0, 30.0)],
}
## La lancia disegnata più piccola e più vicina: a schermo è identica (si scala dall'occhio), ma sta nella mano di una
## persona e a portata di braccio. Il getto e la mira non cambiano: usano la posizione logica di WaterPack.
const SCALA_LANCIA := 0.68
const SEGNO_RIPOSO := 0.04

## Interruttori (documento mani, «Indietro»).
static var attivo := true
@export var lancia_a_riposo := true
@export var segno := true
## L'ombra del corpo intero: una lampada alle spalle e il corridoio davanti lo occupi tu.
@export var ombra_corpo := true
@export var tempo_riposo := 1.2
@export var tempo_ozio := 12.0

var player: Player
var pack: WaterPack
var gesti: GestiMani
var strada: ManiStrada
## La paura nelle mani: tremito dopo una presa, stretta quando lei canta, presa che molla al buio.
var timore: PauraMani
## I piccoli gesti che non decide lui: il segno che avvisa, le dita scrollate, la lancia scossa a vuoto.
var tradisce: CorpoTradisce
var prese: PreseMani
var scala: ManiScala
var ombra: CorpoOmbra
var camera_corpo: CameraCorpo
var braccia: Array[BraccioMano] = []
var guide: Array[GuidaMano] = []
var materiali: Array[ShaderMaterial] = []
## 0-1: quanto le mani sono bagnate.
var bagnato := 0.0
## 0-1: la paura. Le mani tremano, l'orizzonte no.
var paura := 0.0
var stato_lancia: int = Lancia.MIRA
## Lo sciabordio nella tanica: pendenza del pelo dell'acqua (x di lato, y avanti), in radianti.
var sciabordio := Vector2.ZERO

var _forza_lancia: int = Lancia.AUTO
var _peso := {}
var _fermo := 0.0
var _ozio := 0.0
var _ozio_fase := -1.0
var _molla := MollaMano.new(3.2, 0.62)
var _molla_r := MollaMano.new(2.6, 0.55)
var _onda := MollaMano.new(1.25, 0.11)
var _vel_prima := Vector3.ZERO
var _guarda_prima := Vector2.ZERO
var _acc := Vector3.ZERO
var _fiato := 0.0
var _segno_meta := SEGNO_RIPOSO
var _segno_vel := 6.0
var _segno_ora := 0.0
var _segno_lampo := 0.0
var _segno_cala := 2.0
var _segno_scena := false
var _fronte := -1.0
var _battito := 0.0
var _luce: OmniLight3D
var _luce_mano: OmniLight3D
var _camera: Camera3D
var _casa: Node3D


static func di(p: Node) -> Corpo:
	return p.get_node_or_null(^"Head/Camera3D/Corpo") as Corpo if p else null


func _ready() -> void:
	process_priority = RegiaCamera.PRIORITA + 10      # (dopo la camera: le mani si posano nel suo spazio)
	_casa = get_parent() as Node3D
	var n: Node = self
	while n and not (n is Player):
		n = n.get_parent()
	player = n as Player
	gesti = GestiMani.new(self)
	gesti.name = "Gesti"
	add_child(gesti)
	camera_corpo = CameraCorpo.new(self)
	camera_corpo.name = "CameraCorpo"
	add_child(camera_corpo)
	strada = ManiStrada.new(self)
	strada.name = "Strada"
	add_child(strada)
	timore = PauraMani.new(self)
	timore.name = "Timore"
	add_child(timore)
	tradisce = CorpoTradisce.new(self)
	tradisce.name = "Tradisce"
	add_child(tradisce)
	scala = ManiScala.new(self)
	scala.name = "Scala"
	add_child(scala)
	prese = PreseMani.new(self)
	prese.name = "Prese"
	add_child(prese)
	for k in Lancia.values():
		_peso[k] = 1.0 if k == Lancia.MIRA else 0.0
	_fai_materiali()
	for lato in 2:
		var b := BraccioMano.new()
		b.name = "Sinistra" if lato == SINISTRA else "Destra"
		add_child(b)
		b.prepara((load(MODELLI[lato]) as PackedScene).instantiate() as Node3D, lato == SINISTRA)
		braccia.append(b)
		var g := GuidaMano.new()
		g.corpo = self
		g.braccio = b
		g.lato = lato
		guide.append(g)
		_vesti(b, lato)
		g.a_casa_subito()
	_luce = OmniLight3D.new()
	_luce.name = "LuceSegno"
	_luce.light_color = Color(1.0, 0.27, 0.47)
	_luce.omni_range = 1.1
	_luce.omni_attenuation = 1.4
	_luce.light_energy = 0.0
	_luce.light_specular = 0.3
	_luce.shadow_enabled = false
	_luce.visible = false
	_luce.light_cull_mask &= ~2   # strati: fuori scena
	add_child(_luce)
	# (la mano e la lancia hanno un lume loro, più debole e più lontano: quello del mondo da così vicino le brucia)
	_luce_mano = _luce.duplicate() as OmniLight3D
	_luce_mano.name = "LuceSegnoMano"
	_luce_mano.light_cull_mask = 2   # strati: fuori scena
	_luce_mano.omni_range = 0.6
	_luce_mano.omni_attenuation = 0.7
	add_child(_luce_mano)
	# (il segnale può arrivare nello stesso _ready del giocatore: ci si collega subito)
	GameState.player_respawned.connect(func() -> void:
		# (se il regista ti sveglia lui, TiRimetteAPosto con la destra, la sinistra aspetta)
		if GameState.last_death_cause == &"medusa":
			_dopo_la_presa.call_deferred())
	if player and player.is_node_ready():
		_aggancia()
	elif player:
		player.ready.connect(_aggancia)


func _dopo_la_presa() -> void:
	await get_tree().process_frame
	if is_inside_tree() and player and player.input_enabled:
		prese.ti_riporta()
		timore.spavento(0.75, PauraMani.DOPO_PRESA)


func _aggancia() -> void:
	pack = player.water_pack
	_guarda_prima = Vector2(player.yaw, player.pitch)
	_guanto_vecchio(false)
	if player.has_signal(&"landed"):
		player.landed.connect(_atterra)
	CodaSala.dopo(self, _cerca_risveglio)
	if ombra_corpo and attivo and ResourceLoader.exists(CorpoOmbra.MODELLO):
		ombra = CorpoOmbra.new()
		ombra.name = "CorpoOmbra"
		ombra.segue = player
		ombra.top_level = true
		CodaSala.dopo(self, player.add_child.bind(ombra))


## Se il livello comincia con lo squalo, le mani recitano con lui.
func _cerca_risveglio() -> void:
	if not is_inside_tree():
		return
	for n in get_tree().root.find_children("RisveglioSqualo", "RisveglioSqualo", true, false):
		add_child(ManiRisveglio.new(self, n as RisveglioSqualo))


## Il guanto fuso sull'impugnatura (0.6.1) si vede solo con Corpo.attivo = false.
func _guanto_vecchio(si: bool) -> void:
	if pack and pack.lance_rig and pack.lance_rig.has_method(&"mostra_mani"):
		pack.lance_rig.call(&"mostra_mani", si)


func _fai_materiali() -> void:
	materiali = crea_materiali()


## Pelle, guanto, manica: anche per il riscaldamento degli shader.
static func crea_materiali() -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	var p := ShaderMaterial.new()
	p.shader = load("res://shaders/corpo/pelle_viva.gdshader")
	p.set_shader_parameter(&"tex_segno", load(MAT + "pelle_segno.png"))
	out.append(p)
	for k in 2:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/corpo/stoffa_viva.gdshader")
		m.set_shader_parameter(&"tex_trama", load(MAT + "trama.png"))
		m.set_shader_parameter(&"trama_scala", Vector2(95, 95) if k == 0 else Vector2(16, 26))
		m.set_shader_parameter(&"trama_forza", 0.55 if k == 0 else 0.10)
		m.set_shader_parameter(&"beve", 1.0 if k == 0 else 0.0)
		m.set_shader_parameter(&"rovescio", 0.82 if k == 0 else 0.12)
		out.append(m)
	var nomi := ["pelle", "guanto", "manica"]
	for k in 3:
		out[k].set_shader_parameter(&"tex_colore", load(MAT + nomi[k] + "_colore.jpg"))
		out[k].set_shader_parameter(&"tex_normali", load(MAT + nomi[k] + "_normali.png"))
		out[k].set_shader_parameter(&"tex_orm", load(MAT + nomi[k] + "_orm.jpg"))
	return out


## Un materiale per shader, per il riscaldamento (RiscaldamentoShader). Le braccia poi sono sempre dentro la vista
## (custom_aabb), quindi le loro pipeline con le ossa nascono dietro la schermata di caricamento.
static func materiali_campione() -> Array[Material]:
	var m := crea_materiali()
	return [m[0], m[1]]


func _vesti(b: BraccioMano, lato: int) -> void:
	for q in b.find_children("*", "MeshInstance3D", true, false):
		var mi := q as MeshInstance3D
		var manica := String(mi.name).begins_with("Manica")
		mi.material_override = materiali[2 if manica else (0 if lato == SINISTRA else 1)]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# la posa la mettiamo noi: il riquadro a riposo non vale, si tiene largo
		mi.custom_aabb = AABB(Vector3(-1.2, -1.2, -1.2), Vector3(2.4, 2.4, 2.4))
		# (il rimbalzo lo ricevono e basta: da dinamiche il motore ridisegnava sei volte ogni pezzo, a ogni fotogramma, in ogni stanza)
		mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC
		Strati.metti(mi, 2)


func mano(lato: int) -> GuidaMano:
	return guide[lato]


## Tiene la lancia in una posizione (AUTO = decide il corpo).
func lancia(stato: int) -> void:
	_forza_lancia = stato


## Il corpo segue un'altra camera (filmati). Le trasformazioni delle mani restano rispetto a quella camera.
func attacca(cam: Camera3D) -> void:
	_camera = cam
	top_level = true
	_segui()


func stacca() -> void:
	_camera = null
	top_level = false
	transform = Transform3D.IDENTITY


func _segui() -> void:
	if is_instance_valid(_camera):
		global_transform = _camera.global_transform.orthonormalized()
	elif _camera != null:
		stacca()


# --- Il segno -----------------------------------------------------------------------------------------------------------

## Porta il segno a [param forza] (0-1,2) in [param tempo] secondi e lo tiene: è una scena che comanda.
func segno_vai(forza: float, tempo := 0.3) -> void:
	_segno_scena = true
	_segno_meta = clampf(forza, 0.0, 1.2)
	_segno_vel = 3.0 / maxf(tempo, 0.02)


## Un lampo che si spegne da solo.
func segno_lampo(forza := 1.0, durata := 0.5) -> void:
	_segno_lampo = maxf(_segno_lampo, minf(forza, 1.2))
	_segno_cala = forza / maxf(durata, 0.05)
	_fronte = 0.0


## Un battito che corre dal polso alle dita in mezzo secondo.
func segno_batti() -> void:
	_fronte = 0.0


func segno_riposo() -> void:
	_segno_scena = false
	_segno_meta = SEGNO_RIPOSO
	_segno_vel = 2.0


func segno_forza() -> float:
	return _segno_ora


func _segno(dt: float) -> void:
	var meta := _segno_meta
	if not _segno_scena:
		var d := INF
		if player:
			d = AcquaDiLei.distanza_lei(player.global_position)
		var vicino := clampf(1.0 - (d - 2.5) / 9.0, 0.0, 1.0)
		meta = lerpf(SEGNO_RIPOSO, 0.30, vicino * vicino)
		if vicino > 0.05:
			_battito += dt * lerpf(0.55, 1.35, vicino)
			if _battito >= 1.0:
				_battito = 0.0
				_fronte = 0.0
	_segno_ora = lerpf(_segno_ora, meta, 1.0 - exp(-_segno_vel * dt))
	_segno_lampo = maxf(0.0, _segno_lampo - _segno_cala * dt)
	if _fronte >= 0.0:
		_fronte += dt * 2.6
		if _fronte > 1.5:
			_fronte = -1.0
	var f := maxf(_segno_ora, _segno_lampo) if segno else 0.0
	materiali[0].set_shader_parameter(&"segno_forza", f)
	materiali[0].set_shader_parameter(&"segno_fronte", _fronte)
	var e := clampf((f - 0.1) * 0.6, 0.0, 0.6)
	_luce.visible = e > 0.01 and braccia[SINISTRA].visible
	if _luce.visible:
		var on := 1.0 if _fronte < 0.0 else 0.75 + 0.35 * exp(-pow((_fronte - 0.35) / 0.25, 2.0))
		_luce.light_energy = e * on
		var p := braccia[SINISTRA].polso
		_luce.position = p * Vector3(0.0, 0.045, 0.02)
		_luce_mano.light_energy = _luce.light_energy * 0.16
		# dalla parte del polso che si vede
		_luce_mano.position = p.origin + Vector3(0.05, 0.05, 0.10)
	_luce_mano.visible = _luce.visible


# --- Fotogramma ---------------------------------------------------------------------------------------------------------

func _process(dt: float) -> void:
	_segui()
	if not attivo:
		visible = false
		return
	# (nei filmati con un'altra camera le braccia non restano appese nell'aria)
	visible = _camera != null or player == null or player.camera.current
	dt = minf(dt, 0.1)
	_misura_moto(dt)
	_fiato = fmod(_fiato + dt * lerpf(0.25, 0.55, paura), 1.0)
	_scegli_lancia(dt)
	_muovi_lancia(dt)
	_ozia(dt)
	_copri_tanica()
	for g in guide:
		g.passo(dt)
	if player and player.camera:
		var ty := tan(deg_to_rad(player.camera.fov * 0.5))
		var vista := get_viewport().get_visible_rect().size
		for b in braccia:
			b.campo = Vector2(ty * vista.x / maxf(vista.y, 1.0), ty)
	for b in braccia:
		b.tremito = tremore() * 0.8
		b.grilletto = maxf(grilletto, pack.flow if pack and pack.is_spraying else 0.0) if b == braccia[DESTRA] and guide[DESTRA].libera() else 0.0
		b.passo(dt)
	_segno(dt)
	for m in materiali:
		m.set_shader_parameter(&"bagnato", bagnato)


## Un suono del catalogo, se c'è già (quelli delle mani li aggiunge la squadra audio: elenco in consegne/mani.md).
func suona(nome: StringName, dove: Variant = null, volume := 0.0, tono := 1.0) -> void:
	var a := get_node_or_null(^"/root/Audio")
	if a and _suoni().has(nome):
		a.call(&"suona", nome, dove, volume, tono)


static func _suoni() -> Dictionary:
	return (load("res://addons/audio/catalogo.gd") as Script).get_script_constant_map().get("SUONI", {})


## Quanto tremano adesso le mani, 0-1 (mai con «meno movimento»).
func tremore() -> float:
	if timore == null:
		return paura
	return 0.0 if timore.quieto() else maxf(paura, timore.resto)


## Uno spavento che passa da solo: le mani tremano, la camera no.
func spavento(forza := 0.6, durata := 4.0) -> void:
	if timore:
		timore.spavento(forza, durata)


## La destra si alza un poco e si gira: ci si guarda il dorso (un cerotto che non c'era). Poi la si rimanda dove si vuole.
func guarda_dorso(durata := 0.5) -> void:
	mano(DESTRA).vai(Transform3D(base_mano(Vector3(-0.42, 0.50, -0.75), Vector3(-0.18, 0.62, 0.78)), Vector3(0.115, -0.150, -0.30)), &"abbandonata", durata, true, Vector3(0.0, 0.015, 0.02))


func fiato() -> float:
	return sin(_fiato * TAU)


func _misura_moto(dt: float) -> void:
	if player == null:
		return
	var v := player.velocity
	var a := (v - _vel_prima) / maxf(dt, 0.001)
	_vel_prima = v
	var inv := player.get_aim_basis().inverse()
	_acc = _acc.lerp((inv * a).limit_length(30.0), 1.0 - exp(-14.0 * dt))
	var g := Vector2(player.yaw, player.pitch)
	var dg := Vector2(wrapf(g.x - _guarda_prima.x, -PI, PI), g.y - _guarda_prima.y) / maxf(dt, 0.001)
	_guarda_prima = g
	var pieno := pack.tank_amount / maxf(pack.tank_capacity, 0.01) if pack else 0.0
	# vuota è una cosa da niente, piena arriva in ritardo e dondola
	_molla.hz = lerpf(3.2, 1.9, pieno)
	_molla.smorza = lerpf(0.62, 0.50, pieno)
	_molla_r.hz = lerpf(2.9, 1.7, pieno)
	_molla_r.smorza = lerpf(0.60, 0.46, pieno)
	var k := lerpf(0.0011, 0.0024, pieno)
	var meta := Vector3(-_acc.x * k + dg.x * 0.006, -_acc.y * k * 0.7 - dg.y * 0.005 - 0.018 * pieno, -_acc.z * k)
	_molla.passo(meta.limit_length(0.07), dt)
	_molla_r.passo(Vector3(-dg.y * 0.022 + _acc.y * 0.002, dg.x * 0.030, dg.x * 0.035 - _acc.x * 0.006).limit_length(0.30), dt)
	# l'acqua nella tanica: un pendolo, la nave ci mette il suo rollio
	var nave := _rollio_nave()
	var o := _onda.passo(Vector3(-_acc.x * 0.034 + dg.x * 0.05 + nave.x, 0.0, _acc.z * 0.034 + nave.y).limit_length(0.384), dt)
	sciabordio = Vector2(o.x, o.z) * smoothstep(0.02, 0.2, pieno)


## Il rollio della nave (radianti), se c'è chi lo tiene (NaveViva della squadra atmosfera).
func _rollio_nave() -> Vector2:
	if player == null:
		return Vector2.ZERO
	var g := Basis(Vector3.UP, player.yaw).inverse() * Nave.giu
	return Vector2(g.x, g.z)


func _atterra(_s: StringName, _w: bool, velocita: float) -> void:
	_molla.colpo(Vector3(0.0, -minf(velocita, 9.0) * 0.045, 0.0))
	_onda.colpo(Vector3(randf_range(-1, 1), 0.0, 1.0) * minf(velocita, 9.0) * 0.12)


func _scegli_lancia(dt: float) -> void:
	if pack == null:
		return
	var agisce := pack.is_spraying or pack.is_sucking or pack.flow > 0.02 \
			or (player.input_enabled and (Input.is_action_pressed(&"spray") or Input.is_action_pressed(&"suck")))
	_fermo = 0.0 if agisce else _fermo + dt
	var s: int = Lancia.MIRA
	if _forza_lancia != Lancia.AUTO:
		s = _forza_lancia
	elif player.is_on_ladder():
		s = Lancia.APPESA
	elif guide[SINISTRA].occupa_davanti and not agisce:
		s = Lancia.UNA_MANO
	elif not lancia_a_riposo or agisce:
		s = Lancia.MIRA
	elif player.is_running() and player.is_on_floor() and _fermo > 0.35:
		s = Lancia.CORSA
	elif _fermo > tempo_riposo and AcquaDiLei.distanza_lei(player.global_position) > 9.0:
		s = Lancia.RIPOSO
	elif stato_lancia in [Lancia.RIPOSO, Lancia.CORSA, Lancia.UNA_MANO, Lancia.APPESA]:
		s = Lancia.RIPOSO if _fermo > 0.05 else Lancia.MIRA
	if s != stato_lancia:
		stato_lancia = s
		lancia_cambiata.emit(s)
	# in mira si va in 0,08 s, il resto è un gesto
	var vel := 1.0 / 0.07 if s == Lancia.MIRA and agisce else 1.0 / (0.42 if s != Lancia.APPESA else 0.55)
	for k in _peso:
		_peso[k] = move_toward(_peso[k], 1.0 if k == s else 0.0, dt * vel)


func _muovi_lancia(dt: float) -> void:
	if pack == null or pack.view_model == null:
		return
	var vm := pack.view_model
	if not pack.equipped:
		return
	var mira := Transform3D(vm.transform.basis.orthonormalized().scaled(Vector3.ONE * SCALA_LANCIA), vm.position * SCALA_LANCIA)
	var tot := 0.0
	var q := Quaternion.IDENTITY
	var g := Vector3.ZERO
	for k in _peso:
		var w: float = _peso[k]
		if k == Lancia.AUTO or w <= 0.0:
			continue
		w = w * w * (3.0 - 2.0 * w)
		var qk: Quaternion
		var gk: Vector3
		if k == Lancia.MIRA:
			qk = mira.basis.get_rotation_quaternion()
			gk = mira * IMPUGNATURA
		else:
			var r: Vector3 = POSTI[k][1]
			qk = Quaternion.from_euler(Vector3(deg_to_rad(r.x), deg_to_rad(r.y), deg_to_rad(r.z)))
			gk = POSTI[k][0]
			var b := player.get_step_bob()
			var corre := 2.2 if k == Lancia.CORSA else 1.0
			gk += Vector3(b.x * 0.020 * corre, b.y * 0.016 * corre + fiato() * 0.006, absf(b.x) * 0.010 * corre)
			qk = qk * Quaternion.from_euler(Vector3(b.y * 0.03, b.x * 0.035, b.x * 0.05) * corre)
			gk += _equip_giu()
		tot += w
		q = qk if tot == w else q.slerp(qk, w / tot)
		g = gk if tot == w else g.lerp(gk, w / tot)
	var fuori: float = 1.0 - _peso[Lancia.MIRA]
	var forza := lerpf(0.35, 1.0, fuori)
	g += _molla.x * forza
	var e := _molla_r.x * forza
	if tradisce:
		e += tradisce.scossa()
	q = q * Quaternion.from_euler(e + Vector3(0.0, 0.0, sciabordio.x * 0.07))
	if timore:
		g.y -= timore.cede()
		g += Vector3(-0.006, 0.008, 0.012) * timore.stretta * fuori
	var trema := tremore()
	if trema > 0.01:
		var t := Time.get_ticks_msec() * 0.001
		g += Vector3(sin(t * 56.5), sin(t * 61.0 + 1.3), 0.0) * 0.0016 * trema
	var bs := Basis(q).scaled(Vector3.ONE * SCALA_LANCIA)
	vm.transform = Transform3D(bs, g - bs * IMPUGNATURA)


## La mano nuda sul vetro della tanica (gesto 14, LanternaViva.coperta di meccaniche): il rosa passa nella carne e si vedono
## le ossa. Quando copre lei, la manica copre anche il segno: sei spento.
var _copre := false


func _copri_tanica() -> void:
	var l := LanternaViva.attuale
	var k := l.coperta if l and is_instance_valid(l) else 0.0
	var g := guide[SINISTRA]
	if k > 0.02 and not _copre and pack and pack.lance_rig and (g.libera() or strada._attaccata):
		var t := pack.lance_rig.get_node_or_null(^"Indicatore") as Node3D
		if t:
			_copre = true
			strada._attaccata = false
			var chi := t.get_instance_id()
			g.vai(func() -> Transform3D:
				var tubo := instance_from_id(chi) as Node3D
				if tubo == null or not tubo.is_inside_tree():
					return global_transform * braccia[SINISTRA].polso
				var asse := tubo.global_basis.y.normalized()
				var via := global_basis.z.normalized()        # verso chi guarda
				var lato := asse.cross(via).normalized()
				# il palmo sul vetro dalla parte degli occhi, le dita che girano attorno
				var b := base_mano((lato * 0.86 + asse * 0.42 - via * 0.12).normalized(), (via + lato * 0.05).normalized())
				return Transform3D(b, tubo.global_position - b * Vector3(0.0, -0.042, -0.078)), &"barra", LanternaViva.MANO_TEMPO)
			g.occupa_davanti = false
	elif _copre and k <= 0.02:
		_copre = false
		g.lascia(0.25)
	materiali[0].set_shader_parameter(&"carne", clampf(l._mostrata * 0.5, 0.0, 1.0) * k + 1.25 * k * clampf(l.litri / 8.0, 0.0, 1.0) * (0.35 + 0.65 * l.batte) * l._accesa if l and _copre else 0.0)
	if _copre:
		materiali[0].set_shader_parameter(&"carne_colore", Color(1.0, 0.13, 0.20))


## Quando si prende lo zaino la lancia sale dal basso anche nelle posizioni nuove.
func _equip_giu() -> Vector3:
	var t: float = pack.get(&"_equip_t") if pack else 1.0
	return Vector3(0.0, -0.40 * pow(1.0 - clampf(t, 0.0, 1.0), 3.0), 0.0)


## Dopo un po' che sei fermo la sinistra sale da sola: si guarda il polso, si chiude e si riapre.
func _ozia(dt: float) -> void:
	var g := guide[SINISTRA]
	if player == null:
		return
	var fermo := player.velocity.length() < 0.15 and player.is_on_floor() and _fermo > tempo_riposo and player.input_enabled \
			and _acc.length() < 2.0 and absf(_molla_r.v.length()) < 0.25
	if _ozio_fase < 0.0:
		_ozio = _ozio + dt if fermo and g.libera() else 0.0
		if _ozio > tempo_ozio:
			guarda_polso()
		return
	_ozio_fase += dt
	if not fermo and _ozio_fase < 4.6:
		_ozio_fase = 4.6
		g.lascia(0.35)
	if _ozio_fase > 1.7 and _ozio_fase - dt <= 1.7:
		g.posa(&"pugno")
		segno_lampo(0.45, 1.1)
	if _ozio_fase > 2.5 and _ozio_fase - dt <= 2.5:
		g.posa(&"difesa")
	if _ozio_fase > 3.0 and _ozio_fase - dt <= 3.0:
		g.vai(_davanti_polso(true), &"riposo", 0.9, true)
	if _ozio_fase > 4.6 and _ozio_fase - dt <= 4.6:
		g.lascia(0.8)
	if _ozio_fase > 5.6:
		_ozio_fase = -1.0
		_ozio = -20.0


## Le strette a vuoto del grilletto (*tk tk*): 0-1, si somma all'indice della posa «lancia».
var grilletto := 0.0


func stringi_grilletto() -> void:
	var tw := create_tween()
	tw.tween_property(self, ^"grilletto", 1.0, 0.07)
	tw.tween_property(self, ^"grilletto", 0.0, 0.13)
	suona(&"grilletto_vuoto", null, -6.0)


func guarda_polso() -> void:
	_ozio_fase = 0.0
	guide[SINISTRA].vai(_davanti_polso(false), &"difesa", 1.0, true)


func _davanti_polso(dorso: bool) -> Transform3D:
	# l'avambraccio attraversa lo schermo in basso a sinistra; prima si vede l'interno del polso, poi il dorso
	var dita_dir := Vector3(0.52, 0.52, -0.30).normalized()
	var su := Vector3(0.1, 0.25, 1.0) if dorso else Vector3(-0.25, 0.10, -1.0)
	return Transform3D(base_mano(dita_dir, su), Vector3(-0.135, -0.135, -0.36))


## La base della cornice della mano: dove vanno le dita e dove guarda il dorso.
static func base_mano(dita_dir: Vector3, dorso: Vector3) -> Basis:
	var z := -dita_dir.normalized()
	var x := dorso.cross(z).normalized()
	return Basis(x, z.cross(x).normalized(), z)
