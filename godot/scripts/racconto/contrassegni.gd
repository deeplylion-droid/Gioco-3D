class_name Contrassegni
extends RefCounted
## I segni del racconto pronti da appoggiare: contrassegni, disegni bianchi, contorno, targhette, orme.
##
## Ogni bambino ha un disegnino al posto del nome, come all'asilo. Il cubo non ne ha. Mai dentro un enigma.
## Tutto quello che esce da qui guarda verso +Z e sta a 2 mm dal muro: si mette la radice sul muro, col +Z in fuori.

const CARTELLA := "res://assets/racconto/"
## L'ordine dell'atlante (4 x 2) e del quadro della stazione. La balena è l'ultima della fila, la più piccola.
const ID: Array[StringName] = [&"margherita", &"berretto", &"squalo", &"aquilone", &"ape", &"balena", &"treccia", &"fiocco"]
## I due che mancano ancora.
const MANCANO: Array[StringName] = [&"treccia", &"fiocco"]

## Le targhette (atlante 6 x 6): che cosa c'è in ogni cella.
const TARGHETTE_FRESCHE := [0, 1, 2, 3, 4, 5]
const TARGHETTA_BALENA := 6
const TARGHETTE_RASCHIATE := [7, 8]
const TARGHETTE_SBIADITE := [9, 32]
const TARGHETTA_VUOTA := 33
const LATO_TARGHETTA := 0.07

## I disegni sul muro e quanto sono larghi (m): l'altezza viene dalla texture. Mai più grandi: il tratto è quello di un pastello vero.
const DISEGNI := {&"bianco_otto": 2.36, &"bianco_letti": 1.96, &"bianco_corde": 1.24, &"bianco_riga": 1.30, &"bianco_torna": 2.13, &"colori_sei": 1.77}
## Il contorno del risveglio e del lenzuolo (m): x dalla testa ai piedi, y di traverso.
const CONTORNO := Vector2(2.0, 1.0)
## Le due misure dello stesso piede (m): lungo la tua, lungo l'altra. Larghe la metà.
const ORMA_GRANDE := 0.26
const ORMA_PICCOLA := 0.19

static var _materiali := {}


static func atlante(bianco := false) -> Texture2D:
	return load(CARTELLA + ("contrassegni_bianchi.png" if bianco else "contrassegni.png"))


## Il ritaglio dell'atlante (UV da 0 a 1) del contrassegno [param id].
static func uv(id: StringName) -> Rect2:
	var i := ID.find(id)
	assert(i >= 0, "contrassegno sconosciuto: %s" % id)
	return Rect2((i % 4) * 0.25, (i / 4) * 0.5, 0.25, 0.5)


static func uv_targhetta(cella: int) -> Rect2:
	return Rect2((cella % 6) / 6.0, (cella / 6) / 6.0, 1.0 / 6.0, 1.0 / 6.0)


## Un contrassegno di [param lato] metri.
static func segno(id: StringName, lato := 0.12, bianco := false) -> MeshInstance3D:
	return quadro(atlante(bianco), Vector2(lato, lato), uv(id), String(id).capitalize())


## Una targhetta di cartoncino (vedi le costanti TARGHETTA...).
static func targhetta(cella: int) -> MeshInstance3D:
	return quadro(load(CARTELLA + "targhette.png"), Vector2(LATO_TARGHETTA, LATO_TARGHETTA), uv_targhetta(cella), "Targhetta%02d" % cella)


## L'omino arancione: si mette davanti alla targhetta della balena, 2 mm più in fuori e 14 mm a sinistra: resta scoperta solo la coda.
static func omino() -> MeshInstance3D:
	return quadro(load(CARTELLA + "targhetta_omino.png"), Vector2(0.058, 0.058), Rect2(0, 0, 1, 1), "OminoArancione")


static func texture_disegno(nome: StringName) -> Texture2D:
	return load(CARTELLA + String(nome) + ".png")


static func misura_disegno(nome: StringName) -> Vector2:
	var t := texture_disegno(nome)
	var l: float = DISEGNI[nome]
	return Vector2(l, l * t.get_height() / t.get_width())


## Il contorno a pastello, steso a terra: +X dalla testa ai piedi, la faccia in su.
static func contorno() -> MeshInstance3D:
	var m := quadro(load(CARTELLA + "contorno_arancione.png"), CONTORNO, Rect2(0, 0, 1, 1), "ContornoArancione")
	m.rotation.x = -PI / 2.0
	m.position = Vector3(0, 0.002, 0)
	return m


## Una fila di orme bagnate da [param da] ad [param a] (sistema di [param padre], sul pavimento). [param piccole]: quelle dell'altra misura.
## [param uniti]: l'ultima coppia è a piedi pari. Rende i Decal, dal primo all'ultimo passo.
static func orme(padre: Node3D, da: Vector3, a: Vector3, piccole := false, uniti := false, passo := 0.0) -> Array[Decal]:
	var fatte: Array[Decal] = []
	var lunga := ORMA_PICCOLA if piccole else ORMA_GRANDE
	var falcata := passo if passo > 0.0 else (0.34 if piccole else 0.55)
	var verso := a - da
	verso.y = 0.0
	var quanti := maxi(1, int(verso.length() / falcata))
	verso = verso.normalized()
	var fianco := verso.cross(Vector3.UP) * (0.055 if piccole else 0.085)
	for i in quanti + 1:
		var destro := i % 2 == 1
		var punto := da.lerp(a, float(i) / quanti)
		fatte.append(_orma(padre, punto + (fianco if destro else -fianco), verso, lunga, piccole, destro, lerpf(0.55, 1.0, float(i) / quanti)))
	if uniti:
		var destro := quanti % 2 == 0
		fatte.append(_orma(padre, a + (fianco if destro else -fianco), verso, lunga, piccole, destro, 1.0))
	return fatte


static func _orma(padre: Node3D, punto: Vector3, verso: Vector3, lunga: float, piccole: bool, destro: bool, forza: float) -> Decal:
	var nome := CARTELLA + "orma_%s_%s" % ["piccola" if piccole else "grande", "dx" if destro else "sx"]
	var d := Decal.new()
	d.name = "Orma"
	d.size = Vector3(lunga * 0.5, 0.06, lunga)
	d.texture_albedo = load(nome + ".png")
	d.texture_orm = load(nome + "_orm.png")
	d.texture_normal = load(nome + "_nrm.png")     # (il pelo gonfio dell'acqua: al buio si legge da lì)
	d.modulate = Color(0.10, 0.12, 0.14, forza)
	d.albedo_mix = 0.75
	d.upper_fade = 0.1
	d.lower_fade = 0.1
	d.distance_fade_enabled = true
	d.distance_fade_begin = 9.0
	d.distance_fade_length = 3.0
	# le dita (la cima della texture, -Z del Decal) stanno nel verso della camminata, il piede appena aperto
	var gira := Basis(Vector3.UP, -0.10 if destro else 0.10)
	d.transform = Transform3D(gira * Basis(-verso.cross(Vector3.DOWN), Vector3.UP, -verso), punto)
	padre.add_child(d, true)
	return d


## Il metro delle altezze (torre): un cartone di 0,62 x 1,50 m, origine al centro sul muro. Il centro va a 1,15 m da terra, o le tacche mentono.
static func metro() -> MeshInstance3D:
	return quadro(load(CARTELLA + "metro_torre.png"), Vector2(0.62, 1.50), Rect2(0, 0, 1, 1), "MetroDelleAltezze")


## Un rettangolo opaco a ritaglio con un pezzo di texture, rivolto verso +Z e staccato 2 mm dal suo sostegno.
static func quadro(tex: Texture2D, misura: Vector2, r: Rect2, nome: String) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		st.set_normal(Vector3.BACK)
		st.set_tangent(Plane(1, 0, 0, 1))
		st.set_uv(r.position + r.size * c)
		st.add_vertex(Vector3((c.x - 0.5) * misura.x, (0.5 - c.y) * misura.y, 0.0))
	var m := MeshInstance3D.new()
	m.name = nome
	m.mesh = st.commit()
	m.material_override = _materiale(tex)
	m.position.z = 0.002
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


static func _materiale(tex: Texture2D) -> StandardMaterial3D:
	if not _materiali.has(tex.resource_path):
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.62
		m.metallic_specular = 0.35
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_materiali[tex.resource_path] = m
	return _materiali[tex.resource_path]
