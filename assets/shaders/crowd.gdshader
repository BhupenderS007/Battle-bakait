shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
uniform float energy = 0.35;
varying vec3 tint;
void vertex() {
	float ph = INSTANCE_CUSTOM.x * 6.283;
	float jump = abs(sin(TIME * (3.0 + INSTANCE_CUSTOM.y * 2.5) + ph));
	VERTEX.y += jump * energy * 0.28;
	if (VERTEX.y > 0.95 && abs(VERTEX.x) > 0.17) { VERTEX.y += energy * 0.18 * sin(TIME * 7.0 + ph + VERTEX.x * 4.0); }
	vec3 skin = mix(vec3(0.62, 0.40, 0.26), vec3(0.34, 0.20, 0.13), INSTANCE_CUSTOM.y);
	tint = UV.x > 1.5 ? vec3(0.05, 0.04, 0.05) : (UV.x > 0.5 ? skin : COLOR.rgb * 0.82);
}
void fragment() { ALBEDO = tint; EMISSION = tint * 0.3; }
