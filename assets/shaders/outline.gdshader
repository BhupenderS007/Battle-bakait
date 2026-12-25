shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;
uniform float width = 0.007;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
void vertex() { VERTEX += NORMAL * width; }
void fragment() {
	// dark line at the silhouette; where a slit in the cloth shows the inside, shaded cloth instead of a black hole
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = mix(vec3(0.05, 0.03, 0.06), texture(tex, UV).rgb * 0.34, smoothstep(0.30, 0.55, facing));
}
