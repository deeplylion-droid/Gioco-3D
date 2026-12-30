class_name StazioneTunnel
extends Node3D
## LA STAZIONE (squadra tunnel, 0.8.0): la campana di vetro dove i bambini aspettavano il sottomarino. Sta al posto della prima
## galleria bassa (s 205): si entra carponi, la grata cala, e per un minuto non succede niente. Una lanterna appesa, una panca girata
## verso il mare, sul davanzale una barchetta di carta per ogni anno, tutte con la prua fuori. L'ultima, arancione, gira piano
## nella vasca: è l'unica cosa che si muove. Sul muro il quadro dell'appello (racconto): giri l'interruttore, torna la corrente
## per tre secondi, sette lucine rosse e una verde. Poi lei, dietro il vetro, col dito: sei testoline, una più grande, due occhi.
## La porta si apre. Quando ci metti un piede cancella te col pollice, la lanterna si spegne, e l'inseguimento riprende.
## Nel canale una paratia è calata fino in fondo: tu passi di qui, lei deve fare il giro da fuori.
##
## La luce (30 dicembre, com'era il gioco nella 0.6.1): una pozza sola sotto la lanterna, il resto è nero. Il freddo viene dal mare dietro il
## vetro e dalla nebbia viola del tunnel; il pavimento è bagnato, la parete è ruggine e colature, l'altra lampada è morta.
## Coordinate del tunnel (SalaSottomarino): il muro del quadro è il piano x = MX, il mare è verso -x.
## Indietro: StazioneTunnel.attiva = false (torna la galleria bassa della 0.7.0).

static var attiva := true
## Vero: il mio primo quadro (24 dicembre) al posto di quello di racconto ([QuadroAppello]).
static var quadro_mio := false

signal chiusa_dentro
signal appello
signal disegno_finito
signal cancellato

## La galleria che sostituisce, i suoi due checkpoint [s, ordine] e la paratia nel canale.
const GALLERIA_S := 205.0
const CP_DENTRO := 211.0
const CP_FUORI := 224.0
const PARATIA_S := 209.5
## Lei rientra nel canale di là dalla paratia, quando sei almeno a questa s.
const RIENTRA_S := 212.5
## Fin dove arriva lei davanti alla paratia (i tentacoli sono larghi).
const DAVANTI_PARATIA := 205.5
const RIPARTE_S := 224.0

const Y := -30.0
const MX := -1.0
const CZ := 60.5
const LUNGA := 6.4            # mezza lunghezza (z)
const FONDA := 6.8            # quanto entra nel mare (x)
const IMPOSTA := 2.4
const CIMA := 5.0
const PARAPETTO := 0.8
const MURO := 0.25
const ENTRA_Z := Vector2(64.97, 66.30)
const ESCE_Z := Vector2(54.70, 55.70)
const ENTRA_ALTA := 1.25
const ESCE_ALTA := 2.05
const VASCA := Vector2(-4.0, 60.5)
const VASCA_R := Vector2(0.95, 1.15)
const VASCA_ALTA := 0.5
const PANCA := Vector2(-6.45, 60.5)
const QUADRO := Vector3(-1.0, -28.42, 60.35)
## Il pannello di alghe dove lei disegna: da che angolo a che angolo, da che altezza a che altezza.
## (il riquadro fra la settima e l'ottava costola; lei sta nel riquadro accanto, verso l'uscita, e le si vede il viso)
const VETRO_DA := 2.103
const VETRO_A := 2.434
const VETRO_Y := Vector2(0.80, 2.36)
const LEI_A := 2.62

## Il silenzio (s): da quando cala la grata a quando lei può arrivare, e almeno tanto dopo le lucine.
const SILENZIO := 50.0
const DOPO_LUCI := 9.0
const LUCI := 3.0
const ARRIVA := 5.5
const DISEGNA := 13.0

var sala: SalaSottomarino
## &"fuori", &"grata", &"silenzio", &"luci", &"buio", &"arriva", &"disegna", &"guarda", &"cancella", &"aspetta", &"finita".
var fase: StringName = &"fuori"
var _t := 0.0
var _da_dentro := 0.0
var _u := 0.0
var _grata: Node3D
var _grata_cs: CollisionShape3D
var _porta: Node3D
var _porta_cs: CollisionShape3D
var _arancione: Node3D
var _lanterna: OmniLight3D
var _lanterna_vetro: StandardMaterial3D
var _rosse: StandardMaterial3D
var _verde: StandardMaterial3D
var _interruttore: Interactable
var _manopola: Node3D
var _alghe: ShaderMaterial
var _tratto := 0
var _alone: MeshInstance3D
var _luce_collo: OmniLight3D
var _plafoniera: MeshInstance3D
var _appello: QuadroAppello
## La porta stagna: dov'è e dove va (0 chiusa, 1 aperta).
var _porta_ora := 0.0
var _porta_meta := 0.0


static func usa(o: Dictionary) -> bool:
	return attiva and o["tipo"] == "galleria" and absf(float(o["s"]) - GALLERIA_S) < 0.1


## I passi della costruzione (uno per fotogramma, come quelli del tunnel).
func passi() -> Array:
	return [_guscio, _parete, _colli, _costole, _paratia, _mobili, _arredi, _barchette, _quadro, _vetro_disegno, _segnaposti]


# --- la forma ---------------------------------------------------------------------------------------------------------

## Il punto del vetro all'angolo [param a] (0: dalla parte dell'entrata, PI: dell'uscita), alto [param h] sul pavimento;
## [param fuori]: metri verso il mare.
static func bordo(a: float, h: float, fuori := 0.0) -> Vector3:
	return Vector3(MX - FONDA * sin(a), Y + h, CZ + LUNGA * cos(a)) + normale(a) * fuori


## La normale del vetro verso il mare.
static func normale(a: float) -> Vector3:
	return Vector3(-sin(a) / FONDA, 0.0, cos(a) / LUNGA).normalized()


## Il punto della cupola: [param a] come sopra, [param b] da 0 (imposta) a PI/2 (cima).
static func cupola(a: float, b: float, dentro := 0.0) -> Vector3:
	var c := cos(b)
	var n := normale(a) * c + Vector3.UP * sin(b)
	return Vector3(MX - FONDA * sin(a) * c, Y + IMPOSTA + (CIMA - IMPOSTA) * sin(b), CZ + LUNGA * cos(a) * c) - n.normalized() * dentro


## Quanto è alta la parete piana a [param z].
static func alta_a(z: float) -> float:
	var k := clampf(absf(z - CZ) / LUNGA, 0.0, 1.0)
	return IMPOSTA + (CIMA - IMPOSTA) * sqrt(1.0 - k * k)


## Vero se [param piedi] sono nella campana.
static func dentro(piedi: Vector3) -> bool:
	if piedi.x > MX or absf(piedi.y - Y) > 2.0:
		return false
	return pow((MX - piedi.x) / FONDA, 2.0) + pow((piedi.z - CZ) / LUNGA, 2.0) < 1.0


## Vero nel collo basso dell'entrata (lì si sta accovacciati per forza).
func nel_collo(piedi: Vector3) -> bool:
	return absf(piedi.y - Y) < 0.6 and piedi.z > ENTRA_Z.x - 0.2 and piedi.z < ENTRA_Z.y + 0.6 and piedi.x > MX - 0.15 \
			and piedi.x < sala.punto(GALLERIA_S - 0.7).x - sala.muro * 0.93 + 0.05


## La strada di chi ci passa: dalla bocca bassa alla bocca d'uscita (test, controllo di posizionamento).
static func strada() -> Array[Vector3]:
	return [Vector3(0.6, Y, 65.65), Vector3(-0.8, Y, 65.6), Vector3(-2.2, Y, 65.2), Vector3(-2.0, Y, 62.6), Vector3(-1.75, Y, 60.4),
			Vector3(-2.0, Y, 57.4), Vector3(-2.0, Y, 55.3), Vector3(-0.6, Y, 55.2), Vector3(2.6, Y, 55.2)]


func _st() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


func _mesh(st: SurfaceTool, nome: String, mat: Material, padre: Node3D = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = st.commit()
	mi.material_override = mat
	padre.add_child(mi)
	return mi


func _del_mare(st: SurfaceTool, nome: String, mat: String) -> void:
	var mi := _mesh(st, nome, MareFuori.materiale(mat))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.set_meta(&"voluto", "vetrata e guscio della stazione: architettura")


## La normale della cupola verso dentro.
static func _dentro(a: float, b: float) -> Vector3:
	return -(normale(a) * cos(b) + Vector3.UP * sin(b)).normalized()


## Un quadrilatero con le normali ai vertici (il vetro curvo senza scalini).
func _liscio(st: SurfaceTool, q: Array, nn: Array) -> void:
	for t: Array in [[0, 1, 2], [0, 2, 3]]:
		var c: Vector3 = ((q[t[1]] as Vector3) - q[t[0]]).cross((q[t[2]] as Vector3) - q[t[0]])
		if c.length_squared() < 1e-12:
			continue
		if c.dot(nn[t[0]]) > 0.0:
			t = [t[0], t[2], t[1]]
		for i: int in t:
			st.set_normal(nn[i])
			st.add_vertex(q[i])


## Il pavimento, il parapetto con la cimasa, il vetro, la cupola e la pancia vista da fuori.
func _guscio() -> void:
	var pav := _st()
	var mos := _st()
	var vet := _st()
	var gus := _st()
	var facce := PackedVector3Array()
	var n := 40
	var centro := Vector3(MX, Y, CZ)
	for i in n:
		var a := PI * i / n
		var b := PI * (i + 1) / n
		var fa := -normale((a + b) * 0.5)
		sala._tri(pav, [centro, bordo(a, 0.0), bordo(b, 0.0)], Vector3.UP)
		facce.append_array(PackedVector3Array([centro, bordo(a, 0.0), bordo(b, 0.0)]))
		var q := [bordo(a, 0.0), bordo(b, 0.0), bordo(b, PARAPETTO), bordo(a, PARAPETTO)]
		_liscio(mos, q, [-normale(a), -normale(b), -normale(b), -normale(a)])
		sala._facce_quad(facce, [bordo(a, 0.0), bordo(b, 0.0), bordo(b, IMPOSTA), bordo(a, IMPOSTA)])
		# il davanzale: largo 24 cm, spesso 5
		var d0 := [bordo(a, PARAPETTO, -0.24), bordo(b, PARAPETTO, -0.24), bordo(b, PARAPETTO, 0.16), bordo(a, PARAPETTO, 0.16)]
		sala._quad(pav, d0, Vector3.UP)
		sala._quad(pav, [d0[0], d0[1], d0[1] - Vector3.UP * 0.05, d0[0] - Vector3.UP * 0.05], fa)
		sala._quad(pav, [bordo(a, PARAPETTO - 0.05, -0.24), bordo(b, PARAPETTO - 0.05, -0.24), bordo(b, PARAPETTO - 0.05), bordo(a, PARAPETTO - 0.05)], Vector3.DOWN)
		sala._facce_quad(facce, d0)
		sala._facce_quad(facce, [d0[0], d0[1], d0[1] - Vector3.UP * 0.05, d0[0] - Vector3.UP * 0.05])
		_liscio(vet, [bordo(a, PARAPETTO), bordo(b, PARAPETTO), bordo(b, IMPOSTA), bordo(a, IMPOSTA)],
				[-normale(a), -normale(b), -normale(b), -normale(a)])
		for k in 8:
			var e := PI * 0.5 * k / 8.0
			var f := PI * 0.5 * (k + 1) / 8.0
			var qc := [cupola(a, e), cupola(b, e), cupola(b, f), cupola(a, f)]
			_liscio(vet, qc, [_dentro(a, e), _dentro(b, e), _dentro(b, f), _dentro(a, f)])
			sala._facce_quad(facce, qc)
		# da fuori: il parapetto e una pancia bassa
		sala._quad(gus, [bordo(a, -0.5, 0.16), bordo(b, -0.5, 0.16), bordo(b, PARAPETTO, 0.16), bordo(a, PARAPETTO, 0.16)], -fa)
		sala._tri(gus, [centro + Vector3.DOWN * 1.5, bordo(a, -0.5, 0.16), bordo(b, -0.5, 0.16)], Vector3.DOWN - fa * 0.3)
	# (due facce nelle ombre: la sua luce sta fuori, e da fuori il parapetto è una faccia sola girata di là)
	for mi: MeshInstance3D in [_mesh(pav, "struttura_pavimento", _mat_pavimento()), _mesh(mos, "struttura_mosaico", sala.mat_mosaico)]:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	_del_mare(vet, "struttura_vetro", "vetro")
	_del_mare(gus, "struttura_guscio", "guscio")
	sala._corpo(self, facce)


## La graniglia del tunnel, ma qui l'acqua ristagna: pozze larghe un metro, e fra una e l'altra è umido e scuro.
func _mat_pavimento() -> Material:
	var m := (sala.mat_graniglia as ShaderMaterial).duplicate() as ShaderMaterial
	m.resource_name = "graniglia_stazione"
	m.set_shader_parameter(&"albedo_tint", Color(0.80, 0.81, 0.80))
	m.set_shader_parameter(&"base_wetness", 0.50)
	m.set_shader_parameter(&"puddle_amount", 0.42)
	m.set_shader_parameter(&"puddle_scale", 0.34)
	return m


## Lamiera verniciata che ha bevuto per trent'anni: ruggine dai giunti, colature, e in basso le righe dove si è fermato il mare.
static func _mat_parete() -> Material:
	return Superfici.materiale("vernice", "tunnel", {"tinta": Color(0.270, 0.310, 0.295), "lucido": -0.20, "pannelli": true, "usura": 0.016,
			"ferro_sparso": 0.70, "tinta_ferro": Color(0.42, 0.190, 0.090), "forza_acqua": 1.7, "marea": Vector4(Y + 0.62, Y + 0.38, Y + 1.10, -1000.0)})


static func _mat_ferro() -> Material:
	return Superfici.materiale("vernice", "tunnel", {"tinta": Color(0.10, 0.17, 0.17), "lucido": -0.06, "usura": 0.0, "metri": 1.2})


static func _mat_ottone() -> Material:
	return Superfici.materiale("ottone", "tunnel")


## La parete piana (il muro del quadro), con le due aperture, spessa MURO: dentro ci scorrono la grata e la porta.
func _parete() -> void:
	var st := _st()
	var gus := _st()
	var facce := PackedVector3Array()
	var zz: Array[float] = [ENTRA_Z.x, ENTRA_Z.y, ESCE_Z.x, ESCE_Z.y]
	for i in 33:
		zz.append(CZ - LUNGA * cos(PI * i / 32.0))
	zz.sort()
	for i in zz.size() - 1:
		var a := zz[i]
		var b := zz[i + 1]
		if b - a < 0.001:
			continue
		var m := (a + b) * 0.5
		var sotto := 0.0
		if m > ENTRA_Z.x and m < ENTRA_Z.y:
			sotto = ENTRA_ALTA
		elif m > ESCE_Z.x and m < ESCE_Z.y:
			sotto = ESCE_ALTA
		for f in [[MX, st, Vector3.LEFT], [MX + MURO, gus, Vector3.RIGHT]]:
			var q := [Vector3(f[0], Y + sotto, a), Vector3(f[0], Y + sotto, b), Vector3(f[0], Y + alta_a(b), b), Vector3(f[0], Y + alta_a(a), a)]
			sala._quad(f[1], q, f[2])
			if f[1] == st:
				sala._facce_quad(facce, q)
	_mesh(st, "struttura_parete", _mat_parete()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	_del_mare(gus, "struttura_guscio_parete", "guscio")
	sala._corpo(self, facce)
	_lampada_morta()


## La lampada a gabbia fra il quadro e l'uscita: morta da anni, ma è ancora lì. Lo stesso modello di quelle del tunnel.
func _lampada_morta() -> void:
	var l := (load(SalaSottomarino.LAMPADA_GABBIA) as PackedScene).instantiate() as Node3D
	l.name = "LampadaMorta"
	add_child(l)
	l.position = Vector3(MX - 0.02, Y + 2.55, 57.45)
	l.look_at(l.global_position + global_basis * Vector3.LEFT * 2.0, Vector3.UP)
	l.rotate_object_local(Vector3.UP, PI)
	sala._a_filo_del_muro(l, global_basis * Vector3.LEFT)
	var g := l.find_child("globo", true, false) as MeshInstance3D
	if g:
		g.material_override = sala._mat("globo_morto", Color(0.10, 0.10, 0.09), 0.35)


## I due colli dal muro del tunnel alla campana: quello basso dell'entrata, quello in piedi dell'uscita.
func _colli() -> void:
	var mos := _st()
	var pav := _st()
	var gus := _st()
	var facce := PackedVector3Array()
	for c in [[203.6, 205.0, ENTRA_Z.y, ENTRA_Z.x, ENTRA_ALTA], [217.0, 218.4, ESCE_Z.y, ESCE_Z.x, ESCE_ALTA]]:
		var a := sala._al(sala.punto(c[0]), sala.destra(c[0]), Vector2(-sala.muro, Y))
		var b := sala._al(sala.punto(c[1]), sala.destra(c[1]), Vector2(-sala.muro, Y))
		var a1 := Vector3(MX, Y, c[2])
		var b1 := Vector3(MX, Y, c[3])
		var su := Vector3.UP * float(c[4])
		var pezzi := [[[a, b, b1, a1], pav, Vector3.UP], [[a + su, b + su, b1 + su, a1 + su], mos, Vector3.DOWN],
				[[a, a1, a1 + su, a + su], mos, Vector3.FORWARD], [[b, b1, b1 + su, b + su], mos, Vector3.BACK]]
		for z in pezzi:
			sala._quad(z[1], z[0], z[2])
			sala._facce_quad(facce, z[0])
		# da fuori
		var o := Vector3.UP * 0.12
		var za := Vector3.BACK * 0.12
		sala._quad(gus, [a + su + o + za, b + su + o - za, b1 + su + o - za, a1 + su + o + za], Vector3.UP)
		sala._quad(gus, [a - o * 3.0 + za, a1 - o * 3.0 + za, a1 + su + o + za, a + su + o + za], Vector3.BACK)
		sala._quad(gus, [b - o * 3.0 - za, b1 - o * 3.0 - za, b1 + su + o - za, b + su + o - za], Vector3.FORWARD)
		sala._quad(gus, [a - o * 3.0 + za, b - o * 3.0 - za, b1 - o * 3.0 - za, a1 - o * 3.0 + za], Vector3.DOWN)
	_mesh(mos, "struttura_colli", sala.mat_mosaico)
	_mesh(pav, "struttura_colli_pavimento", _mat_pavimento())
	_del_mare(gus, "struttura_guscio_colli", "guscio")
	sala._corpo(self, facce)
	# una plafoniera a filo del soffitto in fondo al collo: da fuori la bocca bassa è accesa da dietro. Muore con la grata.
	_plafoniera = MeshInstance3D.new()
	_plafoniera.name = "PlafonieraCollo"
	var pm := BoxMesh.new()
	pm.size = Vector3(0.22, 0.04, 0.7)
	_plafoniera.mesh = pm
	_plafoniera.material_override = sala._mat_plafoniera()
	add_child(_plafoniera)
	_plafoniera.position = Vector3(-0.42, Y + ENTRA_ALTA - 0.02, 65.63)
	_luce_collo = OmniLight3D.new()
	_luce_collo.name = "LuceCollo"
	_luce_collo.light_color = Color(1.0, 0.80, 0.55)
	_luce_collo.light_energy = 1.2
	_luce_collo.omni_range = 3.5
	_luce_collo.set_meta(&"risveglio_ignora", true)
	_luce_collo.shadow_enabled = false
	_luce_collo.light_volumetric_fog_energy = 0.25
	add_child(_luce_collo)
	_luce_collo.position = Vector3(-0.42, Y + ENTRA_ALTA - 0.22, 65.63)


func _collo_acceso(si: bool) -> void:
	_luce_collo.visible = si
	_plafoniera.material_override = sala._mat_plafoniera() if si else sala._mat("globo_morto", Color(0.10, 0.10, 0.09), 0.35)


## Dieci costole dal davanzale alla cima, l'anello all'imposta, la cornice delle due aperture e i tiranti fino alla chiglia.
func _costole() -> void:
	var st := _st()
	for i in 10:
		var a := clampf(PI * i / 9.0, 0.012, PI - 0.012)
		var tg := Vector3(-FONDA * cos(a), 0.0, -LUNGA * sin(a)).normalized()
		var giro: Array = [[bordo(a, PARAPETTO), -normale(a)], [bordo(a, IMPOSTA), -normale(a)]]
		for k in range(1, 9):
			var b := PI * 0.5 * k / 8.0
			giro.append([cupola(a, b), -(normale(a) * cos(b) + Vector3.UP * sin(b))])
		for k in giro.size() - 1:
			var p0: Vector3 = giro[k][0]
			var p1: Vector3 = giro[k + 1][0]
			var n0: Vector3 = giro[k][1]
			var n1: Vector3 = giro[k + 1][1]
			var l := tg * 0.055
			sala._quad(st, [p0 + n0 * 0.08 - l, p0 + n0 * 0.08 + l, p1 + n1 * 0.08 + l, p1 + n1 * 0.08 - l], n0 + n1)
			for v: float in [-1.0, 1.0]:
				sala._quad(st, [p0 + l * v, p0 + n0 * 0.08 + l * v, p1 + n1 * 0.08 + l * v, p1 + l * v], tg * v)
	for i in 40:
		var a := PI * i / 40.0
		var b := PI * (i + 1) / 40.0
		for h in [[IMPOSTA - 0.05, IMPOSTA + 0.05]]:
			sala._quad(st, [bordo(a, h[0], -0.07), bordo(b, h[0], -0.07), bordo(b, h[1], -0.07), bordo(a, h[1], -0.07)], -normale(a))
			sala._quad(st, [bordo(a, h[1], -0.07), bordo(b, h[1], -0.07), bordo(b, h[1], 0.0), bordo(a, h[1], 0.0)], Vector3.UP)
			sala._quad(st, [bordo(a, h[0], -0.07), bordo(b, h[0], -0.07), bordo(b, h[0], 0.0), bordo(a, h[0], 0.0)], Vector3.DOWN)
	# le cornici delle aperture: un ferro largo 9 cm, che sporge 3
	var facce := PackedVector3Array()
	for c in [[ENTRA_Z, ENTRA_ALTA], [ESCE_Z, ESCE_ALTA]]:
		var z: Vector2 = c[0]
		var h: float = c[1]
		for zc: float in [z.x - 0.045, z.y + 0.045]:
			sala._scatola(st, facce, Vector3(MX - 0.015, Y + h * 0.5, zc), Vector3.RIGHT, Vector3.BACK, Vector3(0.03, h, 0.09))
		sala._scatola(st, facce, Vector3(MX - 0.015, Y + h + 0.045, (z.x + z.y) * 0.5), Vector3.RIGHT, Vector3.BACK, Vector3(0.03, 0.09, z.y - z.x + 0.18))
	_mesh(st, "struttura_costole", _mat_ferro())
	# i tiranti: dalla corona in cima alla chiglia (la campana è appesa come il tunnel)
	var ti := _st()
	for a: float in [0.7, PI * 0.5, PI - 0.7]:
		var p := cupola(a, 0.95, -0.02)
		var su := Vector3(p.x, MareFuori.quota_scafo(p.x) + 0.3, p.z)
		sala.mare._tubo(ti, p, su, 0.10, 8)
		sala.mare._tubo(ti, p - Vector3.UP * 0.05, p + Vector3.UP * 0.35, 0.2, 8)
	_del_mare(ti, "struttura_tiranti", "ferro")


## La paratia di sicurezza calata nel canale fino in fondo, da muro a muro: lamiera, nervature, la tenuta di gomma.
func _paratia() -> void:
	var st := _st()
	var facce := PackedVector3Array()
	var s := PARATIA_S
	var p := sala.punto(s)
	var r := sala.destra(s)
	var d := sala.direzione(s)
	var f := sala.fondo_a(s)
	var giro: Array[Vector2] = [Vector2(-sala.muro, f), Vector2(-sala.muro, sala.imposta)]
	for k in range(1, 12):
		var a := PI * k / 12.0
		giro.append(Vector2(-cos(a) * sala.muro, sala.imposta + sin(a) * (sala.chiave - sala.imposta)))
	giro.append_array([Vector2(sala.muro, sala.imposta), Vector2(sala.muro, f)])
	var c := Vector2(0.0, -27.5)
	for v: float in [-1.0, 1.0]:
		for i in giro.size():
			var t := [sala._al(p + d * 0.09 * v, r, c), sala._al(p + d * 0.09 * v, r, giro[i]), sala._al(p + d * 0.09 * v, r, giro[(i + 1) % giro.size()])]
			sala._tri(st, t, d * v)
			facce.append_array(PackedVector3Array(t))
	for y: float in [-29.7, -28.2, -26.7, -25.2]:
		var mezza := sala.muro - 0.02 if y < sala.imposta else sala.muro * sqrt(1.0 - pow((y - sala.imposta) / (sala.chiave - sala.imposta), 2.0)) - 0.12
		sala._scatola(st, facce, sala._al(p, r, Vector2(0, y)), r, d, Vector3(mezza * 2.0, 0.14, 0.34))
	for x: float in [-3.2, 0.0, 3.2]:
		sala._scatola(st, facce, sala._al(p, r, Vector2(x, (f - 24.2) * 0.5)), r, d, Vector3(0.14, -24.2 - f, 0.30))
	_mesh(st, "struttura_paratia", _mat_parete())
	sala._corpo(self, facce)


## La grata dell'entrata (su, nello spessore del muro) e la porta stagna dell'uscita (scorre di lato, nel muro).
func _mobili() -> void:
	_grata = Node3D.new()
	_grata.name = "GrataStazione"
	add_child(_grata)
	var st := _st()
	var x := MX + MURO * 0.5
	var z0 := ENTRA_Z.x + 0.01
	var z1 := ENTRA_Z.y - 0.01
	var f := PackedVector3Array()
	for i in 9:
		sala._scatola(st, f, Vector3(x, Y + ENTRA_ALTA * 0.5, lerpf(z0 + 0.02, z1 - 0.02, i / 8.0)), Vector3.RIGHT, Vector3.BACK, Vector3(0.03, ENTRA_ALTA, 0.03))
	for h: float in [0.03, 0.62, ENTRA_ALTA - 0.03]:
		sala._scatola(st, f, Vector3(x, Y + h, (z0 + z1) * 0.5), Vector3.RIGHT, Vector3.BACK, Vector3(0.05, 0.05, z1 - z0))
	_mesh(st, "Sbarre", sala._mat_ferro(), _grata)
	_grata_cs = _scatola_corpo(_grata, Vector3(x, Y + ENTRA_ALTA * 0.5, (z0 + z1) * 0.5), Vector3(0.08, ENTRA_ALTA, z1 - z0))
	_porta = Node3D.new()
	_porta.name = "PortaStazione"
	add_child(_porta)
	st = _st()
	var mz := (ESCE_Z.x + ESCE_Z.y) * 0.5
	sala._scatola(st, f, Vector3(x, Y + ESCE_ALTA * 0.5, mz), Vector3.RIGHT, Vector3.BACK, Vector3(0.09, ESCE_ALTA, ESCE_Z.y - ESCE_Z.x))
	for h: float in [0.35, 1.02, 1.70]:
		sala._scatola(st, f, Vector3(x - 0.055, Y + h, mz), Vector3.RIGHT, Vector3.BACK, Vector3(0.03, 0.08, 0.96))
	_mesh(st, "Anta", Superfici.materiale("vernice", "tunnel", {"tinta": Color(0.42, 0.33, 0.10), "lucido": -0.03, "usura": 0.01}), _porta)
	_porta_cs = _scatola_corpo(_porta, Vector3(x, Y + ESCE_ALTA * 0.5, mz), Vector3(0.12, ESCE_ALTA, ESCE_Z.y - ESCE_Z.x))
	_metti_grata(0.0)
	_metti_porta(0.0)


func _scatola_corpo(padre: Node3D, dove: Vector3, misure: Vector3) -> CollisionShape3D:
	var c := AnimatableBody3D.new()
	c.sync_to_physics = false
	c.collision_layer = Layers.WORLD
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = misure
	cs.shape = b
	c.add_child(cs)
	padre.add_child(c)
	c.position = dove
	return cs


## 0: su, nel muro. 1: giù.
func _metti_grata(k: float) -> void:
	_grata.position.y = (1.0 - k) * (ENTRA_ALTA + 0.02)
	_grata_cs.disabled = k < 0.6


## 0: chiusa. 1: aperta (nel muro, verso il quadro).
func _metti_porta(k: float) -> void:
	_porta.position.z = k * (ESCE_Z.y - ESCE_Z.x - 0.02)


## La vasca tonda d'acqua ferma, la panca girata verso il mare, la lanterna, le ventisei scatolette lavate col cucchiaino.
func _arredi() -> void:
	var st := _st()
	var facce := PackedVector3Array()
	var c := Vector3(VASCA.x, Y, VASCA.y)
	for i in 32:
		var a := Vector3(cos(TAU * i / 32.0), 0, sin(TAU * i / 32.0))
		var b := Vector3(cos(TAU * (i + 1) / 32.0), 0, sin(TAU * (i + 1) / 32.0))
		var h := Vector3.UP * VASCA_ALTA
		var ri := VASCA_R.x
		var re := VASCA_R.y
		sala._quad(st, [c + a * re, c + b * re, c + b * re + h, c + a * re + h], a + b)
		sala._quad(st, [c + a * ri, c + b * ri, c + b * ri + h, c + a * ri + h], -a - b)
		sala._quad(st, [c + a * ri + h, c + b * ri + h, c + b * re + h, c + a * re + h], Vector3.UP)
		sala._facce_quad(facce, [c + a * re, c + b * re, c + b * re + h * 2.6, c + a * re + h * 2.6])
		sala._facce_quad(facce, [c + a * ri + h, c + b * ri + h, c + b * re + h, c + a * re + h])
	_mesh(st, "VascaFerma", sala.mat_mosaico)
	sala._corpo(self, facce)
	var acqua := MeshInstance3D.new()
	acqua.name = "AcquaFerma"
	var disco := CylinderMesh.new()
	disco.top_radius = VASCA_R.x + 0.005
	disco.bottom_radius = VASCA_R.x + 0.005
	disco.height = 0.30
	disco.radial_segments = 32
	acqua.mesh = disco
	var ma := StandardMaterial3D.new()
	ma.resource_name = "acqua_ferma_stazione"
	ma.albedo_color = Color(0.004, 0.010, 0.012)
	ma.roughness = 0.04
	ma.metallic_specular = 0.6
	acqua.material_override = ma
	add_child(acqua)
	acqua.position = c + Vector3.UP * (VASCA_ALTA - 0.24)
	# la panca
	var legno := _st()
	var ferro := _st()
	facce = PackedVector3Array()
	var p := Vector3(PANCA.x, Y, PANCA.y)
	for k in 3:
		sala._scatola(legno, facce, p + Vector3((k - 1) * 0.125, 0.4375, 0), Vector3.RIGHT, Vector3.BACK, Vector3(0.115, 0.035, 1.8))
	for z: float in [-0.7, 0.7]:
		sala._scatola(ferro, facce, p + Vector3(0, 0.40, z), Vector3.RIGHT, Vector3.BACK, Vector3(0.36, 0.04, 0.05))
		for x: float in [-0.15, 0.15]:
			sala._scatola(ferro, facce, p + Vector3(x, 0.19, z), Vector3.RIGHT, Vector3.BACK, Vector3(0.04, 0.38, 0.05))
	_mesh(legno, "Panca", Superfici.materiale("legno", "tunnel", {"tinta": Color(0.24, 0.17, 0.12), "lucido": 0.1}))
	_mesh(ferro, "PancaFerri", sala._mat_ferro())
	sala._corpo(self, facce)
	_fai_lanterna(c + Vector3.UP * LANTERNA_Y)
	# le scatolette, impilate in quattro torri dritte accanto alla panca, e il cucchiaino sopra
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var lat := CylinderMesh.new()
	lat.top_radius = 0.042
	lat.bottom_radius = 0.042
	lat.height = 0.034
	lat.radial_segments = 20
	lat.rings = 1
	mm.mesh = lat
	var tr: Array[Transform3D] = []
	var torri := [7, 7, 6, 6]
	for t in 4:
		for k in int(torri[t]):
			tr.append(Transform3D(Basis(Vector3.UP, k * 1.3), p + Vector3(-0.05 + 0.088 * (t % 2), 0.017 + 0.034 * k, -1.08 - 0.088 * (t / 2))))
	mm.instance_count = tr.size()
	for i in tr.size():
		mm.set_instance_transform(i, tr[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "Scatolette"
	mi.multimesh = mm
	mi.material_override = Superfici.materiale("zinco", "tunnel")
	mi.set_meta(&"trasformazioni", tr)
	add_child(mi)
	var cu := _st()
	var y := 0.034 * 7 + 0.004
	var niente := PackedVector3Array()
	sala._scatola(cu, niente, p + Vector3(-0.006, y, -1.08), Vector3(1, 0, 0.25), Vector3(-0.25, 0, 1), Vector3(0.085, 0.004, 0.007))
	sala._scatola(cu, niente, p + Vector3(0.045, y, -1.067), Vector3(1, 0, 0.25), Vector3(-0.25, 0, 1), Vector3(0.026, 0.006, 0.018))
	_mesh(cu, "Cucchiaino", Superfici.materiale("zinco", "tunnel"))


## La quota del vetro della cupola sopra [param q].
static func _soffitto(q: Vector3) -> float:
	# (sui vetri veri, che sono piani fra una costola e l'altra, non sulla cupola ideale)
	for i in 40:
		for k in 8:
			var p := [cupola(PI * i / 40.0, PI * k / 16.0), cupola(PI * (i + 1) / 40.0, PI * k / 16.0),
					cupola(PI * (i + 1) / 40.0, PI * (k + 1) / 16.0), cupola(PI * i / 40.0, PI * (k + 1) / 16.0)]
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				var h: Variant = Geometry3D.ray_intersects_triangle(q, Vector3.UP, p[t[0]], p[t[1]], p[t[2]])
				if h != null:
					return (h as Vector3).y
	return Y + CIMA


func _fai_lanterna(dove: Vector3) -> void:
	var n := Node3D.new()
	n.name = "LanternaStazione"
	add_child(n)
	n.position = dove
	var ferro := sala._mat_ferro()
	_lanterna_vetro = StandardMaterial3D.new()
	_lanterna_vetro.resource_name = "vetro_lanterna_stazione"
	_lanterna_vetro.albedo_color = Color(0.3, 0.2, 0.1)
	_lanterna_vetro.emission_enabled = true
	_lanterna_vetro.emission = Color(1.0, 0.62, 0.22)
	_lanterna_vetro.emission_energy_multiplier = ACCESA
	for p: Array in [[0.075, 0.04, 0.02, ferro], [0.055, 0.14, 0.11, _lanterna_vetro], [0.070, 0.03, 0.195, ferro], [0.026, 0.04, 0.23, ferro]]:
		var c := CylinderMesh.new()
		c.bottom_radius = p[0]
		c.top_radius = float(p[0]) * (0.86 if p[3] == _lanterna_vetro else 0.8)
		c.height = p[1]
		c.radial_segments = 20
		var m := MeshInstance3D.new()
		m.mesh = c
		m.position.y = p[2]
		m.material_override = p[3]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(m)
	_lanterna = OmniLight3D.new()
	_lanterna.name = "Luce"
	_lanterna.light_color = Color(1.0, 0.70, 0.36)
	_lanterna.light_energy = LUCE
	_lanterna.omni_range = 7.0
	_lanterna.omni_attenuation = 1.5
	_lanterna.shadow_enabled = true
	_lanterna.set_meta(&"risveglio_ignora", true)
	n.add_child(_lanterna)
	_lanterna.position.y = 0.11
	var mare := OmniLight3D.new()
	mare.name = "LuceMare"
	mare.light_color = Color(0.28, 0.50, 0.95)
	mare.light_energy = MARE
	mare.omni_range = 8.0
	mare.omni_attenuation = 1.1
	mare.light_specular = 0.7
	mare.light_volumetric_fog_energy = 0.4
	mare.set_meta(&"risveglio_ignora", true)
	add_child(mare)
	mare.position = Vector3(MX - FONDA - 0.5, Y + 2.7, CZ - 1.0)
	# la polvere nella pozza di luce: fuori di lì non si vede, perché non c'è niente che la accenda
	var pv := Pulviscolo.new()
	pv.name = "Pulviscolo"
	pv.volume = Vector3(3.6, 2.4, 3.6)
	pv.densita = 1.6
	n.add_child(pv)
	pv.position.y = -0.4
	# da fuori, dal mare, un alone caldo: la campana si vede da lontano, dal vetro prima (dentro non c'è)
	var ma := StandardMaterial3D.new()
	ma.resource_name = "alone_stazione"
	ma.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ma.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ma.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ma.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	ma.disable_fog = true
	ma.albedo_color = Color(0.13, 0.075, 0.028)
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.28), Color(1, 1, 1, 0)])
	g.offsets = PackedFloat32Array([0.0, 0.28, 1.0])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 128
	gt.height = 128
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	ma.albedo_texture = gt
	var quad := QuadMesh.new()
	quad.size = Vector2(9.0, 6.0)
	_alone = MeshInstance3D.new()
	_alone.name = "alone_acqua"
	_alone.mesh = quad
	_alone.material_override = ma
	_alone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_alone.set_meta(&"voluto", "l'alone della lanterna visto dal mare: solo luce")
	n.add_child(_alone)
	# il manico e la catena, fino al vertice della cupola lì sopra
	var st := _st()
	var su := _soffitto(dove) - dove.y
	var y := 0.235
	sala.mare._tubo(st, Vector3(0, y, 0), Vector3(0, y + 0.10, 0), 0.006, 6)
	y += 0.09
	for k in int((su - y) / 0.05) + 1:
		var a := Vector3(0, minf(y + 0.05 * k, su - 0.055), 0)
		var x := Vector3(0.011, 0, 0) if k % 2 == 0 else Vector3(0, 0, 0.011)
		sala.mare._tubo(st, a + x, a + x + Vector3.UP * 0.06, 0.004, 4)
		sala.mare._tubo(st, a - x, a - x + Vector3.UP * 0.06, 0.004, 4)
	sala.mare._tubo(st, Vector3(0, su - 0.06, 0), Vector3(0, su + 0.02, 0), 0.05, 10)
	_mesh(st, "Catena", ferro, n)


## Quanto accende la lanterna: si vede il 40%, come tutte le bianco-calde. Fa una pozza sotto di sé e basta.
const LUCE := 5.6
## Il mare di notte, dietro il vetro in fondo: l'unica luce fredda. Non arriva alla parete del quadro.
const MARE := 1.6
const ACCESA := 1.15
## Appesa sopra la vasca con la sua catena, col fondo a tanto dal pavimento (lì sotto non ci si passa).
const LANTERNA_Y := 1.72


## Una barchetta di carta per ogni anno (racconto: NottiVere), sul davanzale, la prua al mare: dalla più vecchia, ingiallita e
## storta, alla più nuova. L'ultima è arancione, e galleggia nella vasca.
func _barchette() -> void:
	const FLOTTA := preload("res://scripts/racconto/sala/flotta.gd")
	var anni := clampi(NottiVere.anni(), 2, 60)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = FLOTTA.barchetta(0.215)
	var caso := RandomNumberGenerator.new()
	caso.seed = 29
	var tr: Array[Transform3D] = []
	var col: Array[Color] = []
	var n := anni - 1
	for i in n:
		var k := float(i) / maxf(n - 1, 1.0)
		var a := lerpf(0.30, PI - 0.30, k)
		var vecchia := 1.0 - k
		var b := Basis.looking_at(normale(a).rotated(Vector3.UP, caso.randfn(0.0, 0.05 + 0.12 * vecchia)), Vector3.UP)
		# (la carta vecchia si siede: più bassa e più larga)
		b = b * Basis.from_scale(Vector3(1.0 + 0.25 * vecchia, 1.0 - 0.38 * vecchia, 1.0))
		tr.append(Transform3D(b, bordo(a, PARAPETTO, -0.125)))
		col.append(Color(0.93, 0.92, 0.86).lerp(Color(0.62, 0.47, 0.27), pow(vecchia, 0.8)))
	mm.instance_count = n
	for i in n:
		mm.set_instance_transform(i, tr[i])
		mm.set_instance_color(i, col[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "Barchette"
	mi.multimesh = mm
	var carta: StandardMaterial3D = FLOTTA._carta(Color.WHITE)
	carta.backlight = Color(0.30, 0.27, 0.20)
	carta.vertex_color_use_as_albedo = true
	carta.vertex_color_is_srgb = true
	carta.resource_name = "carta_barchette_stazione"
	mi.material_override = carta
	mi.set_meta(&"trasformazioni", tr)
	add_child(mi)
	_arancione = Node3D.new()
	_arancione.name = "BarchettaArancione"
	add_child(_arancione)
	var m := MeshInstance3D.new()
	m.name = "acqua_barchetta"
	m.mesh = mm.mesh
	# (gira sempre: con l'ombra farebbe rifare quella della lanterna a ogni fotogramma, e sull'acqua nera non se ne vede)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.material_override = FLOTTA._carta(Color(0.95, 0.33, 0.05))
	m.position.y = -0.012
	_arancione.add_child(m)
	_galleggia()


## L'unica cosa che si muove: gira piano nella vasca, e non arriva mai al bordo.
func _galleggia() -> void:
	if _arancione == null:
		return
	var t := _u * 0.075
	var r := 0.46 + 0.10 * sin(_u * 0.031)
	_arancione.position = Vector3(VASCA.x + cos(t) * r, Y + VASCA_ALTA - 0.09, VASCA.y + sin(t) * r)
	_arancione.rotation = Vector3(0.018 * sin(_u * 0.7), -t + 0.5 * sin(_u * 0.053), 0.022 * sin(_u * 0.9 + 1.0))


## Il quadro dell'appello (racconto, 11): la scialuppa dipinta, gli otto contrassegni, otto lucine e l'interruttore.
func _quadro() -> void:
	_rosse = _lucina("lucina_rossa", Color(1.0, 0.05, 0.02))
	_verde = _lucina("lucina_verde", Color(0.06, 1.0, 0.24))
	if not quadro_mio:
		_quadro_di_racconto()
		return
	var n := Node3D.new()
	n.name = "QuadroAppello"
	add_child(n)
	n.position = QUADRO
	n.rotation.y = -PI * 0.5            # (+Z guarda dentro la stazione)
	var niente := PackedVector3Array()
	var st := _st()
	sala._scatola(st, niente, Vector3(0, 0, 0.012), Vector3.RIGHT, Vector3.BACK, Vector3(1.6, 0.9, 0.024))
	_mesh(st, "Lamiera", Superfici.materiale("vernice", "tunnel", {"tinta": Color(0.60, 0.58, 0.48), "lucido": -0.10, "usura": 0.012}), n)
	st = _st()
	for q in [[Vector3(0, 0.46, 0.016), Vector3(1.66, 0.035, 0.032)], [Vector3(0, -0.46, 0.016), Vector3(1.66, 0.035, 0.032)],
			[Vector3(0.815, 0, 0.016), Vector3(0.035, 0.9, 0.032)], [Vector3(-0.815, 0, 0.016), Vector3(0.035, 0.9, 0.032)]]:
		sala._scatola(st, niente, q[0], Vector3.RIGHT, Vector3.BACK, q[1])
	_mesh(st, "Cornice", _mat_ottone(), n)
	var b := Contrassegni.quadro(load(DIR + "quadro_barca.png"), Vector2(0.86, 0.43), Rect2(0, 0, 1, 1), "Scialuppa")
	n.add_child(b)
	b.position = Vector3(0, 0.205, 0.026)
	var ghiere := _st()
	for i in Contrassegni.ID.size():
		var id := Contrassegni.ID[i]
		var x := (i - 3.5) * 0.185
		var s := Contrassegni.segno(id, 0.125 if id != &"balena" else 0.10)
		n.add_child(s)
		s.position = Vector3(x, -0.10, 0.026)
		var l := MeshInstance3D.new()
		l.name = "Lucina_%s" % id
		var sf := SphereMesh.new()
		sf.radius = 0.019
		sf.height = 0.038
		sf.radial_segments = 16
		sf.rings = 8
		l.mesh = sf
		l.material_override = _verde if id == &"balena" else _rosse
		n.add_child(l)
		l.position = Vector3(x, -0.255, 0.030)
		for k in 16:
			var a := Vector3(cos(TAU * k / 16.0), sin(TAU * k / 16.0), 0)
			var c := Vector3(cos(TAU * (k + 1) / 16.0), sin(TAU * (k + 1) / 16.0), 0)
			var o := Vector3(x, -0.255, 0.024)
			var su := Vector3.BACK * 0.012
			sala._quad(ghiere, [o + a * 0.030, o + c * 0.030, o + c * 0.028 + su, o + a * 0.028 + su], a + c)
			sala._quad(ghiere, [o + a * 0.028 + su, o + c * 0.028 + su, o + c * 0.018 + su, o + a * 0.018 + su], Vector3.BACK)
	_mesh(ghiere, "Ghiere", _mat_ottone(), n)
	_fai_manopola(n, Vector3(0, -0.375, 0.024))


## Il quadro di racconto sul muro, il suo condotto fino al soffitto e la manopola su una piastra lì sotto.
func _quadro_di_racconto() -> void:
	_appello = QuadroAppello.new()
	_appello.name = "QuadroAppello"
	_appello.secondi = LUCI - 0.1
	add_child(_appello)
	# (lo smalto rifletteva la lanterna come un disco bianco sul quinto disegno)
	var smalto := _appello.get_node_or_null(^"Smalto") as MeshInstance3D
	if smalto and smalto.material_override is StandardMaterial3D:
		(smalto.material_override as StandardMaterial3D).metallic_specular = 0.12
	_appello.position = QUADRO
	_appello.rotation.y = -PI * 0.5            # (+Z guarda dentro la stazione)
	var niente := PackedVector3Array()
	var ferro := Superfici.materiale("zinco", "tunnel", {"tinta": Color(0.30, 0.30, 0.29), "proiezione": 1})
	var st := _st()
	var da := QuadroAppello.ALTO * 0.5
	var a := alta_a(QUADRO.z + 0.55) - (QUADRO.y - Y) + 0.01
	sala._scatola(st, niente, Vector3(0.55, (da + a) * 0.5, 0.025), Vector3.RIGHT, Vector3.BACK, Vector3(0.06, a - da, 0.05))
	# (e un tubo dal quadro alla piastra della manopola)
	_mesh(st, "Condotto", ferro, _appello)
	st = _st()
	sala._scatola(st, niente, Vector3(0, -0.52, 0.012), Vector3.RIGHT, Vector3.BACK, Vector3(0.04, 0.15, 0.024))
	sala._scatola(st, niente, Vector3(0, -0.68, 0.012), Vector3.RIGHT, Vector3.BACK, Vector3(0.18, 0.18, 0.024))
	_mesh(st, "Piastra", ferro, _appello)
	_fai_manopola(_appello, Vector3(0, -0.68, 0.024))


## L'interruttore a manopola.
func _fai_manopola(n: Node3D, dove: Vector3) -> void:
	var niente := PackedVector3Array()
	_manopola = Node3D.new()
	_manopola.name = "Manopola"
	n.add_child(_manopola)
	_manopola.position = dove
	var st := _st()
	for k in 20:
		var a := Vector3(cos(TAU * k / 20.0), sin(TAU * k / 20.0), 0)
		var c := Vector3(cos(TAU * (k + 1) / 20.0), sin(TAU * (k + 1) / 20.0), 0)
		var su := Vector3.BACK * 0.02
		sala._quad(st, [a * 0.05, c * 0.05, c * 0.05 + su, a * 0.05 + su], a + c)
		sala._tri(st, [su, a * 0.05 + su, c * 0.05 + su], Vector3.BACK)
	sala._scatola(st, niente, Vector3(0, 0, 0.035), Vector3.RIGHT, Vector3.BACK, Vector3(0.022, 0.092, 0.034))
	_mesh(st, "Presa", _mat_ottone(), _manopola)
	_manopola.rotation.z = 0.7
	_interruttore = Interactable.new()
	_interruttore.name = "InterruttoreAppello"
	_interruttore.prompt = "Gira"
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.7, 0.42, 0.16)
	cs.shape = bs
	_interruttore.add_child(cs)
	n.add_child(_interruttore)
	_interruttore.position = dove + Vector3(0, 0.045, 0.056)
	_interruttore.interacted.connect(func(_chi: Node) -> void: accendi())


func _lucina(nome: String, c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = nome
	m.albedo_color = c * 0.16
	m.albedo_color.a = 1.0
	m.roughness = 0.18
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 0.0
	return m


## Il pannello di alghe sul vetro vicino all'uscita, dalla parte del mare.
func _vetro_disegno() -> void:
	var st := _st()
	var n := 14
	for i in n:
		var a := lerpf(VETRO_DA, VETRO_A, float(i) / n)
		var b := lerpf(VETRO_DA, VETRO_A, float(i + 1) / n)
		var q := [[a, VETRO_Y.y, float(i) / n, 0.0], [b, VETRO_Y.y, float(i + 1) / n, 0.0], [b, VETRO_Y.x, float(i + 1) / n, 1.0],
				[a, VETRO_Y.y, float(i) / n, 0.0], [b, VETRO_Y.x, float(i + 1) / n, 1.0], [a, VETRO_Y.x, float(i) / n, 1.0]]
		for v in q:
			st.set_normal(-normale(v[0]))
			st.set_uv(Vector2(v[2], v[3]))
			st.add_vertex(bordo(v[0], v[1], 0.02))
	_alghe = ShaderMaterial.new()
	_alghe.resource_name = "alghe_vetro"
	_alghe.shader = load("res://shaders/mare/alghe_vetro.gdshader")
	_alghe.set_shader_parameter(&"tratti", load(DIR + "dito_vetro.png"))
	_alghe.render_priority = 1
	var mi := _mesh(st, "struttura_alghe_vetro", _alghe)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.set_meta(&"voluto", "le alghe sul vetro della stazione, dalla parte del mare")


const DIR := "res://assets/ambiente/sottomarino/stazione/"


## I suoni nuovi di audio, se nel catalogo ci sono già; se no quelli di prima.
func _suona(nuovo: StringName, vecchio: StringName, dove: Vector3, db := 0.0, tono := 1.0) -> void:
	if preload("res://addons/audio/catalogo.gd").SUONI.has(nuovo):
		Audio.suona(nuovo, dove)
	elif vecchio != &"":
		Audio.suona(vecchio, dove, db, tono)


## Le orme piccole (racconto): dalla grata al bordo della vasca, e lì finiscono a piedi uniti. E la goccia di suono della stanza.
func _segnaposti() -> void:
	var fine := Vector3(VASCA.x, Y, VASCA.y) + Vector3(0.55, 0, 0.84).normalized() * (VASCA_R.y + 0.16)
	Contrassegni.orme(self, Vector3(-1.7, Y, 65.4), fine, true, true)
	# la nebbia viola del tunnel, coi suoi stessi valori: le sue scatole seguono il canale e qui dentro non arrivano
	var z := ZonaNebbiaViola.new()
	z.name = "NebbiaViolaStazione"
	z.quota = Y
	z.aria = 0.10
	z.alone = 0.2
	for q: AABB in [AABB(Vector3(MX - FONDA - 0.2, Y - 0.4, CZ - LUNGA - 0.2), Vector3(FONDA + 0.5, CIMA + 0.6, LUNGA * 2.0 + 0.4)),
			AABB(Vector3(MX, Y - 0.4, 54.2), Vector3(5.0, 2.8, 12.6))]:
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = q.size
		cs.shape = b
		cs.position = q.get_center()
		z.add_child(cs)
	add_child(z)


# --- la scena ---------------------------------------------------------------------------------------------------------

func _ready() -> void:
	set_process(attiva)


## Vero mentre lei non deve ricomparire da sola (SalaSottomarino._guarda_la_presa).
func trattiene() -> bool:
	return fase != &"fuori" and fase != &"finita"


func _vai(f: StringName) -> void:
	fase = f
	_t = 0.0


func _process(delta: float) -> void:
	if sala == null or not sala.costruita or _alghe == null:
		return
	_u += delta
	_porta_ora = move_toward(_porta_ora, _porta_meta, delta / 2.2)
	_metti_porta(smoothstep(0.0, 1.0, _porta_ora))
	_t += delta
	_galleggia()
	_alone.visible = _lanterna.visible and _da_fuori()
	var p := GameState.player
	if p == null or not is_instance_valid(p) or not sala.attivo or sala.bersaglio != null:
		return
	var q := sala.to_local(p.global_position)
	if trattiene():
		_da_dentro += delta
	match fase:
		&"fuori":
			if dentro(q) and q.x < MX - 0.75:
				_chiudi()
		&"grata":
			_metti_grata(minf(_t / 0.55, 1.0))
			if _t >= 1.6:
				_vai(&"silenzio")
				_scuoti()
		&"luci":
			if quadro_mio:
				_verde.emission_energy_multiplier = 1.5 if _t > 0.9 else 0.0
				_rosse.emission_energy_multiplier = 1.3
			if _t >= LUCI:
				_rosse.emission_energy_multiplier = 0.0
				_verde.emission_energy_multiplier = 0.0
				_manopola.rotation.z = 0.7
				Audio.suona(&"rele", QUADRO, -10.0, 0.8)
				_vai(&"buio")
		&"buio":
			if _t >= DOPO_LUCI and _da_dentro >= SILENZIO:
				_vai(&"arriva")
				sala.lei_tunnel.fuori(_posa(0.0), &"nuota")
				sala.lei_tunnel._canta(false)
				sala.lei_tunnel.quanta_luce(0.0)
				sala.lei_tunnel.quanta_luce(0.75, ARRIVA)
		&"arriva":
			_lei(smoothstep(0.0, 1.0, _t / ARRIVA))
			if _t >= ARRIVA - 0.8 and sala.lei_tunnel._anim != &"commiato":
				sala.lei_tunnel.clip(&"commiato", 0.8)
			if _t >= ARRIVA + 1.2:
				_tratto = 0
				_vai(&"disegna")
		&"disegna":
			_lei(1.0)
			var k := clampf(_t / DISEGNA, 0.0, 1.0)
			_alghe.set_shader_parameter(&"quanto", k)
			if int(k * 11.0) > _tratto:
				_tratto = int(k * 11.0)
				Audio.suona(&"lei_dita_vetro", _punta(k), -7.0, randf_range(0.92, 1.06))
			if _t >= DISEGNA + 1.4:
				_vai(&"guarda")
				_porta_meta = 1.0
				Audio.suona(&"cancello_stagno_apre", Vector3(MX, Y + 1.0, 55.2), -4.0)
				disegno_finito.emit()
		&"guarda":
			_lei(1.0)
			if q.x > MX - 0.15 and q.z < ESCE_Z.y + 0.4:
				_vai(&"cancella")
				_suona(&"lei_pollice_vetro", &"vetro_strofinato", _punta(1.0), 0.0, 0.8)
				cancellato.emit()
		&"cancella":
			_alghe.set_shader_parameter(&"cancella", smoothstep(0.0, 1.0, _t / 1.1))
			_lei(1.0 if _t < 1.6 else 1.0 - smoothstep(1.6, 4.6, _t))
			if _t >= 1.0 and _t - delta < 1.0:
				_suona(&"lanterna_muore", &"", Vector3(VASCA.x, Y + LANTERNA_Y + 0.1, VASCA.y))
			var l := 1.0 - smoothstep(1.2, 1.5, _t)
			_luce(l)
			if _t >= 1.6 and sala.lei_tunnel._anim != &"nuota":
				sala.lei_tunnel.clip(&"nuota", 0.6)
				sala.lei_tunnel.quanta_luce(0.0, 2.6)
				Audio.quadro(&"stazione", 2.5, false)
			if _t >= 4.6:
				sala.lei_tunnel.via()
				_vai(&"aspetta")
		&"aspetta":
			_riparti_forse(p)


## Vero se si guarda da un vetro del tunnel, lontano dalla stazione.
func _da_fuori() -> bool:
	var c := get_viewport().get_camera_3d()
	return c != null and to_local(c.global_position).distance_to(Vector3(VASCA.x, Y + 1.8, VASCA.y)) > 12.0


func _luce(k: float) -> void:
	_lanterna.light_energy = LUCE * k
	_lanterna.visible = k > 0.001
	_lanterna_vetro.emission_energy_multiplier = ACCESA * k
	(_alone.material_override as StandardMaterial3D).albedo_color.a = k
	_alghe.set_shader_parameter(&"lanterna", k)


## Sei dentro: la grata cala. Lei resta di là.
func _chiudi() -> void:
	_vai(&"grata")
	_da_dentro = 0.0
	Audio.suona(&"cancello_fine", Vector3(MX, Y + 0.6, 65.6), 2.0, 0.9)
	_collo_acceso(false)
	Audio.quadro(&"stazione", 1.2)
	Lei.occupato(&"stazione", true)
	if sala.mare:
		sala.mare.cose_affondano = false
	chiusa_dentro.emit()


## Una mano la scuote una volta sola, piano, come si prova una maniglia. Poi se ne va.
func _scuoti() -> void:
	if sala.lei_stato == SalaSottomarino.Lei.VIA:
		return
	sala.lei_stato = SalaSottomarino.Lei.VIA
	sala.lei_tunnel.stacca(2.2)
	_suona(&"grata_scossa", &"dita_grigliato", Vector3(MX, Y + 0.8, 65.6), -4.0)
	var tw := create_tween()
	for x: float in [0.018, -0.012, 0.008, 0.0]:
		tw.tween_property(_grata, "position:x", x, 0.13).set_trans(Tween.TRANS_SINE)


## L'interruttore: tre secondi di corrente. Sette rosse. Una verde.
func accendi() -> void:
	if fase != &"silenzio" and fase != &"grata":
		return
	_metti_grata(1.0)
	_interruttore.enabled = false
	_manopola.rotation.z = -0.7
	Audio.suona(&"rele_clac", QUADRO, -4.0)
	if _appello:
		_appello.corrente()
	_vai(&"luci")
	appello.emit()


## Dove sta lei: [param k] 0 lontana nel mare, 1 contro il vetro.
func _posa(k: float) -> Transform3D:
	var a := LEI_A
	var n := normale(a)
	var o := bordo(a, 0.0, 0.0)
	var lontano := 1.0 - k
	var fuori := 1.25 + 15.0 * lontano
	var y := Y + 1.85 - LeiTunnel.OBLO.y - 3.0 * lontano * lontano + 0.03 * sin(_u * 0.8)
	var verso := (-n + Vector3(n.z, 0, -n.x) * 0.8 * sin(PI * k) * 0.6).normalized()
	return Transform3D(Basis.looking_at(verso, Vector3.UP, true), Vector3(o.x, y, o.z) + n * fuori + Vector3(n.z, 0, -n.x) * 5.0 * lontano)


func _lei(k: float) -> void:
	if sala.lei_tunnel.stato != LeiTunnel.Stato.FUORI:
		return
	sala.lei_tunnel.sposta_fuori(_posa(k))
	var p := GameState.player
	if k > 0.9 and p and p.camera and fase != &"disegna":
		sala.lei_tunnel.lei.guarda(p.camera.global_position)
	elif fase == &"disegna":
		sala.lei_tunnel.lei.guarda(sala.to_global(_punta(clampf(_t / DISEGNA, 0.0, 1.0))))


## Dov'è il dito a [param k] del disegno (nelle coordinate del tunnel).
func _punta(k: float) -> Vector3:
	return bordo(lerpf(VETRO_DA, VETRO_A, lerpf(0.08, 0.86, minf(k * 1.4, 1.0))), 1.5, 0.05)


## Fuori: finché non ti allontani la strada tace. Poi lei rientra nel canale, di là dalla paratia.
func _riparti_forse(p: Player) -> void:
	sala._s_bersaglio = sala._s_vicino(sala.to_local(p.global_position), maxf(sala._s_bersaglio, 212.0))
	if dentro(sala.to_local(p.global_position)):
		return
	if sala._s_bersaglio < RIPARTE_S and not (_t > 14.0 and sala._s_bersaglio > RIENTRA_S + sala.distanza_min + 0.5):
		return
	_vai(&"finita")
	Lei.occupato(&"stazione", false)
	_porta_meta = 0.0
	if sala.mare:
		sala.mare.cose_affondano = true
	if sala.mosse:
		sala.mosse.seconda_fuga(true)
	sala.insegui_da(maxf(sala._s_bersaglio - sala.distanza_max, RIENTRA_S))
	sala.lei_riemersa.emit()


## Si riparte da un checkpoint del tunnel a [param s] (SalaSottomarino.riparti_da). Vero se lei per adesso non insegue.
func riparti_da(s: float) -> bool:
	if _alghe == null:
		return false
	Audio.quadro(&"stazione", 0.1, false)
	Lei.occupato(&"stazione", false)
	_alghe.set_shader_parameter(&"quanto", 0.0)
	_alghe.set_shader_parameter(&"cancella", 0.0)
	_rosse.emission_energy_multiplier = 0.0
	_verde.emission_energy_multiplier = 0.0
	_interruttore.enabled = true
	_da_dentro = 0.0
	_porta_ora = 0.0
	_porta_meta = 0.0
	_metti_porta(0.0)
	if s < CP_DENTRO - 1.0:
		_metti_grata(0.0)
		_collo_acceso(true)
		_luce(1.0)
		_vai(&"fuori")
		return false
	_metti_grata(1.0)
	_collo_acceso(false)
	if s < CP_DENTRO + 1.0:
		_luce(1.0)
		_vai(&"silenzio")
		Audio.quadro(&"stazione", 1.0)
		Lei.occupato(&"stazione", true)
		if sala.mare:
			sala.mare.cose_affondano = false
		return true
	_luce(0.0)
	_alghe.set_shader_parameter(&"quanto", 1.0)
	_alghe.set_shader_parameter(&"cancella", 1.0)
	_interruttore.enabled = false
	_vai(&"finita")
	return false


## Gli stati per il controllo di posizionamento e gli scatti: &"entrata", &"dentro", &"disegno", &"finita".
func mostra(come: StringName) -> void:
	_porta_meta = 1.0 if come == &"disegno" else 0.0
	_porta_ora = _porta_meta
	_metti_porta(_porta_ora)
	match come:
		&"entrata":
			_metti_grata(0.0)
		&"dentro":
			_metti_grata(1.0)
		&"disegno":
			_metti_grata(1.0)
			_alghe.set_shader_parameter(&"quanto", 1.0)
		&"finita":
			_metti_grata(1.0)
			_luce(0.0)


func _exit_tree() -> void:
	if trattiene():
		Audio.quadro(&"stazione", 0.3, false)
		Lei.occupato(&"stazione", false)
