class_name PuntoRegista
extends Marker3D
## Un posto dove può succedere un evento piccolo del catalogo. Lo mettete voi nella zona; il SE e il QUANDO li decide il
## Regista (uno ogni 60-170 s, quasi sempre nessuno). L'evento parte dal marker; cosa fa lo dite in uno di tre modi:
##
##   1. solo un suono:       p.suono = &"nave_scricchiolio"
##   2. un oggetto spostato: p.posa = percorso di una PosaAlternativa (parte solo se non la si vede)
##   3. quello che volete:   p.partito.connect(func(): ...)      # anche insieme agli altri due
##
##   var p := PuntoRegista.crea(&"rapide_ciabattine", &"posa", 3)
##   p.position = Vector3(2, 0, 5); p.vicino = 3.0; p.lontano = 14.0
##   p.condizione = func(): return gommone_fermo          # facoltativa, in più di distanza e vista
##   p.partito.connect(_ciabattine)
##   add_child(p)
##
## Regole: niente materiali, luci o modelli creati alla partenza (si preparano prima, nascosti); niente sulla strada; mai i
## segnali degli enigmi. Si prova con Regista.prova(&"rapide_ciabattine").

## Fallo succedere adesso.
signal partito

enum Sguardo { INDIFFERENTE, FUORI_VISTA, IN_VISTA }

## Unico in tutto il gioco, col nome della zona davanti. Con la stessa riga in assets/regia/eventi.json valgono i dati di là.
@export var evento: StringName
## posa, suono, luce, sagoma, acqua o porta: mai due volte di fila la stessa.
@export var famiglia: StringName = &"suono"
## 1 si nota appena, 2 fa voltare, 3 fa fermare. Il 2 e il 3 succedono una volta per partita.
@export_range(1, 3) var forza := 2
@export var durata := 4.0
## Le distanze dal giocatore (m) in cui ha senso.
@export var vicino := 1.5
@export var lontano := 16.0
@export var sguardo := Sguardo.INDIFFERENTE
## Per questi secondi di fila (con FUORI_VISTA il punto non visto, con IN_VISTA l'opposto).
@export var sguardo_secondi := 1.0
@export var suono: StringName
@export var suono_db := 0.0
@export var posa: NodePath
## Se è più di zero il punto non sta fermo: è alle spalle del giocatore, a tanti metri.
@export var dietro := 0.0
## Da dove lo guarda il giocatore: ci porta [method Regista.prova]. Vuoto: 4 m davanti al punto (il suo -Z).
@export var da_dove: NodePath

## In più delle distanze e dello sguardo: una funzione che dice se si può. Vuota: sì.
var condizione := Callable()
var _sguardo_t := 0.0


static func crea(id: StringName, famiglia_: StringName, forza_ := 2) -> PuntoRegista:
	var p := PuntoRegista.new()
	p.evento = id
	p.name = "Punto_" + String(id)
	p.famiglia = famiglia_
	p.forza = forza_
	return p


func _ready() -> void:
	add_to_group(&"punto_regista")


func _enter_tree() -> void:
	Regista._punti.append(self)


func _exit_tree() -> void:
	Regista._punti.erase(self)


func posa_alternativa() -> PosaAlternativa:
	return get_node_or_null(posa) as PosaAlternativa if not posa.is_empty() else null


## Il Regista lo chiede mentre cerca (10 volte al secondo solo per i punti vicini).
func pronto(delta := 0.1) -> bool:
	var g := GameState.player
	if not is_visible_in_tree() or g == null or not is_instance_valid(g):
		return false
	if dietro > 0.0:
		global_position = g.global_position + Vector3(sin(g.yaw), 0.0, cos(g.yaw)) * dietro
	var d := global_position.distance_to(g.get_eye_position())
	if d < vicino or d > lontano:
		_sguardo_t = 0.0
		return false
	var pa := posa_alternativa()
	if pa and not pa.si_puo():
		return false
	if sguardo != Sguardo.INDIFFERENTE:
		var visto := Vista.vede_punto(global_position)
		_sguardo_t = _sguardo_t + delta if visto == (sguardo == Sguardo.IN_VISTA) else 0.0
		if _sguardo_t < sguardo_secondi:
			return false
	return not condizione.is_valid() or bool(condizione.call())


## Lo fa partire il Regista. Falso se la posa non si poteva cambiare.
func parti() -> bool:
	var pa := posa_alternativa()
	if pa and not pa.cambia():
		return false
	if suono != &"":
		Audio.suona(suono, self, suono_db)
	partito.emit()
	return true
