shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
uniform float amount = 1.0;
void fragment() {
	float core = pow(clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.2);
	float wave = 0.75 + 0.25 * sin(UV.y * 46.0 + TIME * 34.0 + UV.x * 12.0);
	ALBEDO = mix(vec3(1.0, 0.46, 0.05), vec3(1.0, 0.82, 0.38), core); ALPHA = core * wave * 0.62 * amount * smoothstep(0.0, 0.05, UV.y);
}
