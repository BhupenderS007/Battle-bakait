shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tint : source_color = vec3(1.0, 0.89, 0.69);
uniform float amount = 0.10;
void fragment() {
	float e = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	ALBEDO = tint; ALPHA = amount * e * smoothstep(0.0, 0.35, UV.y) * smoothstep(1.0, 0.8, UV.y);
}
