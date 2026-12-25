class_name ContaDeposito
extends Node3D
## «Adesso conta lei» (jilly-mente) nel deposito dei premi: mette [ContaLei] nel boccaporto. Quando riprendi la tessera lei
## affiora e comincia: il primo giro lo guardi dal covo. Smette quando imbocchi il canyon nord. Muori: si ricomincia dal
## covo, con la tessera in tasca. Il riparo che ti porta via finisce nel boccaporto.
## Indietro: ContaDeposito.acceso = false (la passerella porta dritta al montacarichi, come nella tappa 1).

static var acceso := true

## Il centro del boccaporto e fin dove arriva la sua mano (m): tutta la passerella, argano compreso (4,1 m); il canyon no.
const CENTRO := Vector2(-32.7, 25.35)
const PORTATA := 4.4
## Conta più in fretta che altrove: la prima conta non deve bastare per tutte le manovelle dell'argano.
const GIRI := [[10, 8.0], [8, 7.0], [6, 5.0]]
## Quanto si può restare attaccati all'argano dopo l'ultima nota (s): poi sa che sei lì, e non fa più finta di niente.
const MOLLA_ENTRO := 0.7
## Sei al sicuro: oltre questo x, sulla passerella nord.
const ARRIVO := -29.9

var stanza: DepositoPremi
var tessera: TesseraRubata
var acqua: AcquaDiLei
var conta: ContaLei
var argano: ArganoMontacarichi
var ripari: Array[Node3D] = []
var _finita := false


static func monta(s: DepositoPremi, t: TesseraRubata) -> ContaDeposito:
	if not acceso or s == null:
		return null
	var c := ContaDeposito.new()
	c.name = "ContaDeposito"
	c.stanza = s
	c.tessera = t
	s.add_child(c)
	return c


func _ready() -> void:
	acqua = AcquaDiLei.new()
	acqua.name = "AcquaBoccaporto"
	acqua.pelo = DepositoPremi.ACQUA
	acqua.portata = PORTATA
	acqua.zona_raggio = 9.0
	acqua.chiave_zona = &"deposito"
	acqua.pausa_dopo = 0.6
	# (tecnici: quando viene a prenderti ti ha già visto con la luce dell'occhio. A orecchio, sulla passerella asciutta, i passi
	# non bastano mai: usciva e se ne andava, sempre)
	acqua.usa_senso = false
	var u := Marker3D.new()
	u.name = "Boccaporto"
	acqua.add_child(u)
	var lista: Array[Node3D] = [u]
	acqua.punti_uscita = lista
	add_child(acqua)
	u.global_position = Vector3(CENTRO.x, DepositoPremi.ACQUA, CENTRO.y)
	var r := DepositoPremi.RIPARI
	for i in r.size():
		var n := Node3D.new()
		n.name = "Riparo%d" % i
		add_child(n)
		n.global_position = Vector3(r[i][0], DepositoPremi.PIANO, r[i][1])
		n.set_meta(&"misure", Vector3(1.2, 0.15 + 0.4 * r[i][3], 1.2))
		ripari.append(n)
	conta = ContaLei.crea(acqua, u, ripari)
	# (guarda la passerella coi ripari: rivolta al covo la testa passerebbe sul bordo)
	conta.davanti = Vector3(CENTRO.x, DepositoPremi.PIANO, 21.6)
	conta.giri = GIRI
	conta.riparo_tolto.connect(_nel_boccaporto)


func _physics_process(_delta: float) -> void:
	var p := GameState.player
	if _finita or p == null or not is_instance_valid(p) or GameState.is_dying or not is_instance_valid(tessera):
		return
	var q := p.global_position
	var giu := q.y < DepositoPremi.SOFFITTO
	_tiene_la_catena()
	if conta.fase == ContaLei.Fase.FERMA:
		if giu and tessera.stato == TesseraRubata.Stato.RIPRESA and q.x < ARRIVO:
			stanza.lei_passa = false
			conta.comincia()
	elif not giu or q.x > ARRIVO and q.z < 24.0:
		_finita = true
		if is_instance_valid(argano):
			argano.bloccato = false
		conta.smetti()


## Si gira solo mentre conta. Appena tace la catena la tiene lei; chi continua a tirare non sta giocando: se poi lo vede, viene.
func _tiene_la_catena() -> void:
	if not is_instance_valid(argano):
		return
	argano.bloccato = conta.fase in [ContaLei.Fase.ASCOLTA, ContaLei.Fase.CERCA, ContaLei.Fase.FINTA, ContaLei.Fase.SOTTO, ContaLei.Fase.ADDOSSO]
	if argano.gira() and (conta.fase == ContaLei.Fase.CERCA or conta.fase == ContaLei.Fase.ASCOLTA and conta._t > MOLLA_ENTRO):
		conta.volte = maxi(conta.volte, 1)


## Una bracciata, e lo scatolone sparisce nell'acqua nera: si muovono insieme la figura e il suo urto.
func _nel_boccaporto(r: Node3D) -> void:
	var i := ripari.find(r)
	if i < 0:
		return
	ripari.remove_at(ripari.find(r))
	conta.ripari = ripari
	var k := int(String(r.name).trim_prefix("Riparo"))
	var mm := stanza.find_child("Ripari", true, false) as MultiMeshInstance3D
	var urto: CollisionShape3D = null
	for f in stanza.find_children("*", "CollisionShape3D", true, false):
		var d := (f as Node3D).global_position - r.global_position
		if Vector2(d.x, d.z).length() < 0.05 and d.y > 0.0 and d.y < 1.5 and f.get_parent() is StaticBody3D:
			urto = f
	if mm == null:
		return
	var da := mm.multimesh.get_instance_transform(k)
	var urto_da := urto.global_position if urto else Vector3.ZERO
	var verso := Vector3(CENTRO.x - r.global_position.x, 0, CENTRO.y - r.global_position.z)
	verso = verso.normalized() * 2.0
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		# (su oltre il bordo, dentro, giù)
		var s := verso * smoothstep(0.0, 0.7, t) + Vector3.UP * (0.85 * smoothstep(0.0, 0.35, t) - 4.4 * smoothstep(0.55, 1.0, t))
		mm.multimesh.set_instance_transform(k, Transform3D(da.basis.rotated(verso.cross(Vector3.UP).normalized(), -1.1 * smoothstep(0.1, 0.8, t)), da.origin + s))
		if is_instance_valid(urto):
			urto.global_position = urto_da + s, 0.0, 1.0, 1.3)
	tw.parallel().tween_callback(func() -> void: Audio.suona(&"tuffo", r.global_position + verso, -3.0, 0.8)).set_delay(0.8)
