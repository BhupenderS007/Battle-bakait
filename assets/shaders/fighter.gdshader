shader_type spatial;
render_mode cull_disabled, fog_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D detail : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_white; // RG relief, B roughness, A cavity
uniform bool head = false;
uniform float flash = 0.0;
uniform vec3 flash_color : source_color = vec3(1.0, 0.95, 0.8);
uniform vec3 rim_color : source_color = vec3(1.0, 0.85, 0.6);
uniform float glow = 0.0;
uniform float sweat = 0.0;
uniform bool stage = false; // arena lights are strong: keep the skin at its own depth
uniform bool cloth = false; // jacket hem and loose trouser legs lag behind the body
uniform vec3 sway = vec3(0.0);
void vertex() {
	if (cloth) {
		float hem = UV.x < 0.40 && UV.y > 0.5 && UV.y < 0.862 ? smoothstep(0.70, 0.855, UV.y) : 0.0;
		float leg = UV.x > 0.5 && UV.y < 0.62 ? smoothstep(0.34, 0.50, UV.y) * (1.0 - smoothstep(0.54, 0.60, UV.y)) * 0.35 : 0.0;
		float m = hem + leg; vec3 d = sway * m; float amt = length(sway);
		d += NORMAL * amt * m * 0.45 * (0.6 + 0.5 * sin(UV.x * 70.0 + TIME * 21.0) + 0.3 * sin(UV.x * 31.0 - TIME * 13.0));
		VERTEX += d - NORMAL * min(dot(d, NORMAL), 0.0); // lifts off the body, never sinks in
	}
}
float lum(vec2 u) { return dot(texture(tex, u).rgb, vec3(0.3, 0.59, 0.11)); }
void fragment() {
	vec3 c = texture(tex, UV).rgb; vec3 t; float rough; float cav = 1.0; float sp = 0.42;
	if (head) { // skin and beard relief read from the face art itself; the head shape is untouched
		vec2 e = vec2(1.6) / vec2(textureSize(tex, 0)); float l = lum(UV);
		t = vec3((l - lum(UV + vec2(e.x, 0.0))) * 0.9, (l - lum(UV + vec2(0.0, e.y))) * 0.9, 1.0);
		float hair = 1.0 - smoothstep(0.10, 0.26, l); rough = mix(0.50, 0.85, hair) - sweat * 0.18; sp = mix(0.36, 0.12, hair);
	} else {
		vec4 d = texture(detail, UV); t = vec3(d.rg * 2.0 - 1.0, 1.0); rough = d.b; cav = d.a;
	}
	t = normalize(t); NORMAL_MAP = vec3(t.x * 0.5 + 0.5, 0.5 - t.y * 0.5, 1.0); NORMAL_MAP_DEPTH = head || cloth ? 1.0 : 1.25;
	if (stage) { float sk = smoothstep(0.03, 0.14, c.r - c.b) * step(0.09, c.r); float g = dot(c, vec3(0.3, 0.59, 0.11)); c = mix(c, max(mix(vec3(g), c, head ? 1.08 : 1.2), vec3(0.0)) * (head ? 1.0 : 0.88), sk); if (head) c = mix(c * 0.84, c, sk); }
	if (stage) { float w = max(c.r, max(c.g, c.b)); c *= mix(1.0, (0.38 + (w - 0.38) * 0.22) / max(w, 0.001), step(0.38, w)); } // white cloth keeps its folds
	ALBEDO = c * 0.92 * mix(cloth || head ? 0.8 : 0.55, 1.0, cav); ROUGHNESS = rough; SPECULAR = sp; AO = cav; AO_LIGHT_AFFECT = 0.35;
	float r = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = rim_color * r * glow * 0.8 + flash_color * flash;
}
