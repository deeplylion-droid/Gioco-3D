shader_type spatial;
// Come creatura.gdshader, per il corpo travestito quando la sua ombra è quella dell'altro (Bambino.ombra_vera): non riceve ombre,
// se no i tentacoli dell'aperto, che sta nello stesso posto, gli disegnavano macchie nere sulla faccia.
render_mode cull_disabled, depth_draw_opaque, shadows_disabled;
#include "res://shaders/creature/creatura_corpo.gdshaderinc"
