extends SceneTree
## Che colore hanno i muri nel VoxelGI cotto che sta nel gioco: istogramma degli albedo delle celle foglia.

func _initialize() -> void:
	for f in ["Corridoio.res", "Spogliatoi.res", "SalaPompe.res"]:
		var d := ResourceLoader.load("res://gi/" + f, "", ResourceLoader.CACHE_MODE_IGNORE) as VoxelGIData
		if d == null:
			print(f, " non si carica")
			continue
		var v := d.get_data_cells().to_int32_array()
		var liv := d.get_level_counts()
		var foglie: int = liv[liv.size() - 1] if liv.size() else 0
		var n := v.size() / 4
		var bianche := 0
		var somma := Vector3.ZERO
		var conto := {}
		var da := n - foglie if foglie > 0 and foglie <= n else 0
		for i in range(da, n):
			var a := v[i * 4 + 1]
			var r := a & 255
			var g := (a >> 8) & 255
			var b := (a >> 16) & 255
			somma += Vector3(r, g, b)
			if r > 240 and g > 240 and b > 240:
				bianche += 1
			var ch := Vector3i(r / 32, g / 32, b / 32)
			conto[ch] = conto.get(ch, 0) + 1
		var tot := n - da
		print("%s: celle foglia %d, bianche %.1f%%, media %s" % [f, tot, 100.0 * bianche / maxi(tot, 1), somma / maxi(tot, 1)])
	quit()
