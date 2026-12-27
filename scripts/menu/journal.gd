extends ColorRect

const Case = preload("res://scripts/story/case_file.gd")
var unlocked:int
var selected:int
var owner_ui:Node
var paper:PanelContainer
var source:Label
var record:Label
var prev:Button
var next:Button
var close:Button
var pins:Array[Button]=[]
var stamp:Label
const POINTS = [Vector2(.22,.22),Vector2(.36,.17),Vector2(.51,.32),Vector2(.66,.22),Vector2(.82,.43),Vector2(.66,.56),Vector2(.45,.5),Vector2(.26,.65),Vector2(.46,.81),Vector2(.72,.79)]

func _button(caption:String,action:Callable) -> Button:
	var b:=Button.new()
	b.text=caption
	b.pressed.connect(action)
	b.add_theme_font_size_override("font_size",16)
	b.add_theme_color_override("font_color",Color("f3e6c9"))
	add_child(b)
	return b

func _text(parent:Node,fs:int,tint:String) -> Label:
	var l:=Label.new()
	l.add_theme_font_size_override("font_size",fs)
	l.add_theme_color_override("font_color",Color(tint))
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l

func open(ui:Node,n:int) -> void:
	owner_ui=ui
	unlocked=clampi(n,0,10)
	color=Color("101714f9")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	close=_button("Back to camp",_close)
	prev=_button("Previous",func():_select(selected-1))
	next=_button("Next",func():_select(selected+1))
	for i in 10:
		var pin:=_button("%02d"%(i+1),_select.bind(i))
		pin.disabled=i>=unlocked
		pins.append(pin)
	paper=PanelContainer.new()
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("dfd1ad")
	style.shadow_color=Color(0,0,0,0.55)
	style.shadow_size=12
	style.set_content_margin_all(16)
	paper.add_theme_stylebox_override("panel",style)
	add_child(paper)
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	paper.add_child(scroll)
	var col:=VBoxContainer.new()
	col.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation",14)
	scroll.add_child(col)
	source=_text(col,18,"903b23")
	record=_text(col,19,"28271f")
	stamp=_text(col,14,"73563a")
	stamp.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	resized.connect(_layout)
	_layout()
	_select(unlocked-1)
	close.grab_focus()

func _select(i:int) -> void:
	selected=clampi(i,-1,unlocked-1)
	stamp.text="JONES    /    FIELD COPY     •     DF–%02d"%(selected+1)
	prev.disabled=selected<0
	next.disabled=selected>=unlocked-1
	source.text="FIELD JOURNAL   /   01     •     DEEP FOREST"
	record.text="The Woods Don’t Sleep\n\nThe last thing I remember is the truck rolling. Jones says we were headed for an evacuation point. So where is everybody?\n\nFinish missions to pin evidence here."
	if selected<0 and unlocked<10:
		record.text+="\n\nJONES   /   "+Case.TITLES[unlocked]+"\n"+Case.BRIEF[unlocked]
	if selected>=0:
		source.text="%02d   /   %s"%[selected+1,Case.SOURCES[selected]]
		record.text=Case.TITLES[selected]+"\n\n"+Case.NOTES[selected]
	(paper.get_child(0) as ScrollContainer).scroll_vertical=0
	for k in 10:
		pins[k].modulate=Color("ffb76e") if selected==k else Color.WHITE
	queue_redraw()

func _map() -> Rect2:
	if size.x<650 and size.y>size.x: return Rect2(8,54,size.x-16,size.y*0.34)
	return Rect2(12,52,size.x*0.48,size.y-68)

func _layout() -> void:
	var m:=_map()
	close.position=Vector2(16,10)
	close.size=Vector2(142,38)
	for k in 10:
		pins[k].size=Vector2(40,36)
		pins[k].position=m.position+POINTS[k]*m.size-pins[k].size/2
	var at:=Vector2(m.end.x+12,60)
	if size.x<650 and size.y>size.x: at=Vector2(16,m.end.y+8)
	paper.position=at
	paper.size=Vector2(size.x-at.x-18,size.y-at.y-68)
	prev.position=Vector2(at.x,size.y-56)
	next.position=Vector2(size.x-124,size.y-56)
	prev.size=Vector2(106,42)
	next.size=Vector2(106,42)
	queue_redraw()

func _draw() -> void:
	var m:=_map()
	draw_rect(m,Color("23332d"))
	for k in 17:
		var f:=k/16.0
		draw_line(m.position+Vector2(m.size.x*f,0),m.position+Vector2(m.size.x*f,m.size.y),Color("35453c"))
		draw_line(m.position+Vector2(0,m.size.y*f),m.position+Vector2(m.size.x,m.size.y*f),Color("35453c"))
	for k in 7:
		draw_arc(m.get_center(),minf(m.size.x,m.size.y)*(.055+.048*k),0,TAU,72,Color("53604c"),1.5,true)
	if m.size.x>340 and m.size.y>280:
		for k in unlocked:
			var pt:Vector2=m.position+POINTS[k]*m.size
			draw_string(ThemeDB.fallback_font,pt+Vector2(-70,33),Case.SOURCES[k],HORIZONTAL_ALIGNMENT_CENTER,140,11,Color("ead9ae"))
	for k in range(1,unlocked):
		draw_line(m.position+POINTS[k-1]*m.size,m.position+POINTS[k]*m.size,Color("d7643c"),3,true)
	draw_string(ThemeDB.fallback_font,Vector2(176,36),"EVIDENCE   %02d / 10"%unlocked,HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("eeb677"))

func _input(event:InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()

func _close() -> void:
	owner_ui.menu_panel.visible=true
	owner_ui.journal_btn.grab_focus()
	owner_ui.account_link(true)
	queue_free()
