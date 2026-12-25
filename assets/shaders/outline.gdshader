shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;
uniform float width = 0.007;
void vertex() { VERTEX += NORMAL * width; }
void fragment() { ALBEDO = vec3(0.05, 0.03, 0.06); }
