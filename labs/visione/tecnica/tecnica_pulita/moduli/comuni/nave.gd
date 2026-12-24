extends Node
## Autoload "Nave": una sola tempesta e un solo rollio per tutto il gioco. Contenuto: reparto atmosfera.
## Il rollio e' una funzione pura del tempo ([method angolo]): lampade, acqua, camera, audio e porte leggono lo stesso
## numero e si muovono insieme. Chi vuole un colpo di mare chiama [method colpo] (Regista), nessuno muove la nave da se'.

signal estremo(lato: int, forza: float)              ## il rollio e' in fondo: qui cadono gemiti, gocce, oggetti
signal colpo_di_mare(forza: float, verso: Vector3)
signal lampo(forza: float, verso: Vector3)           ## verso = da dove arriva la luce
signal tuono(forza: float, km: float)

const PERIODI := [11.3, 7.9, 23.0]
const PESI := [0.62, 0.25, 0.13]
const LUCI_MOSSE_CON_OMBRA := [0, 1, 2, 3]           ## per preset: le lampade con ombra che possono dondolare davvero

@export_range(0.0, 1.0) var tempesta := 0.35         ## la alza la zona (0,2 menu ... 1 finale), mai a scatti
var tempo := 0.0
var rollio := 0.0                                    ## gradi, + = destra giu'
var beccheggio := 0.0
var _colpo := 0.0
var _colpo_verso := Vector3.RIGHT
var _prima := 0.0
var _saliva := false
var _lampade: Array[Node3D] = []

func _ready() -> void:
	process_priority = -900
	for g in [["nave_rollio", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4.ZERO], ["nave_lampo", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4.ZERO]]:
		if not ProjectSettings.has_setting("shader_globals/" + String(g[0])):
			RenderingServer.global_shader_parameter_add(g[0], g[1], g[2])

## Rollio e beccheggio (gradi) al tempo [param t] con la tempesta [param forza]: stessa entrata, stessa uscita.
static func angolo(t: float, forza: float) -> Vector2:
	var ampiezza := lerpf(0.35, 2.6, forza)
	var r := 0.0
	var b := 0.0
	for i in 3:
		r += float(PESI[i]) * sin(TAU * t / float(PERIODI[i]) + i * 1.7)
		b += float(PESI[i]) * sin(TAU * t / (float(PERIODI[i]) * 0.73) + i * 2.3)
	return Vector2(r * ampiezza, b * ampiezza * 0.4)

## La verticale vera vista dalla nave (la nave resta ferma nel motore, si inclina la gravita').
func giu() -> Vector3:
	return Vector3(sin(deg_to_rad(rollio)), -1.0, sin(deg_to_rad(beccheggio))).normalized()

func colpo(forza: float, verso := Vector3.RIGHT) -> void:
	_colpo = maxf(_colpo, clampf(forza, 0.0, 1.0))
	_colpo_verso = verso
	colpo_di_mare.emit(forza, verso)

func fulmine(forza := 1.0, verso := Vector3.UP, km := 1.0) -> void:
	lampo.emit(forza, verso)
	RenderingServer.global_shader_parameter_set("nave_lampo", Vector4(verso.x, verso.y, verso.z, forza))
	if is_inside_tree():
		get_tree().create_timer(km * 2.9, false).timeout.connect(func(): tuono.emit(clampf(forza / (0.6 + km * 0.5), 0.1, 1.5), km))

func _process(delta: float) -> void:
	tempo += delta
	_colpo = move_toward(_colpo, 0.0, delta / 6.0)
	var a := angolo(tempo, tempesta)
	rollio = a.x + _colpo * 3.0 * sin(tempo * 2.1) * signf(_colpo_verso.x if _colpo_verso.x != 0.0 else 1.0)
	beccheggio = a.y
	var sale := rollio > _prima
	if sale != _saliva and absf(rollio) > 0.25:
		estremo.emit(-1 if sale else 1, absf(rollio))
	_saliva = sale
	_prima = rollio
	RenderingServer.global_shader_parameter_set("nave_rollio", Vector4(deg_to_rad(rollio), deg_to_rad(beccheggio), tempesta, _colpo))

## Le lampade appese si iscrivono; solo le piu' vicine muovono la LUCE (una luce con ombra che si muove rifa' tutta la
## sua mappa a ogni fotogramma), le altre muovono solo il modello.
func iscrivi_lampada(l: Node3D) -> void:
	if not _lampade.has(l):
		_lampade.append(l)

func puo_muovere_la_luce(l: Node3D, occhio: Vector3, preset := 2) -> bool:
	_lampade = _lampade.filter(func(x): return is_instance_valid(x))
	var vicine := _lampade.duplicate()
	vicine.sort_custom(func(a, b): return a.global_position.distance_squared_to(occhio) < b.global_position.distance_squared_to(occhio))
	return vicine.find(l) >= 0 and vicine.find(l) < int(LUCI_MOSSE_CON_OMBRA[clampi(preset, 0, 3)])
