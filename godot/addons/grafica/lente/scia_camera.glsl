#[compute]
#version 450
// Sfocatura di movimento della sola camera: dalla profondita' e dalla matrice di un fotogramma fa. Niente vettori di movimento, quindi niente pipeline nuove.
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(set = 0, binding = 0) uniform sampler2D colore;
layout(set = 0, binding = 1) uniform sampler2D profondita;
layout(rgba16f, set = 0, binding = 2) uniform restrict writeonly image2D uscita;
layout(push_constant, std430) uniform P { mat4 da_ora_a_prima; vec2 dim; float forza; float letture; } p;
void main() {
	ivec2 q = ivec2(gl_GlobalInvocationID.xy);
	if (q.x >= int(p.dim.x) || q.y >= int(p.dim.y)) return;
	vec2 uv = (vec2(q) + 0.5) / p.dim;
	vec3 c = texelFetch(colore, q, 0).rgb;
	if (p.forza > 0.0) {
		float z = texelFetch(profondita, q, 0).r;
		vec4 a = p.da_ora_a_prima * vec4(uv * 2.0 - 1.0, z, 1.0);
		vec2 v = (uv - (a.xy / a.w * 0.5 + 0.5)) * p.forza;
		// la lancia in mano (vicina: z alta, la profondita' e' rovesciata) resta nitida; il centro anche
		v *= 1.0 - smoothstep(0.028, 0.056, z);
		v *= smoothstep(0.06, 0.45, length((uv - 0.5) * vec2(p.dim.x / p.dim.y, 1.0)));
		float l = length(v);
		v *= min(1.0, 0.025 / max(l, 1e-6));
		if (l > 0.0006) {
			float j = fract(52.9829189 * fract(dot(vec2(q), vec2(0.06711056, 0.00583715)))) - 0.5;
			vec3 s = vec3(0.0);
			int n = int(p.letture);
			for (int i = 0; i < n; i++) s += textureLod(colore, uv + v * ((float(i) + 0.5 + j) / p.letture - 0.5), 0.0).rgb;
			c = s / p.letture;
		}
	}
	imageStore(uscita, q, vec4(c, 1.0));
}
