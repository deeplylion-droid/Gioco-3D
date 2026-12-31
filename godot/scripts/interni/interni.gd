extends Node3D
## Inizio del capitolo 1: corridoio del ponte inferiore (risveglio), spogliatoi con docce,
## corridoio lava-piedi con tornello e saracinesca, stanzino dei bagnini con lo zaino-pompa.
## Il corridoio è quello dello scafo della 0.8 (KitInterni), con le cabine dietro la porta stagna (CabineARichiesta); le altre
## stanze sono quelle della 0.6.1.
## Modelli: assets/ambienti_interni/*.gltf (sorgente e script in assets_src/ambienti_interni).
##
## Da sola (scena principale o F3) crea il giocatore sdraiato nel corridoio, l'Environment e
## fa la scena del risveglio. Dentro la sala principale si mette [member giocatore_proprio] a
## falso: giocatore ed Environment sono quelli della sala (vedi scenes/interni/README.md).
##
## Gameplay della tappa 2 (docs/livello/capitolo1.md):
## - zaino-pompa sulla rastrelliera dello stanzino;
## - si aspira l'acqua dalla vasca lava-piedi;
## - il getto colpisce il pulsante del tornello dietro il vetro rotto: il tornello si sblocca;
## - il getto tenuto sulla turbina alza la saracinesca, che resta su: si passa nella sala;
## - tensione: le docce si aprono da sole tutte insieme e poi si chiudono; un armadietto sbatte.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const NEON_SCRIPT := preload("res://addons/grafica/neon.gd")
const LUCE_EMERGENZA_SCRIPT := preload("res://addons/grafica/luce_emergenza.gd")

## Vero quando la scena gira da sola: crea giocatore ed Environment.
@export var giocatore_proprio := true
## Il giocatore parte sdraiato e si rialza (solo all'inizio, non dopo un checkpoint).
@export var risveglio_animato := true
## Secondi delle docce che si aprono da sole.
@export var durata_docce := 6.0

@onready var ambienti: Node3D = $Ambienti
@onready var corridoio: Node3D = $Ambienti/Corridoio
@onready var spogliatoi: Node3D = $Ambienti/Spogliatoi
@onready var stanzino: Node3D = $Ambienti/Stanzino
@onready var pulsante_tornello: WaterButton = $Meccanismi/PulsanteTornello
@onready var blocco_tornello: StaticBody3D = $Meccanismi/BloccoTornello
@onready var passaggio_tornello: Area3D = $Meccanismi/PassaggioTornello
@onready var perno_turbina: Node3D = $Meccanismi/PernoTurbina
@onready var risveglio: Marker3D = $Gioco/Risveglio
@onready var risveglio_squalo: RisveglioSqualo = $Gioco/RisveglioSqualo
@onready var trigger_docce: Area3D = $Gioco/DocceDaSole
@onready var trigger_armadietto: Area3D = $Gioco/ArmadiettoSbatte

var tornello_sbloccato := false
var docce_aperte := false
var _docce: Array[Node] = []
var _vapore: Node
var _docce_fatte := false
var _armadietto_fatto := false
var _tornello_in_giro := false


func _ready() -> void:
	# le cose delle altre squadre, a zona pronta (innesti/LEGGIMI.md)
	Innesti.monta_dopo(self, &"interni")
	add_to_group(&"persist")
	# (un pezzo per fotogramma quando si entra dalla schermata di caricamento, se no tutti adesso: CodaSala)
	for pezzo: Callable in [MaterialiInterni.applica.bind(ambienti), KitInterni.applica.bind(ambienti, global_position), MaterialiInterni.metti_decal.bind(self),
			_prepara_ambienti, _rastrelliera, _prepara_luci, KitInterni.accendi.bind(self), _prepara_docce, KitInterni.meccanismi.bind(self, ambienti),
			_collega]:
		CodaSala.fai(self, pezzo)


func _collega() -> void:
	pulsante_tornello.pressed.connect(_sblocca_tornello)
	passaggio_tornello.body_entered.connect(_on_passaggio_tornello)
	trigger_docce.body_entered.connect(_on_trigger_docce)
	trigger_armadietto.body_entered.connect(_on_trigger_armadietto)
	CodaSala.dopo(self, _polaroid_sportello)
	if giocatore_proprio:
		_crea_ambiente()
		_crea_giocatore()


# --- Modelli ---------------------------------------------------------------------------------

func _prepara_ambienti() -> void:
	# Pozze: superficie scura e lucidissima, semitrasparente (riflette con SSR e sonda).
	var pozza := StandardMaterial3D.new()
	pozza.albedo_color = Color(0.04, 0.05, 0.05, 0.55)
	pozza.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pozza.roughness = 0.02
	pozza.metallic = 0.2
	pozza.metallic_specular = 0.8
	for n in ambienti.find_children("acqua_pozz*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).material_override = pozza
		(n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Neon spenti: il diffusore del modello non deve brillare.
	var spento := StandardMaterial3D.new()
	spento.albedo_color = Color(0.62, 0.64, 0.62)
	spento.roughness = 0.35
	for n in ambienti.find_children("*_tubi", "MeshInstance3D", true, false):
		(n as MeshInstance3D).material_override = spento
	# Ante colorate degli armadietti (stile B): tinta sopra la texture del modello.
	for n in ambienti.find_children("armadietti_*", "MeshInstance3D", true, false):
		var colore := Color.WHITE
		if "_giallo" in n.name:
			colore = Color(1.25, 1.0, 0.35)
		elif "_rosso" in n.name:
			colore = Color(1.35, 0.45, 0.4)
		else:
			continue
		var mi := n as MeshInstance3D
		var base := mi.mesh.surface_get_material(0) as BaseMaterial3D
		if base:
			var t := base.duplicate() as BaseMaterial3D
			t.albedo_color = colore
			mi.material_override = t
	# L'acqua della vasca lava-piedi la disegna l'addon acqua (Acqua/AcquaLavapiedi).
	var lp := spogliatoi.find_child("acqua_lavapiedi", true, false)
	if lp:
		lp.visible = false
	# Vetri sporchi trasparenti: dietro il vetro rotto si deve vedere il pulsante del tornello.
	# Sporco e riflessi sui bordi (shaders/interni/vetro_sporco.gdshader): prima era quasi invisibile e la
	# finestra del gabbiotto sembrava vuota. Il bordo del buco e le crepe sono più chiari e quasi opachi.
	var vetro := ShaderMaterial.new()
	vetro.shader = preload("res://shaders/interni/vetro_sporco.gdshader")
	vetro.set_shader_parameter("rumore", load("res://assets/ambienti_interni/shader_tex/rumore.png"))
	var bordo := StandardMaterial3D.new()
	bordo.albedo_color = Color(0.8, 0.88, 0.86, 0.75)
	bordo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bordo.roughness = 0.15
	bordo.cull_mode = BaseMaterial3D.CULL_DISABLED
	for n in ambienti.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count() if mi.mesh else 0:
			var m := mi.mesh.surface_get_material(i)
			if m and m.resource_name.begins_with("vetro_sporco"):
				mi.set_surface_override_material(i, vetro)
			elif m and m.resource_name.begins_with("vetro_bordo"):
				mi.set_surface_override_material(i, bordo)
	# Vetri: niente ombre (altrimenti le luci rosse non passano dagli oblò).
	for n in ambienti.find_children("*vetro*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# La girante della turbina gira dentro il suo perno (asse Z del perno = asse della ruota).
	var ruota := spogliatoi.find_child("turbina_saracinesca", true, false) as Node3D
	if ruota:
		ruota.reparent(perno_turbina, true)


# --- Luci: neon dell'addon grafica e luci d'emergenza ------------------------------------------

## La lampada sopra la vasca lava-piedi davanti ai tornelli (scelta dell'utente del 18 ottobre, senza
## più la torcia): una plafoniera come le altre degli spogliatoi (la stessa del modello, appesa al
## soffitto), sempre accesa, con una luce bianca fredda da servizio sulla vasca e sui tornelli.
## Il punto è il centro della cima della cassa: appesa sotto l'ordinata del soffitto a y 13,86 (Blender), a 2,54 m, come
## la plafoniera neon_spogliatoi_4 del modello sotto la sua. Prima la cima si calcolava con la y locale della cassa,
## che è ruotata e scalata: la lampada finiva fra 2,20 e 2,30 m, dentro il tubo delle docce lava-piedi (controllo di
## posizionamento del 18 dicembre).
const LAMPADA_TORNELLI := Vector3(9.7, 2.54, -13.4)   # sotto l'ordinata sopra il centro della vasca
## La luce della lampada resta dov'era prima (2,17 m, sotto il tubo delle docce che passa a 2,28-2,33 m): dentro la
## lampada, salita a 2,44-2,54 m, il tubo a pochi centimetri le faceva un'ombra grande sulla vasca, che da chiara diventava
## scura (collaudo della revisione, 21 dicembre). La luce non si vede: si vede la lampada accesa.
const LUCE_TORNELLI := Vector3(9.7, 2.167, -13.4)


## La rastrelliera gialla dello stanzino (revisione del giro, 22 dicembre: lo zaino e i due salvagenti non erano appesi a
## niente; scelta C del coordinatore). I ganci del modello pendono dalla barra a 1,5 m e si aprono verso il muro: il fondo
## della U è a 1,30 m, il filo largo 3,5 cm, la luce fra i bracci 11,7 cm. Qui sotto, per ognuno, il punto più alto del
## filo nel fondo della U (misurato sui vertici della rastrelliera, nello spazio degli interni).
const GANCIO_ZAINO := Vector3(14.728, 1.333, -8.157)
const GANCI_SALVAGENTI := {"salvagente_rastrelliera_1": Vector3(14.723, 1.333, -7.750),
		"salvagente_rastrelliera_2": Vector3(14.723, 1.333, -9.082)}
## Il punto dello zaino che sta sul gancio: il sotto dell'arco del manico, 51,5 cm sopra l'origine e 10 cm di lato (nello
## spazio dello zaino; nel mondo il manico è verso -z). Lo zaino va col manico sul gancio, il corpo fra il telaio e il muro.
const MANICO_ZAINO := Vector3(-0.10, 0.515, 0.0)
## Quanto scendono i salvagenti, appesi col cordino: senza, la cima dell'anello stava alla quota del gancio.
const CALO_SALVAGENTI := 0.15
## Il cordino: raggio del cordino, del filo del gancio e del tubo del salvagente (ambienti1_build.py: toro 0,28 x 0,08).
const CORDINO_R := 0.006
const FILO_GANCIO_R := 0.0175
const SALVAGENTE_R := 0.28
const SALVAGENTE_TUBO := 0.08


func _rastrelliera() -> void:
	var ras := ambienti.find_child("rastrelliera_zaino", true, false) as Node3D
	if ras == null:
		return
	var zaino := get_node_or_null(^"Zaino") as Node3D
	if zaino:
		var g := _gancio(ras, "GancioZaino", GANCIO_ZAINO + Vector3.UP * 0.002)
		var prima := zaino.position
		# senza cambiare padre: lo zaino preso si ricorda col suo percorso (PackPickup, GameState.persist_key)
		Posa.appendi_per(zaino, g, MANICO_ZAINO)
		var luce := get_node_or_null(^"LuceZaino") as Node3D
		if luce:
			luce.position += Vector3(0, 0, zaino.position.z - prima.z)
	var corda := StandardMaterial3D.new()
	corda.albedo_color = Color(0.09, 0.08, 0.07)
	corda.roughness = 0.9
	for nome in GANCI_SALVAGENTI:
		var anello := ambienti.find_child(nome, true, false) as MeshInstance3D
		if anello == null:
			continue
		var g := _gancio(ras, "Gancio_" + nome, GANCI_SALVAGENTI[nome])
		anello.global_position -= Vector3.UP * CALO_SALVAGENTI
		var c := _cordino(anello, g.global_position + Vector3.DOWN * FILO_GANCIO_R)
		c.name = "cordino_" + nome
		c.material_override = corda
		g.add_child(c)
		c.global_transform = Transform3D.IDENTITY


func _gancio(ras: Node3D, nome: String, punto: Vector3) -> Marker3D:
	var g := Marker3D.new()
	g.name = nome
	ras.add_child(g)
	g.global_position = to_global(punto)
	return g


## Il cordino del salvagente, un anello chiuso: passa sopra il filo del gancio ([param filo]: il centro del filo nel
## fondo della U; il filo va lungo la x), scende e gira intorno al tubo del salvagente dentro il buco, nel punto del tubo
## verso il gancio. La mesh è nello spazio del gancio.
func _cordino(anello: MeshInstance3D, filo: Vector3) -> MeshInstance3D:
	var box := anello.global_transform * anello.get_aabb()
	var o := box.get_center()
	var n := Vector3.RIGHT   # l'asse del salvagente (il lato sottile della sua aabb)
	var w := filo - o
	w -= n * w.dot(n)
	var rr := w.normalized()
	var p := o + rr * SALVAGENTE_R   # centro del tubo verso il gancio
	var rw := SALVAGENTE_TUBO + CORDINO_R
	# il gancio nel piano (n, rr) del tubo, e i due punti dove il cordino lascia il tubo
	var hu := (filo - p).dot(n)
	var hv := (filo - p).dot(rr)
	var fh := atan2(hv, hu)
	var al := acos(clampf(rw / Vector2(hu, hv).length(), -1.0, 1.0))
	var sul_tubo := func(f: float) -> Vector3: return p + rw * (cos(f) * n + sin(f) * rr)
	var ta := fh + al
	var tb := fh - al + TAU
	var punti := PackedVector3Array()
	var rf := FILO_GANCIO_R + CORDINO_R
	var sopra_filo := func(t: float) -> Vector3: return filo + rf * Vector3(0, cos(t), sin(t))
	# lato +z del filo: verso il punto di attacco col z più grande
	var za: float = sul_tubo.call(ta).z
	var zb: float = sul_tubo.call(tb).z
	var primo := ta if za >= zb else tb
	var ultimo := tb if za >= zb else ta
	for k in range(-5, 6):
		punti.append(sopra_filo.call(deg_to_rad(-20.0 * k)))   # da +z a -z sopra il filo
	var da: Vector3 = punti[punti.size() - 1]
	var a: Vector3 = sul_tubo.call(ultimo)
	for k in range(1, 6):
		punti.append(da.lerp(a, k / 6.0))
	# intorno al tubo, la via lunga (davanti e dentro il buco)
	var giro := wrapf(primo - ultimo, 0.0, TAU)
	if wrapf(fh - ultimo, 0.0, TAU) < giro:   # quel verso passa dal lato del gancio: l'altro
		giro -= TAU
	for k in 17:
		punti.append(sul_tubo.call(ultimo + giro * k / 16.0))
	var b: Vector3 = punti[0]
	var c: Vector3 = sul_tubo.call(primo)
	for k in range(1, 6):
		punti.append(c.lerp(b, k / 6.0))
	return _tubo_chiuso(punti, CORDINO_R)


## Un tubo chiuso lungo [param punti] (nel mondo): la mesh è nello spazio del mondo, il nodo va messo con la
## trasformazione globale identità.
func _tubo_chiuso(punti: PackedVector3Array, r: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lati := 6
	var n := punti.size()
	var tan0 := (punti[1] - punti[n - 1]).normalized()
	var u := tan0.cross(Vector3.UP if absf(tan0.y) < 0.9 else Vector3.RIGHT).normalized()
	var anelli: Array[PackedVector3Array] = []
	for i in n:
		var t := (punti[(i + 1) % n] - punti[(i - 1 + n) % n]).normalized()
		u = (u - t * u.dot(t)).normalized()
		var v := t.cross(u)
		var a := PackedVector3Array()
		for k in lati:
			var f := TAU * k / lati
			a.append(punti[i] + (cos(f) * u + sin(f) * v) * r)
		anelli.append(a)
	for i in n:
		var a := anelli[i]
		var b := anelli[(i + 1) % n]
		for k in lati:
			var k2 := (k + 1) % lati
			for q in [a[k], b[k], b[k2], a[k], b[k2], a[k2]]:
				st.add_vertex(q)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	return mi


func _lampada_tornelli() -> void:
	var cassa := ambienti.find_child("neon_spogliatoi_4", true, false) as MeshInstance3D
	var tubi := ambienti.find_child("neon_spogliatoi_4_tubi", true, false) as MeshInstance3D
	if cassa == null or tubi == null:
		return
	var neon: Node3D = NEON_SCRIPT.new()
	neon.name = "LampadaTornelli"
	neon.set(&"colore", Color(0.85, 0.93, 1.0))
	# come la cassa del modello, spostata con la cima al centro in LAMPADA_TORNELLI (la sua aabb nello spazio di questo
	# nodo: la cassa è ruotata, e la sua y locale non è l'altezza)
	var rel := global_transform.affine_inverse() * cassa.global_transform
	var box := rel * cassa.get_aabb()
	var su := Vector3(box.get_center().x, box.end.y, box.get_center().z)
	neon.transform = Transform3D(rel.basis, rel.origin + LAMPADA_TORNELLI - su)
	for m in [cassa, tubi]:
		var copia := MeshInstance3D.new()
		copia.name = String(m.name).replace("neon_spogliatoi_4", "lampada")
		copia.mesh = m.mesh   # senza il materiale "spento" dei tubi: il diffusore resta acceso
		neon.add_child(copia)
	var luce := OmniLight3D.new()
	luce.name = "Luce"
	luce.light_color = Color(0.85, 0.93, 1.0)
	luce.light_energy = 1.6
	luce.omni_range = 6.5
	luce.light_volumetric_fog_energy = 0.4
	luce.shadow_enabled = true
	luce.position = neon.transform.affine_inverse() * LUCE_TORNELLI
	neon.add_child(luce)
	add_child(neon)


## Nel lava-piedi la ceramica bagnata e l'acciaio dei tornelli hanno qualcosa da riflettere: la stanza stessa, fotografata una volta sola al
## caricamento (la luce lì è ferma). Bassa: deve far luccicare, non schiarire.
func _riflessi_lavapiedi() -> void:
	var s := ReflectionProbe.new()
	s.name = "RiflessiLavapiedi"
	s.size = Vector3(2.2, 2.6, 9.5)
	s.box_projection = true
	s.interior = true
	s.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	s.intensity = 0.9
	s.max_distance = 12.0
	s.blend_distance = 0.4
	add_child(s)
	s.position = Vector3(9.7, 1.1, -15.95)


## La Polaroid 2 attaccata con lo scotch fuori dallo sportello chiuso dell'armadietto rosso, sotto la lampada
## rossa degli spogliatoi, sulle feritoie (scelta A dell'utente, 23 ottobre): prima stava sul ripiano
## dell'armadietto aperto, e al buio era nero pieno. Le feritoie (15 x 21 cm, alette che sporgono 2 cm) sono l'unico
## posto dello sportello alto dove la foto ci sta senza coprire la targhetta: accanto restano 6 cm di lamiera. La
## foto guarda il corridoio degli armadietti (+X), con la cima in alto, e poggia sulle punte delle alette: Posa la
## mette a contatto in nove punti del retro e vale il più sporgente. Lo scotch sono due pezzetti sul bordo alto,
## dalla foto alle alette, e se ne vanno con lei quando la raccogli.
const POLAROID_SPORTELLO := Vector3(3.56, 1.65, -7.08)   # davanti alle feritoie di armadietti_ovest_09_rosso
const SCOTCH_COLORE := Color(0.95, 0.92, 0.8, 0.55)


func _polaroid_sportello() -> void:
	var pol := get_node_or_null(^"Polaroid/Polaroid02") as Node3D
	if pol == null:
		return
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_instance_valid(pol) or not pol.is_inside_tree():
		return
	# la faccia della foto (Y locale) verso +X, la cima (Z locale) in alto
	# (coordinate degli interni: dentro la sala principale sono spostati)
	pol.global_transform = global_transform * Transform3D(Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)),
		POLAROID_SPORTELLO)
	var fuori_verso := global_basis * Vector3.RIGHT
	# il retro della foto è 0,8 mm sotto l'origine: a contatto con l'aletta più sporgente fra nove punti del retro
	var punto := Node3D.new()
	add_child(punto)
	var fuori := -INF
	pol.visible = false   # Posa guarda le mesh visibili: la foto stessa non è il sostegno
	# (le mesh lì attorno, una volta sola: nove raggi su tutte quelle della sala erano 90 ms)
	var vicine := Posa.mesh_vicine(punto, AABB(pol.global_position, Vector3.ZERO).grow(3.1))
	for u in [-0.04, 0.0, 0.04]:
		for v in [-0.05, 0.0, 0.05]:
			punto.global_position = pol.global_transform * Vector3(u, 0.0, v)
			if Posa.fissa_al_muro(punto, fuori_verso, 0.0, false, [], vicine):
				fuori = maxf(fuori, punto.global_position.dot(fuori_verso))
	punto.queue_free()
	pol.visible = true
	if fuori == -INF:
		push_warning("Polaroid 2: lo sportello dell'armadietto non si trova")
	else:
		pol.global_position += fuori_verso * (fuori + 0.0008 - pol.global_position.dot(fuori_verso))
	var mat := StandardMaterial3D.new()
	mat.albedo_color = SCOTCH_COLORE
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.3
	var striscia := BoxMesh.new()
	striscia.size = Vector3(0.016, 0.0003, 0.03)
	striscia.material = mat
	# dal bordo alto della foto (8 mm dentro, sulla faccia) allo sportello (2 cm fuori), un po' inclinato
	var da := Vector3(0, 0.0032, 0.0535 - 0.008)
	var a := Vector3(0, -0.0003, 0.0535 + 0.02)
	for i in 2:
		var x := -0.027 if i == 0 else 0.027
		var scotch := MeshInstance3D.new()
		scotch.name = "Scotch%d" % (i + 1)
		scotch.mesh = striscia
		scotch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var centro := (da + a) * 0.5 + Vector3(x, 0, 0)
		var lungo := (a - da).normalized()
		scotch.transform = Transform3D(Basis(Vector3.RIGHT, lungo.cross(Vector3.RIGHT), lungo), centro)
		pol.add_child(scotch)


func _prepara_luci() -> void:
	# Neon accesi che sfarfallano: il tubo del modello diventa una lampada Neon con la sua luce.
	for tubo in ambienti.find_children("*_tubo_sfarfalla", "MeshInstance3D", true, false):
		var neon: Node3D = NEON_SCRIPT.new()
		neon.name = String(tubo.name).replace("_tubo_sfarfalla", "_neon")
		neon.set(&"modalita", 1)          # SFARFALLA
		neon.set(&"colore", Color(0.78, 1.0, 0.9))
		# Il Neon va montato completo (tubo del modello + luce) PRIMA di entrare nella scena:
		# se entra vuoto si costruisce da solo un'altra plafoniera con un'altra luce (neon doppi)
		# e non vede la luce aggiunta dopo (che quindi non sfarfallava).
		var genitore := tubo.get_parent()
		neon.transform = (tubo as Node3D).transform
		genitore.remove_child(tubo)
		neon.add_child(tubo)
		(tubo as Node3D).transform = Transform3D.IDENTITY
		var luce := OmniLight3D.new()
		luce.light_color = Color(0.78, 1.0, 0.9)
		luce.light_energy = 0.7
		luce.omni_range = 5.0
		luce.light_volumetric_fog_energy = 0.3
		luce.shadow_enabled = true
		luce.position = Vector3(0, -0.15, 0)
		neon.add_child(luce)
		genitore.add_child(neon)
	_lampada_tornelli()
	_riflessi_lavapiedi()
	# La lucina del pulsante del tornello: solo un alone sul pulsante.
	var spia := ambienti.find_child("luce_pulsante_tornello", true, false) as OmniLight3D
	if spia:
		spia.light_energy = 0.4
		spia.omni_range = 1.2
		spia.shadow_enabled = false
	# Le luci rosse del modello diventano LuceEmergenza (lampada del modello, luce dell'addon).
	# (le stanze si contano dopo le otto che c'erano nel corridoio della 0.6.1, anche se quello nuovo ne ha tre: chi fa ombra e chi
	# pulsa negli spogliatoi e nello stanzino resta chi era)
	var i := 0
	for l in ambienti.find_children("luce_emergenza_*_luce", "Light3D", true, false):
		if i < 8 and l.get_parent().name != &"Corridoio":
			i = 8
		var le: Node3D = LUCE_EMERGENZA_SCRIPT.new()
		le.name = String(l.name).replace("_luce", "_rossa")
		# Una ogni quattro pulsa piano; quella sopra la porta della sala pompe pure.
		var pulsa := i % 4 == 3 or String(l.name) == "luce_emergenza_04_luce"
		le.set(&"modalita", 1 if pulsa else 0)
		le.set(&"energia", 2.0)
		le.set(&"portata", 6.0)
		le.set(&"energia_nebbia", 0.4)
		le.set(&"ombre", i % 2 == 0)
		l.get_parent().add_child(le)
		le.global_position = l.global_position
		# La luce importata resta ma spenta (l'addon grafica la tiene già in elenco).
		l.visible = false
		CodaSala.dopo(self, _nascondi_lampada_addon.bind(le))
		i += 1


## La LuceEmergenza crea una sua lampada: qui c'è già quella a gabbia del modello. Si toglie (non solo nascosta:
## così non resta in memoria e il controllo di posizionamento non la conta).
func _nascondi_lampada_addon(le: Node) -> void:
	for m in le.find_children("*", "MeshInstance3D", false, false):
		m.queue_free()


# --- Docce ---------------------------------------------------------------------------------

func _prepara_docce() -> void:
	var bocchetta := preload("res://addons/acqua/scenes/bocchetta.tscn")
	for e in spogliatoi.find_children("emit_doccia_*", "", true, false):
		var b: Node3D = bocchetta.instantiate()
		b.name = String(e.name).replace("emit_", "getto_")
		b.set(&"exit_speed", 0.6)
		b.set(&"drops_per_second", 220)
		b.set(&"stream_width", 0.12)
		add_child(b)
		# Asse -Z della bocchetta verso il basso.
		b.global_transform = Transform3D(Basis.from_euler(Vector3(-PI / 2, 0, 0)), (e as Node3D).global_position)
		_docce.append(b)
	var v := spogliatoi.find_child("emit_vapore_docce", true, false) as Node3D
	if v:
		_vapore = preload("res://addons/grafica/vapore.gd").new()
		_vapore.set(&"portata", 1.2)
		_vapore.set(&"raggio", 1.8)
		_vapore.set(&"altezza", 1.6)
		add_child(_vapore)
		(_vapore as Node3D).global_position = v.global_position - Vector3(0, 1.4, 0)
	apri_docce(false)


## Apre o chiude tutte le docce (getti e vapore).
func apri_docce(aperte: bool) -> void:
	docce_aperte = aperte
	for b in _docce:
		b.set(&"always_on", aperte)
	if _vapore:
		(_vapore as Node3D).visible = aperte
		_vapore.set_process(aperte)


func _on_trigger_docce(body: Node3D) -> void:
	if _docce_fatte or not body is Player:
		return
	_docce_fatte = true
	apri_docce(true)
	await get_tree().create_timer(durata_docce).timeout
	apri_docce(false)


# --- Armadietto che sbatte (falso spavento) ---------------------------------------------------

func _on_trigger_armadietto(body: Node3D) -> void:
	if _armadietto_fatto or not body is Player:
		return
	var anta := spogliatoi.find_child("armadietto_sbatte_anta", true, false) as Node3D
	if anta == null:
		return
	_armadietto_fatto = true
	_sbatti_anta(anta, true)


## L'anta gira intorno al cardine vero (cardine_armadietto_sbatte, sullo spigolo del fronte): la sua origine non sta
## sul cardine, e girata intorno all'origine finiva dentro il suo armadietto (collaudo del 23 ottobre). Senza
## animazione (checkpoint ricaricato dopo il colpo) va subito a fine corsa.
func _sbatti_anta(anta: Node3D, animata: bool) -> void:
	var chiusa := anta.transform
	var cardine := spogliatoi.find_child("cardine_armadietto_sbatte", true, false) as Node3D
	var perno := anta.get_parent_node_3d().to_local(cardine.global_position) if cardine else anta.position
	var gira := func(ang: float) -> void:
		var verso := Transform3D(Basis.IDENTITY, perno)
		anta.transform = verso * Transform3D(Basis(Vector3.UP, ang), Vector3.ZERO) * verso.affine_inverse() * chiusa
	if not animata:
		gira.call(-deg_to_rad(81.0))
		_collisione_anta(anta)
		return
	var t := create_tween()
	# (parte già socchiusa di 4 gradi; l'anta larga quanto il vano gira sullo spigolo del fronte: oltre i 90 gradi
	# entrerebbe nell'armadietto accanto, quindi sbatte fino a 88 e si ferma a 85, come le altre ante aperte)
	t.tween_method(gira, 0.0, -deg_to_rad(84.0), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_method(gira, -deg_to_rad(84.0), -deg_to_rad(70.0), 0.25).set_trans(Tween.TRANS_SINE)
	t.tween_method(gira, -deg_to_rad(70.0), -deg_to_rad(81.0), 0.4).set_trans(Tween.TRANS_SINE)
	# aperta sporge nello spogliatoio: si urta come le altre ante aperte (controllo di posizionamento). La
	# collisione arriva a fine corsa, così l'anta che si apre non spinge il giocatore.
	t.tween_callback(_collisione_anta.bind(anta))


func _collisione_anta(anta: Node3D) -> void:
	var mi := anta as MeshInstance3D
	if mi == null or mi.mesh == null or anta.has_node(^"Collisione"):
		return
	var corpo := StaticBody3D.new()
	corpo.name = "Collisione"
	corpo.collision_layer = Layers.WORLD
	corpo.collision_mask = 0
	var forma := CollisionShape3D.new()
	var box := BoxShape3D.new()
	var a := mi.mesh.get_aabb()
	box.size = a.size
	forma.shape = box
	forma.position = a.get_center()
	corpo.add_child(forma)
	anta.add_child(corpo)


# --- Tornello ------------------------------------------------------------------------------

func _sblocca_tornello() -> void:
	if tornello_sbloccato:
		return
	tornello_sbloccato = true
	blocco_tornello.process_mode = Node.PROCESS_MODE_DISABLED
	var spia := spogliatoi.find_child("luce_pulsante_tornello", true, false) as Light3D
	if spia:
		spia.light_color = Color(0.2, 1.0, 0.3)


func _on_passaggio_tornello(body: Node3D) -> void:
	if not tornello_sbloccato or _tornello_in_giro or not body is Player:
		return
	var rotore := spogliatoi.find_child("tornello_rotore", true, false) as Node3D
	if rotore == null:
		return
	_tornello_in_giro = true
	var t := create_tween()
	t.tween_property(rotore, "rotation:y", rotore.rotation.y - TAU / 3.0, 0.9).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func(): _tornello_in_giro = false)


## Stato per i checkpoint (gruppo "persist").
func save_state() -> Dictionary:
	return {"tornello": tornello_sbloccato, "docce": _docce_fatte, "armadietto": _armadietto_fatto}


func load_state(data: Dictionary) -> void:
	_docce_fatte = bool(data.get("docce", false))
	var gia := _armadietto_fatto
	_armadietto_fatto = bool(data.get("armadietto", false))
	# l'armadietto ha già sbattuto: l'anta resta aperta (prima, ricaricando, tornava chiusa)
	if _armadietto_fatto and not gia and spogliatoi:
		var anta := spogliatoi.find_child("armadietto_sbatte_anta", true, false) as Node3D
		if anta:
			_sbatti_anta(anta, false)
	if bool(data.get("tornello", false)):
		_sblocca_tornello()


# --- Da sola: Environment, giocatore e risveglio ----------------------------------------------

func _crea_ambiente() -> void:
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	var env: Environment = AmbienteHorror.crea(false)
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.6, 0.7)
	env.ambient_light_energy = 0.1
	env.tonemap_exposure = 0.8
	env.glow_intensity = 0.35
	we.environment = env
	add_child(we)


func _crea_giocatore() -> void:
	if GameState.player and is_instance_valid(GameState.player):
		return
	var nuovo_livello: bool = GameState.snapshot.get("scene", "") != scene_file_path
	var p: Player = PLAYER_SCENE.instantiate()
	p.name = "Player"
	p.transform = risveglio.global_transform
	add_child(p)
	# Lo zaino si trova nello stanzino: si parte senza, anche dopo un checkpoint.
	if p.water_pack:
		p.water_pack.start_equipped = false
		if not p.has_item(&"zaino_pompa"):
			p.water_pack.set_equipped(false, false)
			p.water_pack.set_tank_amount(0.0)
	if nuovo_livello and risveglio_animato and not Game.is_automated():
		fai_risveglio(p)


## Il risveglio: il giocatore si sveglia per terra con il mostro-squalo addosso (GDD, "L'inizio con il
## mostro-squalo"; scripts/interni/risveglio_squalo.gd). Senza la scena dello squalo: la camera parte
## sdraiata, guarda il soffitto e si rialza. Nelle prove automatiche (test, scatti) la scena dello squalo
## parte solo con [param con_squalo]: dura più di 13 secondi.
## Il checkpoint del risveglio (lì dove ci si sveglia) conta solo a scena finita: chi esce durante la scena la rivede
## da capo, chi riparte da lì no.
func fai_risveglio(p: Player, con_squalo := not Game.is_automated() or RisveglioSqualo.forza_nei_test) -> void:
	_checkpoint_risveglio(false)
	var squalo := get_node_or_null(^"Gioco/RisveglioSqualo") as RisveglioSqualo
	if squalo and con_squalo:
		if not squalo.finito.is_connected(_fine_risveglio):
			squalo.finito.connect(_fine_risveglio, CONNECT_ONE_SHOT)
		squalo.avvia(p)
		return
	_risveglio_semplice(p)


func _fine_risveglio() -> void:
	_checkpoint_risveglio(true)


func _checkpoint_risveglio(attivo: bool) -> void:
	var cp := get_node_or_null(^"Gioco/CheckpointRisveglio") as Checkpoint
	if cp == null:
		return
	cp.monitoring = attivo
	if attivo:
		GameState.reach_checkpoint(cp)


func _risveglio_semplice(p: Player) -> void:
	p.input_enabled = false
	var cam := p.camera
	var yaw := p.yaw
	cam.position.y = -1.35
	cam.rotation.z = deg_to_rad(75.0)
	p.set_look(yaw, deg_to_rad(70.0))
	var t := create_tween().set_parallel(true)
	t.tween_interval(1.2)
	t.chain().tween_property(cam, "rotation:z", 0.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(cam, "position:y", 0.0, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_method(func(a: float): p.set_look(yaw, a), deg_to_rad(70.0), 0.0, 2.4).set_trans(Tween.TRANS_SINE)
	t.chain().tween_callback(func():
		p.input_enabled = true
		_fine_risveglio())
