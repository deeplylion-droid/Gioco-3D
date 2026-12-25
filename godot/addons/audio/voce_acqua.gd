extends Node
## L'acqua dice dove è lei, e lei più è vicina più canta piano. Figlio di Audio (Audio.acqua).
##
## Calma: l'acqua sciaborda ai fine corsa della nave. Lei c'è: sciaborda fuori tempo, ogni 2,4 s una goccia al contrario, e
## le gocce dei tubi vicini prendono le note della coda. Arriva: la firma, cinque note nei due secondi della luce, la
## sesta che muore in un secondo. Trattiene il fiato: silenzio vero, tutto, e una goccia dalla tua manica. Esce: il silenzio si
## rompe e il colpo arriva intero.
##
## La firma ha tre voci della stessa esecuzione (nei tubi, nella stanza, all'orecchio) in passo al campione: la distanza sposta
## solo i volumi. Da 8 metri a uno scende da -26 a -34 LUFS, mentre l'aria sale e la stanza sparisce.
## La bolla sorda: entro 6 metri da lei l'eco e il fondo se ne vanno.
##
## Indietro: firma, gocce, sorda, silenzi = false, uno per uno.

const GRUPPO := &"lei_nell_acqua"
const PIANI := ["lontano", "vicino", "orecchio"]
## I livelli dei file della firma (LUFS), nello stesso ordine.
const LIVELLI := [-32.0, -25.0, -31.0]
const GOLE := 6
## La firma dura 3 s da quando la luce parte; con un avviso più corto o più lungo la sesta nota resta al suo posto.
const SESTA_A := 2.0
const RAGGIO := 15.0
const ANELLO := 2.4
const SORDA_DA := 6.0
const SORDA_A := 2.0
## Tredici centesimi in su: le gocce provano a essere intonate.
const STONATA := 0.13

const Spartito := preload("res://addons/audio/spartito.gd")

signal firma_partita(chi: Node, secondi: float)

var firma := true
var gocce := true
var sorda := true
var silenzi := true
## Quanto è vicina lei (0-1) nella bolla sorda, per chi vuole leggerlo.
var bolla := 0.0
var _audio: Node
var _viste := {}            # id del nodo -> ultima fase
var _bocca: AudioStreamPlayer3D
var _strati: AudioStreamSynchronized
var _chi: Node
var _t := 0.0
var _anello := 0.0
var _nota := 0
var _ultima := -1
var _qui: Node
var _giro := 0.0
var _statue: Array = []
var _ritardo := []          # [secondi, posto, dB] gli sciabordii in arrivo
var _cadute := 0


func prepara(audio: Node) -> void:
	_audio = audio
	_bocca = AudioStreamPlayer3D.new()
	_bocca.name = "BoccaDiLei"
	_bocca.bus = &"Lei"
	_bocca.process_mode = Node.PROCESS_MODE_PAUSABLE
	_bocca.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED       # (il volume lo fa la distanza, al contrario)
	_bocca.max_distance = 0.0
	_bocca.panning_strength = 1.0
	add_child(_bocca)
	var nave := get_node_or_null(^"/root/Nave")
	if nave:
		nave.connect(&"estremo", _su_estremo)


## Una statua, un viso che sta lì: anche lei si mangia i suoni.
func aggiungi_statua(n: Node3D) -> void:
	_statue.append(n)


## Lei è in quest'acqua, entro i metri in cui il giocatore la sente?
func lei_vicina() -> Node:
	return _qui if is_instance_valid(_qui) else null


func canta_la_firma() -> bool:
	return _chi != null and is_instance_valid(_chi)


func aggiorna(delta: float) -> void:
	_giro -= delta
	var orecchio: Vector3 = _audio.ascoltatore()
	if _giro <= 0.0:
		_giro = 0.1
		_guarda(orecchio)
	for i in range(_ritardo.size() - 1, -1, -1):
		_ritardo[i][0] -= delta
		if _ritardo[i][0] <= 0.0:
			_audio.suona(&"goccia_sciabordio", _ritardo[i][1], _ritardo[i][2])
			_ritardo.remove_at(i)
	if canta_la_firma():
		_t += delta
		_muovi_bocca(orecchio)
	if gocce and is_instance_valid(_qui) and not canta_la_firma() and not _audio.in_silenzio():
		_anello -= delta
		if _anello <= 0.0:
			_anello = ANELLO
			var p := _punto_vicino(_qui, orecchio)
			if p != Vector3.INF:
				_audio.suona(&"goccia_contraria", p)


func _guarda(orecchio: Vector3) -> void:
	_qui = null
	var vicino := INF
	for n in get_tree().get_nodes_in_group(GRUPPO):
		if not is_instance_valid(n) or not n.is_inside_tree():
			continue
		var fase := int(n.get(&"fase"))
		var id := n.get_instance_id()
		if not _viste.has(id):
			# (quelle della scena di prima della ripartenza non ci sono più)
			for vecchia: int in _viste.keys():
				if not is_instance_id_valid(vecchia):
					_viste.erase(vecchia)
			_viste[id] = fase
			if n.has_signal(&"fase_cambiata"):
				n.connect(&"fase_cambiata", _su_fase.bind(n))
		var canto: Variant = n.get(&"fase_canto")
		var p := _punto_vicino(n, orecchio)
		var q: Variant = n.get(&"punto_luce")
		if float(n.get(&"vicinanza")) > 0.0 and q is Vector3:
			vicino = minf(vicino, orecchio.distance_to(q))
		if canto != &"ferma" and p != Vector3.INF and orecchio.distance_to(p) < RAGGIO and absf(orecchio.y - p.y) < 5.0:
			_qui = n
	for i in range(_statue.size() - 1, -1, -1):
		if not is_instance_valid(_statue[i]):
			_statue.remove_at(i)
		elif _statue[i].is_inside_tree() and _statue[i].is_visible_in_tree():
			vicino = minf(vicino, orecchio.distance_to(_statue[i].global_position))
	bolla = 1.0 - smoothstep(SORDA_A, SORDA_DA, vicino) if sorda else 0.0
	if bolla > 0.0 or _audio.missaggio.ha_quadro(&"sorda"):
		_audio.missaggio.quanto(&"sorda", bolla)


static func _punto_vicino(n: Node, da: Vector3) -> Vector3:
	var meglio := Vector3.INF
	var punti: Variant = n.get(&"punti_uscita")
	for q in (punti if punti is Array else []):
		if q is Node3D and is_instance_valid(q) and (q as Node3D).is_inside_tree():
			var p := (q as Node3D).global_position
			if meglio == Vector3.INF or p.distance_to(da) < meglio.distance_to(da):
				meglio = p
	return meglio


func _su_fase(fase: int, n: Node) -> void:
	match String(_audio.CantoPrima.nome_fase(n)):
		"ARRIVA":
			if firma:
				_parti(n)
		"SILENZIO":
			_zitta(0.05)
			if silenzi:
				var s := maxf(float(n.get(&"silenzio")), 0.2)
				_audio.silenzio(s + 0.6, -70.0, [])      # (lo rompe lei uscendo; se non esce, finisce da solo)
				_goccia_dalla_manica(minf(s * 0.45, 0.4))
		"ESCE", "SU", "PRESA":
			_zitta(0.03)
			_audio.rompi_silenzio()
		"LONTANA", "CALMA", "SCENDE":
			_zitta(0.8)
	_viste[n.get_instance_id()] = fase


func _parti(n: Node) -> void:
	var file := []
	var k := randi() % GOLE
	if k == _ultima:
		k = (k + 1) % GOLE
	_ultima = k
	_strati = AudioStreamSynchronized.new()
	_strati.stream_count = PIANI.size()
	for i in PIANI.size():
		var v: Array = _audio.Catalogo.SUONI.get(StringName("lei_firma_" + PIANI[i]), [])
		if v.size() <= k:
			return
		_strati.set_sync_stream(i, _audio._prendi(v[k]) as AudioStream)
		file.append(v[k])
	_chi = n
	_t = 0.0
	_audio.canto_prima._zitto(0.25)
	_bocca.stream = _strati
	_bocca.volume_db = 0.0
	_bocca.pitch_scale = 1.0
	_muovi_bocca(_audio.ascoltatore())
	var arriva := maxf(float(n.get(&"avviso")) - float(n.get(&"spegnimento")) - float(n.get(&"silenzio")), 0.1)
	_audio._avvia(_bocca)
	if _bocca.playing and arriva < SESTA_A:
		_bocca.seek(SESTA_A - arriva)
	_audio.conteggio[&"lei_firma"] = int(_audio.conteggio.get(&"lei_firma", 0)) + 1
	_audio.suono_partito.emit(&"lei_firma", _bocca.global_position)
	firma_partita.emit(n, arriva)
	if _tanica_sua():
		_audio.suona(&"testa_nuca")


## L'acqua di lei nella tanica (la dice lo zaino: acqua_sua, 0-1; finché meccaniche non la mette, mai).
func _tanica_sua() -> bool:
	var g: Variant = _audio._giocatore
	var pack: Variant = (g as Node).get(&"water_pack") if is_instance_valid(g) else null
	return pack != null and &"acqua_sua" in pack and float(pack.get(&"acqua_sua")) > 0.05


## Quanto suona ognuna delle tre voci a [param d] metri: [nei tubi, nella stanza, all'orecchio] in dB.
static func volumi(d: float) -> Array:
	var forte := lerpf(-34.0, -26.0, clampf((d - 1.0) / 7.0, 0.0, 1.0))
	if d > 8.0:
		forte -= 20.0 * log(d / 8.0) / log(10.0)
	var tubi := smoothstep(5.0, 14.0, d)
	var ore := 1.0 - smoothstep(1.0, 4.5, d)
	var pesi := [tubi, (1.0 - tubi) * (1.0 - ore * 0.94), ore]
	var out := []
	for i in 3:
		out.append(clampf(forte - LIVELLI[i] + 10.0 * log(maxf(pesi[i], 1.0e-6)) / log(10.0), -80.0, 6.0))
	return out


func _muovi_bocca(orecchio: Vector3) -> void:
	if not canta_la_firma():
		return
	var p: Variant = _chi.get(&"punto_luce")
	if p is Vector3 and p != Vector3.ZERO:
		_bocca.global_position = p
	var v := volumi(orecchio.distance_to(_bocca.global_position))
	for i in 3:
		_strati.set_sync_stream_volume(i, v[i])
	if _t > SESTA_A + 1.3:
		_chi = null


func _zitta(secondi: float) -> void:
	if canta_la_firma():
		_chi = null
		_audio.dissolvi(_bocca, secondi)


## La goccia resta sempre: dice che il gioco non si è rotto.
func _goccia_dalla_manica(fra: float) -> void:
	get_tree().create_timer(fra, false).timeout.connect(func() -> void:
		var p: Node = _audio.suona(&"goccia_pavimento", null, -10.0)
		if p:
			p.set(&"bus", &"Testa"))


## Le gocce dei tubi, quando lei è lì: le note della coda, una alla volta, sbagliando appena.
func goccia(pos: Vector3) -> bool:
	if not gocce or not is_instance_valid(_qui):
		return false
	var p := _punto_vicino(_qui, pos)
	if p == Vector3.INF or p.distance_to(pos) > RAGGIO:
		return false
	_audio.suona(&"goccia_nota", pos, 0.0, Spartito.tono(Spartito.coda(_nota) + STONATA))
	_nota += 1
	return true


## A ogni fine corsa l'acqua vicina sciaborda: insieme alla nave se è solo acqua, fuori tempo se c'è lei.
func _su_estremo(_lato: int, u: float) -> void:
	if _audio.in_silenzio() or not is_instance_valid(_audio._giocatore):
		return
	var o: Vector3 = _audio.ascoltatore()
	var meglio := Vector3.INF
	var wm := get_node_or_null(^"/root/WaterManager")
	if wm == null:
		return
	for b in wm.call(&"get_bodies"):
		if not (b is Node3D and is_instance_valid(b) and b.is_inside_tree()) or (b.has_method(&"is_empty") and b.call(&"is_empty")):
			continue
		var c: Vector3 = b.global_position
		var pelo: Variant = b.get(&"level")
		if pelo is float:
			c.y = pelo
		# (il bordo verso chi ascolta, non il centro della vasca)
		c = o + (c - o).limit_length(maxf((c - o).length() - 3.0, 1.0))
		if c.distance_to(o) < 14.0 and (meglio == Vector3.INF or c.distance_to(o) < meglio.distance_to(o)):
			meglio = c
	if meglio != Vector3.INF:
		var fuori := randf_range(1.4, 3.4) if is_instance_valid(_qui) else 0.0
		_ritardo.append([fuori, meglio, lerpf(-9.0, 0.0, absf(u))])
