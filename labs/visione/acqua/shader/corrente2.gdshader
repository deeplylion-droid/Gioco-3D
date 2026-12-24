// L'acqua che scorre (fiume, tunnel, scivoli) con la stessa ottica delle vasche: onde vive portate dalla corrente, riflessi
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
vec3 view_from_depth(vec2 uv, float raw_depth, mat4 inv_proj) {
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, raw_depth, 1.0);
	return v.xyz / v.w;
}
vec2 view_to_uv(vec3 pv, mat4 proj) {
	vec4 c = proj * vec4(pv, 1.0);
	return (c.xy / c.w) * 0.5 + 0.5;
}
vec4 trace_ssr(vec3 origin_v, vec3 dir_v, mat4 proj, mat4 inv_proj, mat4 inv_view, float min_world_y, float rough, float stretch) {
	if (dir_v.z > 0.25) {
		return vec4(0.0); // raggio verso la camera: fuori dallo schermo
	}
	float t = 0.05;
	float prev_t = 0.0;
	float step_len = ssr_max_distance / float(ssr_steps) * 0.25;
	vec2 hit_uv = vec2(-1.0);
	bool hit = false;
	for (int i = 0; i < 96; i++) {
		if (i >= ssr_steps) {
			break;
		}
		vec3 p = origin_v + dir_v * t;
		vec2 uv = view_to_uv(p, proj);
		if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0 || p.z > -0.05) {
			break;
		}
		float scene_z = view_from_depth(uv, textureLod(depth_tex, uv, 0.0).r, inv_proj).z;
		float diff = scene_z - p.z; // > 0: il raggio e' dietro la superficie della scena
		if (diff > 0.0 && diff < ssr_thickness + t * 0.06) {
			float a = prev_t;
			float b = t;
			for (int j = 0; j < 5; j++) {
				float m = 0.5 * (a + b);
				vec3 pm = origin_v + dir_v * m;
				vec2 uvm = view_to_uv(pm, proj);
				float zm = view_from_depth(uvm, textureLod(depth_tex, uvm, 0.0).r, inv_proj).z;
				if (zm - pm.z > 0.0) {
					b = m;
				} else {
					a = m;
				}
			}
			vec3 ph = origin_v + dir_v * b;
			hit_uv = view_to_uv(ph, proj);
			// scarta impatti sotto il pelo dell'acqua (fondo visto per rifrazione)
			vec3 hw = (inv_view * vec4(ph, 1.0)).xyz;
			hit = hw.y > min_world_y;
			break;
		}
		prev_t = t;
		t += step_len;
		step_len *= 1.12;
	}
	if (!hit) {
		return vec4(0.0);
	}
	vec2 edge = smoothstep(vec2(0.0), vec2(0.08), hit_uv) * smoothstep(vec2(0.0), vec2(0.08), vec2(1.0) - hit_uv);
	float conf = edge.x * edge.y;
	conf *= 1.0 - smoothstep(0.0, 0.25, dir_v.z + 0.1);
	conf *= 1.0 - smoothstep(ssr_max_distance * 0.6, ssr_max_distance, t);
	// scia verticale: alcuni campioni sopra e sotto il punto colpito
	int taps = stretch > 0.0005 ? (water_quality >= 2 ? 7 : 5) : 1;
	vec3 col = vec3(0.0);
	float wsum = 0.0;
	for (int k = 0; k < 7; k++) {
		if (k >= taps) {
			break;
		}
		float o = taps > 1 ? float(k) / float(taps - 1) * 2.0 - 1.0 : 0.0;
		float w = exp(-o * o * 2.0);
		vec2 uvk = clamp(hit_uv + vec2(0.0, o * stretch), vec2(0.001), vec2(0.999));
		col += textureLod(screen_tex, uvk, rough * 8.0).rgb * w;
		wsum += w;
	}
	return vec4(col / wsum, conf);
}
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
