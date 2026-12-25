class_name ContaDeposito
extends Node3D
## «Adesso conta lei» (jilly-mente) nel deposito dei premi: mette [ContaLei] nel boccaporto. Quando riprendi la tessera lei
## affiora e comincia: il primo giro lo guardi dal covo. Smette quando imbocchi il canyon nord. Muori: si ricomincia dal
## covo, con la tessera in tasca. Il riparo che ti porta via finisce nel boccaporto.
## Indietro: ContaDeposito.acceso = false (la passerella porta dritta al montacarichi, come nella tappa 1).

static var acceso := true

## Il centro del boccaporto e fin dove arriva la sua mano (m): tutta la passerella davanti ai ripari, il canyon no.
const CENTRO := Vector2(-32.7, 25.35)
const PORTATA := 3.6
## Sei al sicuro: oltre questo x, sulla passerella nord.
const ARRIVO := -29.9

var stanza: DepositoPremi
var tessera: TesseraRubata
var acqua: AcquaDiLei
var conta: ContaLei
var ripari: Array[Node3D] = []
var _finita := false
var _uscita: Marker3D
## Dove può riemergere per prenderti, dentro il boccaporto (x0, z0, x1, z1): lontana quel che basta dal bordo.
const DENTRO := [-33.7, 23.8, -31.7, 26.9]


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
	# (tecnici: ti ha già scoperto col faro; col senso acceso, sul legno asciutto non ti sentiva più e non prendeva mai nessuno.
	# A tempo, come nella vasca dello show: l'avviso, poi se sei ancora a portata ti prende)
	acqua.usa_senso = false
	var u := Marker3D.new()
	u.name = "Boccaporto"
	_uscita = u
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
	# (guarda la passerella coi ripari: rivolta al covo la testa passerebbe sul bordo. E i ripari sono due: impara prima)
	conta.davanti = Vector3(CENTRO.x, DepositoPremi.PIANO, 21.6)
	conta.porta_via_dopo = 2
	conta.riparo_tolto.connect(_nel_boccaporto)


func _physics_process(_delta: float) -> void:
	var p := GameState.player
	if _finita or p == null or not is_instance_valid(p) or GameState.is_dying or not is_instance_valid(tessera):
		return
	var q := p.global_position
	var giu := q.y < DepositoPremi.SOFFITTO
	# (tecnici: dal centro la passerella è a 3,9 m, oltre la sua portata: usciva e non ti prendeva mai. Per contare sta in
	# mezzo; quando viene a prenderti va sott'acqua al bordo più vicino a te)
	if conta.fase == ContaLei.Fase.SOTTO:
		_uscita.global_position = Vector3(clampf(q.x, DENTRO[0], DENTRO[2]), DepositoPremi.ACQUA, clampf(q.z, DENTRO[1], DENTRO[3]))
	elif conta.fase == ContaLei.Fase.AFFIORA and acqua.fase == AcquaDiLei.Fase.LONTANA:
		_uscita.global_position = Vector3(CENTRO.x, DepositoPremi.ACQUA, CENTRO.y)
	if conta.fase == ContaLei.Fase.FERMA:
		if giu and tessera.stato == TesseraRubata.Stato.RIPRESA and q.x < ARRIVO:
			stanza.lei_passa = false
			conta.comincia()
	elif not giu or q.x > ARRIVO and q.z < 24.0:
		_finita = true
		conta.smetti()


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
