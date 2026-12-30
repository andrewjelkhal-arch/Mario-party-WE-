extends Control
## Screen coordinates always use a 1600 x 900 design surface. The entire
## display, including pointer hitboxes, scales with the project viewport.
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")
const BIG=preload("res://assets/fonts/BarlowCondensed-Black.ttf")
const BOLD=preload("res://assets/fonts/Barlow-ExtraBold.ttf")
const BODY=preload("res://assets/fonts/Barlow-SemiBold.ttf")
const ART=preload("res://assets/opening.png")
const BLACK=Color("061225")
const DARK=Color("091e34")
const TILE=Color("102d43")
const TOP=Color("20455b")
const GOLD=Color("ffca48")
const WHITE=Color("fff4dc")
const SILVER=Color("b0cad3")
const COOL=Color("46e2c1")
const HOT=Color("ff735e")
const BLUE=Color("72bdea")
const NAVY=Color("061829f5")
const STROKE=Color("35647a")
const SHADOW=Color("030e1fa1")
const SHADE=Color("05142aaa")
const ALL=Rect2(0,0,1600,900)
const L=0
const M=1
const R=2
var app
var contrast=false
var large=false
var measure=Callable()
var cards=[]
const TRAY_SPACE="tray_space"
var tray_bounds=Rect2()
var tray_first=0
var hover=""
var focus=""
var use_mouse=false
var face_art=[]
var cache={}
var fades={}
var t=0.0
var step=0.0
var buttons_alive=true
var debug_rects=false

func attach(owner_node) -> void:
	app=owner_node
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in C.MAX_PLAYERS:
		face_art.append(load("res://assets/faces/%d.png"%i))

func text(txt: String, x: float, y: float, w: float, size_px: int=26, col: Color=WHITE, font: Font=BODY, align: int=L, outline: int=0, border: Color=BLACK, minimum: int=11) -> void:
	var h=mini(27,size_px+4) if large and size_px<27 else size_px
	if contrast and col.a>0.8:
		if col==SILVER or col==WHITE:col=Color.WHITE
		elif col==BLACK or col==DARK:col=Color.BLACK
		elif col.get_luminance()>0.23:col=col.lightened(0.18)
		if outline>0:outline+=2
	var measured=font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,h).x
	if measured>w:
		# Glyph hinting rounds each character independently at the new size.
		# A single linear estimate can still cut off the last letter.
		h=maxi(minimum,floori(h*w/measured))
		measured=font.get_string_size(txt,L,-1,h).x
		while measured>w and h>minimum:
			h-=1
			measured=font.get_string_size(txt,L,-1,h).x
	if measure.is_valid():measure.call(txt,h,measured,w)
	# A free-form address, a driver name or a system error can still
	# exceed the box at minimum size. Contain it within its own panel.
	var limit=w if measured>w else -1.0
	var at=x+maxf(0.0,w-measured)*align*0.5
	var baseline=Vector2(roundf(at),roundf(y+(font.get_ascent(h)-font.get_descent(h))*0.5))
	if outline>0:
		draw_string_outline(font,baseline,txt,L,limit,h,outline,border)
	draw_string(font,baseline,txt,L,limit,h,col)

func paragraph(txt: String,x: float,y: float,w: float,size_px: int=23,col: Color=WHITE,font: Font=BODY, align: int=L, line_spacing: float=1.26) -> float:
	if txt.contains("\n"):
		for part in txt.split("\n"):
			y=paragraph(part,x,y,w,size_px,col,font,align,line_spacing)
		return y
	var line=""
	for word in txt.split(" "):
		var next=line+" "+word if line!="" else word
		if font.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x>w and line!="":
			text(line,x,y,w,size_px,col,font,align)
			y+=roundi(size_px*line_spacing)
			line=word
		else:
			line=next
	text(line,x,y,w,size_px,col,font,align)
	return y+roundi(size_px*line_spacing)

static func amount(n: int) -> String:
	var v=str(absi(n))
	var out=""
	for j in v.length():
		if j>0 and (v.length()-j)%3==0:
			out+=","
		out+=v[j]
	return ("−" if n<0 else "")+out

static func plus(n: int) -> String:
	return ("+" if n>0 else "")+amount(n)

static func pc(i: int) -> Color:
	return Color(C.INK[posmod(i,C.MAX_PLAYERS)])

func panel(box: Rect2, col: Color=TILE, radius: int=16, border: int=0, line: Color=STROKE) -> void:
	if box.size.x<=0.0 or box.size.y<=0.0:
		return
	if contrast:
		if col in [DARK,NAVY,TILE,BLACK]:col=Color("010711")
		elif col.a>0.78 and col.get_luminance()<0.064:col=Color("040f1a")
		if border>0 and line==STROKE:line=Color("91b7ce")
	var key=str(col.to_rgba32())+"_"+str(radius)+"_"+str(border)+"_"+str(line.to_rgba32())
	if not cache.has(key):
		if cache.size()>360:
			cache.clear()
		var style=StyleBoxFlat.new()
		style.bg_color=col
		style.set_corner_radius_all(radius)
		style.set_border_width_all(border)
		style.border_color=line
		style.corner_detail=10
		cache[key]=style
	draw_style_box(cache[key],box)

func lift(box: Rect2,col: Color=NAVY,radius: int=20,border: Color=STROKE,drop: float=8.0) -> void:
	panel(Rect2(box.position+Vector2(0,drop),box.size),SHADOW,radius)
	panel(box,col,radius,2,border)

func stroke(a: Vector2,b: Vector2,col: Color,w: float=2.0) -> void:
	draw_line(a,b,col,w,true)

func slash(box: Rect2, col: Color, slant: float=12.0) -> void:
	var x=box.position.x
	var y=box.position.y
	var w=box.size.x
	var h=box.size.y
	draw_colored_polygon(PackedVector2Array([Vector2(x+slant,y),Vector2(x+w,y),Vector2(x+w-slant,y+h),Vector2(x,y+h)]),col)

func fade(rect: Rect2,start: Color,end: Color,vertical: bool=false) -> void:
	var key=str(start.to_rgba32())+":"+str(end.to_rgba32())+str(vertical)
	if not fades.has(key):
		var tex=GradientTexture2D.new()
		tex.width=256 if not vertical else 1
		tex.height=256 if vertical else 1
		tex.gradient=Gradient.new()
		tex.gradient.colors=PackedColorArray([start,end])
		tex.fill_to=Vector2.DOWN if vertical else Vector2.RIGHT
		fades[key]=tex
	draw_texture_rect(fades[key],rect,false)

func sparkle(center: Vector2, radius: float,col: Color=GOLD) -> void:
	var pts=PackedVector2Array()
	for k in 8:
		pts.append(center+Vector2.UP.rotated(PI*k*0.25)*radius*(0.29 if k%2 else 1.0))
	draw_colored_polygon(pts,col)

func chevron(pos: Vector2, direction: float, col: Color, size_px: float=10.0,weight: float=4.0) -> void:
	var middle=pos+Vector2(direction*size_px*0.38,0)
	stroke(pos+Vector2(-direction*size_px*0.48,-size_px),middle,col,weight)
	stroke(pos+Vector2(-direction*size_px*0.48,size_px),middle,col,weight)

func die(pos: Vector2,n: int,d: float,col: Color=WHITE,ink: Color=BLACK,angle: float=0.0) -> void:
	draw_set_transform(pos,angle)
	panel(Rect2(-d/2,-d*0.433,d,d),col.darkened(0.33),roundi(d*0.21))
	panel(Rect2(-d/2,-d/2,d,d),col,roundi(d*0.21))
	if n==0:
		var size_px=roundi(d*0.89)
		var label="?"
		var extent=BIG.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px)
		draw_string(BIG,Vector2(-extent.x*0.5,(BIG.get_ascent(size_px)-BIG.get_descent(size_px))*0.5),label,L,-1,size_px,ink)
		draw_set_transform(Vector2.ZERO)
		return
	for row in 3:
		for j in 3:
			var k=row*3+j
			if k in [[4],[0,8],[0,4,8],[0,2,6,8],[0,2,4,6,8],[0,2,3,5,6,8]][clampi(n,1,6)-1]:
				draw_circle(Vector2((j-1)*d*0.266,(row-1)*d*0.266),d*0.086,ink,true,-1,true)
	draw_set_transform(Vector2.ZERO)

func coin(pos: Vector2, r: float=11.0) -> void:
	draw_circle(pos+Vector2(0,2),r,Color("ad6425"),true,-1,true)
	draw_circle(pos,r,GOLD,true,-1,true)
	draw_arc(pos,r*0.765,0,TAU,30,Color("df8a24"),r*0.108,true)
	text("$",pos.x-r,pos.y,r*2,roundi(r*1.49),Color("935523"),BOLD,M)

func avatar(face: int,i: int, pos: Vector2,r: float,highlight: bool=false) -> void:
	draw_circle(pos+Vector2(0,3),r+2,BLACK,true,-1,true)
	if highlight:
		draw_circle(pos,r+5,WHITE,true,-1,true)
	draw_circle(pos,r+1,pc(i),true,-1,true)
	draw_circle(pos,r-3,pc(i).darkened(0.63),true,-1,true)
	var diameter=r*1.84
	draw_texture_rect(face_art[face],Rect2(pos-Vector2(0.5,0.535)*diameter,Vector2.ONE*diameter),false)

func banner(txt: String,x: float,y: float,w: float,bg: Color=GOLD,fg: Color=DARK,sz: int=18) -> void:
	slash(Rect2(x,y-16,w,32),bg,6.0)
	text(txt,x+7,y,w-14,sz,fg,BOLD,M)

func valuebar(area: Rect2,ratio: float,fill: Color,bg: Color=BLACK) -> void:
	var r=roundi(area.size.y*0.5)
	panel(area,bg,r)
	if ratio>0:
		panel(Rect2(area.position,Vector2(maxf(0,area.size.x*minf(1,ratio)),area.size.y)),fill,r)

func hit(id: String,box: Rect2,enabled: bool=true) -> bool:
	if not enabled or not buttons_alive:
		return false
	cards.append({"id":id,"rect":box})
	if debug_rects:
		draw_rect(box,Color(1,0.35,0.25,0.5),false,2)
	return hover==id if use_mouse else focus==id

func button(id: String,box: Rect2,label: String,primary: bool=false,enabled: bool=true,fs: int=25,accent: Color=GOLD,arrow: bool=false) -> void:
	var hot=hit(id,box,enabled)
	var bg=accent if primary else TILE
	var fg=BLACK if primary else WHITE
	var edge=accent.darkened(0.08) if primary else STROKE
	var shade=accent.darkened(0.46) if primary else BLACK
	if not enabled:
		bg=DARK
		edge=TILE
		fg=SILVER.darkened(0.31)
	if hot:
		edge=WHITE
		if primary:
			bg=accent.lightened(0.12)
		else:
			bg=TOP
			edge=GOLD
		box.position.y-=2
	var radius=mini(15,roundi(box.size.y/4))
	panel(Rect2(box.position+Vector2(0,5),box.size),shade,radius)
	if hot and contrast:
		bg=GOLD
		fg=BLACK
		edge=Color.WHITE
	panel(box,bg,radius,4 if hot and contrast else 3 if hot else 2,edge)
	text(label,box.position.x+9,box.get_center().y,box.size.x-(47 if arrow else 18),fs,fg,BOLD,M)
	if arrow:
		chevron(Vector2(box.end.x-29,box.get_center().y),1,fg,9,4)

func knob(id: String,x: float,y: float,sign_dir: int,enabled: bool=true,side: int=44) -> void:
	var box=Rect2(x-side*0.5,y-side*0.5,side,side)
	var hot=hit(id,box,enabled)
	if enabled and buttons_alive:cards.back().knob=true
	panel(box,GOLD if hot else TOP if enabled else TILE,12,1,STROKE if enabled else TILE)
	chevron(box.get_center(),sign_dir,BLACK if hot else WHITE if enabled else STROKE,13 if side>=70 else 8,4 if side>=70 else 3.5)

func keycap(txt: String,x: float,y: float,width: float,height: float=32.0,fg: Color=WHITE) -> void:
	panel(Rect2(x,y-height/2,width,height),Color("112439"),8,2,fg.darkened(0.24))
	text(txt,x+4,y-0.5,width-8,roundi(height*0.60),fg,BOLD,M)

func icon(kind: String,pos: Vector2,r: float,color: Color) -> void:
	draw_set_transform(pos,0.0,Vector2.ONE*(r/20.0))
	match kind:
		"gamepad":
			var shape=PackedVector2Array([Vector2(-14,-12),Vector2(14,-12),Vector2(21,12),Vector2(16,15),Vector2(8,7),Vector2(-8,7),Vector2(-16,15),Vector2(-21,12)])
			draw_polyline(shape+PackedVector2Array([shape[0]]),color,3.2,true)
			stroke(Vector2(-13,-2),Vector2(-5,-2),color,3)
			stroke(Vector2(-9,-6),Vector2(-9,2),color,3)
			draw_circle(Vector2(7,0),2.2,color,true,-1,true)
			draw_circle(Vector2(13,-5),2.2,color,true,-1,true)
		"host":
			draw_arc(Vector2.ZERO,17,0,TAU,40,color,3,true)
			for side in [-1,1]:
				draw_arc(Vector2(16*side,0),23,PI*0.747+(PI if side==-1 else 0.0),PI*1.253+(PI if side==-1 else 0.0),32,color,2.7,true)
			stroke(Vector2(-17,0),Vector2(17,0),color,2.7)
		"join":
			draw_polyline(PackedVector2Array([Vector2(-5,-9),Vector2(-5,-16),Vector2(15,-16),Vector2(15,16),Vector2(-5,16),Vector2(-5,9)]),color,3.1,true)
			stroke(Vector2(-20,0),Vector2(5,0),color,3.5)
			chevron(Vector2(2,0),1,color,8,3.6)
		"practice":
			for k in [6,13,19]:
				draw_arc(Vector2.ZERO,k,0,TAU,36,color,2.6,true)
			stroke(Vector2(-2,2),Vector2(19,-19),color,3.35)
		"crown":
			draw_colored_polygon(PackedVector2Array([Vector2(-20,-12),Vector2(-9,-4),Vector2(0,-17),Vector2(9,-4),Vector2(20,-12),Vector2(16,10),Vector2(-16,10)]),color)
			stroke(Vector2(-15,15),Vector2(15,15),color,3.3)
		"tower":
			for k in [-1,0,1]:
				draw_rect(Rect2(k*12-4,-14+abs(k)*10,8,29-abs(k)*10),color)
			stroke(Vector2(-20,19),Vector2(20,19),color,2.5)
		"close":
			stroke(Vector2(-11,-11),Vector2(11,11),color,3.7)
			stroke(Vector2(-11,11),Vector2(11,-11),color,3.7)
		"pause":
			for k in [-1,1]:
				draw_rect(Rect2(7*k-3,-12,6,24),color)
	draw_set_transform(Vector2.ZERO)

func point_id(pos: Vector2) -> String:
	# The tray is opaque even between controls or during a cooldown.
	# Do not fall through to a card, a deed, or live steering underneath.
	var shield=tray_bounds.has_point(pos)
	for j in range(cards.size()-1,tray_first-1 if shield else -1,-1):
		if cards[j].rect.has_point(pos):
			return cards[j].id
	return TRAY_SPACE if shield else ""

func touch_position(pos: Vector2) -> Vector2:
	# Enlarge small adjustment controls, never a spend, confirmation or exit.
	# A visible target always wins. Dead center between two stays unassigned.
	if not ALL.has_point(pos) or point_id(pos)!="":return pos
	var best=INF
	var nearest=pos
	for card in cards:
		var id=card.id
		var step=card.get("knob",false) or id in ["pause","cheer","mark_play"] or id.begins_with("key_")
		if not step and not (id.begins_with("order") and id.right(1) in ["2","3"]):continue
		var r=card.rect
		var center=r.get_center()
		var padding=(Vector2(86,86)-r.size).clamp(Vector2.ZERO,Vector2(52,52))*0.5
		if not Rect2(r.position-padding,r.size+2*padding).has_point(pos):continue
		var d=pos.distance_to(pos.clamp(r.position,r.end))
		if d<best-1.0:
			nearest=center
			best=d
		elif absf(d-best)<=1.0:
			nearest=pos
	return nearest

func nav(dir: Vector2) -> void:
	use_mouse=false
	if cards.is_empty():
		return
	var reference={}
	for card in cards:
		if card.id==focus:
			reference=card
	if reference.is_empty():
		focus=cards.front().id
		return
	# The artwork separates the main stack from the right-hand short cuts.
	# Pure distance would send Right on Play Local down to Settings.
	if app and app.page=="home" and app.modal=="":
		if dir==Vector2.RIGHT and focus in ["local","continue","host","join","arcade","learn"]:
			focus="quick"
			return
		if dir==Vector2.LEFT and focus=="quick":
			focus="local"
			return
	var best=INF
	var next=focus
	var wrap_id=focus
	var wrap=INF
	for card in cards:
		if card.id==focus:
			continue
		var delta=card.rect.get_center()-reference.rect.get_center()
		var parallel=delta.dot(dir)
		var lateral=absf(delta.cross(dir))
		var cost=parallel+lateral*3.3
		if parallel>5 and cost<best:
			best=cost
			next=card.id
		if parallel<0 and (parallel+lateral*7.0)<wrap:
			wrap=parallel+lateral*7.0
			wrap_id=card.id
	focus=next if next!=reference.id else wrap_id

func keep_focus() -> void:
	if cards.is_empty():return
	var available={}
	for card in cards:available[card.id]=true
	if available.has(focus):return
	# A control may have just hit its limit, or disappeared with a pad.
	# Stay on the same setting whenever the opposite button is available.
	if focus.ends_with("+") or focus.ends_with("-"):
		var other=focus.left(-1)+("-" if focus.ends_with("+") else "+")
		if available.has(other):
			focus=other
			return
	for preferred in ["resume","cancel","ready","launch","connect","next","local","back"]:
		if available.has(preferred):
			focus=preferred
			return
	focus=cards.front().id

func cycle(delta: int) -> void:
	if cards.is_empty():return
	use_mouse=false
	var idx=cards.find_custom(func(card):return card.id==focus)
	focus=cards[posmod(idx+delta,cards.size())].id if idx>=0 else cards.front().id
