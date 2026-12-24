class_name VistaInterni
extends RefCounted
## «Il giocatore lo sta vedendo?», in un punto solo per gli interni. Il giudice comune è [code]Vista[/code] del regista
## (docs/visione/DECISIONI.md): appena c'è, si cambia qui e basta.

## Vero se il punto [param p] (con un raggio [param r] intorno) può essere sullo schermo e niente lo copre.
static func vede(giocatore: Player, p: Vector3, r := 0.4) -> bool:
	if giocatore == null or giocatore.camera == null:
		return false
	var cam := giocatore.camera
	var da := cam.global_position
	var verso := p - da
	var d := verso.length()
	if d < r:
		return true
	# il cono intorno allo sguardo: la diagonale del campo visivo più il raggio della cosa
	var alto := deg_to_rad(cam.fov) * 0.5
	var asp := 16.0 / 9.0
	var vp := cam.get_viewport()
	if vp:
		var s := vp.get_visible_rect().size
		asp = maxf(s.x / maxf(s.y, 1.0), 1.0)
	var mezza := atan(tan(alto) * sqrt(1.0 + asp * asp)) + atan(r / d) + deg_to_rad(4.0)
	if (-cam.global_basis.z).angle_to(verso) > mezza:
		return false
	var q := PhysicsRayQueryParameters3D.create(da, p - verso / d * minf(r, d * 0.5), Layers.WORLD, [giocatore.get_rid()])
	return giocatore.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
