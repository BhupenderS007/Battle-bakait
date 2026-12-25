shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float flash = 0.0;
uniform vec3 flash_color : source_color = vec3(1.0, 0.95, 0.8);
uniform vec3 rim_color : source_color = vec3(1.0, 0.85, 0.6);
uniform float glow = 0.0;
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	ALBEDO = c * 0.86;
	ROUGHNESS = 0.9;
	float r = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = c * 0.12 + rim_color * r * (0.10 + glow * 0.9) + flash_color * flash;
}
