shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tint : source_color = vec3(1.0, 0.89, 0.69);
uniform float amount = 0.055;
void fragment() {
	vec3 n = cross(dFdx(VERTEX), dFdy(VERTEX)); float e = pow(abs(dot(n / max(length(n), 1e-9), normalize(VIEW))), 1.6); // the mesh carries no normals
	ALBEDO = tint; ALPHA = amount * e * smoothstep(0.0, 0.35, UV.y) * (1.0 - smoothstep(0.8, 1.0, UV.y));
}
