shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
void vertex() { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(INV_VIEW_MATRIX[2].xyz, 0.0), MODEL_MATRIX[3]); }
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 u = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y); float w = n(vec2(u.x * 3.0, u.y * 3.0 - TIME * 3.2)) * 0.7 + n(vec2(u.x * 7.0, u.y * 6.0 - TIME * 5.5)) * 0.4;
	float a = smoothstep(0.05, 0.55, (1.0 - abs(u.x) * (1.2 + u.y * 1.8)) * (1.05 - u.y) - (1.0 - w) * 0.95 * u.y);
	ALBEDO = mix(vec3(1.0, 0.22, 0.03), vec3(1.0, 0.86, 0.42), a * (1.0 - u.y)) * 0.7; ALPHA = a * 0.75;
}
