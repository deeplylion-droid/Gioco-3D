import sys, os, re
L = sys.argv[1]; d = os.path.join(L, "addons/acqua2")
s = open(os.path.join(d, "superficie2.gdshader"), encoding="utf-8").read()
def funzione(nome):
    i = s.index(nome); j = i; liv = 0; iniziato = False
    while True:
        ch = s[j]
        if ch == "{": liv += 1; iniziato = True
        if ch == "}": liv -= 1
        j += 1
        if iniziato and liv == 0: return s[i:j]
view = funzione("vec3 view_from_depth"); touv = funzione("vec2 view_to_uv"); ssr = funzione("vec4 trace_ssr")
out = """// L'acqua che scorre (fiume, tunnel, scivoli) con la stessa ottica delle vasche: onde vive portate dalla corrente, riflessi
// con la marcia nello schermo, spessore vero, la luce di lei nel volume, la chiazza di specchio e la gobba di chi nuota sotto.
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled, specular_occlusion_disabled;
#include "res://addons/acqua2/comune2.gdshaderinc"
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D foam_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 absorption = vec3(0.95, 0.24, 0.20);
uniform float turbidity = 0.25;
uniform vec3 scatter_color : source_color = vec3(0.03, 0.16, 0.17);
uniform float scatter_ambient = 0.012;
uniform float roughness = 0.045;
uniform vec2 corrente = vec2(0.0, -1.0);   // m/s nel mondo
uniform float onde_scala = 2.2;
uniform float onde_forza = 0.8;
uniform float refraction_strength = 0.16;
uniform float reflection_strength = 1.5;
uniform int ssr_steps : hint_range(4, 96) = 28;
uniform float ssr_max_distance = 40.0;
uniform float ssr_thickness = 0.6;
uniform vec3 riserva : source_color = vec3(0.006, 0.010, 0.012);
uniform vec3 foam_color : source_color = vec3(0.55, 0.6, 0.58);
/** Chi nuota sotto: x, z, raggio (m), altezza della gobba (m). */
uniform vec4 corpo = vec4(0.0, 0.0, 1.0, 0.0);
varying vec3 v_world;
""" + view + "\n" + touv + "\n" + ssr + """
float gobba(vec2 xz) {
	float r = length(xz - corpo.xy) / max(corpo.z, 0.1);
	return corpo.w * exp(-r * r * 2.2);
}
void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = gobba(wp.xz) + water_onde(wp.xz - corrente * water_time, onde_scala, 1.0).z * onde_forza * (1.0 - water_quiete(wp.xz));
	VERTEX.y += h;
	v_world = wp + vec3(0.0, h, 0.0);
}
void fragment() {
	vec3 wp = v_world;
	vec3 cam = CAMERA_POSITION_WORLD;
	vec3 vdir = normalize(wp - cam);
	float cam_dist = length(wp - cam);
	float quiete = water_quiete(wp.xz);
	float lod = max(log2(max(length(dFdx(wp.xz)), length(dFdy(wp.xz))) * 128.0 / onde_scala), 0.0);
	vec4 o = water_onde(wp.xz - corrente * water_time, onde_scala, lod);
	vec2 sl = o.xy * onde_forza * (1.0 - quiete);
	float e = 0.06;
	sl += vec2(gobba(wp.xz + vec2(e, 0.0)) - gobba(wp.xz - vec2(e, 0.0)), gobba(wp.xz + vec2(0.0, e)) - gobba(wp.xz - vec2(0.0, e))) / (2.0 * e);
	sl *= 1.0 / (1.0 + cam_dist * 0.02);
	vec3 n = normalize(vec3(-sl.x, 1.0, -sl.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float raw0 = textureLod(depth_tex, SCREEN_UV, 0.0).r;
	float path0 = length(view_from_depth(SCREEN_UV, raw0, INV_PROJECTION_MATRIX) - VERTEX);
	vec3 pert = (VIEW_MATRIX * vec4(n.x, 0.0, n.z, 0.0)).xyz;
	vec2 ruv = clamp(view_to_uv(VERTEX + pert * refraction_strength * clamp(path0, 0.0, 2.5), PROJECTION_MATRIX), vec2(0.001), vec2(0.999));
	vec3 sc1 = view_from_depth(ruv, textureLod(depth_tex, ruv, 0.0).r, INV_PROJECTION_MATRIX);
	if (sc1.z > VERTEX.z - 0.02) { ruv = SCREEN_UV; sc1 = view_from_depth(SCREEN_UV, raw0, INV_PROJECTION_MATRIX); }
	float path = min(length(sc1 - VERTEX), 40.0);
	vec3 sig = absorption + vec3(turbidity);
	vec3 tr = exp(-sig * path);
	vec3 sotto = textureLod(screen_tex, ruv, 0.0).rgb;
	float ndv = clamp(dot(n, -vdir), 0.0, 1.0);
	float fres = water_env_fresnel(roughness, ndv);
	vec3 rd = reflect(vdir, n); rd.y = abs(rd.y);
	vec4 r = trace_ssr(VERTEX, normalize((VIEW_MATRIX * vec4(rd, 0.0)).xyz), PROJECTION_MATRIX, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, wp.y - 0.03, roughness, 0.02);
	vec3 refl = mix(riserva, r.rgb, r.a);
	vec3 rin = refract(vdir, n, 1.0 / WATER_IOR);
	vec3 glow = water_glow_inscatter(wp, normalize(rin), path, sig, turbidity + 0.04);
	vec3 ins = scatter_color * (vec3(1.0) - tr);
	float f = texture(foam_tex, (wp.xz - corrente * water_time) * 0.55).r;
	float riva = (1.0 - smoothstep(0.0, 0.22, path0)) * smoothstep(0.35, 0.8, f);
	ALBEDO = mix(ins * (1.0 - fres), foam_color, riva * 0.7);
	EMISSION = (sotto * tr + scatter_color * scatter_ambient * (vec3(1.0) - tr) + glow) * (1.0 - fres) * (1.0 - riva * 0.6);
	RADIANCE = vec4(refl * reflection_strength, 1.0);
	ROUGHNESS = mix(roughness, 0.7, riva);
	SPECULAR = 0.354;
	METALLIC = 0.0;
	ALPHA = clamp(path0 / 0.015, 0.0, 1.0);
}
"""
open(os.path.join(d, "corrente2.gdshader"), "w", encoding="utf-8").write(out)
