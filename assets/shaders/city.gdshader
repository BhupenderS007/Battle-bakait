shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// night skyline: a window grid in world space, some rooms lit
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
void fragment() {
	vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), wn) + vec3(1e-5)); vec2 g = vec2(dot(wp, t), wp.y) / vec2(1.5, 1.9); vec2 c = floor(g); vec2 f = fract(g);
	float side = step(abs(wn.y), 0.4); float win = side * step(0.28, f.x) * step(f.x, 0.72) * step(0.28, f.y) * step(f.y, 0.80);
	float fade = clamp(1.0 - length(fwidth(g)) * 1.4, 0.0, 1.0); float r = h(c + floor(dot(wp, wn))); float lit = win * step(0.62, r);
	ALBEDO = mix(COLOR.rgb * 0.55, vec3(0.02, 0.03, 0.06), win * 0.8 * fade); ROUGHNESS = 0.9;
	EMISSION = mix(vec3(1.0, 0.74, 0.36), vec3(0.72, 0.86, 1.0), step(0.9, r)) * lit * (0.55 + 0.4 * h(c + 3.0)) * mix(0.4, 1.0, fade);
}
