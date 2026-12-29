extends "res://ui/play.gd"
## Keep the schedule, race clock, actors and steering hand in separate areas.
## Controls are local overlays. They are never part of a replay or export.
var gauges=Vector2.ONE

func _steering(i: int,action: String) -> void:
	var input=app.surface
	var color=COOL if input.stick!=-1 else WHITE
	var center=input.origin
	var dim=Color("0411228e") if not contrast else NAVY
	draw_circle(center,Surface.RADIUS+6,dim,true,-1,true)
	draw_arc(center,Surface.RADIUS,0,TAU,64,color,3.4,true)
	for j in 4:
		draw_set_transform(center,j*PI/2.0)
		chevron(Vector2(81,0),1,color,12,4)
	draw_set_transform(Vector2.ZERO)
	var p=center+input.axis*64.0
	draw_circle(p,51,BLACK,true,-1,true)
	draw_circle(p,47,pc(i) if input.stick!=-1 else color,true,-1,true)
	text(action,p.x-43,p.y-2,86,25,BLACK,BOLD,M)

func _lanes(s: Dictionary,i: int) -> void:
	var box=Surface.LANES
	var w=box.size.x/3.0
	var now=s.arena.actors[i].lane
	panel(box.grow(7),NAVY,23,2,STROKE)
	for j in 3:
		var field=Rect2(box.position+Vector2(w*j,0),Vector2(w,box.size.y)).grow(-5)
		var high=j==now
		var ink=BLACK if high else WHITE
		panel(field,pc(i) if high else TILE,13,3,WHITE if high else STROKE)
		var pos=field.get_center()
		if j==1:
			draw_circle(pos-Vector2(0,17),13,ink,false,4,true)
			draw_circle(pos-Vector2(0,17),5,ink,true,-1,true)
		else:chevron(pos-Vector2(0,17),j-1,ink,20,6)
		text(["Left","Center","Right"][j],field.position.x+5,pos.y+30,field.size.x-10,24,ink,BOLD,M)

func _action(pos: Vector2,k: int,word: String,charge: float,pressed: bool) -> void:
	var col=GOLD if k==0 else COOL
	var ready=charge>=0.996
	var edge=col if ready else SILVER
	var r=Surface.BUTTON_SIZE[k]
	var ink=BLACK if pressed else WHITE if ready else SILVER
	draw_circle(pos+Vector2(0,4),r+6,Color("030c1dad"),true,-1,true)
	draw_circle(pos,r+2,NAVY,true,-1,true)
	draw_circle(pos,r-5,col if pressed else TILE,true,-1,true)
	draw_arc(pos,r,0,TAU,64,STROKE,7,true)
	if charge>0.005:
		draw_arc(pos,r,-PI/2,TAU*minf(1,charge)-PI/2,72,edge,7,true)
	var tag=pos-Vector2(0,23)
	draw_circle(tag,18,BLACK if pressed else edge,true,-1,true)
	text("A" if k==0 else "B",tag.x-18,tag.y,36,23,col if pressed else BLACK,BOLD,M)
	text(word,pos.x-r+8,pos.y+20,r*2-16,29,ink,BOLD,M)

func touch_overlay(s: Dictionary,i: int,scheme: Array) -> void:
	var names=scheme.duplicate()
	var held=app.surface.pressed(0)
	if s.contest.game==1:
		var actor=s.arena.actors[i]
		var mine=preload("res://arenas/mine.gd")
		if actor.score>=mine.depth(s.arena):
			if mine.threatened(s.arena,actor):_lanes(s,i)
			return
		_lanes(s,i)
		names[1]="Dig"
		names[2]="Armed" if actor.armed>0 else "Blast ×"+str(actor.blasts)
		if app.prefs.dig_toggle:
			held=app.pad.digging.get(app.device(i),false)
			names[1]="Stop" if held else "Start"
		if actor.blasts==0:gauges.y=0
	else:_steering(i,names[0])
	_action(Surface.KEYS_AT[0],0,names[1],gauges.x,held)
	_action(Surface.KEYS_AT[1],1,names[2],gauges.y,app.surface.pressed(1))

func mouse_overlay(s: Dictionary,i: int) -> void:
	var pos=app.surface.pointer
	if pos==Surface.NONE or s.contest.game==1:return
	var state=s.arena.actors[i]
	var target=app.stage.anchor(i if s.contest.game==0 else state.side)
	if target==Surface.NONE:return
	var col=pc(i)
	var dir=pos-target
	if dir.length()>97:
		draw_set_transform(target,dir.angle())
		chevron(Vector2(73,0),1,BLACK,14,11)
		chevron(Vector2(73,0),1,col,14,6)
		draw_set_transform(Vector2.ZERO)
	draw_arc(pos,17,0,TAU,32,BLACK,6,true)
	draw_arc(pos,17,0,TAU,32,GOLD if app.surface.pressed(0) else WHITE,3,true)
