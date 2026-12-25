extends SceneTree
## Prova della funzione delle notti: dodici coppie di date, nell'ora locale della macchina.

static func notti(da: float, a: float) -> int:
	var s := int(Time.get_time_zone_from_system().bias) * 60 - 5 * 3600
	return clampi(floori((a + s) / 86400.0) - floori((da + s) / 86400.0), 0, 60)

func _t(g: String) -> float:
	# (ora locale -> unix)
	return float(Time.get_unix_time_from_datetime_string(g)) - int(Time.get_time_zone_from_system().bias) * 60

func _init() -> void:
	var casi := [
		["2026-12-22T21:00:00", "2026-12-22T23:30:00", 0],
		["2026-12-22T23:30:00", "2026-12-23T00:40:00", 0],
		["2026-12-22T23:30:00", "2026-12-23T04:59:00", 0],
		["2026-12-22T23:30:00", "2026-12-23T05:01:00", 1],
		["2026-12-22T23:30:00", "2026-12-23T21:00:00", 1],
		["2026-12-22T04:30:00", "2026-12-22T21:00:00", 1],
		["2026-12-22T21:00:00", "2026-12-26T18:00:00", 4],
		["2026-12-22T21:00:00", "2026-12-29T21:00:00", 7],
		["2026-12-22T21:00:00", "2027-01-21T21:00:00", 30],
		["2026-12-22T21:00:00", "2028-01-26T21:00:00", 60],
		["2026-12-22T21:00:00", "2026-12-20T21:00:00", 0],
		["2026-02-28T21:00:00", "2026-03-01T21:00:00", 1],
	]
	var ok := 0
	for c in casi:
		var n := notti(_t(c[0]), _t(c[1]))
		if n == c[2]:
			ok += 1
		else:
			print("SBAGLIATO ", c, " -> ", n)
	print("NOTTI %d su %d, fuso %s" % [ok, casi.size(), Time.get_time_zone_from_system()])
	quit()
