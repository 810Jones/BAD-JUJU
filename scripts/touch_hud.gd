class_name TouchHud
extends RefCounted
# Typing pad and emote wheel. The play buttons are in play_hud.gd.


static func attach(ui: Node) -> void :
	ui.on_screen_pad = OnScreenPad.new()
	ui.on_screen_pad.name = "OnScreenPad"
	ui.root.add_child(ui.on_screen_pad)
	for edit in typable_fields(ui):
		ui.on_screen_pad.attach(edit)
		edit.virtual_keyboard_enabled = true
	_build_emote_wheel(ui)


static func typable_fields(ui: Node) -> Array:
	var out: Array = []
	for key in ["name_edit", "chat_edit", "room_code_edit", "friend_code_input"]:
		var e = ui.get(key)
		if e is LineEdit:
			out.append(e)
	return out


static func _build_emote_wheel(ui: Node) -> void :
	if ui.get("emote_wheel"):
		return
	var wheel: = Control.new()
	wheel.name = "EmoteWheelHud"
	wheel.visible = false
	wheel.mouse_filter = Control.MOUSE_FILTER_STOP
	wheel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			wheel.visible = false
	)
	wheel.add_child(dim)
	var names: = ["Wave", "Point", "Thumbs up", "Help", "Cheer", "Salute"]
	var radius: = 130.0
	for i in names.size():
		var b: = Button.new()
		b.text = names[i]
		b.custom_minimum_size = Vector2(110, 48)
		var ang: = - PI / 2.0 + TAU * i / names.size()
		b.set_anchors_preset(Control.PRESET_CENTER)
		b.offset_left = cos(ang) * radius - 55
		b.offset_right = b.offset_left + 110
		b.offset_top = sin(ang) * radius - 24
		b.offset_bottom = b.offset_top + 48
		var idx: = i
		b.pressed.connect( func():
			wheel.visible = false
			if ui.has_signal("emote_chosen"):
				ui.emit_signal("emote_chosen", idx)
		)
		wheel.add_child(b)
	ui.root.add_child(wheel)
	ui.emote_wheel = wheel
