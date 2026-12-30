extends "res://ui/tickets.gd"
## A human landlord gets the stage. Show both possible defenders before
## any betting, with the actual contract and this course's exact perk.
const CALL_WIDTH=718
const CALL_TOP=322
const CALL_HEIGHT=357

func house_call(s: Dictionary) -> void:
	var d=s.contract
	var owner=s.seats[d.owner]
	var guest=s.seats[d.guest]
	var local=d.owner in app.room.seats
	var layout=d.get("course",0)
	var tone=pc(d.owner)
	var lot="City lease" if d.get("sponsored",false) else C.space(d.lot).name
	draw_rect(ALL,Color("031328d6"))
	fade(Rect2(0,0,1600,490),Color("06122700"),Color("05152cdd"),true)
	fade(Rect2(0,490,1600,410),Color("05152cdd"),Color("03132800"),true)
	avatar(owner.face,d.owner,Vector2(124,184),62,true)
	var seat="P%d   /   "%[d.owner+1]+("CO-OWNER" if d.has("representative") else "LANDLORD")
	banner(seat,225,132,254,tone,BLACK,21)
	if local:text("You    •    "+app.player_input(d.owner,true),501,131,230,22,WHITE,BOLD,L,3)
	text((owner.name+"’s call").to_upper(),219,204,625,76,WHITE,BIG,L,5)
	text(lot+"    /    "+guest.name+" challenges rent",65,276,654,30,WHITE,BOLD,L,3)
	_course_preview(d.game,layout)
	var contract_value=amount(d.amount*C.CHALLENGE_MULT)
	var time=app.room.waits_for_players() or s.get("lesson",false)
	var right=1361
	text("DOUBLE RENT",1078,129,right-1078,25,GOLD,BOLD,R,3)
	text(amount(d.amount)+" × "+str(C.CHALLENGE_MULT)+" = "+contract_value,1001,194,360,60,WHITE,BIG,R,4)
	var outcome="Win up to "+contract_value+" rent    /    Tie up to "+amount(d.amount)+"    /    Lose 0"
	text(outcome,1043,276,485,24,WHITE,BOLD,R,3)
	if not time:valuebar(Rect2(1400,254,129,7),app.room.choice_left(s)/s.duration,GOLD)
	_call_option(s,0,62,layout,local)
	_call_option(s,1,820,layout,local)
	var brief=C.TITLES[d.game].to_upper()
	if layout:brief+="     /     "+C.course(d.game,layout%2==1,layout>=2)
	var goal=["Score hits and knockouts","Dig to the gem first","Drive the farthest"][d.game]
	if layout>=2:goal=["Hold the gold ring","Mine the most gold","Pass the most gates"][d.game]
	var tip=brief+"     •     "+goal
	if d.bounty:tip+="     •     "+guest.name+" can earn a "+amount(C.BOUNTY)+" bounty"
	if s.get("lesson",false):tip+="     •     Take your time"
	text(tip,55,719,1490,27,WHITE,BOLD,M,4)

func _course_preview(game: int,layout: int) -> void:
	var mark=Rect2(743,115,277,156)
	panel(mark.grow(6),BLACK,10,2,STROKE)
	draw_texture_rect(app.thumbs[game+3*layout],mark,false)
	fade(Rect2(743,208,277,64),Color("06122700"),Color("061227e2"),true)
	banner("%d SEC DUEL"%int(C.DUEL_SECONDS[game]),785,263,191,WHITE,BLACK,18)

func _call_option(s: Dictionary,side: int,x: int,layout: int,local: bool) -> void:
	var d=s.contract
	var i=d.owner
	var left=side==0
	var color=GOLD if left else COOL
	var button_id="cut" if left else "rig"
	var waiting=local and app.room.waiting(i)
	var box=Rect2(x,CALL_TOP,CALL_WIDTH,CALL_HEIGHT)
	var hot=hit("act_"+button_id,box,local and not waiting)
	var hover_card=use_mouse and hover in ["act_cut","act_rig"]
	var chosen=hot if hover_card else (local and app.first==left)
	if waiting:chosen=app.room.submissions[i].command==button_id
	var tint=color if chosen else STROKE
	var photo=Rect2(x+4,box.position.y+4,CALL_WIDTH-8,246)
	panel(Rect2(box.position+Vector2(0,9),box.size),BLACK,24)
	panel(box,BLACK,21,4 if chosen else 2,WHITE if hot or (chosen and contrast) else tint)
	var shade=Color(color,0.35 if chosen else 0.20)
	var clear=Color(color,0.0)
	var edge=photo.position.x if left else photo.end.x
	var bias=1.0 if left else -1.0
	fade(Rect2(edge if left else edge-409,photo.position.y+7,409,photo.size.y-7),shade if left else clear,clear if left else shade)
	for j in 3:
		var dx=(57+63*j)*bias
		slash(Rect2(edge+dx-(0 if left else 32),photo.position.y+9,32,photo.size.y-10),Color(color,0.071),54*bias)
	var actor=app.stage.rivals
	if actor and actor.decision and actor.epoch==s.epoch:
		var size_px=Vector2(actor.size)
		var frame=Rect2(size_px.x*0.5*side,0,size_px.x*0.5,size_px.y)
		var height=263.0
		var width=height*frame.size.x/frame.size.y
		var origin=edge+139*bias-width*0.5
		draw_texture_rect_region(actor.get_texture(),Rect2(origin,photo.end.y-height,width,height),frame)
	var a=x+285 if left else x+35
	var w=391
	var detail=C.perk(d.game,layout%2==1,layout>=2)
	var headline="HIRE A TEMP" if left else "DEFEND IT YOURSELF"
	banner(headline,a,369,255 if left else 335,color,BLACK,20)
	var hero="%d%% HOUSE CUT"%d.cut if left else detail.get_slice(" • ",0).to_upper()
	text(hero,a,439,w,53,WHITE,BIG)
	var perk=detail.get_slice(" • ",1)
	if d.game==0 and layout<2:perk="land with a shockwave after your first fall"
	var benefit="A bot plays for you. Take %d%% of losing bets, at least %d chips."%[d.cut,C.HOST_GUARANTEE] if left else perk.left(1).to_upper()+perk.substr(1)+". No house cut."
	paragraph(benefit,a,503,w,24,SILVER)
	var pad=Rect2(x+15,photo.end.y+4,CALL_WIDTH-30,88)
	panel(pad,color if chosen else TILE,13,2,tint)
	var ink=BLACK if chosen else WHITE
	var title="Take the cut" if left else "Play rigged"
	if waiting and chosen:title="Sending…"
	if local and app.pointer_mode()==Surface.KEYS and not waiting:
		var code=Pad.A if left==app.first else Pad.B if not left else Pad.L
		var name_text=input_name(i,code)
		var width=clampf(BOLD.get_string_size(name_text,L,-1,26).x+38,78,224)
		var total=width+26+BOLD.get_string_size(title,L,-1,34).x
		var origin=x+(CALL_WIDTH-total)*0.5
		keycap(name_text,origin,pad.get_center().y,width,47)
		text(title,origin+width+26,pad.get_center().y-2,345,34,ink,BOLD)
	else:
		text(title,pad.position.x+12,pad.get_center().y-3,pad.size.x-24,34,ink,BOLD,M)
