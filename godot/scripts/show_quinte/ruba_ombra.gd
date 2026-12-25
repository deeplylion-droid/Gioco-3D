class_name RubaOmbra
extends RefCounted
## La prima volta che lei esce dalla fossa. Sei sul segno B, nella luce, al sicuro: e tutto tace. Il telo si gonfia accanto
## alla tua ombra, una mano larga come una porta preme da dietro, si accende il rosa, e la mano prende la tua ombra e se la
## porta via. Non te. La luce la segue, tu resti al buio, senza ombra. Il telo acceso è vuoto. Poi davanti al telo, nera
## contro la luce, lei si alza dall'acqua a guardarti: adesso cerca il resto. Non ti prende. Torna giù, e la tua ombra ricade
## al suo posto.
## È la regola di tutto il teatro, fatta vedere: telo vuoto, viene lei. La muove [OmbraEsca] (stato RUBATA), una volta sola.

const NOME := &"ombra_rubata"
const SILENZIO := 0.7
const GONFIA := 1.3
const ACCENDE := 3.1
const STRINGE := 3.9
const TIRA := 4.4
const VUOTO := 5.7
## Se lei non è ancora uscita entro tanto, la scena finisce lo stesso.
const LIMITE := 16.0
## Dove si ferma la luce, da te (m): sul telo, proprio dietro la testa di lei quando esce.
const LUCE_DOVE := Vector2(-5.5, 1.0)
const GUARDA := 2.0
## L'avviso, qui, è più corto: il telo vuoto lo sta già dicendo.
const AVVISO := 2.5

var _fatto := {}
var _via := 0.0
var _palmo: MeshInstance3D
var _sk: Skeleton3D
var _acceso := 0.0
var _su := -1.0
var _torna := -1.0
var _avviso := 3.5


func comincia(r: OmbraEsca) -> void:
	_fatto.clear()
	_via = 0.0
	_su = -1.0
	_torna = -1.0
	Regista.copione(NOME, true)
	r.lei.preme_voluto = 0.0
	_avviso = r.acqua.avviso
	r.acqua.avviso = AVVISO
	r.faro.accendi()


func _una(cosa: StringName) -> bool:
	if _fatto.has(cosa):
		return false
	_fatto[cosa] = true
	return true


## Un passo della scena; vero quando è finita (e si torna al segno B di sempre).
func passo(r: OmbraEsca, p: Player, t: float, delta: float) -> bool:
	var telo := r.teatro.telo
	var lei := r.lei
	# il petto della tua ombra sul telo: lì va la mano
	var petto := r._sul_telo_dal_faro(p.global_position + r.corpo.via + Vector3(0, 1.15 + r.corpo.solleva, 0))
	if t >= SILENZIO and _una(&"silenzio"):
		# (tace tutto tranne lei: la sua tela che si tende si deve sentire da sola)
		Audio.silenzio(TIRA - SILENZIO, -60.0, [&"Lei"])
		RegiaCamera.campo(NOME, -7.0, 2.6)
	if t >= GONFIA and _una(&"tende"):
		Audio.suona(&"lei_tela_tende", r.teatro.to_global(petto + Vector3(-1.4, 0.3, 0)))
	# il telo si gonfia, senza nessuna luce dietro: solo la stoffa che cresce verso di te
	if t < TIRA:
		var g := smoothstep(GONFIA, ACCENDE + 0.4, t)
		var tremito := 0.012 * sin(t * 21.0) * g
		var lato := petto + Vector3(-1.7 + 1.1 * smoothstep(ACCENDE, STRINGE, t), 0.35, 0)
		telo.premi(manona(r.teatro.to_global(lato), (0.62 + tremito) * g, 0.75) if g > 0.01 else [])
	if t >= ACCENDE - 0.1 and _una(&"accende"):
		lei.fondo = LeiOmbra.VICINA
		lei.vieni((petto.x - 3.0) / 3.0, 0.35)
		lei.anima("per_mano", 0.0)
	if t >= ACCENDE and t < VUOTO:
		lei.tocca(petto + Vector3(0.9 * (1.0 - smoothstep(ACCENDE, STRINGE, t)) - 0.25, 0.1, 0))
	if t >= TIRA and _torna < 0.0:
		if _una(&"tira"):
			telo.premi([])
			var lungo := Vector3(minf(petto.x + 8.0, 9.0), 0, 0)
			Audio.viaggia(&"lei_ombra_strappa", PackedVector3Array([r.teatro.to_global(petto), r.teatro.to_global(petto - lungo)]), lungo.x / 1.1)
			RegiaCamera.campo(NOME, 5.0, 0.35)
		# uno strappo: prima piano, poi via
		_via = minf(_via + delta / (VUOTO - TIRA), 1.0)
		var k := _via * _via
		r.corpo.via = Vector3(-9.5 * k, 0, 0)
		r.corpo.solleva = 0.55 * smoothstep(0.0, 0.35, _via)
	# la luce va dietro alla tua ombra, fino in mezzo al telo, e resta lì sul vuoto
	if _torna < 0.0:
		var luce := p.global_position + Vector3(minf(0.0, maxf(r.corpo.via.x, LUCE_DOVE.x)), LUCE_DOVE.y * smoothstep(TIRA, VUOTO + 0.8, t), 0)
		r.faro.punta(r._mira(luce))
	if t >= VUOTO:
		if _una(&"vuoto"):
			r.corpo.via = Vector3(-60, 0, 0)
			lei.vattene(0.35)
			Audio.silenzio(3.6, -60.0)
		if lei.presenza <= 0.01 and not _fatto.has(&"chiama") and r.acqua.chiama(r._davanti):
			_fatto[&"chiama"] = true
	if r.acqua.fase == AcquaDiLei.Fase.ESCE and _una(&"esce"):
		RegiaCamera.campo(NOME, -5.0, 1.6)
	_nel_palmo(r, p, delta)
	if r.acqua.fase == AcquaDiLei.Fase.SU:
		_su = maxf(_su, 0.0) + delta
		if _su >= GUARDA:
			r.acqua.manda_via(0.6)
	var giu := _su >= GUARDA and r.acqua.fase in [AcquaDiLei.Fase.SCENDE, AcquaDiLei.Fase.CALMA, AcquaDiLei.Fase.LONTANA]
	if _torna < 0.0 and (giu or t > LIMITE) and _una(&"torna"):
		_torna = 0.0
		lei.fondo = LeiOmbra.Z
		RegiaCamera.campo(NOME, 0.0, 1.5)
		r.faro.punta(r._mira(p.global_position), false)
	if _torna >= 0.0:
		_torna += delta
		# ricade dall'alto, come una cosa lasciata andare
		var h := 3.4 * (1.0 - pow(clampf((_torna - 0.7) / 0.55, 0.0, 1.0), 2.0))
		r.corpo.via = Vector3.ZERO
		r.corpo.solleva = h
		r.faro.punta(r._mira(p.global_position))
		# (nel suono il tocco è mezzo secondo dopo l'inizio)
		if _torna >= 0.75 and _una(&"cade"):
			Audio.suona(&"ombra_ricade", r.teatro.to_global(petto + Vector3(0, -1.0, 0)))
		if _torna >= 1.8:
			r.corpo.solleva = 0.0
			r.acqua.avviso = _avviso
			Regista.copione(NOME, false)
			Regista.fatto(NOME, 3)
			return true
	return false


## Quando si alza ce l'ha ancora in mano: nel palmo più alto, una brace rosa e la tua ombra che si dibatte.
func _nel_palmo(r: OmbraEsca, p: Player, delta: float) -> void:
	var fuori: bool = r.acqua.fase in [AcquaDiLei.Fase.ESCE, AcquaDiLei.Fase.SU]
	_acceso = move_toward(_acceso, 1.0 if fuori else 0.0, delta * 1.6)
	if _acceso <= 0.0 or r.acqua._lei == null or not is_instance_valid(r.acqua._lei):
		if _palmo:
			_palmo.visible = false
		return
	if _palmo == null:
		_palmo = MeshInstance3D.new()
		_palmo.name = "OmbraNelPalmo"
		var q := QuadMesh.new()
		q.size = Vector2(0.52, 0.52)
		_palmo.mesh = q
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/show_quinte/ombra_palmo.gdshader")
		_palmo.material_override = m
		_palmo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.add_child(_palmo)
	if _sk == null or not is_instance_valid(_sk):
		var l := r.acqua._lei.find_children("*", "Skeleton3D", true, false)
		_sk = l[0] as Skeleton3D if l.size() > 0 else null
	if _sk == null:
		return
	var meglio := Vector3(0, -INF, 0)
	for nome: String in ["mano.L", "mano.R"]:
		var i := _sk.find_bone(nome)
		var polso := _sk.global_transform * _sk.get_bone_global_pose(i).origin
		var braccio := _sk.global_transform * _sk.get_bone_global_pose(_sk.get_bone_parent(i)).origin
		var palmo := polso + (polso - braccio).normalized() * 0.13
		if palmo.y > meglio.y:
			meglio = palmo
	var occhi := p.get_eye_position()
	_palmo.visible = true
	_palmo.global_position = meglio + (occhi - meglio).normalized() * 0.12
	_palmo.look_at(occhi, Vector3.UP, true)
	(_palmo.material_override as ShaderMaterial).set_shader_parameter(&"acceso", _acceso)


## La mano da un metro e mezzo che preme la stoffa: il palmo, la gobba intorno e tre falangi per dito.
static func manona(p: Vector3, spinta: float, giro: float) -> Array:
	var out := [[p, 0.42, spinta], [p + Vector3(0, -0.15, 0), 1.05, spinta * 0.55]]
	for j in 5:
		var a := giro + deg_to_rad(-62.0 + j * 27.0)
		var corto := 0.74 if j == 0 else 1.0 - 0.07 * absf(j - 2.0)
		for k in 3:
			var l := (0.50 + 0.21 * k) * corto
			out.append([p + Vector3(sin(a) * l, cos(a) * l, 0.0), 0.235 - 0.03 * k, spinta * (0.86 + 0.09 * k)])
	return out


## Interrotta (la ripartenza, la zona che se ne va): tutto al suo posto.
func smetti(r: OmbraEsca) -> void:
	_acceso = 0.0
	if _palmo and is_instance_valid(_palmo):
		_palmo.visible = false
	r.corpo.via = Vector3.ZERO
	r.corpo.solleva = 0.0
	r.lei.fondo = LeiOmbra.Z
	r.acqua.avviso = _avviso
	RegiaCamera.campo(NOME, 0.0, 0.3)
	Regista.copione(NOME, false)
