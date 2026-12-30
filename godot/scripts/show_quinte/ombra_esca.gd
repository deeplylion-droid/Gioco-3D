class_name OmbraEsca
extends Node3D
## La regola del teatro: finché la tua ombra è sul telo, lei è dietro il telo a tenerle la mano. Quando il telo è vuoto,
## viene a cercare te. Il faro va da un segno all'altro (A, B, C), poi ti accompagna lungo la passerella (la sfilata) e a un
## certo punto si spegne (il tradimento, uno solo). Sul palco sei all'asciutto.
## Lei nell'acqua è AcquaDiLei di sempre ([AcquaFossa]): 0,7 s la mano lascia il telo, 3,5 di avviso, 1,6 esce, 1,6 prende.
##
## Interruttori: [member letale] falso = solo paura; [member esca] falso = i fari stanno fermi e accesi;
## [member sfilata] falso = un quarto segno fermo al posto della sfilata.

signal stato_cambiato(stato: Stato)
signal segno_raggiunto(i: int)
signal tradita
signal sul_palco

enum Stato { FERMO, DUE_OMBRE, INVITO, SEGNO, CALA, BUIO, SFILATA, TRADIMENTO, PALCO, FINITO, RUBATA }

const SEGNI := [0.75, 4.83, 8.23]       ## metri lungo la passerella
const QUARTO := 12.8
const RAGGIO_SEGNO := 1.1
const FUORI_LUCE := 1.9
const ACCESO := 9.0
const CALO := 1.5
const BUIO_MINIMO := 3.2
const MANO_RESTA := 0.7
const SFILATA_FINE := 13.4
const SFILATA_VELOCITA := 0.9
const INCEPPATO := 2.5
## Dove il faro aspetta sul palco, e dove comincia l'asciutto.
const PALCO := Vector3(-0.4, 0, -1.15)

@export var letale := true
@export var esca := true
@export var sfilata := true
## La prima volta sul segno B lei si prende la tua ombra (una volta per partita). Falso: il segno B è come gli altri.
@export var ruba := true

var teatro: TeatroOmbre
var faro: Seguipersona
var lei: LeiOmbra
var acqua: AcquaFossa
var corpo: CorpoOmbraShow
var stato := Stato.FERMO
var segno := 0
## Metri lungo la passerella dove sta il faro nella sfilata.
var passo_faro := 0.0
var _t := 0.0
var _al_segno := false
var _vuoto := 0.0
var _chiamata := false
var _tornato := false
var _inceppo := -1.0
var _aiuto := 0.0
var _davanti: Marker3D
var _rubata := RubaOmbra.new()
var _nastri: Array[MeshInstance3D] = []
var _mat_nastro: ShaderMaterial


func prepara(t: TeatroOmbre) -> void:
	teatro = t
	faro = Seguipersona.new()
	faro.name = "Seguipersona"
	faro.position = TeatroOmbre.FARO
	faro.corpo_faro = true
	add_child(faro)
	lei = LeiOmbra.new()
	lei.name = "LeiDietroIlTelo"
	add_child(lei)
	lei.telo = teatro.telo
	corpo = CorpoOmbraShow.new()
	corpo.name = "CorpoOmbra"
	corpo.visible = false
	add_child(corpo)
	acqua = AcquaFossa.new()
	acqua.name = "LeiNellaFossa"
	acqua.chiave_zona = &"fossa_orchestra"
	acqua.pelo = teatro.global_position.y + TeatroOmbre.PELO
	acqua.profondita = 2.6
	acqua.portata = 3.0
	acqua.zona_raggio = 16.0
	acqua.pausa_respinta = 8.0
	acqua.pausa_dopo = 1.5
	var punti: Array[Node3D] = []
	for i in 5:
		var a := deg_to_rad(10.0 + 40.0 * i)
		var m := Marker3D.new()
		m.name = "Uscita%d" % i
		m.position = Vector3(cos(a) * 2.6, TeatroOmbre.PELO - 0.88, TeatroOmbre.DRITTO + sin(a) * 2.6)
		acqua.add_child(m)
		punti.append(m)
	acqua.punti_uscita = punti
	# (fra il segno B e il telo, fuori portata: da qui esce quando ti ha rubato l'ombra, contro la stoffa accesa)
	_davanti = Marker3D.new()
	_davanti.name = "UscitaDavanti"
	_davanti.position = Vector3(1.7, TeatroOmbre.PELO - 0.88, 1.5)
	acqua.add_child(_davanti)
	var da := Marker3D.new()
	da.name = "DalCanale"
	da.position = Vector3(0, TeatroOmbre.PELO - 0.9, -4.0)
	acqua.add_child(da)
	acqua.partenza_luce = da
	add_child(acqua)
	var pr := PresaInOmbra.new()
	pr.name = "PresaInOmbra"
	pr.regola = self
	add_child(pr)
	acqua.scena = pr
	_fai_segni()


## I segni: una croce di nastro turchese sulle assi, storta, messa da mani piccole. Brilla quando tocca a lei.
func _fai_segni() -> void:
	_mat_nastro = ShaderMaterial.new()
	_mat_nastro.shader = preload("res://scripts/show_quinte/nastro_segno.gdshader")
	var tutti: Array = [TeatroOmbre.passerella(SEGNI[0]), TeatroOmbre.passerella(SEGNI[1]), TeatroOmbre.passerella(SEGNI[2]), PALCO]
	for i in tutti.size():
		var mi := MeshInstance3D.new()
		mi.name = "Segno%s" % ["A", "B", "C", "D"][i]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 2:
			var b := PlaneMesh.new()
			b.size = Vector2(0.62, 0.058)
			st.append_from(b, 0, Transform3D(Basis(Vector3.UP, deg_to_rad([41.0, -52.0][k] + i * 9.0)), Vector3(0.01 * k, 0.0015 * k, 0)))
		mi.mesh = st.commit()
		mi.material_override = _mat_nastro
		mi.position = tutti[i] + Vector3(0, 0.0012, 0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_instance_shader_parameter(&"acceso", 0.0)
		add_child(mi)
		_nastri.append(mi)


func punto_segno(i: int) -> Vector3:
	return TeatroOmbre.passerella(SEGNI[i]) if i < SEGNI.size() else PALCO


## Comincia: [param da] 0 dal segno A (dopo lo spettacolo), 2 dal segno C, 3 dal palco.
func comincia(da := 0) -> void:
	if stato == Stato.RUBATA:
		_rubata.smetti(self)
	segno = clampi(da, 0, 3)
	if segno >= 3:
		_vai(Stato.PALCO)
		return
	_invita(segno)


## «Due ombre»: finito lo spettacolo, il faro si accende alle tue spalle. Dovunque tu sia in platea.
func due_ombre() -> void:
	var p := _giocatore()
	if p == null:
		return
	faro.punta(_mira(p.global_position), true)
	faro.accendi()
	_vai(Stato.DUE_OMBRE)


func _vai(s: Stato) -> void:
	stato = s
	_t = 0.0
	stato_cambiato.emit(s)


func _invita(i: int) -> void:
	segno = i
	_al_segno = false
	_vuoto = 0.0
	_chiamata = false
	_segna(i)
	# (da «due ombre»: il faro si sposta, il telo resta vuoto, la grande ombra lo guarda e se ne va)
	if lei.voluta > 0.0:
		lei.anima("cerca")
		lei.vattene(2.6)
	faro.punta(_mira(teatro.to_global(punto_segno(i))), stato != Stato.DUE_OMBRE)
	faro.accendi()
	_vai(Stato.INVITO)


## La croce [param i] brilla, con le quattro lampadine intorno; le altre si spengono.
func _segna(i: int) -> void:
	for k in _nastri.size():
		_nastri[k].set_instance_shader_parameter(&"acceso", 1.0 if k == i else 0.0)
	if i < SEGNI.size():
		teatro.accendi_lampadine(SEGNI[i] - 0.75, SEGNI[i] + 0.75, 0.55, 0.0)
	else:
		teatro.accendi_lampadine(-2.0, -1.0, 0.0, 0.0)


## Dove deve guardare il faro perché chi sta in [param p] (mondo) sia nel cono con tutta l'ombra sul telo.
func _mira(p: Vector3) -> Vector3:
	return p + Vector3(0, 1.12, 0)


## Dove cade sul telo, in x del teatro, l'ombra di chi sta in [param p] (mondo).
func x_ombra(p: Vector3) -> float:
	var l := teatro.to_local(p)
	var f := TeatroOmbre.FARO
	return f.x + (l.x - f.x) * (f.z - TeatroOmbre.TELO_Z) / maxf(f.z - l.z, 0.5)


## Dove cade sul telo l'ombra, fatta dal faro, di un punto del mondo (coordinate del teatro).
func _sul_telo_dal_faro(m: Vector3) -> Vector3:
	var l := teatro.to_local(m)
	var f := TeatroOmbre.FARO
	return f + (l - f) * (f.z - TeatroOmbre.TELO_Z) / maxf(f.z - l.z, 0.5)


## La guancia sinistra della tua ombra (o la spalla, quando aspetta).
func _guancia(p: Player) -> Vector3:
	return _sul_telo_dal_faro(p.global_position + Vector3(-0.10, 1.56, 0))


func _giocatore() -> Player:
	var p := GameState.player
	return p if p and is_instance_valid(p) else null


func _in_pianta(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _physics_process(delta: float) -> void:
	var p := _giocatore()
	if p == null or teatro == null:
		return
	if acqua.fase == AcquaDiLei.Fase.PRESA:
		corpo.visible = true
		corpo.segui(p, delta)
		return
	_t += delta
	var l := teatro.to_local(p.global_position)
	var dentro := absf(l.x) < TeatroOmbre.X + 0.5 and l.z > TeatroOmbre.Z0 - 0.5 and l.z < TeatroOmbre.Z1 + 0.5 and absf(l.y) < 5.0
	corpo.visible = dentro
	if dentro:
		corpo.segui(p, delta)
	acqua.letale = letale and stato != Stato.RUBATA and (stato == Stato.TRADIMENTO or segno > 0)
	corpo.tende = 1.0 if stato == Stato.SFILATA else 0.0
	match stato:
		Stato.DUE_OMBRE:
			faro.punta(_mira(p.global_position))
			if _t > 3.0 and lei.voluta <= 0.0:
				lei.vieni((x_ombra(p.global_position) - 3.0) / LeiOmbra.ingrandisce(), 1.6)
				lei.anima("carezza")
			if _t > 5.5:
				lei.preme_voluto = 1.0
			if lei.voluta > 0.0:
				lei.tocca(_guancia(p))
		Stato.INVITO:
			if _in_pianta(p.global_position, teatro.to_global(punto_segno(segno))) <= RAGGIO_SEGNO:
				_arrivato(p)
			else:
				_vuoto += delta
				# il faro aspetta sul segno vuoto; dal secondo in poi il telo vuoto la fa venire
				if segno > 0 and _vuoto > 4.0:
					_chiama()
		Stato.SEGNO:
			_su_un_segno(p, delta)
		Stato.CALA:
			if _t >= CALO:
				_spegni()
		Stato.BUIO:
			_al_buio(p)
		Stato.SFILATA:
			_sfila(p, delta)
		Stato.TRADIMENTO:
			if _t >= MANO_RESTA:
				_chiama()
			if l.z < -0.05 and l.x < TeatroOmbre.TRALICCIO_X:
				_salvo()
		Stato.PALCO:
			faro.punta(_mira(p.global_position))
		Stato.RUBATA:
			if _rubata.passo(self, p, _t, delta):
				_arrivato(p)
	faro.tinta = lei.presenza
	if stato != Stato.RUBATA and (lei.presenza > 0.02 or lei.preme > 0.0):
		teatro.telo.premi(lei.pressioni())


## È arrivato sul segno: la luce lo tiene, l'altra ombra arriva.
func _arrivato(p: Player) -> void:
	_al_segno = true
	_vuoto = 0.0
	acqua.manda_via(0.4)
	_chiamata = false
	Regista.progresso(StringName("ombra_segno_%d" % segno))
	segno_raggiunto.emit(segno)
	if ruba and segno == 1 and not Regista.visto(RubaOmbra.NOME):
		_rubata.comincia(self)
		_vai(Stato.RUBATA)
		return
	var x := x_ombra(p.global_position)
	# lei sta sempre a sinistra della tua ombra, dalla parte dove andrete: ti tocca con la sinistra
	lei.vieni((x - 1.0) / LeiOmbra.ingrandisce(), 0.9)
	lei.anima("carezza")
	lei.preme_voluto = 1.0
	_vai(Stato.SEGNO)


func _su_un_segno(p: Player, delta: float) -> void:
	var q := teatro.to_global(punto_segno(segno))
	var d := _in_pianta(p.global_position, q)
	faro.punta(_mira(p.global_position) if d < FUORI_LUCE else _mira(q))
	var x := x_ombra(p.global_position)
	lei.tocca(_guancia(p))
	# il segno dopo: chi ci corre prima che si spenga la luce ci trova la luce
	if segno + 1 < SEGNI.size() and _in_pianta(p.global_position, teatro.to_global(punto_segno(segno + 1))) <= RAGGIO_SEGNO:
		_accendi_su(segno + 1, p)
		return
	if d > FUORI_LUCE:
		# la tua ombra non c'è più: lei la cerca, poi cerca te
		_vuoto += delta
		if _vuoto > 1.5 and lei.voluta > 0.0:
			lei.vattene(MANO_RESTA)
		if _vuoto > 1.5 + MANO_RESTA:
			_chiama()
	else:
		if _vuoto > 1.5:
			acqua.manda_via(0.4)
			_chiamata = false
			lei.vieni((x - 1.0) / LeiOmbra.ingrandisce(), 0.9)
			lei.preme_voluto = 1.0
		_vuoto = 0.0
	if not esca:
		if segno + 1 < SEGNI.size():
			_segna(segno + 1)
		return
	if segno == SEGNI.size() - 1:
		if _t >= 3.5 and d < RAGGIO_SEGNO:
			_comincia_sfilata()
		return
	# la manovella perde un giro, poi un altro
	if _t > ACCESO - 3.0 and _t - delta <= ACCESO - 3.0:
		faro.inceppa(0.25)
	if _t > ACCESO - 1.2 and _t - delta <= ACCESO - 1.2:
		faro.inceppa(0.35)
	if _t >= ACCESO:
		faro.cala(CALO)
		_vai(Stato.CALA)


func _spegni() -> void:
	faro.spegni(false)
	lei.vattene(MANO_RESTA)
	_chiamata = false
	_segna(segno + 1)
	_vai(Stato.BUIO)


func _chiama() -> void:
	if _chiamata and acqua.fase != AcquaDiLei.Fase.LONTANA:
		return
	# (la sua ombra e lei non stanno in due posti: finché la mano è sul telo non parte)
	if lei.presenza > 0.01:
		if lei.voluta > 0.0:
			lei.vattene(MANO_RESTA)
		return
	_chiamata = acqua.chiama() or _chiamata


func _al_buio(p: Player) -> void:
	if _t >= MANO_RESTA:
		_chiama()
	if _t < BUIO_MINIMO:
		return
	var i := segno + 1
	if _in_pianta(p.global_position, teatro.to_global(punto_segno(i))) <= RAGGIO_SEGNO:
		_accendi_su(i, p)
	elif segno == 0 and not _tornato and _t > 6.5 and _in_pianta(p.global_position, teatro.to_global(punto_segno(0))) < 2.5:
		# una volta sola il faro torna indietro a cercarti
		_tornato = true
		_accendi_su(0, p)


func _accendi_su(i: int, p: Player) -> void:
	segno = i
	_segna(i)
	faro.punta(_mira(p.global_position), true)
	faro.accendi()
	_arrivato(p)


# --- La sfilata e il tradimento ---------------------------------------------------------------------------------------

func _comincia_sfilata() -> void:
	passo_faro = SEGNI[2]
	_inceppo = -1.0
	_segna(-1)
	lei.anima("per_mano", 0.7)
	_vai(Stato.SFILATA)


func _sfila(p: Player, delta: float) -> void:
	var q: Array = TeatroOmbre.dove(teatro.to_local(p.global_position))
	var s: float = q[0]
	var meta := (SEGNI[2] + SFILATA_FINE) * 0.5
	if _inceppo < 0.0 and passo_faro >= meta:
		_inceppo = 0.0
		faro.inceppa(0.45)
	var fermo := _inceppo >= 0.0 and _inceppo < INCEPPATO
	if _inceppo >= 0.0:
		_inceppo += delta
	teatro.telo.parametro(&"strappo", _strappo(p, clampf(sin(PI * clampf(_inceppo / INCEPPATO, 0.0, 1.0)), 0.0, 1.0)))
	# il faro va avanti solo se lo segui
	if not fermo and sfilata and s > passo_faro - 1.5:
		passo_faro += SFILATA_VELOCITA * delta
	var d := absf(s - passo_faro)
	var dove_faro := TeatroOmbre.passerella(passo_faro)
	faro.punta(_mira(teatro.to_global(dove_faro)).lerp(_mira(p.global_position), 0.6 if d < 1.6 else 0.0))
	teatro.accendi_lampadine(passo_faro - 0.9, passo_faro + 1.3, 0.85, 0.10)
	var x := x_ombra(p.global_position)
	# lei cammina davanti alla tua ombra, dalla parte dove andate
	lei.tocca(_sul_telo_dal_faro(corpo.mano_sinistra()))
	if d > FUORI_LUCE:
		_vuoto += delta
		if _vuoto > 1.5:
			_chiama()
	elif _vuoto > 0.0:
		if _vuoto > 1.5:
			acqua.manda_via(0.4)
			_chiamata = false
			lei.vieni((x - 1.0) / LeiOmbra.ingrandisce(), 0.9)
			lei.preme_voluto = 1.0
		_vuoto = 0.0
	if passo_faro >= SFILATA_FINE or (not sfilata and _t > 6.0):
		_tradisci()


func _strappo(p: Player, quanto: float) -> Vector3:
	var x := x_ombra(p.global_position) - 0.5
	return Vector3(x + TeloOmbre.LARGO * 0.5, 1.3, quanto)


func _tradisci() -> void:
	Audio.suona(&"zampette_condotto", faro.global_position)
	SuoniShow.suona(self, "risatina", faro.global_position, 0.0)
	tradita.emit()
	teatro.telo.parametro(&"strappo", Vector3.ZERO)
	teatro.accendi_lampadine(0, 0, 0.0, 0.0)
	faro.spegni()
	_chiamata = false
	lei.vattene(MANO_RESTA)
	segno = 3
	_segna(3)
	_vai(Stato.TRADIMENTO)


## Sul palco: legno asciutto. Lei torna sotto, il faro torna.
func _salvo() -> void:
	acqua.manda_via(0.8)
	sul_palco.emit()
	_vai(Stato.PALCO)
