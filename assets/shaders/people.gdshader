shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// each person blends between a resting and a cheering pose stored in CUSTOM0
uniform float energy = 0.35;
varying vec3 tint;
void vertex() {
	float w = INSTANCE_CUSTOM.w; float ph = w * 6.283;
	float act = smoothstep(1.0 - energy, 1.05 - energy, 0.5 + 0.5 * sin(TIME * 0.35 + ph * 3.0));
	float k = act * (0.72 + 0.28 * sin(TIME * (7.0 + w * 3.0) + ph));
	VERTEX = mix(VERTEX, CUSTOM0.xyz, k);
	VERTEX.y += act * max(0.0, sin(TIME * (7.0 + w * 3.0) + ph)) * 0.10;
	VERTEX.x += sin(TIME * 1.3 + ph) * 0.02 * VERTEX.y;
	vec3 low = mix(vec3(0.02, 0.05, 0.16), mix(vec3(0.55, 0.50, 0.42), vec3(0.16, 0.03, 0.05), step(0.66, w)), step(0.33, w));
	tint = UV.x < 0.5 ? INSTANCE_CUSTOM.rgb : (UV.x < 1.5 ? COLOR.rgb : (UV.x < 2.5 ? low : vec3(0.022, 0.018, 0.017)));
	tint *= 0.55 + 0.45 * smoothstep(0.0, 1.1, VERTEX.y);
}
void fragment() { float g = dot(tint, vec3(0.3, 0.59, 0.11)); ALBEDO = mix(vec3(g), tint, 0.55) * 0.5; ROUGHNESS = 1.0; }
