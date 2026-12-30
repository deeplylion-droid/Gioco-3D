class_name FiumeAcqua
extends Node
## L'acqua del fiume lento che si legge (docs/visione/reparti/risalita_fiume.md, 3): tiene i materiali dei nastri e
## delle conche, i metri della corrente già integrati, la calma, i corpi che gonfiano il pelo, e i fari sommersi che si
## spengono quando qualcosa ci passa davanti.
## - Corrente: scorre e riflette. - Gonfia: [method corpo], una gobba liscia che viene verso di te: è lui.
## - Occhi che si chiudono: [method eclissi], i fari vicini a un punto si spengono: è lui, sotto.
## - Specchio: [member calma_voluta] = 1, le onde muoiono in due secondi: è lei.

const SHADER := preload("res://shaders/fiume/acqua_fiume.gdshader")
const N_CORPI := 4
## Le masse di serie: la ciambella e lui; gli altri due sono liberi.
enum Massa { CIAMBELLA, SQUALO, TERZO, QUARTO }

var fiume: FiumeLento
var calma := 0.0
var calma_voluta := 0.0
## Quanto ci mette a calmarsi e a rimuoversi (s).
var calma_in := 2.0
var materiali: Array[ShaderMaterial] = []
## I fari sommersi: [luce, disco, posizione globale xz, energia piena].
var fari: Array[Array] = []

var _metri := 0.0
var _v := 1.4
var _corpi: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
var _versi: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
var _eclissi := Vector3.INF
var _eclissi_raggio := 0.0
## Quanto valgono i fari sommersi: luce, vetro e chiarore nell'acqua insieme (a 1 schiarivano il fiume; 30 dicembre).
const FARI_PIENI := 0.5
var _forza_fari := FARI_PIENI
var _fari_voluti := FARI_PIENI
var _vicini: Array = []
var _t_fari := 0.0


static func materiale(lastra := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter(&"normal_a", load("res://addons/acqua/textures/water_normal_a.png"))
	m.set_shader_parameter(&"normal_b", load("res://addons/acqua/textures/water_normal_b.png"))
	m.set_shader_parameter(&"foam_tex", load("res://addons/acqua/textures/foam.png"))
	m.set_shader_parameter(&"lastra", lastra)
	m.set_shader_parameter(&"scorre", 0.12 if lastra else 1.0)
	return m


## Un corpo che gonfia il pelo in [param dove] (globale): raggio e altezza della gobba (m), verso, scia (0-1) e schiuma
## (0-1). Altezza e scia a 0 lo tolgono.
func corpo(chi: Massa, dove: Vector3, raggio: float, alto: float, verso := Vector3.ZERO, scia := 0.0, schiuma := 0.0) -> void:
	if absf(alto) < 0.0005 and scia < 0.005:
		_corpi[chi] = Vector4.ZERO
		return
	var d := Vector2(verso.x, verso.z).normalized()
	_corpi[chi] = Vector4(dove.x, dove.z, raggio, alto)
	_versi[chi] = Vector4(d.x, d.y, scia, schiuma)


## I fari a meno di [param raggio] m da [param dove] (globale) si spengono; INF: nessuno.
func eclissi(dove: Vector3, raggio := 1.6) -> void:
	_eclissi = dove
	_eclissi_raggio = raggio


## Tutti i fari sommersi a [param forza] (0-1, dove 1 è [constant FARI_PIENI]), piano.
func fari_a(forza: float) -> void:
	_fari_voluti = forza * FARI_PIENI


func aggiungi_faro(luce: Light3D, disco: MeshInstance3D) -> void:
	fari.append([luce, disco, luce.global_position, luce.light_energy, 1.0])


## Il sesto faro più vicino sfuma avvicinandosi alla distanza di quello che lo sostituirà: niente scatti.
func _bordo(i: int) -> float:
	var cam := get_viewport().get_camera_3d()
	if cam == null or _vicini.is_empty():
		return 0.0
	var ultimo := cam.global_position.distance_to(_vicini[-1][2])
	return clampf((ultimo - cam.global_position.distance_to(_vicini[i][2])) / 2.0, 0.0, 1.0)


func _process(delta: float) -> void:
	if materiali.is_empty():
		return
	var va := fiume.velocita_ciambella() if fiume and fiume.a_bordo() else 1.4
	if fiume and not fiume.corrente_accesa():
		va = 0.15
	_v = move_toward(_v, va if va > 0.05 or calma_voluta > 0.0 else 0.5, 1.5 * delta)
	calma = move_toward(calma, calma_voluta, delta / maxf(calma_in, 0.01))
	_metri += _v * (1.0 - calma * 0.97) * delta
	if fiume and fiume.a_bordo():
		var c := fiume.ciambella()
		var d := fiume.tratto.direzione(fiume.s)
		corpo(Massa.CIAMBELLA, c, 0.75, -0.02, d, clampf(va / 3.0, 0.0, 1.0) * 0.5 * (1.0 - calma), 0.15)
	else:
		corpo(Massa.CIAMBELLA, Vector3.ZERO, 0.0, 0.0)
	for m in materiali:
		m.set_shader_parameter(&"metri", _metri)
		m.set_shader_parameter(&"calma", calma)
		m.set_shader_parameter(&"corpi", _corpi)
		m.set_shader_parameter(&"versi", _versi)
	_t_fari -= delta
	if _t_fari <= 0.0 and get_viewport().get_camera_3d():
		_t_fari = 0.25
		var occhi := get_viewport().get_camera_3d().global_position
		_vicini = fari.duplicate()
		_vicini.sort_custom(func(a: Array, b: Array) -> bool: return (a[2] as Vector3).distance_squared_to(occhi) < (b[2] as Vector3).distance_squared_to(occhi))
		_vicini.resize(mini(6, _vicini.size()))
	var dati: Array[Vector4] = []
	for i in 6:
		var f: Array = _vicini[i] if i < _vicini.size() else []
		dati.append(Vector4(f[2].x, f[2].y, f[2].z, f[4] * _bordo(i)) if not f.is_empty() else Vector4.ZERO)
	for m in materiali:
		m.set_shader_parameter(&"fari", dati)
	_forza_fari = move_toward(_forza_fari, _fari_voluti, 1.2 * delta)
	for f in fari:
		if not is_instance_valid(f[0]):
			continue
		var k := _forza_fari
		if _eclissi != Vector3.INF:
			var q: Vector3 = f[2]
			if Vector2(q.x - _eclissi.x, q.z - _eclissi.z).length() < _eclissi_raggio:
				k = 0.04
		# si spegne di colpo, come un occhio, e si riapre piano
		f[4] = move_toward(f[4], k, delta * (9.0 if k < f[4] else 1.6))
		(f[0] as Light3D).light_energy = f[3] * f[4]
		var disco := f[1] as MeshInstance3D
		if disco:
			disco.set_instance_shader_parameter(&"forza", f[4])
