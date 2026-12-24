class_name LuceRosa
## Il suo sangue: ogni luce rosa del gioco (lei, lanterna, bava, boccioli) passa di qui. Contenuto: reparto luce.
## Un cuore solo: l'uniform globale rosa_battito fa pulsare insieme acqua, bava, tentacoli e tanica.

static var _fonti: Dictionary = {}                   ## id -> Light3D
static var bpm := 55.0                               ## 55 lontana ... 140 addosso (AcquaDiLei.vicinanza)
static var _fase := 0.0

static func registra(l: Light3D) -> void:
	_fonti[l.get_instance_id()] = l

static func lascia(l: Light3D) -> void:
	_fonti.erase(l.get_instance_id())

## Quanta luce sua c'e' in [param p], 0..1. Senza raggi: la usano nemici, regista e audio a 10 Hz.
static func quanta(p: Vector3) -> float:
	var q := 0.0
	for id in _fonti.keys():
		var l = _fonti[id]
		if not is_instance_valid(l):
			_fonti.erase(id)
			continue
		if not (l as Light3D).is_visible_in_tree():
			continue
		var r: float = l.get(&"omni_range") if l is OmniLight3D else (l.get(&"spot_range") if l is SpotLight3D else 4.0)
		var k := clampf(1.0 - (l as Node3D).global_position.distance_to(p) / maxf(r, 0.01), 0.0, 1.0)
		q += k * k * (l as Light3D).light_energy * 0.5
	return clampf(q, 0.0, 1.0)

## Da chiamare una volta a fotogramma: il battito (0..1, due colpi ravvicinati come un cuore).
static func battito(delta: float) -> float:
	_fase = fmod(_fase + delta * bpm / 60.0, 1.0)
	return exp(-_fase * 7.0) + 0.6 * exp(-absf(_fase - 0.28) * 14.0)
