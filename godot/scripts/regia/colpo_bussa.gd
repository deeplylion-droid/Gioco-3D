class_name ColpoBussa
extends Colpo
## Colpo 10, «Bussa col tuo ritmo». Nella stazione, nel minuto senza un suono. Lo zaino (spruzzare o aspirare) si sente fin fuori dal vetro,
## e di là qualcuno risponde: il tuo ritmo, uguale, corto per corto e lungo per lungo. È un gioco, ed è contenta.
##   1ª risposta   dopo due secondi, dal vetro
##   2ª            dopo meno di uno
##   3ª            prima che tu finisca: ha capito come suoni, e ti supera
##   4ª            la comincia lei. Dopo sei secondi di niente, dalla porta asciutta, alle tue spalle
## Chi non prova lo zaino sente un colpo solo, piano, a metà del silenzio: è l'invito. Se non lo raccoglie, non succede altro.
## Non toglie comandi e non tocca le fasi della stazione: se gira l'interruttore, il gioco finisce lì.

## Da quando comincia il silenzio (s).
const NON_PRIMA := 12.0
const INVITO := 28.0
const LUNGO := 0.42
## Quanto aspetta che tu abbia finito prima di rispondere, la prima e la seconda volta.
const ASPETTA := [2.0, 0.85]
const AL_PIU := 7
## La terza volta va più in fretta di te.
const SORPASSO := 0.72
const FERMO := 6.0
const PORTA := Vector3(StazioneTunnel.MX + 0.1, StazioneTunnel.Y + 0.95, 55.2)

var stazione: StazioneTunnel
var risposte := 0
## Le bussate dell'ultima volta, [secondo dall'inizio, lunga, dove] (per le prove).
var ultime: Array = []
## Dalla porta, l'ultima.
var dalla_porta := false
var _colpi: Array[Vector2] = []      # [inizio, durata]
var _premuto := -1.0
var _t := 0.0
var _zitto := 0.0
var _suona := false
var _invitato := false
var _ritmo: Array[Vector2] = []
var _prova_ora := false


func _ready() -> void:
	super._ready()
	id = &"bussa"


func pronta() -> bool:
	return stazione != null and stazione.fase == &"silenzio" and giocatore() != null


func _process(delta: float) -> void:
	if stazione == null or not acceso or not (Regista.attivo or _prova_ora) or (fatto() and not in_corso):
		return
	if stazione.fase != &"silenzio" or stazione._t < NON_PRIMA or GameState.is_dying:
		if in_corso and stazione.fase != &"silenzio":
			fine()
		_colpi.clear()
		_premuto = -1.0
		return
	var g := giocatore()
	if g == null or g.water_pack == null:
		return
	_t += delta
	if not _invitato and risposte == 0 and _colpi.is_empty() and _premuto < 0.0 and stazione._t >= INVITO:
		_invitato = true
		Audio.suona(&"bussata_corta", stazione.sala.to_global(_vetro(g)), -7.0)
	var ora := g.water_pack.is_sucking or g.water_pack.is_spraying
	if ora and _premuto < 0.0:
		_premuto = _t
		if risposte == 2 and not _suona and _colpi.is_empty():
			_sorpassa(g)
	elif not ora and _premuto >= 0.0:
		if not _suona and risposte < 3 and _colpi.size() < AL_PIU:
			_colpi.append(Vector2(_premuto, _t - _premuto))
		_premuto = -1.0
		_zitto = 0.0
	elif not ora and not _suona:
		_zitto += delta
		if risposte < 2 and not _colpi.is_empty() and _zitto >= ASPETTA[risposte]:
			_risponde(g)
		elif risposte >= 2 and _zitto >= FERMO:
			# (anche chi dopo la seconda smette: basta che stia fermo)
			_comincia_lei()


## Il punto del vetro più vicino al giocatore, dalla parte del mare.
func _vetro(g: Player) -> Vector3:
	var q := stazione.sala.to_local(g.global_position)
	var dove := Vector3.ZERO
	var meglio := INF
	for i in 9:
		var p := StazioneTunnel.bordo(0.5 + 0.26 * i, 1.25, 0.05)
		if p.distance_to(q) < meglio:
			meglio = p.distance_to(q)
			dove = p
	return dove


func _risponde(g: Player) -> void:
	if not in_corso:
		if not _prova_ora and not tenta():
			_colpi.clear()
			return
		in_corso = true
	_ritmo = _colpi.duplicate()
	_colpi.clear()
	risposte += 1
	_bussa(_vetro(g), 0.0, 1.0)


## Ha riconosciuto il primo colpo: suona tutto lei, più in fretta, e finisce prima.
func _sorpassa(g: Player) -> void:
	risposte = 3
	_suona = true
	await aspetta(0.12)
	_bussa(_vetro(g), 1.0, SORPASSO)


## Il tuo ritmo, dalla parte dove l'acqua non c'è.
func _comincia_lei() -> void:
	dalla_porta = true
	await _bussa(PORTA, 3.0, 1.0)
	fine()


func _bussa(dove: Vector3, db: float, tempo: float) -> void:
	_suona = true
	ultime.clear()
	var da := _ritmo[0].x
	var passato := 0.0
	for c in _ritmo:
		var quando := (c.x - da) * tempo
		if quando > passato:
			await aspetta(quando - passato)
			passato = quando
		if stazione.fase != &"silenzio":
			break
		var lunga := c.y >= LUNGO
		ultime.append([passato, lunga, dove])
		Audio.suona(&"bussata_lunga" if lunga else &"bussata_corta", stazione.sala.to_global(dove), db)
	await aspetta(0.4)
	_suona = false
	_colpi.clear()
	_zitto = 0.0


func scena_di_prova(g: Player) -> void:
	g.teleport(stazione.sala.to_global(Vector3(StazioneTunnel.MX - 3.0, StazioneTunnel.Y, StazioneTunnel.CZ)), PI * 0.5)


func prova() -> void:
	saltato = false
	_prova_ora = true
