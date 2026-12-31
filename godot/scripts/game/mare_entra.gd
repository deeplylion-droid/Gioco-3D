class_name MareEntra
extends Node3D
## L'àncora, e il mare che entra (squadra tunnel; docs/visione/reparti/tunnel_finale.md, 4). I vetri fermano lei; non fermano la
## nave. Dall'abisso si vede un'àncora alta come una stanza che dondola fra i due rami, ogni volta un po' più in là; quando
## sei nell'ultima vetrata, e hai almeno [constant LONTANO] metri di vantaggio, batte: una stella nel vetro, mezzo secondo, poi il
## mare entra di traverso e chiude il tunnel. L'acqua è nera e sale piano: prima i gradini del canale, poi le banchine, poi ti
## supera le caviglie (non rallenta, ma i passi si sentono). Il rosa è lei là sotto, che ti viene dietro sempre più vicina fino al
## portello; chiuso quello, il buio. La scala del portello resta asciutta. Una volta per partita di tunnel; dopo una ripartenza oltre il vetro rotto, è
## già rotto.
##
## Indietro: MareEntra.mare_entra = false (l'àncora sfiora e basta); MareEntra.ancora_c_e = false (niente àncora).

static var ancora_c_e := true
static var mare_entra := true

signal batte
signal rotto

const LONTANO := 5.0
## Il pannello che si rompe (s da, s a), a destra.
## (un riquadro intero fra due costole, a 498 e 501: prima era a 492-498, dove il muro è pieno e il colpo non si vedeva)
const VETRO := Vector2(498.1, 500.9)
const BATTE_DA := 506.0
## Dov'è chi scappa quando batte (s): il vetro cede mezzo secondo dopo, e l'acqua fa in tempo a prenderlo prima della scala.
const COLPO := 508.5
## Quanto può spingere la corrente dove la vedi (m/s²), e dopo quanto batte se ti fermi oltre il vetro (s).
const SPINTA := 2.4
const CONTO := 3.5
## (a metà fra i due rami: così dondola uguale dalle due parti, senza che nessuno la tagli)
const PERNO := Vector3(-42.1, 12.0, 0.0)
const FUNE := 42.6
## Quanto l'àncora sporge verso il vetro, dal fusto alla punta della marra (m): è la punta che batte.
const SPORGE := 2.0
## Fin dove può andare dall'altra parte (m): a 5,2 la marra tocca il guscio del terzo ramo.
const LARGA := 4.6
const PERIODO := 10.5
const SALE := 0.60
## (da quando il vetro si rompe al portello corri otto o nove secondi: sulle banchine arriva dopo quattro)
const SALE_IN := 7.0
## Quanto corre la cresta (m/s): chi scappa a 5,8 è già dieci metri avanti quando il vetro si rompe, e lei lo sorpassa attorno a
## s 522 (a 6,5 non lo raggiungeva mai: davanti a lui il tunnel restava asciutto).
const CRESTA_V := 10.5
## Quanto si accende l'acqua dov'è lei (come negli scarichi della torre, ACQUA_ACCESA).
const ROSA := 0.62
## Chi corre guardando avanti la macchia non la vede: fra questi metri, con l'acqua quasi sulla banchina e già davanti a lui, un filamento solo gli passa
## accanto sotto il pelo del canale, lo supera di FILO_AVANTI metri, resta un attimo e si ritira. Una volta a partita, senza suono.
const FILO_DA := 527.0
const FILO_FINO := 541.0
## (guardando dritto l'acqua si vede da due o tre metri in poi: a 4 se ne vedeva solo la punta, una macchia)
## (e più avanti della lancia, che ne copriva la metà)
const FILO_AVANTI := 7.0
## Quanto ci mette ad arrivare, quanto resta, quanto a ritirarsi (s).
const FILO_TEMPI := Vector3(0.8, 0.6, 0.8)
## Di lato (m), dalla parte di chi corre: a sinistra rasente la banchina, a destra un po' più in dentro (lì passa il braccio della
## presa; ma se lei colpisce il filamento non c'è).
const FILO_LATO := Vector2(-3.1, 2.7)
## Dove cade il getto: il centro (di lato), quanto è larga la macchia di schiuma di lato e quanto lungo la strada (mezze misure).
const CADE := Vector3(-3.7, 2.9, 3.0)

var sala: SalaSottomarino
## &"dondola", &"colpo", &"stella", &"entra", &"fatto".
var fase: StringName = &"dondola"
## Il dondolo: scostamento (m, negativo verso di te), velocità (m/s), la spinta della corrente adesso (m/s²).
var _x := 0.0
var _vx := 0.0
var _spinta := 0.0
var _am := 2.0
var _conto := 0.0
## A che punto del dondolo è (radianti), con l'ampiezza [member _am]: per metterla dove si vuole.
var _fi: float:
	set(f):
		_x = sin(f) * _am
		_vx = cos(f) * _am * TAU / PERIODO
		_spinta = 0.0
	get:
		return atan2(_x, _vx * PERIODO / TAU)
var _ang := 0.0
var _schiuma: ShaderMaterial
var _schiuma_canale: Node3D
var _schiuma_banchina: Node3D
var _t := 0.0
var _ancora: Node3D
var _pannello: MeshInstance3D
var _stella: MeshInstance3D
var _tenda: MeshInstance3D
var _tende: Array[Mesh] = []       # (da vedere dalla banchina sinistra, dalla destra)
var _marea: MeshInstance3D
var _luce: OmniLight3D
var _passi: WaterVolume
var _rosa := 0.0
var _rosa_s := 0.0
var _rosa_u := 0.0
var _filo_t := -1.0               # (meno di zero: non c'è)
var _filo_k := 0.0
var _filo_u := FILO_LATO.x
var _cresta := 0.0
var _cresta_v := CRESTA_V
var _z := 0.0
var _colpo_ang := 0.0
var _suono: Node
var _azzera_poi := -1.0


func passi() -> Array:
	return [_fai_ancora, _fai_vetro, _fai_tenda, _fai_marea]


func _mezzo() -> float:
	return (VETRO.x + VETRO.y) * 0.5


## Il punto del vetro dove batte.
func _punto() -> Vector3:
	return sala._al(sala.punto(_mezzo()), sala.destra(_mezzo()), Vector2(sala.muro, sala.piano + 2.6))


func _fai_ancora() -> void:
	_z = _punto().z
	var perno := Node3D.new()
	perno.name = "Ancora"
	add_child(perno)
	perno.position = Vector3(PERNO.x, PERNO.y, _z)
	_ancora = perno
	var st := MareFuori._nuova()
	# la catena: maglie vere solo dove si vedono, sopra una fune scura che si perde nel mare
	var d := FUNE - 3.2
	var i := 0
	while d > FUNE - 22.0:
		var a := Vector3(0, -d, 0)
		var tr := Vector3(0, 0, 1) if i % 2 == 0 else Vector3(1, 0, 0)
		var m := sala.mare
		for w: float in [-0.17, 0.17]:
			m._tubo(st, a + tr * w + Vector3.DOWN * 0.10, a + tr * w + Vector3.UP * 0.62, 0.075, 6)
		m._tubo(st, a - tr * 0.17 + Vector3.DOWN * 0.10, a + tr * 0.17 + Vector3.DOWN * 0.10, 0.075, 6)
		m._tubo(st, a - tr * 0.17 + Vector3.UP * 0.62, a + tr * 0.17 + Vector3.UP * 0.62, 0.075, 6)
		d -= 0.60
		i += 1
	sala.mare._tubo(st, Vector3(0, -d, 0), Vector3.ZERO, 0.13, 6)
	# l'àncora: fusto, ceppo, marre con le patte
	var o := Vector3(0, -FUNE + 3.2, 0)
	var fondo := Vector3(0, -FUNE, 0)
	sala.mare._tubo(st, o, fondo, 0.24, 10)
	sala.mare._tubo(st, o + Vector3(0, -0.4, -1.6), o + Vector3(0, -0.4, 1.6), 0.17, 8)
	for l: float in [-1.0, 1.0]:
		var prev := fondo
		for k in range(1, 8):
			var a := float(k) / 7.0 * 1.18
			var q := fondo + Vector3(l * sin(a) * 2.2, (1.0 - cos(a)) * 2.2, 0)
			sala.mare._tubo(st, prev, q, 0.26 - 0.018 * k, 8)
			prev = q
		var p1 := prev + Vector3(l * 0.18, 0.95, 0)
		for v: float in [-1.0, 1.0]:
			sala._quad(st, [prev + Vector3(0, -0.25, 0.55), prev + Vector3(0, -0.25, -0.55), p1 + Vector3(0, 0, -0.08), p1 + Vector3(0, 0, 0.08)], Vector3(l, 0.2, 0) * v)
	var mi := MareFuori._da_st(st, "Ferro", "ancora", perno)
	(mi.material_override as ShaderMaterial).set_shader_parameter(&"colore", Color(0.40, 0.25, 0.16))
	_ancora.visible = ancora_c_e


func _fai_vetro() -> void:
	# il pannello intero lo fa già il tunnel (_pezzo): qui la stella, un filo dentro
	var st := MareFuori._nuova()
	var n := 6
	var y0 := sala.piano + SalaSottomarino.PARAPETTO
	for k in n:
		var a := lerpf(VETRO.x, VETRO.y, float(k) / n)
		var b := lerpf(VETRO.x, VETRO.y, float(k + 1) / n)
		for x in [[a, 0], [b, 0], [b, 1], [a, 0], [b, 1], [a, 1]]:
			st.set_uv(Vector2((float(x[0]) - VETRO.x) / (VETRO.y - VETRO.x), 1.0 - float(x[1])))
			st.set_normal(-sala.destra(x[0]))
			st.add_vertex(sala._al(sala.punto(x[0]), sala.destra(x[0]), Vector2(sala.muro - 0.012, sala.imposta if x[1] == 1 else y0)))
	_stella = MeshInstance3D.new()
	_stella.name = "Stella"
	_stella.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load(MareFuori.DIR + "vetro_incrinato.gdshader")
	m.set_shader_parameter(&"misura", Vector2(VETRO.y - VETRO.x, sala.imposta - y0))
	_stella.material_override = m
	_stella.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stella.set_meta(&"voluto", "la stella nel vetro dove batte l'ancora")
	_stella.visible = false
	add_child(_stella)


func _fai_tenda() -> void:
	var st := MareFuori._nuova()
	var nx := 36
	var ny := 24        # (fitta: con otto file le pieghe, di lato, erano denti dritti)
	var p := func(i: int, j: int) -> Vector3:
		var x := float(i) / nx
		var y := float(j) / ny
		# dal vetro rotto a destra, di traverso, e giù sull'altra banchina
		var s := lerpf(VETRO.x + 0.2, VETRO.y - 0.2, y) + (y - 0.5) * 2.2 * x
		var u := lerpf(sala.muro, -sala.muro + 0.3, x)
		var alto := 3.3 - 0.4 * absf(y - 0.5) * 2.0 - 2.9 * x * x
		return sala._al(sala.punto(s), sala.destra(s), Vector2(u, sala.piano + alto))
	# due volte, con le file in ordine opposto: è trasparente, e il lontano va disegnato prima del vicino. Con un ordine solo,
	# dalla banchina destra i triangoli lontani finivano sopra i vicini, a denti ([method _ordina_tenda])
	for verso in 2:
		if verso == 1:
			st = MareFuori._nuova()
		for strato in 3:
			for k in nx:
				var i := k if verso == 0 else nx - 1 - k
				for j in ny:
					for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
						st.set_uv(Vector2(float(q[0]) / nx, clampf(float(q[1]) / ny + 0.03 * strato * (1.0 if q[1] > 0 and q[1] < ny else 0.0), 0.0, 1.0) + 2.0 * strato))
						st.set_normal(Vector3.UP)
						st.add_vertex((p.call(q[0], q[1]) as Vector3) - Vector3.UP * (0.85 * strato * (0.35 + 0.65 * float(q[0]) / nx)))
		_tende.append(st.commit())
	_tenda = MeshInstance3D.new()
	_tenda.name = "Tenda"
	_tenda.mesh = _tende[0]
	var m := ShaderMaterial.new()
	m.shader = load(MareFuori.DIR + "tenda_mare.gdshader")
	m.render_priority = 3
	_tenda.material_override = m
	_tenda.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tenda.set_meta(&"voluto", "il mare che entra dal vetro rotto")
	_tenda.visible = false
	add_child(_tenda)
	m.set_shader_parameter(&"piano", sala.to_global(Vector3(0, sala.piano, 0)).y)
	m.set_shader_parameter(&"pelo", m.get_shader_parameter(&"piano"))
	# la schiuma dove cade: una macchia sola a cavallo del bordo, un pezzo sul pelo del canale e uno sulla banchina
	_schiuma = ShaderMaterial.new()
	_schiuma.render_priority = 2
	_schiuma.shader = load(MareFuori.DIR + "schiuma_mare.gdshader")
	for q in [[-sala.canale, -sala.canale + CADE.y, sala.acqua + 0.05, true], [-sala.muro + 0.02, -sala.canale, sala.piano + 0.03, false]]:
		var mi := MeshInstance3D.new()
		mi.name = "Schiuma"
		var sm := MareFuori._nuova()
		for x in [[q[0], -1], [q[1], -1], [q[1], 1], [q[0], -1], [q[1], 1], [q[0], 1]]:
			sm.set_uv(Vector2((float(x[0]) - CADE.x) / CADE.y, x[1]))
			sm.set_normal(Vector3.UP)
			sm.add_vertex(sala._al(sala.punto(_mezzo()) + sala.direzione(_mezzo()) * CADE.z * float(x[1]), sala.destra(_mezzo()), Vector2(x[0], q[2])))
		mi.mesh = sm.commit()
		mi.material_override = _schiuma
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta(&"voluto", "la schiuma del mare che entra")
		_tenda.add_child(mi)
		if q[3]:
			_schiuma_canale = mi
		else:
			_schiuma_banchina = mi
	# gli spruzzi: il velo dove cade, le gocce che saltano via, il fiato dove entra
	var cade := sala._al(sala.punto(_mezzo()), sala.destra(_mezzo()), Vector2(CADE.x, sala.piano + 0.12))
	for q in [[cade, 60, Vector3(1.6, 0.12, 2.0), 0.8, 2.4, 1.15, -4.0, 0.9],
			[cade, 380, Vector3(1.5, 0.05, 1.9), 1.6, 5.2, 0.045, -9.8, 0.9],
			[p.call(int(0.06 * nx), ny / 2), 30, Vector3(0.5, 0.15, 0.7), 1.0, 3.2, 0.7, -6.0, 1.1]]:
		var g := GPUParticles3D.new()
		g.name = "Spruzzi"
		g.amount = q[1]
		g.lifetime = q[7]
		g.randomness = 0.6
		g.visibility_aabb = AABB(Vector3.ONE * -6.0, Vector3.ONE * 12.0)
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = q[2]
		var via := -sala.destra(_mezzo())
		pm.direction = via * 0.6 + Vector3.UP * 1.2
		pm.spread = 42.0
		pm.initial_velocity_min = q[3]
		pm.initial_velocity_max = q[4]
		pm.gravity = Vector3(0, q[6], 0)
		pm.angle_min = -180.0
		pm.angle_max = 180.0
		pm.scale_min = 0.5
		pm.scale_max = 1.5
		pm.scale_curve = _curva([[0.0, 0.35], [1.0, 1.0]])
		pm.alpha_curve = _curva([[0.0, 0.0], [0.12, 1.0], [1.0, 0.0]])
		g.process_material = pm
		var qm := QuadMesh.new()
		qm.size = Vector2.ONE * float(q[5])
		qm.material = _mat_spruzzo(float(q[5]) < 0.1)
		g.draw_pass_1 = qm
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.set_meta(&"voluto", "gli spruzzi del mare che entra")
		_tenda.add_child(g)
		g.global_position = sala.to_global(q[0])


static func _curva(punti: Array) -> CurveTexture:
	var c := Curve.new()
	for q in punti:
		c.add_point(Vector2(q[0], q[1]))
	var t := CurveTexture.new()
	t.curve = c
	t.width = 32
	return t


static var _tex_sbuffo: ImageTexture


## Uno sbuffo d'acqua: un velo appena mosso, senza grana (a macchie sembrava lichene). Le gocce sono particelle a parte.
static func _sbuffo() -> ImageTexture:
	if _tex_sbuffo == null:
		var n := FastNoiseLite.new()
		n.seed = 11
		n.frequency = 0.045
		n.fractal_octaves = 2
		var im := Image.create_empty(64, 64, true, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var r := Vector2(x - 31.5, y - 31.5).length() / 32.0
				var a := clampf(0.62 + 0.75 * n.get_noise_2d(x, y), 0.0, 1.0) * pow(smoothstep(1.0, 0.0, r), 1.4)
				im.set_pixel(x, y, Color(1, 1, 1, a))
		im.generate_mipmaps()
		_tex_sbuffo = ImageTexture.create_from_image(im)
	return _tex_sbuffo


static func _mat_spruzzo(goccia := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = "spruzzo_mare"
	m.render_priority = 4
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(0.42, 0.50, 0.52, 0.85 if goccia else 0.30)
	# (dove tocca muro e banchina sfuma: niente dischi tagliati)
	m.proximity_fade_enabled = true
	m.proximity_fade_distance = 0.35
	m.albedo_texture = _sbuffo()
	return m


func _fai_marea() -> void:
	var st := MareFuori._nuova()
	var s := 470.0
	var fine := sala.lunghezza()
	while s < fine - 0.01:
		var t := minf(s + 0.5, fine)
		for k in 8:
			var u0 := lerpf(-sala.muro, sala.muro, float(k) / 8.0)
			var u1 := lerpf(-sala.muro, sala.muro, float(k + 1) / 8.0)
			# (in senso orario visti da sopra: nella 0.8.0 erano al contrario, e quest'acqua non si vedeva)
			for x in [[s, u0], [t, u0], [t, u1], [s, u0], [t, u1], [s, u1]]:
				st.set_uv(Vector2(x[1], x[0]))
				st.set_normal(Vector3.UP)
				st.add_vertex(sala._al(sala.punto(x[0]), sala.destra(x[0]), Vector2(x[1], sala.acqua)))
		s = t
	_marea = MeshInstance3D.new()
	_marea.name = "Marea"
	_marea.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load(MareFuori.DIR + "marea_tunnel.gdshader")
	m.set_shader_parameter(&"canale", sala.canale)
	m.render_priority = 1          # (sopra il pelo del canale; la schiuma del getto le sta sopra)
	_marea.material_override = m
	_marea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marea.set_meta(&"voluto", "l'acqua che sale nell'ultimo tratto")
	_marea.extra_cull_margin = 2.0
	_marea.visible = false
	add_child(_marea)
	# la sua luce che esce dall'acqua: una sola, debole, sui muri attorno a lei
	_luce = OmniLight3D.new()
	_luce.light_color = ColoriLuce.LEI_CACCIA
	_luce.omni_range = 5.0
	_luce.omni_attenuation = 1.2
	_luce.light_specular = 0.0
	_luce.shadow_enabled = false
	_luce.light_energy = 0.0
	_luce.visible = false
	_luce.set_meta(&"risveglio_ignora", true)
	add_child(_luce)
	# i passi nell'acqua: un volume che segue chi cammina sulla banchina, col pelo di quest'acqua (non frena, non si aspira)
	_passi = WaterVolume.new()
	_passi.name = "AcquaDeiPassi"
	_passi.suckable = false
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(2.0, 0.6, 2.0)
	cs.shape = b
	_passi.add_child(cs)
	add_child(_passi)
	_passi.collision_layer = 0


## Vero mentre l'àncora si deve vedere.
func _vicino() -> bool:
	return sala._s_bersaglio > 385.0


func azzera(s: float) -> void:
	if _marea == null:
		_azzera_poi = s      # (i pezzi non ci sono ancora: si rifà appena ci sono, vedi [method _process])
		return
	_azzera_poi = -1.0
	fase = &"dondola"
	_t = 0.0
	_conto = CONTO
	_am = ampiezza()
	_fi = 0.0
	if s < COLPO:        # (ripartendo, l'àncora è già al passo di chi corre)
		_fi = fposmod(PI * 1.5 - TAU / PERIODO * (COLPO - s) / 5.8, TAU)
	for n in [_stella, _tenda, _marea]:
		if n:
			n.visible = false
	_luce.visible = false
	_passi.collision_layer = 0
	_rosa = 0.0
	_rosa_s = 0.0
	_filo_t = -1.0
	_filo_k = 0.0
	_mostra_pannello(true)
	if s > VETRO.y and mare_entra:
		# (si riparte oltre il vetro: è già successo, l'acqua è già alta)
		_rompi()
		_t = SALE_IN
		_cresta = sala.lunghezza()


func _process(delta: float) -> void:
	if sala == null or not sala.costruita or _marea == null:
		return
	if _azzera_poi >= 0.0:
		azzera(_azzera_poi)
	if not _vicino():
		if _ancora.visible:
			_ancora.visible = false
		return
	_ancora.visible = ancora_c_e
	_t += delta
	match fase:
		&"dondola": _dondola(delta)
		&"stella":
			(_stella.material_override as ShaderMaterial).set_shader_parameter(&"apre", clampf(_t / 0.07, 0.0, 1.0))
			_ang = lerpf(_colpo_ang, _colpo_ang * 0.93, clampf(_t / 0.5, 0.0, 1.0))
			if _t >= 0.5:
				_rompi()
		&"entra": _entra(delta)
	_ancora.rotation.z = _ang


## Quanto oscilla (m, da una parte): cresce mentre vai avanti.
func ampiezza() -> float:
	return lerpf(1.6, 3.5, smoothstep(393.0, 500.0, sala._s_bersaglio))


## Un pendolo pesante, con la sua posizione e la sua velocità: il periodo non cambia mai. Perché batta quando chi scappa arriva a
## [constant COLPO], la corrente lo spinge piano, con la forza più piccola che basta ([method _corrente]). Dove non lo puoi vedere,
## alle tue spalle mentre guardi avanti, può spingere forte: così il colpo cade giusto anche dopo una sosta.
func _dondola(delta: float) -> void:
	var w := TAU / PERIODO
	var s := sala._s_bersaglio
	var v := sala._v_bersaglio
	var tocca := absf(_punto().x + SPORGE - PERNO.x)
	var puo := mare_entra and ancora_c_e and sala.attivo
	var qui := puo and s >= BATTE_DA and s - VETRO.y >= LONTANO
	# quanto manca al colpo (s); chi si ferma dopo il vetro, o l'ha già passato, lo sente arrivare lo stesso
	var manca := INF
	if qui and (v < 1.5 or s >= COLPO):
		_conto = maxf(_conto - delta, 0.0)
		manca = _conto
	else:
		_conto = CONTO
		if puo and v > 1.5:
			manca = (COLPO - s) / v
	var nascosta := s > VETRO.y + 2.0 and _guarda_avanti(s)
	if nascosta:
		_conto = minf(_conto, 0.5)
	var ampio := sqrt(_x * _x + _vx * _vx / (w * w))
	var spinta := 0.0
	if manca < 25.0:
		# (negli ultimi istanti tiene la spinta che ha)
		spinta = _corrente(-tocca * 1.03, -1.1, manca, w) if manca > 0.35 else _spinta
	if manca > 12.0:
		# (il mare la fa dondolare sempre di più, mentre vai avanti; se ti fermi lì vicino si calma, e riparte con te)
		var calma := puo and v < 1.5 and s > 470.0 and s < BATTE_DA
		spinta += _vx * (0.7 if calma else 0.15) * ((1.5 if calma else ampiezza()) - ampio) / maxf(ampio, 0.5)
	var forza := 25.0 if nascosta else SPINTA
	_spinta = move_toward(_spinta, clampf(spinta, -forza, forza), delta * (200.0 if nascosta else 5.0))
	# (l'acqua fa da cuscino contro i due rami: di solito non serve, l'ampiezza sta più stretta; serve se ti fermi sul più bello)
	var cuscino := 0.0
	var ultima := manca < 4.5 and v > 1.5
	var dentro := -(tocca - (0.2 if ultima else 0.9)) - _x
	if not qui and dentro > 0.0:
		cuscino = 6.0 * dentro - 2.0 * minf(_vx, 0.0) * minf(dentro * 2.0, 1.0)
	elif _x > LARGA - 0.5:
		cuscino = -6.0 * (_x - LARGA + 0.5) - 2.0 * maxf(_vx, 0.0) * minf((_x - LARGA + 0.5) * 2.0, 1.0)
	var x1 := _x * cos(w * delta) + _vx / w * sin(w * delta)
	_vx = _vx * cos(w * delta) - _x * w * sin(w * delta) + (_spinta + cuscino) * delta
	_x = x1
	var x := _x if qui else maxf(_x, -tocca + 0.05)            # negativo: verso il quarto ramo, dove sei tu
	_ang = asin(clampf(x / FUNE, -0.5, 0.5))
	if qui and x <= -tocca:
		_colpo_ang = _ang
		_batti()


## La spinta di adesso (m/s²), la più piccola nel tempo che resta, che porta il pendolo a [param dove] con la velocità
## [param svelta] fra [param t] secondi.
func _corrente(dove: float, svelta: float, t: float, w: float) -> float:
	var c := cos(w * t)
	var s := sin(w * t)
	var dx := (dove - (_x * c + _vx / w * s)) * w
	var dv := svelta - (_vx * c - _x * w * s)
	var ss := t * 0.5 - s * c / (2.0 * w)
	var cc := t * 0.5 + s * c / (2.0 * w)
	var sc := s * s / (2.0 * w)
	var det := ss * cc - sc * sc
	if det < 1e-6:
		return _spinta
	return (dx * cc - dv * sc) / det * s + (dv * ss - dx * sc) / det * c


## Vero se guardi verso il portello (o se non c'è nessuno a guardare).
func _guarda_avanti(s: float) -> bool:
	var p := GameState.player
	if p == null or not is_instance_valid(p) or p.camera == null:
		return true
	return (-p.camera.global_basis.z).dot(sala.global_basis * sala.direzione(s)) > 0.35


func _batti() -> void:
	fase = &"stella"
	_t = 0.0
	_stella.visible = true
	Audio.suona(&"cancello_fine", _punto(), 4.0, 0.42)
	Audio.suona(&"nave_colpo_lontano", _punto(), 4.0, 0.7)
	Nave.spinta(1.6, 1.4)
	RegiaCamera.colpo(Vector3(-1, 0, 0), 1.6, 2.0)
	batte.emit()


func _mostra_pannello(si: bool) -> void:
	# il vetro del pannello sta nelle mesh dei pezzi: si toglie col ritaglio dello shader
	MareFuori.materiale("vetro").set_shader_parameter(&"buco", Vector4(0, 0, 0, 0) if si else _buco())


## Il buco nel vetro: centro nel mondo e raggio.
func _buco() -> Vector4:
	var p := _punto()
	return Vector4(p.x, p.y, p.z, 1.75)


func _rompi() -> void:
	fase = &"entra"
	_t = 0.0
	_cresta = _mezzo() - 1.0
	# (chi è già più avanti, perché l'ha guardata arrivare, lo raggiunge lo stesso in due secondi e mezzo)
	_cresta_v = clampf(5.8 + (sala._s_bersaglio - _cresta) / 2.5, CRESTA_V, 16.0)
	_stella.visible = false
	_mostra_pannello(false)
	_tenda.visible = true
	_marea.visible = true
	Audio.suona(&"tonfo_acqua_lontano", _punto(), 8.0, 0.8)
	_suono = Audio.suona(&"fossa_ribolle_loop", _punto(), 6.0, 1.2)
	rotto.emit()


func _entra(delta: float) -> void:
	_cresta = minf(_cresta + _cresta_v * delta, sala.lunghezza() + 6.0)
	var su := _salita()
	_marea.position.y = su
	_schiuma.set_shader_parameter(&"quanto", smoothstep(0.25, 0.8, _t))
	_schiuma_canale.position.y = su
	# (quando l'acqua passa la banchina, la macchia è tutta sul pelo; il getto muore dove c'è acqua o pavimento)
	_schiuma_banchina.position.y = maxf(sala.acqua + 0.02 + su - sala.piano, 0.0)
	var tenda := _tenda.material_override as ShaderMaterial
	tenda.set_shader_parameter(&"pelo", sala.to_global(Vector3(0, maxf(sala.piano, sala.acqua + su), 0)).y)
	tenda.set_shader_parameter(&"quanto", clampf(_t / 0.45, 0.0, 1.0))
	var m := _marea.material_override as ShaderMaterial
	m.set_shader_parameter(&"cresta", _cresta)
	m.set_shader_parameter(&"quanto", smoothstep(0.0, 1.2, _t))
	m.set_shader_parameter(&"sopra", sala.acqua + su - sala.piano)
	_ordina_tenda()
	_lei_sotto(delta, m)
	_filamento(delta, m)
	_passi_bagnati()
	# la cresta che ti raggiunge ti spinge avanti, poco
	var p := GameState.player
	if p and is_instance_valid(p) and sala.attivo and not sala.finito and absf(_cresta - sala._s_bersaglio) < 1.2 and p.global_position.y < sala.piano + 0.8:
		p.velocity += sala.direzione(sala._s_bersaglio) * 0.4 * delta * 6.0
	if sala.finito and _suono and is_instance_valid(_suono):
		Audio.dissolvi(_suono, 2.0)
		_suono = null


## Quanto è salita da quando il vetro si è rotto (m): in fretta sui gradini, poi piano.
func _salita() -> float:
	return SALE * (1.0 - pow(1.0 - clampf(_t / SALE_IN, 0.0, 1.0), 1.3)) if fase == &"entra" else 0.0


## Il getto disegnato dal lontano al vicino, dalla parte dove sta la camera (con mezzo metro di gioco: a metà non cambia di continuo).
func _ordina_tenda() -> void:
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	var u := float(sala.proietta_vicino(sala.to_local(c.global_position), _mezzo())[1])
	if absf(u) > 0.25:
		_tenda.mesh = _tende[1 if u > 0.0 else 0]


## Lei là sotto: la macchia rosa parte da dov'è lei e si allunga verso di te, ogni metro di più. Un getto la ricaccia con lei;
## chiuso il portello si spegne.
func _lei_sotto(delta: float, m: ShaderMaterial) -> void:
	var c_e := sala.lei_stato != SalaSottomarino.Lei.VIA and not sala.finito
	_rosa = move_toward(_rosa, ROSA if c_e else 0.0, delta * (0.5 if c_e else 0.9))
	if c_e:
		var io := sala._s_bersaglio
		var p := GameState.player
		var u := float(sala.proietta_vicino(sala.to_local(p.global_position), io)[1]) if p and is_instance_valid(p) else 0.0
		var k := smoothstep(_mezzo() + 8.0, sala.lunghezza() - 5.0, io)
		var s := clampf(lerpf(sala.lei_s, io, lerpf(0.30, 0.88, k)), 470.0, sala.lunghezza() - 1.0)
		var di_lato := clampf(u, -sala.canale + 0.9, sala.canale - 0.9) * lerpf(0.3, 1.0, k)
		if _rosa_s <= 0.0:
			_rosa_s = s
			_rosa_u = di_lato
		_rosa_s = lerpf(_rosa_s, s, 1.0 - exp(-3.0 * delta))
		_rosa_u = lerpf(_rosa_u, di_lato, 1.0 - exp(-1.5 * delta))
	# (respira piano: non lampeggia)
	var forza := _rosa * (0.88 + 0.12 * sin(_t * 1.9))
	m.set_shader_parameter(&"lei_dove", Vector3(_rosa_u, _rosa_s, forza))
	_luce.visible = forza > 0.01
	_luce.light_energy = 0.9 * forza
	_luce.position = sala._al(sala.punto(_rosa_s), sala.destra(_rosa_s), Vector2(_rosa_u, sala.acqua + _salita() + 0.35))


## Il filamento: vedi [constant FILO_DA]. Se lei colpisce o ti volti, si ritira subito.
func _filamento(delta: float, m: ShaderMaterial) -> void:
	const STATO := preload("res://scripts/game/stato_tunnel.gd")
	if _filo_t < 0.0:
		if STATO.filo_visto or not _filo_puo() or sala._s_bersaglio < FILO_DA or sala._s_bersaglio > FILO_FINO \
				or alta(sala._s_bersaglio) < -0.12 or _cresta < sala._s_bersaglio + 4.0 or sala._v_bersaglio < 3.0:
			return
		STATO.filo_visto = true
		_filo_t = 0.0
		var u := float(sala.proietta_vicino(sala.to_local(GameState.player.global_position), sala._s_bersaglio)[1])
		_filo_u = FILO_LATO.x if u < 0.0 else FILO_LATO.y
	_filo_t += delta
	if _filo_t < FILO_TEMPI.x + FILO_TEMPI.y and not _filo_puo():
		_filo_t = FILO_TEMPI.x + FILO_TEMPI.y
	if _filo_t < FILO_TEMPI.x:
		_filo_k = maxf(_filo_k, sin(_filo_t / FILO_TEMPI.x * PI * 0.5))
	elif _filo_t > FILO_TEMPI.x + FILO_TEMPI.y:
		_filo_k = move_toward(_filo_k, 0.0, delta / FILO_TEMPI.z)
	var punta := minf(lerpf(_rosa_s, sala._s_bersaglio + FILO_AVANTI, _filo_k), sala.lunghezza() - 0.5)
	m.set_shader_parameter(&"filo", Vector4(_filo_u, _rosa_s - 0.5, punta, _rosa * smoothstep(0.0, 0.15, _filo_k)))
	if _filo_k <= 0.0:
		_filo_t = -1.0


## Vero se il filamento può passare: lei insegue e basta (non colpisce), e tu guardi verso il portello.
func _filo_puo() -> bool:
	var p := GameState.player
	if sala.lei_stato != SalaSottomarino.Lei.INSEGUE or sala.finito or p == null or not is_instance_valid(p) or p.camera == null:
		return false
	return (-p.camera.global_basis.z).dot(sala.global_basis * sala.direzione(sala._s_bersaglio)) > 0.6


## Il volume dei passi sta sotto chi cammina, col pelo di quest'acqua, finché è sopra le banchine.
func _passi_bagnati() -> void:
	var p := GameState.player
	var qui := p != null and is_instance_valid(p) and alta(sala._s_bersaglio) > 0.05 and not sala.finito
	_passi.collision_layer = Layers.WATER_VOLUMES if qui else 0
	if qui:
		var q := sala.to_local(p.global_position)
		_passi.position = Vector3(q.x, sala.acqua + _salita() - 0.3, q.z)


## Quanto è alta l'acqua sopra le banchine a [param s] (m; 0 o meno: asciutto).
func alta(s: float) -> float:
	return sala.acqua + (_salita() if s < _cresta else 0.0) - sala.piano
