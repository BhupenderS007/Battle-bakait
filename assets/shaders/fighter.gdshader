shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D detail : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_white; // RG relief, B roughness, A cavity
uniform bool head = false;
uniform float flash = 0.0;
uniform vec3 flash_color : source_color = vec3(1.0, 0.95, 0.8);
uniform vec3 rim_color : source_color = vec3(1.0, 0.85, 0.6);
uniform float glow = 0.0;
uniform float sweat = 0.0;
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
	t = normalize(t); NORMAL_MAP = vec3(t.x * 0.5 + 0.5, 0.5 - t.y * 0.5, 1.0); NORMAL_MAP_DEPTH = 1.0;
	ALBEDO = c * 0.92 * mix(0.8, 1.0, cav); ROUGHNESS = rough; SPECULAR = sp; AO = cav; AO_LIGHT_AFFECT = 0.35;
	float r = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = rim_color * r * glow * 0.8 + flash_color * flash;
}
