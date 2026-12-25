class_name UI
extends RefCounted
## Shared look: poster colours, slanted cards, Modak for shouting and Baloo 2 for reading.
const INK := Color("1a0f24"); const PAPER := Color("fff1d6"); const RED := Color("d9263a"); const SAFF := Color("ff8a1e"); const GOLD := Color("ffcf3a"); const TEAL := Color("12a5a0"); const NAVY := Color("2b2466")
const TEAM := [Color("ff7a1a"), Color("19b5b0")]
static var _th: Theme
static func display() -> Font: return load("res://assets/fonts/Modak.ttf")
static func body(w := 600) -> Font:
	var f := FontVariation.new(); f.base_font = load("res://assets/fonts/Baloo2.ttf"); f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): w}; return f
static func sb(c: Color, skew := .0, r := 6, border := 0, bc := INK, pad := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.skew = Vector2(skew, 0); s.set_corner_radius_all(r); s.set_border_width_all(border); s.border_color = bc; s.content_margin_left = pad; s.content_margin_right = pad; s.content_margin_top = pad * .4; s.content_margin_bottom = pad * .4; return s
static func theme() -> Theme:
	if _th: return _th
	var t := Theme.new(); t.default_font = body(600); t.default_font_size = 22
	var n := sb(PAPER, .12, 5, 3, INK, 26); n.shadow_color = Color(0, 0, 0, .45); n.shadow_size = 1; n.shadow_offset = Vector2(4, 5); var h: StyleBoxFlat = n.duplicate(); h.bg_color = GOLD; var p: StyleBoxFlat = n.duplicate(); p.bg_color = SAFF; p.shadow_offset = Vector2(1, 1); var dd: StyleBoxFlat = n.duplicate(); dd.bg_color = Color("8d8398")
	for c in ["Button", "OptionButton"]:
		t.set_stylebox("normal", c, n); t.set_stylebox("hover", c, h); t.set_stylebox("pressed", c, p); t.set_stylebox("disabled", c, dd); t.set_stylebox("focus", c, _focus()); t.set_stylebox("hover_pressed", c, p)
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: t.set_color(k, c, INK)
		t.set_color("font_disabled_color", c, Color("4a4256")); t.set_font("font", c, body(800)); t.set_font_size("font_size", c, 24)
	t.set_color("font_color", "Label", PAPER); t.set_stylebox("panel", "PanelContainer", sb(Color(INK, .92), 0, 10, 3, GOLD, 24))
	var le := sb(PAPER, 0, 5, 3, INK, 12); t.set_stylebox("normal", "LineEdit", le); t.set_stylebox("focus", "LineEdit", _focus()); t.set_color("font_color", "LineEdit", INK); t.set_color("caret_color", "LineEdit", INK); t.set_color("font_placeholder_color", "LineEdit", Color("6a5f74"))
	t.set_stylebox("slider", "HSlider", sb(Color("4a3a5c"), 0, 5, 0, INK, 5)); t.set_stylebox("grabber_area", "HSlider", sb(SAFF, 0, 5, 0, INK, 5)); t.set_stylebox("grabber_area_highlight", "HSlider", sb(GOLD, 0, 5, 0, INK, 5))
	for k in ["normal", "hover", "pressed", "hover_pressed", "disabled"]: t.set_stylebox(k, "CheckButton", sb(Color(1, 1, 1, .07), 0, 6, 0, INK, 14))
	for k in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]: t.set_color(k, "CheckButton", PAPER)
	t.set_stylebox("focus", "CheckButton", _focus()); t.set_color("font_color", "CheckButton", PAPER); t.set_font_size("font_size", "CheckButton", 22)
	_th = t; return t
static func _focus() -> StyleBoxFlat:
	var f := sb(Color.TRANSPARENT, .12, 5, 4, GOLD); f.draw_center = false; f.set_expand_margin_all(4); return f
static func label(t: String, s := 22, c := PAPER, big := false, w := 600) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_size_override("font_size", s); l.add_theme_color_override("font_color", c); l.add_theme_font_override("font", display() if big else body(w))
	if big: l.add_theme_color_override("font_outline_color", INK); l.add_theme_constant_override("outline_size", maxi(6, s / 5))
	return l
static func button(t: String, f: Callable, s := 24, minw := 0) -> Button:
	var b := Button.new(); b.text = t; b.add_theme_font_size_override("font_size", s); b.custom_minimum_size = Vector2(minw, s * 2.1); b.pressed.connect(func(): Snd.sfx("ui_ok"); f.call()); b.focus_entered.connect(func(): Snd.sfx("ui_move", 1, -8)); return b
static func full(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); return c
static func hb(sep := 12) -> HBoxContainer: var b := HBoxContainer.new(); b.add_theme_constant_override("separation", sep); return b
static func vb(sep := 12) -> VBoxContainer: var b := VBoxContainer.new(); b.add_theme_constant_override("separation", sep); return b
static func portrait(id: String) -> Texture2D: return load("res://assets/characters/%s/portrait.webp" % id)
## screen margins that clear notches and rounded corners
static func safe(c: Control, pad := 24) -> MarginContainer:
	var m := MarginContainer.new(); full(m); c.add_child(m); var l := pad; var r := pad; var t := pad; var b := pad
	if OS.has_feature("mobile"):
		var a := DisplayServer.get_display_safe_area(); var w := DisplayServer.window_get_size(); var k := c.get_viewport().get_visible_rect().size.x / maxf(1, w.x)
		l += int(maxf(0, a.position.x) * k); t += int(maxf(0, a.position.y) * k); r += int(maxf(0, w.x - a.end.x) * k); b += int(maxf(0, w.y - a.end.y) * k)
	for q in [["left", l], ["right", r], ["top", t], ["bottom", b]]: m.add_theme_constant_override("margin_" + q[0], q[1])
	return m

class Rays: ## slow poster sunburst behind menus
	extends Control
	var a := UI.RED; var b := Color("b51a34"); var t := 0.0; var center := Vector2(.5, .62)
	func _process(d: float) -> void: t += d * .05; queue_redraw()
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), a); var c := size * center; var r := size.length()
		for i in 18: var x := t + i * TAU / 18; draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(x) * r, c + Vector2.from_angle(x + TAU / 36) * r]), b)
