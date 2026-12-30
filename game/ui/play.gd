extends "res://ui/house.gd"
## Cast selection, city turns, portfolio and markets.
const Turns=preload("res://core/match.gd")

func vault_title(head: String,sub: String,accent: Color=GOLD) -> void:
	fade(Rect2(637,0,63,900),Color("02132700"),Color("021327f5"))
	draw_rect(Rect2(700,0,900,900),Color("021327f5"))
	fade(Rect2(0,0,1600,233),Color("021429ed"),Color("01122700"),true)
	fade(Rect2(0,649,1600,251),Color("05152c00"),Color("011526ef"),true)
	banner(sub,55,55,221,accent)
	text(head.to_upper(),54,130,603,72,WHITE,BIG,L,5)

func cast_title(name_text: String,subtitle: String,winner: bool=false,accent: Color=GOLD) -> void:
	var y=754
	slash(Rect2(94,y-56,548,91),BLACK,15)
	if winner:
		slash(Rect2(91,y-57,547,92),Color("a05220"),15)
	slash(Rect2(91,y-60,547,87),accent,15)
	if winner:
		slash(Rect2(107,y-58,528,4),Color("fff4af"),1)
		slash(Rect2(95,y+18,528,4),Color("f59525"),1)
		if not app.prefs.motion:
			var gloss=fposmod(t-app.finish_time,4.68)
			if gloss<1.11:
				var center=lerpf(135,582,gloss/1.11)
				slash(Rect2(center-33,y-56,66,73),Color("ffffdd68"),31)
				slash(Rect2(center+9,y-56,41,73),Color("ffffee52"),31)
	text(name_text.to_upper(),127,y-21,472,63,DARK,BIG,M)
	text(subtitle,49,y+66,632,27,WHITE,BOLD,M,4)
	if winner:
		for dx in [-230,230]:
			sparkle(Vector2(366+dx,y-17),11,BLACK)

func lobby() -> void:
	var room=app.room
	var l=room.lobby
	if l.is_empty() or room.seats.is_empty():
		waiting()
		return
	var i=app.showing
	var actor=l.players[i].face
	var online=room.mode!="couch"
	var touch=app.pointer_mode()==Surface.TOUCH
	var header=18 if touch else 34
	var row_h=80 if touch else 48
	var head="Choose your cast"
	vault_title(head,"PRIVATE ROOM" if online else "LOCAL LOBBY")
	button("controls",Rect2(313,header,176,row_h),"Controls",false,true,26 if touch else 21)
	if room.manages():button("rules",Rect2(505,header,147,row_h),"Rules",false,true,26 if touch else 21)
	cast_title(C.CAST[actor],C.ROLES[actor],false,pc(i))
	for sign_dir in [-1,1]:
		knob("hero%d%s"%[i,"+" if sign_dir>0 else "-"],366+(267 if touch else 259)*sign_dir,369,sign_dir,true,94 if touch else 62)
	var right=688
	var n=l.count
	var tag=C.TITLES[l.practice] if l.practice>=0 else "%d rounds"%l.rounds
	var how_many="%d players   /   %s   /   %s"%[n,"Duos" if l.duo else "Free for all",tag]
	if not online and app.prefs.untimed:how_many+="   /   Untimed choices"
	elif not online and app.prefs.extra_time:how_many+="   /   2× reading time"
	var room_width=460 if online else 632
	if l.practice>=0:
		var course=C.course(l.practice,l.twist,l.special)
		var detail="%s   •   %d sec"%[course,int(C.DURATION[l.practice])]
		text(how_many,right+7,37,room_width,24,WHITE,BOLD)
		text(detail,right+7,75,room_width,23,[GOLD,COOL,HOT][l.practice],BOLD)
	else:
		text(how_many,right+7,61,room_width,26,WHITE,BOLD)
	if online:
		button("players",Rect2(1175,header,184,row_h),"Players",false,true,26 if touch else 21)
	button("back",Rect2(1382,header,147,row_h),"Leave",false,true,26 if touch else 21)
	if online:
		var show=room.manages()
		var label=room.invite if not app.prefs.hide_key else "Hidden for streaming"
		if show and room.endpoint!="" and not app.prefs.hide_key:
			label="ROOM KEY     /     "+room.pin
		if not show:
			label="Connected    •    "+str(room.rtt)+" ms"
		panel(Rect2(right,109,840,61),BLACK,13,2,STROKE)
		var sharing=app.can_share and app.Link.eligible(room)
		var routes=show and room.addresses.size()>1 and not room.web_link
		var local=show and room.addresses==["127.0.0.1"]
		if local and not app.prefs.hide_key:
			label=("Here only    /    " if sharing else "This computer only    /    ")+label
		var right_edge=right+(424 if sharing else 625)
		if routes:
			var network="Net %d / %d" if sharing else "Network %d / %d"
			var bw=113 if sharing else 190
			right_edge-=bw+13
			button("route",Rect2(right_edge,115,bw,46),network%[room.addresses.find(room.address)+1,room.addresses.size()],false,true,19)
		text(label,right+16,138,right_edge-right-31,23 if show else 29 if touch else 24,COOL,BODY)
		if sharing:
			button("copy",Rect2(right+424,115,176,46),"Copy address",false,true,20)
			button("share",Rect2(right+614,115,218,46),"Link & QR" if room.web_link else "Invite browsers",true,true,21,COOL)
		elif show:
			button("copy",Rect2(right+625,115,207,46),"Copy invite",false,true,21)
	else:
		text("Use the arrows to change your executive." if room.seats.size()==1 else "Pick your seat, then use the arrows to change executives.",right+7,133,827,22,SILVER)
	var taller=n<=6
	var h=83 if taller else 67
	for j in n:
		var p=l.players[j]
		var y=186+j*h
		var box=Rect2(right,y,840,h-6)
		var mine=j in room.seats
		var hot=hit("view"+str(j),box,mine)
		var selected=i==j
		panel(box,TOP if hot or selected else NAVY,13,2,pc(j) if selected else GOLD if hot else STROKE)
		var cy=box.get_center().y
		slash(Rect2(right+18,cy-16,64,32),pc(j),6)
		text("P"+str(j+1),right+21,cy-1,58,21,BLACK,BOLD,M)
		avatar(p.face,j,Vector2(right+130,cy),30 if taller else 24)
		text(C.CAST[p.face],right+179,cy-1,170,27,WHITE,BOLD)
		var loc="Open seat" if online else C.ROLES[p.face]
		if p.group!=0:
			loc=("Online" if p.group==1 else "Ready" if p.ready else "Choosing…") if p.online else "Rejoining…"
		if mine:
			loc=app.player_input(j,true)
		text(loc,right+369,cy,143,25 if touch else 22,COOL if mine or p.ready else HOT if p.group!=0 and not p.online else SILVER,BOLD)
		if l.duo:
			text("Team "+str(1+j/2),right+510,cy,139,25 if touch else 20,pc(j-j%2),BOLD,M)
		if mine:
			var side=mini(72,h-10) if touch else 44
			knob("cast%d-"%j,right+697,cy,-1,true,side)
			knob("cast%d+"%j,right+788,cy,1,true,side)
		else:
			var kind=C.DIFFICULTY[l.skill]+" bot" if p.group==0 else "Host" if p.group==1 else "Guest"
			text(kind.to_upper(),right+662,cy,157,23 if touch else 18,SILVER,BOLD,M)
	if n<=5:_lobby_card(l,i,right,186+h*n+17)
	var button_text="Play "+C.course(l.practice,l.twist,l.special,C.TITLES[l.practice]) if l.practice>=0 else "Start match"
	var bar=746 if touch else 759
	var height=95 if touch else 72
	if room.manages():
		var waiting_on=room.unconfirmed().size()
		if waiting_on:
			button_text="Start    /    Waiting on %d"%waiting_on
		button("arrange",Rect2(right,bar,257,height),"Edit teams" if l.duo else "Move players",false,true,29 if touch else 24)
		button("launch",Rect2(right+277,bar,563,height),button_text,true,true,36 if touch else 29,GOLD,true)
	else:
		var ready=room.ready_here()
		var mine=room.seats.size()
		var tag_note="Waiting for the host…" if ready else "Confirm your seat" if mine==1 else "Confirm all %d seats"%mine
		text(tag_note,right+6,793,369,30 if touch else 24,WHITE,BOLD)
		button("ready",Rect2(right+390,bar,450,height),"Ready    /    Undo" if ready else "Ready up",true,true,36 if touch else 28,COOL if ready else GOLD)
	var note="Empty seats fill with bots" if not online else "Direct UDP   /   Share privately   /   Guests replace bots"
	if room.endpoint!="": note="Private link   /   Share the invitation with people you trust"
	if app.pointer_mode()==Surface.TOUCH:
		note="Tap the arrows to change your executive."
	elif app.pointer_mode()==Surface.MOUSE:
		note="Point to move or aim    •    Left and right click for actions"
	elif not use_mouse:
		note="Left / right   Change executive    •    Up / down   Select menu action"
	text(note,right+2,870 if touch else 864,824,25 if touch else 19,SILVER,BODY,M)

# Show the selected player's actual bindings before the clock starts.
func _lobby_card(l: Dictionary,i: int,x: float,y: float) -> void:
	var game=l.practice
	var variant=int(l.twist)+2*int(l.special)
	var tint=[GOLD,COOL,HOT][game] if game>=0 else GOLD
	var title=C.course(game,l.twist,l.special,C.TITLES[game]) if game>=0 else "Bullion Bay"
	var note="Buy lots and win rent duels. The highest net worth wins."
	if l.duo:note="Each pair shares a wallet. Finish with the highest net worth."
	if game>=0:note=C.OBJECTIVES[game] if l.special else C.LESSONS[game]
	if l.count==5:
		text(title.to_upper(),x+5,y+23,330,29,tint,BIG)
		paragraph(note,x+349,y+18,482,22,WHITE)
		return
	var tip=""
	if game>=0 and l.twist:
		tip=["Dodge the safe.","Watch for locked gates.","Watch for oncoming vans."][game]
	var slot=game+variant*3 if game>=0 else 12
	var expanded=l.count<=3
	var keys=740
	var top=y+18 if expanded else y
	var height=maxf(keys-top-77,193) if expanded else 193
	var poster=Rect2(x+10,top+10,305,171)
	poster.position.y=top+(height-poster.size.y)*0.5
	panel(Rect2(x,top,840,height),NAVY,17,2,STROKE)
	draw_texture_rect(app.thumbs[slot],poster,false)
	var left=x+337
	var cy=top+height*0.5
	var label="COURSE %d / 4    •    %d SEC"%[variant+1,int(C.DURATION[game])] if game>=0 else "START WITH %s CHIPS"%amount(C.PAIR_CASH if l.duo else C.START_CASH)
	text(label,left,cy-64,480,18,tint,BOLD)
	text(title.to_upper(),left,cy-22,480,41,WHITE,BIG)
	paragraph(note+(" "+tip if tip else ""),left,cy+20,477,21,SILVER,BODY,L,1.22)
	if expanded:
		var actions=["Lock bet","Pass bet"]
		if game==0:actions=["Shove","Counter"]
		if game==1:actions=["Tap to dig" if app.prefs.dig_toggle else "Hold to dig","Blast"]
		if game==2:actions=["Turbo / fire" if l.duo else "Turbo","Pulse"]
		var mid=keys-46
		banner("P%d"%[i+1],x+8,mid,69,pc(i))
		text(app.player_input(i,true),x+94,mid-1,171,24,WHITE,BOLD)
		for k in 2:
			var edge=x+272+k*277
			keycap(input_name(i,Pad.A+k),edge,mid,82,38,tint)
			text(actions[k],edge+95,mid-1,174,24,WHITE,BOLD)

func start_anyway() -> void:
	draw_rect(ALL,SHADE)
	lift(Rect2(356,198,888,503))
	var room=app.room
	var waiting_on=room.unconfirmed()
	var names=[]
	var disconnected=0
	for i in waiting_on:
		var p=room.lobby.players[i]
		names.append("P%d"%[i+1])
		if not p.online: disconnected+=1
	var clear=names.is_empty()
	text("EVERYONE IS READY" if clear else "START BEFORE EVERYONE IS READY?",399,286,802,55,WHITE,BIG,M)
	text("All guests have confirmed." if clear else "Still waiting for    "+",  ".join(names),402,371,796,27,COOL if clear else GOLD,BOLD,M)
	var body="Players still choosing will enter with their current characters."
	if disconnected: body="A bot will play for each disconnected seat until its player rejoins. The game clock will keep running."
	elif clear:body="You can start the match now."
	paragraph(body,436,449,728,25,SILVER,BODY,M)
	button("resume",Rect2(418,570,354,69),"Wait in lobby",true,true,25,COOL)
	button("start_now",Rect2(810,570,365,69),"Start now",false,true,25,GOLD,true)

func waiting() -> void:
	bg("Joining the room","PRIVATE PARTY",false)
	lift(Rect2(316,264,966,360))
	icon("host",Vector2(798,353),44,COOL)
	text(app.room.status,354,452,891,37,WHITE,BOLD,M)
	button("cancel",Rect2(634,516,337,61),"Cancel",true)

func menu_icon(x: float=1510,y: float=27,roomy: bool=false) -> void:
	var box=Rect2(1505,14,80,80) if roomy else Rect2(x,y,61,56)
	var hot=hit("pause",box)
	panel(box,GOLD if hot else NAVY,13,2,GOLD if hot else STROKE)
	icon("pause",box.get_center(),22 if roomy else 17,BLACK if hot else WHITE)

func clock_arc(pos: Vector2,s: Dictionary,r: float=30.0) -> void:
	if app.room.waits_for_players():
		draw_circle(pos,r,BLACK,true,-1,true)
		draw_arc(pos,r-2,0,TAU,56,COOL,3,true)
		var curve=PackedVector2Array()
		for k in 49:
			var angle=k*TAU/48.0
			curve.append(pos+r*Vector2(0.63*sin(angle),0.30*sin(2.0*angle)))
		draw_polyline(curve,COOL,maxf(3.5,r*0.115),true)
		return
	if s.get("lesson",false) and s.phase not in ["move","notice","result"]:
		draw_circle(pos,r,BLACK,true,-1,true)
		icon("crown",pos,r*0.60,GOLD)
		return
	var open=app.audio.waiting(s,app.room.still_choosing())
	var left=app.room.choice_left(s)
	var accent=COOL if not open else HOT if left<3.05 else GOLD
	draw_circle(pos,r,BLACK,true,-1,true)
	draw_arc(pos,r-2,-PI/2,TAU*maxf(0.0001,left/maxf(0.01,s.duration))-PI/2,56,accent,4,true)
	text(str(ceili(left)),pos.x-r+5,pos.y-1,r*2-10,roundi(r),accent,BOLD,M)

func board_header(s: Dictionary) -> void:
	fade(Rect2(0,0,1600,137),Color("021729b4"),Color("03172b00"),true)
	lift(Rect2(27,24,409,63),NAVY,15,STROKE,4)
	icon("tower",Vector2(67,55),18,GOLD)
	text("BULLION BAY",100,52,145,28,WHITE,BIG)
	stroke(Vector2(252,37),Vector2(252,74),STROKE,2)
	text("Tutorial" if s.get("lesson",false) else "Round  %d / %d"%[s.round,s.rounds],269,54,145,22,GOLD,BOLD,M)
	var roomy=app.stage.touch_board
	var bar_y=14 if roomy else 27
	var bar_h=80 if roomy else 53
	var start=453
	var pace=app.can_speed_up()
	var gap=40 if pace else 47
	if s.contract.get("sponsored",false) and s.phase in ["notice","owner"]:
		banner("CITY LEASE    /    DEBUT" if s.duels>0 else "CITY LEASE    /    DRAW",start,54,284,GOLD)
	elif s.phase=="owner" and (s.turn!=s.contract.guest or s.contract.has("representative")):
		var who=s.seats[s.contract.owner].name
		var who_for=s.seats[s.contract.owner^1].name if s.duo else ""
		var intro=who+" represents "+who_for if s.contract.has("representative") else "Duel called   /   "+C.space(s.contract.lot).name
		banner(intro.to_upper(),start,54,378,COOL)
	elif s.phase not in ["bet","market"]:
		var held=Turns.held_index(s)
		var waiting_guest=s.overflow[held].guest if held>=0 else -1
		var box=Rect2(start,29,71+s.seats.size()*gap,51)
		panel(box,NAVY,15,1,STROKE)
		text("TURN",start+11,54,45,16,SILVER,BOLD)
		for j in s.seats.size():
			var i=s.round_order[j]
			var pos=Vector2(start+83+j*gap,54)
			if j<s.number and i==waiting_guest:
				draw_circle(pos,19,GOLD,true,-1,true)
				avatar(s.seats[i].face,i,pos,15)
			elif j<s.number:
				draw_circle(pos,13,TOP,true,-1,true)
				text(str(i+1),pos.x-13,54,26,15,SILVER,BOLD,M)
			else:
				avatar(s.seats[i].face,i,pos,(19 if j==s.number else 14) if pace else (21 if j==s.number else 15),j==s.number)
		var claims=B.pending(s).size()
		if claims>0:
			var tag=("1 claim" if pace else "1 rent claim") if claims==1 else str(claims)+" claims"
			var box_claim=Rect2(box.end.x+10,bar_y,102 if pace else 154,bar_h)
			if held>=0:
				var remaining=Turns.hold_turns(s,s.overflow[held])
				var hot=hit("claims",box_claim)
				panel(box_claim,GOLD if not hot else WHITE,10,3,WHITE if not hot else GOLD)
				var pad=16 if roomy else 11
				var w=box_claim.size.x-8
				text("On hold",box_claim.position.x+4,54-pad,w,24 if roomy else 19,BLACK,BOLD,M)
				text("1 turn max" if remaining<=1 else "%d turns max"%remaining,box_claim.position.x+4,54+pad,w,21 if roomy else 16,BLACK,BOLD,M)
			else:button("claims",box_claim,tag,true,true,23 if roomy else 19,HOT)
	if pace:
		button("speed",Rect2(966,bar_y,106,bar_h),"Bots 2×" if app.prefs.fast_cpu else "Bots 1×",app.prefs.fast_cpu,true,23 if roomy else 19,COOL)
	button("details",Rect2(1284,bar_y,208,bar_h),"Standings",false,true,27 if roomy else 22)
	menu_icon(1510,27,roomy)

func board_scores(s: Dictionary) -> void:
	var touch=app.stage.touch_board
	var n=s.seats.size()
	var width=minf(278,1546.0/n)
	var start=(1600.0-width*n)*0.5
	var ranking=B.standing(s)
	var top=ranking[0].seat if ranking[1].rank>1 else -1
	var worth={}
	for item in ranking: worth[s.seats[item.seat].team]=item.worth
	fade(Rect2(0,770,1600,130),Color("02162900"),Color("021429cb"),true)
	for i in n:
		var x=start+i*width
		var seat=s.seats[i]
		var col=pc(i)
		var panel_rect=Rect2(x+4,783,width-8,105)
		var active=s.actor==i
		var hot=hit("sheet"+str(i),panel_rect)
		panel(panel_rect,TOP if active or hot else NAVY,14,3 if active else 2,WHITE if active else col)
		avatar(seat.face,i,Vector2(x+40,834),27)
		panel(Rect2(x+18,851,44,29) if touch else Rect2(x+21,854,38,23),col,7,2,BLACK)
		text("P%d"%(1+i),x+22,864,36,21 if touch else 16,BLACK,BOLD,M)
		var wallet=B.account(s,i)
		text(seat.name,x+75,806,width-89,24 if touch else 20,col,BOLD)
		coin(Vector2(x+85,836),9)
		text(amount(wallet.cash),x+101,835,width-114,26 if touch else 23,WHITE,BOLD)
		text(("Net  " if touch else "Worth  ")+amount(worth[seat.team]),x+73,864,width-83,23 if touch else 18,GOLD if B.same(s,top,i) else SILVER,BOLD)
		if i in app.room.seats or s.duo:
			var tag=app.player_input(i,true) if i in app.room.seats else ""
			if s.duo:
				tag=("T%d "%(1+seat.team))+tag
			panel(Rect2(x+11,759,96,31) if touch else Rect2(x+11,768,86,24),col,6)
			text(tag.strip_edges(),x+14,773 if touch else 779,90 if touch else 80,21 if touch else 16,BLACK,BOLD,M)
		if B.same(s,top,i):
			icon("crown",Vector2(x+width-24,783),14,GOLD)

func _plates(s: Dictionary) -> void:
	var touch=app.stage.touch_board
	var font=23 if touch else 19
	var plates=app.inspection.plates
	plates.clear()
	app.inspection.popup=Rect2()
	var selecting=s.phase=="roll" and s.actor in app.room.seats and s.projects.size()>1 and not app.room.waiting(s.actor)
	# Anchor the print on the front edge of each parcel. Keep the same
	# text size on the short ends, even in a crowded eight-player game.
	for j in C.SPACES:
		if j%4==0:
			if j%8==0:
				var stop=app.stage.projected(app.stage.points[j]+Vector3.UP*0.56).round()+Vector2(0,16)
				var label=["PAYDAY","AUDIT","MARKET","BAILOUT"][j/8]
				plates[j]=Rect2(stop.x-32,stop.y-11,64,22)
				panel(plates[j],BLACK,5)
				text(label,stop.x-30,stop.y-1,60,18,WHITE,BIG,M)
			continue
		var lot=s.lots[j]
		var own=lot.owner
		var p=app.stage.projected(app.stage.points[j]+Vector3.UP*0.56).round()+Vector2(0,16)
		var w=(43 if own<0 or lot.level==0 else 53)+(6 if touch else 0)
		var box=Rect2(p.x-w*0.5,p.y-(14 if touch else 11),w,29 if touch else 23)
		plates[j]=box
		panel(box,BLACK,5,1,BLACK)
		if own<0:
			text(str(C.DISTRICTS[j/4][2]),box.position.x,p.y-1,w,font,WHITE,BOLD,M)
		else:
			panel(box.grow(-1.5),pc(own),4)
			text("P"+str(own+1),box.position.x,p.y-1,(38 if touch else 34) if lot.level else w,font,BLACK,BOLD,M)
			for level in lot.level:
				var at=Vector2(box.end.x-11,p.y+4-level*4)
				stroke(at-Vector2(5,0),at+Vector2(5,0),BLACK,2.5)

		if selecting and j in s.projects:
			var focus=j==s.projects[app.project_index%s.projects.size()]
			var ink=GOLD if focus else COOL
			var mark=Vector2(box.get_center().x,box.position.y)
			draw_rect(box.grow(1),BLACK,false,6)
			draw_rect(box.grow(1),ink,false,3)
			if not focus:
				panel(Rect2(mark.x-10,mark.y-17,20,17),BLACK,4)
				stroke(mark+Vector2(-6,-9),mark+Vector2(6,-9),ink,3)
				stroke(mark+Vector2(0,-15),mark+Vector2(0,-3),ink,3)

func _groups(flagged: int) -> void:
	var stage=app.stage
	for tile in stage.occupants:
		var group=stage.occupants[tile]
		if group.size()<3 or tile==flagged:continue
		var top=stage.players[group.front()]
		var p=stage.projected(top.base.position).round()
		# Place the count above the upright price. The complete roster
		# remains available by inspecting the location or a player card.
		p+=Vector2(27 if p.x<1150 else -27,-12)
		panel(Rect2(p.x-16,p.y-13,32,26),BLACK,12,2,WHITE)
		text("+%d"%(group.size()-1),p.x-15,p.y-1,30,18,WHITE,BOLD,M)

func _turn_flag(s: Dictionary) -> int:
	if s.phase=="move":return -1
	if app.stage.trim.inspect>=0:return app.stage.trim.inspect
	if s.phase=="roll" and not s.projects.is_empty() and s.actor in app.room.seats and app.stage.pointing<0:return -1
	var stage=app.stage
	var seat=Turns.visitor(s)
	if stage.pointing>=0 and stage.pointing<s.seats.size():seat=stage.pointing
	var index=s.seats[seat].pos
	var p=stage.projected(stage.points[index]+Vector3.UP*0.62)
	var target=stage.projected(Vector3.ZERO)
	var inward=(target-p).normalized()
	# Favor the center of the island so the flag stays inside the rails,
	# off the neighboring spaces and away from the decision panel.
	if absf(p.y-target.y)>166:inward=(Vector2.DOWN*signf(target.y-p.y)+inward*0.23).normalized()
	if absf(p.x-target.x)>355:inward=(Vector2.RIGHT*signf(target.x-p.x)+inward*0.29).normalized()
	var extra=stage.occupants.get(index,[]).size()-1
	var stacked=extra>=2
	var extent=81.0 if inward.y<-0.65 else 68.0
	if absf(inward.x)>0.5:extent=100 if stacked else 86
	var bob=0.0 if app.prefs.motion else 2.1*sin(t*4.3)
	var pos=(p+inward*(extent+bob)).round()
	var col=pc(seat)
	var polygon=app.inspection.corners(stage,index)
	for k in (0 if index in stage.trim.lit else 4):
		var corner=polygon[k]
		var bracket=PackedVector2Array([corner.lerp(polygon[posmod(k-1,4)],0.21),corner,corner.lerp(polygon[(k+1)%4],0.21)])
		draw_polyline(bracket,BLACK,7,true)
		draw_polyline(bracket,WHITE,3.5,true)
	var side=inward.orthogonal()
	var far=extent-33 if absf(inward.x)>0.5 else 27
	draw_colored_polygon(PackedVector2Array([pos-side*13,pos+side*13,pos-inward*far]),BLACK)
	draw_colored_polygon(PackedVector2Array([pos-side*9,pos+side*9,pos-inward*(far-4)]),col)
	var left=pos.x-(55 if stacked else 40)
	panel(Rect2(left,pos.y-16,110 if stacked else 80,32),BLACK,8,2,col)
	text(s.seats[seat].name,left+4,pos.y-1,72,19,WHITE,BOLD,M)
	if stacked:
		panel(Rect2(left+77,pos.y-12,29,24),col,6)
		text("+%d"%extra,left+77,pos.y-1,29,18,BLACK,BOLD,M)
	return index

func _district_glow() -> void:
	for signal_info in app.stage.trim.sparks:
		var j=signal_info[0]
		var u=signal_info[1]
		var weight=signal_info[2]
		var center=app.stage.projected(app.stage.points[j]+Vector3.UP*0.62)
		# A spreading crown of sparks follows the deed to its own lot.
		for k in 7:
			var a=lerpf(-1.33,1.33,k/6.0)
			var travel=32.0+(1.0-pow(1.0-u,3.0))*(33.0+10*(k%3))
			var at=center+Vector2.UP.rotated(a)*travel+Vector2.DOWN*u*u*28
			if at.y<101 or at.y>749 or at.x>1197:continue
			var size=weight*(12 if k%2 else 8)
			sparkle(at,size+1.8,Color(BLACK,weight*0.62))
			sparkle(at,size,WHITE if k%2 else GOLD)

func board(s: Dictionary) -> void:
	if app.house_view:
		house_call(s)
		board_header(s)
		board_scores(s)
		clock_arc(Vector2(1465,189),s,56)
		return
	_district_glow()
	_groups(_turn_flag(s))
	_plates(s)
	board_header(s)
	board_scores(s)
	_money(s)
	if buttons_alive:
		_deed(s)
	var i=s.actor if s.actor>=0 else s.turn
	var col=pc(i)
	var seat=s.seats[i]
	var index=(s.from+s.die)%C.SPACES if s.phase=="move" else s.seats[s.turn].pos
	var space=C.space(index)
	var touch=app.stage.touch_board
	var h=585 if touch else 531
	var x=1096 if touch else 1211
	var y=123 if touch else 169
	var w=481 if touch else 359
	var hero=Rect2(x,y,w,h)
	lift(hero,NAVY,22,STROKE)
	var device_group=app.room.lobby.players[i].group
	var tag="YOUR TURN" if i in app.room.seats else "BOT TURN" if device_group==0 else "HOST TURN" if device_group==1 else "GUEST TURN"
	if s.phase=="owner":
		tag="CO-OWNER" if s.contract.has("representative") else "LANDLORD"
	if s.phase=="roll" and not s.projects.is_empty() and i in app.room.seats:
		tag="CITY PERMIT"
	if s.phase=="notice":
		tag="CARD DRAW" if s.notice_key=="card" else "CITY DESK"
	elif s.phase=="move":
		tag="ON THE MOVE"
	var sent=app.room.waiting(i)
	banner("SENDING…" if sent else tag,x+24,y-4,216 if touch else 166,COOL if sent else col,BLACK,24 if touch else 18)
	avatar(seat.face,i,Vector2(x+61,y+64),39)
	text(seat.name,x+117,y+46,w-222,36 if touch else 28,WHITE,BOLD)
	var control="P"+str(i+1)
	if s.phase in ["move","notice"]:
		control+=("  /  T%d"%(1+seat.team) if s.duo else "")+"   •   "+amount(B.account(s,i).cash)
		coin(Vector2(x+w-53,y+63),30 if touch else 24)
	else:
		if i in app.room.seats:control+="   "+app.player_input(i,true)
		if s.duo:control+="  /  Team "+str(1+seat.team)
		clock_arc(Vector2(x+w-61 if touch else x+305,y+63),s,44 if touch else 30)
	text(control,x+118,y+84 if touch else y+81,240 if touch else 164,26 if touch else 18,col,BOLD)
	stroke(Vector2(x+22,y+119),Vector2(x+w-22,y+119),STROKE)
	var a=x+25
	var mid=x+w/2.0
	var bw=w-50
	var by=y+153
	match s.phase:
		"roll","move":
			if s.phase=="roll" and not s.projects.is_empty():
				_permit(s,x,y,w)
				return
			if s.phase=="move" and s.built>=0:
				_build_mark(s.built,true,s.lots[s.built].level==0)
			var age=s.duration-s.timer
			var spin=s.phase=="move" and C.motion_age(s)<C.MOVE_START*C.DIE_REVEAL
			var face=0 if spin or s.phase=="roll" else s.die
			var angle=-0.117
			if not app.prefs.motion:
				angle=age*14 if spin else -0.117+0.11*sin(t*2.42)
			if s.phase=="roll" or app.prefs.motion:
				die(Vector2(mid,y+223+(0.0 if app.prefs.motion else sin(t*3.9)*5)),face,109,WHITE,BLACK,angle)
			elif spin:
				text("ROLLING…",a,y+235,bw,49,GOLD,BIG,M)
			else:
				text(str(s.die),a,y+219,bw,143,col,BIG,M)
			if s.phase=="roll":
				var fast=s.duration<C.ROLL_SECONDS and not app.room.waits_for_players()
				var automatic=fast or (app.prefs.auto_roll and s.turn in app.room.seats and not s.get("lesson",false))
				text("AUTO ROLL" if automatic else "ROLL FOR PROFIT",a,y+338,bw,42,COOL if fast else WHITE,BIG,M)
				var caption="Leaving "+space.name
				if s.number==0 and not s.get("lesson",false):
					caption="Turn order reversed" if s.round%2==0 else "New turn order"
					if s.round==1:caption="You go first" if app.room.participants()==[s.turn] else "First roll drawn at random"
				text(caption,a,y+384,bw,26 if touch else 21,SILVER,BODY,M)
				if s.turn in app.room.seats:
					_pick(s,"roll","Roll now" if automatic else "Roll die",x,y+428,w,true)
				elif s.number+1<s.round_order.size():
					var next=s.round_order[s.number+1]
					var you=next in app.room.seats
					var label="Your roll next" if you and app.room.seats.size()==1 else "Next roll    /    "+s.seats[next].name
					stroke(Vector2(a,y+423),Vector2(a+bw,y+423),STROKE)
					avatar(s.seats[next].face,next,Vector2(a+31,y+481 if touch else y+470),30 if touch else 24)
					text(label,a+77,y+479 if touch else y+468,bw-78,32 if touch else 23,pc(next) if you else SILVER,BOLD)
				else:
					text("Last roll of the round",a,y+478 if touch else y+464,bw,29 if touch else 23,GOLD,BOLD,M)
			else:
				var destination=C.space(s.from) if spin else space
				var outlook="Leaving" if spin else "Landing"
				if not spin and space.type=="lot":
					var holder=s.lots[index].owner
					outlook="Vacant    •    "+amount(space.cost) if holder<0 else "Home turf" if B.same(s,holder,i) else "Rent    •    "+amount(B.rent(s,index))
				text(outlook.to_upper(),a,y+336,bw,26,SILVER,BOLD,M)
				text(destination.name.to_upper(),a,y+392,bw,44,GOLD,BIG,M)
				if not spin and s.passed:
					text("Payday   +"+amount(C.PAYDAY),a,y+462,bw,24,COOL,BOLD,M)
		"buy","upgrade":
			var plan=B.offer(s,i,index)
			_offer(s,index,plan,x,y,w)
			_pick(s,s.phase,("Buy" if plan.vacant else "Upgrade")+"   "+amount(plan.price),x,y+377,w,true)
			var list_now=plan.vacant and Auction.can_list(s,index)
			_pick(s,"pass","Auction   /   Earn %d%%"%C.SALE_LISTING if list_now else "Pass",x,y+449,w,false)
		"rent","owner":
			var d=s.contract
			var owner=s.seats[d.owner].name
			var guest=s.seats[d.guest].name
			var cost=amount(d.amount*C.CHALLENGE_MULT)
			if s.phase=="rent":
				var rent_tag="SET RENT ×%d"%C.SET_MULTIPLIER if d.lot>=0 and B.set_owned(s,d.lot) else "RENT"
				text((rent_tag+"   /   "+space.name).to_upper(),a,by,bw,25 if touch else 18,HOT,BOLD)
				text("PAY OR FIGHT?",a,by+46,bw,47,WHITE,BIG)
				var terms="Beat "+owner+" to skip rent. Lose and pay up to "+cost+"."
				if d.get("waiting",false):
					var limit=Turns.hold_turns(s,d)
					var wait="next turn" if limit==1 else "in up to %d turns"%limit
					terms="Duel "+wait+" or face "+owner+" in the finale. Risk "+cost+"."
				elif not d.featured:
					terms="Beat "+owner+" in the finale or pay up to "+cost+"."
				elif d.has("representative"):
					terms="%s defends for %s. Win to skip rent. Lose up to %s."%[s.seats[d.representative].name,owner,cost]
				elif Turns.waiting(s):
					terms="First time for "+owner+". Take the duel now or pay rent. Risk "+cost+"."
				paragraph(terms,a,by+91,bw,28 if touch else 23,SILVER)
				if d.bounty:
					text("Leader bounty    +"+str(C.BOUNTY),a,by+(200 if touch else 190),bw,25 if touch else 21,GOLD,BOLD)
				var label="Claim duel" if d.featured and Turns.waiting(s) else "Challenge"
				_pick(s,"challenge",label,x,y+377,w,true)
				var due=mini(d.amount,B.account(s,d.guest).cash)
				_pick(s,"pay",("Pay rent   " if due==d.amount else "Pay last   ")+amount(due),x,y+449,w,false)
			else:
				text((guest+"    •    RENT "+amount(d.amount)+"   ×2 = "+cost).to_upper(),a,by,bw,25 if touch else 19,HOT,BOLD)
				var layout=d.get("course",0)
				text(C.TITLES[d.game].to_upper(),a,by+(36 if layout else 45),bw,39 if layout else 44,WHITE,BIG)
				if layout:text(C.course(d.game,layout%2==1,layout>=2),a,by+71,bw,26 if touch else 21,GOLD,BOLD)
				paragraph("Cut   /   A temp plays. Collect %d%% of losses, at least %d."%[d.cut,C.HOST_GUARANTEE],a,by+112 if layout else by+97,bw,26 if touch else 21,SILVER)
				var detail=C.perk(d.game,layout%2==1,layout>=2,layout>0)
				paragraph("Rig   /   "+detail,a,by+(180 if touch else 174) if layout else by+164,bw,26 if touch else 21,COOL)
				_pick(s,"cut","Take the cut",x,y+377,w,true)
				_pick(s,"rig","Play rigged",x,y+449,w,false)
		"notice":
			if s.notice_key=="duel" and s.contract.get("sponsored",false):
				_lease_notice(s,x,y,w)
				return
			if s.notice_key=="duel" and not s.contract.get("featured",true):
				_claim_notice(s,x,y,w)
				return
			var accent=HOT if s.notice_key in ["audit","duel"] else GOLD if s.notice_key in ["card","cash"] else COOL
			var line=Ledger.latest(s)
			if s.notice_key=="market":
				_market_end(s,a,y,bw)
			elif s.notice_key=="card" and app.stage.bulletin and app.inspection.visible_lot(s.phase,t,use_mouse)<0 and not line.is_empty() and line[Col.KIND]==Type.EVENT:
				_front_page(s,app.stage.bulletin)
				_headline_result(s,line,a,y+143,bw)
			else:
				var note={"audit":"AUDIT","card":"BREAKING NEWS","cash":"CASH FLOW","duel":"RENT DUEL","deed":"REAL ESTATE","home":"HOME TURF","market":"SIDE MARKET"}
				banner(note[s.notice_key],a,by+12,205,accent)
				text(s.title.to_upper(),a,by+74,bw,45,WHITE,BIG)
				paragraph(s.body,a,by+128,bw,27 if touch else 24,SILVER)
				if not _quick_result(s,line,a,y+385,bw):
					if s.notice_key=="card" and app.stage.bulletin:
						draw_texture_rect(app.stage.bulletin.get_texture(),Rect2(mid-58,y+378,116,116),false)
					else:
						sparkle(Vector2(mid,y+442),26,accent)
						for k in [-1,1]:sparkle(Vector2(mid+49*k,y+442),9,accent)
			valuebar(Rect2(a,y+h-23,bw,6),s.timer/s.duration,accent)
	if s.get("lesson",false) and s.actor==0 and s.phase in ["roll","buy","rent","owner"] and app.inspection.selected(t)<0:
		_lesson_hint(s)
	if s.phase in ["roll","rent","owner"] and i in app.room.seats and not sent and not touch and app.inspection.transfers.is_empty():
		text("P%d    •    "%(i+1)+app.player_input(i),x-2,738,w+4,18,WHITE,BOLD,M,3)

func _lease_notice(s: Dictionary,x: float,y: float,w: float) -> void:
	var d=s.contract
	var touch=app.stage.touch_board
	var mid=x+w*0.5
	var width=(w-34)*0.5
	var drop=16 if touch else 0
	var height=171 if touch else 158
	var opening=0.0 if app.prefs.motion else pow(1.0-clampf((s.duration-s.timer)/0.25,0,1),3)
	text("NEW LANDLORD" if s.duels>0 else "CITY RENT DUEL",x+18,y+163,w-36,38 if touch else 35,GOLD,BIG,M)
	for k in 2:
		var id=d.guest if k==0 else d.owner
		var col=pc(id)
		var center=Vector2(x+17+(k+0.5)*width+(2*k-1)*opening*13,y+273+drop)
		var box=Rect2(center-Vector2(width*0.44,height*0.5),Vector2(width*0.88,height))
		panel(box,TOP,15,2,col)
		text("GUEST" if k==0 else "HOUSE",box.position.x,box.position.y+22,box.size.x,23 if touch else 18,col,BOLD,M)
		avatar(s.seats[id].face,id,center,46 if touch else 41)
		text(s.seats[id].name,box.position.x+3,box.end.y-22,box.size.x-6,30 if touch else 24,WHITE,BOLD,M)
	draw_circle(Vector2(mid,y+273+drop),25,NAVY,true,-1,true)
	text("VS",mid-24,y+272+drop,48,31,GOLD,BIG,M)
	text("RENT    "+amount(d.amount)+"  ×"+str(C.CHALLENGE_MULT),x+18,y+395+drop*2,w-36,44 if touch else 39,WHITE,BIG,M)
	var risk=amount(d.amount*C.CHALLENGE_MULT)
	text(s.seats[d.guest].name+" risks up to "+risk+".",x+18,y+438+drop*2,w-36,29 if touch else 22,HOT,BOLD,M)
	text("One duel. Win to skip rent.",x+18,y+470+drop*2,w-36,26 if touch else 20,SILVER,BODY,M)
	valuebar(Rect2(x+25,y+(562 if touch else 505),w-50,6),s.timer/s.duration,GOLD)

func _claim_notice(s: Dictionary,x: float,y: float,w: float) -> void:
	var deal=s.contract
	var held=deal.get("waiting",false)
	var touch=app.stage.touch_board
	var half=(w-18)*0.5
	banner("DUEL ON HOLD" if held else "FINALE CLAIM",x+23,y+167,199,GOLD if held else HOT)
	for j in 2:
		var id=deal.guest if j==0 else deal.owner
		var left=x+23+half*j
		avatar(s.seats[id].face,id,Vector2(left+(half-28)*0.5,y+261),60 if touch else 51)
		text(s.seats[id].name,left,y+345 if touch else y+339,half-28,30 if touch else 26,pc(id),BOLD,M)
	text("VS",x+(w-81)*0.5,y+262,81,36,SILVER,BIG,M)
	text("RENT    "+amount(deal.amount)+"  ×"+str(C.CHALLENGE_MULT),x+24,y+398,w-48,40,GOLD,BIG,M)
	if held:
		text("First-time landlords get priority",x+17,y+443,w-34,26 if touch else 20,GOLD,BOLD,M)
		var limit=Turns.hold_turns(s,deal)
		text("Next turn or the finale" if limit==1 else "Up to %d turns or the finale"%limit,x+17,y+472,w-34,24 if touch else 19,WHITE,BODY,M)
	else:text("Lose the matchup and pay up to "+amount(deal.amount*C.CHALLENGE_MULT),x+17,y+453,w-34,24 if touch else 19,WHITE,BOLD,M)
	valuebar(Rect2(x+25,y+(562 if touch else 502),w-50,6),s.timer/s.duration,HOT)

func _pair(left: String,right: String,x: float,y: float,w: float,col: Color=WHITE) -> void:
	text(left,x,y,w*0.51,28 if app.pointer_mode()==Surface.TOUCH else 21,SILVER,BODY)
	text(right,x+w*0.48,y,w*0.52,29 if app.pointer_mode()==Surface.TOUCH else 23,col,BOLD,R)

func _pick(s: Dictionary,id: String,label: String,x: float,y: float,w: float,primary: bool) -> void:
	var mine=s.actor in app.room.seats
	var touch=app.stage.touch_board
	if touch and not primary:y+=30.0
	var box=Rect2(x+20,y,w-40,90 if touch else 58)
	var mid=box.get_center().y-1
	if not mine:
		panel(box,TILE,12)
		text(label,x+29,mid,w-58,32 if touch else 24,SILVER,BOLD,M)
		return
	if app.room.waiting(s.actor):
		var sent=app.room.submissions[s.actor].command
		var chosen=sent==id or (sent=="list" and id=="pass")
		panel(box,TILE,12,2,COOL if chosen else STROKE)
		if chosen:
			var start=-PI*0.5 if app.prefs.motion else t*5.0
			var center=Vector2(x+64,mid+1)
			draw_circle(center,13,STROKE,false,4,true)
			draw_arc(center,13,start,start+PI*1.33,32,COOL,4,true)
			text(label,x+106,mid,w-145,32 if touch else 24,WHITE,BOLD,M)
		else:text(label,x+29,mid,w-58,32 if touch else 24,SILVER,BOLD,M)
		return
	var focus_now=hit("act_"+id,box)
	var active=(focus_now if use_mouse else app.first==primary)
	var selected=active or (use_mouse and app.first==primary and not hover.begins_with("act_"))
	var bg=GOLD if selected else TILE
	var fg=BLACK if selected else WHITE
	panel(Rect2(box.position+Vector2(0,5),box.size),bg.darkened(0.51),13)
	panel(box,bg,13,3,WHITE if active else GOLD if selected else STROKE)
	if touch:
		text(label,x+34,mid,w-68,35,fg,BOLD,M)
		return
	var cap=input_name(s.actor,Pad.A if primary or not app.first else Pad.B)
	if primary and not app.first:
		cap=input_name(s.actor,Pad.U)
	keycap(cap,x+31,y+29,67,31,WHITE if selected else SILVER)
	text(label,x+106,y+28,w-145,24,fg,BOLD,M)

func _lesson_book(s: Dictionary) -> void:
	var orders=app.orders
	orders.refresh(s,0)
	var pick=orders.picks[0]
	var value=orders.amounts[0]
	var rows=app.room.game.forecast(pick,value)
	# Announcer captions take this row only, leaving all three outcomes visible.
	if app.audio.booth.subtitle.is_empty() or not buttons_alive:
		banner("GUIDED DUEL",66,52,194,GOLD)
		text(C.TITLES[s.contest.game].to_upper(),284,52,272,28,WHITE,BIG)
	text("YOUR NET CHANGE",61,118,506,66,WHITE,BIG)
	paragraph("Winning bets get their stake back and share the losses after any house cut.",66,181,478,25,SILVER)
	menu_icon(1510,27,app.pointer_mode()==Surface.TOUCH)
	var start=584
	lift(Rect2(start,25,899,208),NAVY,15,STROKE)
	draw_rect(Rect2(start+721,26,158,206),Color(COOL,0.1))
	text("Result",start+22,53,283,24,SILVER,BOLD)
	var labels=["Rent","House","Bet","Total"]
	var fields=["rent","cut","bet","total"]
	for j in labels.size():
		text(labels[j],start+308+140*j,53,126,24,COOL if j==3 else SILVER,BOLD,R)
	stroke(Vector2(start+20,78),Vector2(start+877,78),STROKE)
	for k in rows.size():
		var line=rows[k]
		var y=105+48*k
		var label=side_name(s,k)+" wins" if k<2 else "Tie"
		text(label,start+22,y,283,26,WHITE if k<2 else SILVER,BOLD)
		for j in fields.size():
			var change=line[fields[j]]
			var tone=COOL if change>0 else HOT if change<0 else SILVER
			text(plus(change),start+308+140*j,y,126,32 if j==3 else 27,tone,BOLD,R)

func _lesson_controls(s: Dictionary) -> void:
	var movable=app.orders.can_change(s,0)
	var controls="Switch sides and change your stake." if movable else "Use + or − to try another stake."
	if app.pointer_mode()==Surface.KEYS:
		controls=input_name(0,Pad.U)+" / "+input_name(0,Pad.D)+"   Stake"
		if movable:controls=input_name(0,Pad.L)+" / "+input_name(0,Pad.R)+"   Side      •      "+controls
	var terms="Pass skips the bet. Rent and house income still count." if movable else "Pass skips the bet. You still play for rent."
	text(controls+"      •      "+terms,68,852,1465,24,WHITE,BOLD,M)

func _market_header(s: Dictionary,side: bool,versus: bool) -> void:
	var title="Roll-off" if versus else "Three-dice forecast" if side else C.TITLES[s.contest.game]
	var tag="MARKET FLOOR" if side else "ROUND FINALE" if s.contest.finale else "RENT DUEL"
	var shared=not side and s.contest.game==2 and s.contest.sides.front().size()>1 and not s.duo
	if shared: tag="TEMPORARY TEAMS"
	banner(tag,66,64,218,COOL if shared else HOT if not side and not s.contest.finale else GOLD)
	if not side and (s.contest.get("twist",false) or s.contest.get("special",false)):
		banner(C.course(s.contest.game,s.contest.twist,s.contest.special).to_upper(),317,64,248,HOT)
	text(title.to_upper(),62,145,781,82,WHITE,BIG)
	var total=0
	for bet in s.bets:
		total+=bet.amount
	var audience=0
	if side:
		audience=s.market.picks.size()
	else:
		audience=s.bets.size()
	var body="The next %d dice. Stake %d to get %d back."%[C.PROP_DICE,C.PROP_COST,C.PROP_PAY] if side else C.LESSONS[s.contest.game]
	if versus:body="Two dice each. Back the higher total. A tie returns every stake."
	if not side and s.contest.get("twist",false):
		body=C.TWIST_TIPS[s.contest.game]
	if not side and s.contest.get("special",false):body=C.OBJECTIVES[s.contest.game]
	if not side and not s.contest.finale:
		if s.contest.special:
			body=["Score inside the moving ring.","Mine stars for the most gold.","Most gates wins. Laps break ties."][s.contest.game]
		elif s.contest.twist:
			body=["Land hits and dodge the safe.","Dig past gates to reach the gem.","Lead the race. Watch for vans."][s.contest.game]
		else:
			body=["Score the most hits and knockouts.","Dig to the giant gem first.","Lead the race at the closing bell."][s.contest.game]
	text(body,65,223,886 if side or s.contest.finale else 468,26,SILVER,BODY)
	clock_arc(Vector2(1428,107),s,56)
	menu_icon(1510,27,app.pointer_mode()==Surface.TOUCH)
	if app.room.waits_for_players():
		valuebar(Rect2(957,190,550,10),float(audience)/s.seats.size(),COOL)
	else:
		var left=app.room.choice_left(s)
		valuebar(Rect2(957,190,550,10),left/s.duration,GOLD if left>3 else HOT)
	text("%d / %d decided"%[audience,s.seats.size()],1302,236,203,24,SILVER,BOLD,R)
	if versus:
		for k in 2:
			var tone=pc(DiceMarket.seat(s,k))
			for j in C.PAIR_DICE:
				die(Vector2(987+225*k+78*j,110),0,66,tone,BLACK,-0.10 if j==0 else 0.10)
		text("VS",1106,110,61,40,WHITE,BIG,M)
	elif side:
		for k in 3:
			draw_set_transform(Vector2(1042+k*97,111),(k-1)*0.115)
			panel(Rect2(-33,-30,66,66),Color("bda98a"),13)
			panel(Rect2(-33,-33,66,66),WHITE,13)
			text("?",-30,-2,60,50,BLACK,BIG,M)
			draw_set_transform(Vector2.ZERO)
	else:
		text("TOTAL STAKED" if s.contest.get("matched",false) else "LOCKED POOL",967,73,340,19,COOL,BOLD)
		if not s.contest.hosts.is_empty():
			text("House by winner",1013,236,261,24,GOLD,BOLD)
		coin(Vector2(994,132),25)
		text(amount(total),1040,127,293,57,WHITE,BOLD)

func wagering(s: Dictionary) -> void:
	var side=s.phase=="market"
	var orders=app.orders
	var local=app.room.seats
	var n=local.size()
	var versus=side and s.market.has("rival")
	draw_rect(ALL,Color("031428d9"))
	if s.get("lesson",false):_lesson_book(s)
	else:_market_header(s,side,versus)
	if versus:
		_roll_off_cards(s)
	elif side:
		for pick in 2:
			var x=67+743*pick
			var card=Rect2(x,282,724,146)
			var active=n==1 and not orders.chosen(s,local[0]) and not orders.locked(local[0])
			var hot=hit("predict"+str(pick),card,active)
			var chosen=active and orders.picks[local[0]]==pick
			lift(card,TOP if hot or chosen else NAVY,16,GOLD if chosen else WHITE if hot else STROKE)
			var amount_txt="Below "+str(C.PROP_LINE) if pick==0 else str(C.PROP_LINE)+" or more"
			var count=0
			for key in s.market.picks:
				count+=int(s.market.picks[key]==pick)
			text("LOW" if pick==0 else "HIGH",x+36,350,197,54,BLUE if pick==0 else GOLD,BIG)
			text(amount_txt,x+213,351,264,33,WHITE,BOLD)
			text("1 pick" if count==1 else "%d picks"%count,x+493,351,182,23,SILVER,BOLD,R)
		text("Predict the total of three dice. Each player gets one pick.",69,475,1451,26,WHITE)
	else:
		var c=s.contest
		var num=c.sides.size()
		var width=(1477.0-12*(num-1))/num
		for k in num:
			var x=64+k*(width+12)
			var first=c.sides[k][0]
			var accent=pc(first)
			var on=0
			for b in s.bets:
				if b.pick==k:
					on+=b.amount
			var box=Rect2(x,272,width,160)
			var pickable=n==1 and orders.can_change(s,local[0]) and not orders.chosen(s,local[0]) and not orders.locked(local[0])
			var hot=hit("predict"+str(k),box,pickable)
			var picked=pickable and orders.picks[local[0]]==k
			lift(box,TOP if hot or picked else NAVY,14,WHITE if hot or picked else accent)
			if not c.finale:
				_duel_card(s,k,box,on,picked)
				continue
			var center=x+width*0.5
			var hosted=not c.hosts.is_empty()
			for j in c.sides[k].size():
				var i=c.sides[k][j]
				var dx=(j-(c.sides[k].size()-1)*0.5)*75
				avatar(s.seats[i].face,i,Vector2(center+dx,306 if hosted else 316),27 if hosted else 34)
			var name_text=side_name(s,k)
			text(name_text,x+8,350 if hosted else 372,width-16,26,WHITE,BOLD,M)
			text(amount(on)+"  in",x+12,379 if hosted else 405,width-24,24,accent,BOLD,M)
			if hosted:
				var cash=B.house_now(s,k)
				text("House +"+amount(cash) if cash>0 else "No cut",x+7,409,width-14,23,GOLD if cash>0 else SILVER,BOLD,M)
			if num==2:
				var fans=[]
				for ticket in s.bets:
					if ticket.amount>0 and ticket.pick==k: fans.append(ticket.seat)
				if fans.size()>0:
					text("BACKED BY",x+27,305,162,16,SILVER,BOLD)
				for q in fans.size():
					var who=fans[q]
					avatar(s.seats[who].face,who,Vector2(x+48+(q%4)*50,346+42*(q/4)),19)
				if picked:
					banner("YOUR PICK",x+width-160,351,135,WHITE,BLACK,16)
				elif s.contest.rig in c.sides[k]:
					banner("RIGGED",x+width-160,351,135,GOLD,BLACK,16)
				elif s.contest.proxy in c.sides[k]:
					banner("HIRED TEMP",x+width-160,351,135,COOL,BLACK,16)
		if not c.finale:
			var pair=app.stage.rivals
			if pair!=null: draw_texture_rect(pair.get_texture(),Rect2(512,207,576,222),false)
			draw_circle(Vector2(802,353),50,BLACK,true,-1,true)
			draw_circle(Vector2(802,353),45,GOLD,false,3,true)
			text("VS",759,350,86,49,GOLD,BIG,M)
		var note="Winning stakes come back first. Unmatched bets are refunded."
		if c.rig>=0:
			note=s.seats[c.rig].name+" plays rigged    /    "+C.perk(c.game,c.twist,c.special)
		elif not c.hosts.is_empty():
			var names=PackedStringArray()
			for i in c.hosts:
				if s.seats[i].name not in names:
					names.append(s.seats[i].name)
			note="House   /   "+", ".join(names)+"    •    "+str(c.cut)+"% of losses"
		if c.proxy>=0:note+="   •   "+amount(C.HOST_GUARANTEE)+" minimum"
		if c.finale:
			if c.hosts.is_empty() and c.get("matched",false):
				note="Back your side or pass. Unmatched chips come back."
			note=C.DISTRICTS[c.district][0]+"    •    "+note
		if not c.finale and s.contract.has("amount"):
			text(note,69,472,957,24,GOLD,BOLD)
			text("Rent     "+amount(s.contract.amount)+"     /     Double or nothing     "+amount(s.contract.amount*C.CHALLENGE_MULT),1040,472,497,22,WHITE,BOLD,R)
		elif not B.pending(s).is_empty():
			var claims=B.pending(s)
			var risk=0
			for d in claims:
				if d.guest in local or d.owner in local or s.duo and local.any(func(i):return B.same(s,d.guest,i) or B.same(s,d.owner,i)):
					risk+=d.amount*C.CHALLENGE_MULT
			text(note,69,472,941,24,GOLD,BOLD)
			if risk>0: text("At stake   "+amount(risk),1011,472,268,22,WHITE,BOLD,R)
			button("claims",Rect2(1301,448,195,47),"%d rent claim"%claims.size()+("s" if claims.size()>1 else ""),true,true,19,HOT)
		else:
			text(note,69,472,1446,24,GOLD,BOLD)
	var w=minf(709,(1480.0-17.0*(n-1))/n)
	for j in n:
		var i=local[j]
		var left=800.0+(w+17)*(j-(n-1)*0.5)-w*0.5
		_ticket(s,i,left,520,w)
	if s.get("lesson",false):
		_lesson_controls(s)
		return
	var help="Left / right   Pick      •      Up / down   Stake      •      Competitors can only back their own side."
	if side:
		help="Left / right   Change prediction      •      Second button   Pass"
	elif local.all(func(i):return not orders.can_change(s,i)):
		help="Up / down   Change stake      •      Back your own side or pass. Unmatched bets are refunded."
	elif local.all(func(i):return orders.can_change(s,i)):
		help="Left / right   Pick      •      Up / down   Stake      •      Back either side or pass."
	if app.pointer_mode()!=Surface.KEYS:
		if orders.chosen(s,local[0]):
			help="Waiting for the dice." if side else "The quote changes until the pool closes. Unmatched stakes are refunded."
		elif versus:help="Choose a player, then lock your pick or pass."
		elif side:help="Choose Low or High, then lock your pick or pass."
		elif not orders.can_change(s,local[0]):
			help="Back your own side or pass. The quote changes as bets come in."
		else:help="Choose a side, then set your stake. The quote updates as bets come in."
	if n==1 and not side and B.temp_watches(s,local[0]) and not orders.chosen(s,local[0]):
		var controls="Left / right   Pick     •     Up / down   Stake     •     " if app.pointer_mode()==Surface.KEYS else ""
		help=controls+"Your temp plays. Back either side or pass. Your rent and cut settle separately."
	if not side and s.contest.get("matched",false):
		var keys="Up / down   Stake    •    " if app.pointer_mode()==Surface.KEYS else ""
		help=keys+"Each rival risks up to the winning side’s stake. Extra chips come back."
	if n==1 and orders.credit(s,local[0]):
		help="Future earnings repay the loan. Pass to skip borrowing."
		if not side and s.contest.get("matched",false):help+=" Unmatched chips come back."
	if s.duo and local.any(func(i):return app.room.lobby.players[i^1].group==0):
		help+="    •    Your bot leaves you the shared budget."
	text(help,68,852,1465,26 if n==1 else 21,SILVER,BODY,M)

func _duel_card(s: Dictionary,k: int,box: Rect2,on: int,picked: bool) -> void:
	var c=s.contest
	var i=c.sides[k][0]
	var accent=pc(i)
	var ink=Color(accent,0.0)
	var rich=Color(accent,0.55)
	var left=k==0
	var edge=box.position.x if left else box.end.x
	var dir=1 if left else -1
	var port=box.end.x-316 if left else box.position.x+15
	fade(Rect2(port,276,301,152),ink if left else rich,rich if left else ink)
	for j in 3:
		var stripe=port+(40 if left else 62)+86*j
		slash(Rect2(stripe,276,68 if left else 20,152),Color(accent,0.12),48.0*dir)
	var label=box.position.x+224 if left else box.end.x-466
	var title="CHALLENGER" if left else ("RIGGED" if i==c.rig else "HIRED TEMP")
	var shade=accent if left else (GOLD if i==c.rig else COOL)
	banner(title,label+28,307,186,shade,BLACK,18)
	text(side_name(s,k).to_upper(),label,355,242,48,WHITE,BIG,M,3)
	if s.get("lesson",false):
		text(amount(on)+" locked",label,402,242,24,accent,BOLD,M)
	elif c.hosts.is_empty():
		text(amount(on)+"  in",label,402,242,24,accent,BOLD,M)
	else:
		text(amount(on)+" in",label,402,102,21,accent,BOLD,R)
		text("House +"+amount(B.house_now(s,k)),label+115,402,132,21,GOLD,BOLD)
	var fans=[]
	for ticket in s.bets:
		if ticket.amount>0 and ticket.pick==k:fans.append(ticket.seat)
	var start=edge+dir*116
	if picked:
		banner("YOUR PICK",start-82,308,164,WHITE,BLACK,17)
	elif not fans.is_empty():
		text("BACKED BY",start-90,308,180,17,SILVER,BOLD,M)
	for q in fans.size():
		var line=mini(4,fans.size()-(q/4)*4)
		var x=start+(q%4-(line-1)*0.5)*46
		var y=354+(q/4)*43
		avatar(s.seats[fans[q]].face,fans[q],Vector2(x,y),20)

func _deed(s: Dictionary) -> void:
	var lens=app.inspection
	var j=lens.visible_lot(s.phase,t,use_mouse)
	if j<0:
		return
	var space=C.space(j)
	var lot=s.lots[j]
	var color=Color(C.DISTRICTS[space.district][1]) if space.type=="lot" else GOLD
	var p=app.stage.projected(app.stage.points[j]+Vector3.UP*0.62)
	var touch=app.stage.touch_board
	var x=clampf(p.x+76 if p.x<610 else p.x-443,32,707 if touch else 804)
	var group=app.stage.occupants.get(j,[])
	var h=264 if group.size()>0 else 192
	var y=clampf(p.y-97,105,749-h)
	var edge=Vector2(x if p.x<610 else x+367,clampf(p.y,y+25,y+167))
	var origin=p.move_toward(edge,34)
	stroke(origin,edge,BLACK,7)
	stroke(origin,edge,color,3)
	draw_circle(origin,7,BLACK)
	draw_circle(origin,4,color)
	lens.popup=Rect2(x,y,367,h)
	lift(lens.popup,BLACK,16,color,6)
	if not group.is_empty():
		stroke(Vector2(x+20,y+191),Vector2(x+347,y+191),STROKE)
		var ordered=group.duplicate()
		ordered.sort()
		var at=x+184-(ordered.size()-1)*21.5
		for i in ordered:
			avatar(s.seats[i].face,i,Vector2(at,y+219),16)
			text("P%d"%(i+1),at-20,y+245,40,16,pc(i),BOLD,M)
			at+=43
	var heading=C.DISTRICTS[space.district][0] if space.type=="lot" else "City stop" if space.type=="civic" else "Event"
	text(heading.to_upper(),x+20,y+26,220,23 if touch else 18,color,BOLD)
	var tag=("TAP TO PIN" if app.pointer_mode()==Surface.TOUCH else "CLICK TO PIN") if lens.pinned<0 else "PINNED"
	var ink=SILVER
	if s.phase=="roll" and not s.projects.is_empty() and s.actor in app.room.seats:
		if j==s.projects[app.project_index%s.projects.size()]:
			tag="SELECTED"
			ink=GOLD
		elif lens.pinned<0 and j in s.projects and not app.room.waiting(s.actor):
			tag="PICK LOT"
			ink=COOL
		else:tag="VIEW ONLY"
	text(tag,x+238,y+26,108,20 if touch else 15,ink,BOLD,R)
	text(space.name.to_upper(),x+20,y+64,325,41,WHITE,BIG)
	if space.type!="lot":
		paragraph(lens.civic(s,j),x+20,y+112,323,22,SILVER)
		return
	var desc="Vacant   /   Buy for "+amount(space.cost)
	if lot.owner>=0:
		desc=team(s,lot.owner)+"   /   "+("Set ×%d   /   Lv %d"%[C.SET_MULTIPLIER,lot.level] if B.set_owned(s,j) else "Level "+str(lot.level))
	text(desc,x+20,y+107,327,26 if touch else 21,pc(lot.owner) if lot.owner>=0 else SILVER,BOLD)
	stroke(Vector2(x+20,y+133),Vector2(x+347,y+133),STROKE)
	text("Rent   "+amount(B.rent(s,j)),x+20,y+160,136,25 if touch else 21,WHITE,BOLD)
	text("House cut   "+str(B.cut(s,j))+"%",x+144,y+160,202,25 if touch else 21,GOLD,BOLD,R)

func _money(s: Dictionary) -> void:
	var lens=app.inspection
	if lens.transfers.is_empty() and lens.flights.is_empty():return
	var width=minf(278,1546.0/s.seats.size())
	var start=(1600-width*s.seats.size())*0.5
	var single=width*(2.0 if s.duo else 1.0)
	lens.transfers=lens.transfers.filter(func(d):return t-d.at<1.78)
	lens.flights=lens.flights.filter(func(d):return t-d.at<1.12)
	if not app.prefs.motion:
		# Draw every flight before the counters. Never connect consecutive
		# receipts just because one was a gain and one was a loss.
		for d in lens.flights:
			var via=Vector2(638,273)
			if d.site>=0:via=app.stage.projected(app.stage.points[d.site]+Vector3.UP*0.82)
			var origin=via if d.src<0 else Vector2(start+(d.src+0.5)*single,790)
			var finish=via if d.dst<0 else Vector2(start+(d.dst+0.5)*single,790)
			for k in 5:
				var u=clampf((t-d.at-k*0.073)/0.75,0,1)
				if u<=0 or u>=1:continue
				var pos=origin.lerp(finish,u)
				pos.y-=sin(u*PI)*(146+5*k)
				coin(pos,10+1.5*sin(u*TAU*3))
	for d in lens.transfers:
		var elapsed=maxf(0.0,t-d.at)
		var center=start+(float(d.j)+0.5)*single
		var color=COOL if d.money-d.debt>=0 else HOT
		var raised=12.0 if app.prefs.motion else 19.0*(1.0-exp(-elapsed*8))
		var opacity=1.0-smoothstep(1.4,1.75,elapsed)
		var extent=154 if s.duo or d.debt else 103
		var zx=center-extent*0.5
		var yy=712-raised
		panel(Rect2(zx,yy,extent,43),Color(BLACK,opacity),12,2,Color(color,opacity))
		var label=("Team  " if s.duo else "")+plus(d.money)
		if d.debt:label=(plus(d.money)+"  •  " if d.money else "")+"Loan "+plus(d.debt)
		text(label,zx+5,yy+20,extent-10,24,Color(color,opacity),BOLD,M)

func _lesson_hint(s: Dictionary) -> void:
	var title="Your first deal"
	var copy="Play as Hampton. This practice roll always lands on the same lot. Roll the die to choose your role."
	if s.phase=="buy":
		title="Choose a side"
		copy="Buy Union Wharf to play the landlord. Pass and Vix buys it, so you can challenge the rent."
	elif s.phase=="rent":
		title="You owe Vix"
		copy="Pay to end the lesson here, or challenge Vix to a rooftop fight. Your rent doubles if you lose."
	lift(Rect2(237,273,770,238),BLACK,22,GOLD)
	banner("GUIDED DUEL",268,275,193)
	text(title.to_upper(),276,339,692,49,WHITE,BIG)
	paragraph(copy,278,398,685,25,SILVER)

func _offer(s: Dictionary,index: int,plan: Dictionary,x: float,y: float,w: float,permit: bool=false) -> void:
	var space=C.space(index)
	var district=C.DISTRICTS[space.district]
	var margin=x+24
	var inner=w-48
	var label="VACANT LOT" if plan.vacant else "FLOOR %d / %d"%[plan.level,C.MAX_LEVEL]
	if plan.vacant and plan.complete:label="FULL SET"
	elif plan.vacant and permit:
		label="EXPAND" if plan.owned>1 else "FIRST DEED" if B.portfolio(s,s.turn).is_empty() else "BUSY LOT"
	var count=s.projects.size() if permit else 0
	var switches=count>1
	var touch=app.stage.touch_board
	var gap=114 if touch else 69
	if switches:
		var pitch=minf(16,210.0/count)
		for k in count:
			var px=x+w/2+(k-0.5*(count-1))*pitch
			draw_circle(Vector2(px,y+229),minf(4.5,pitch*0.36),GOLD if k==app.project_index else STROKE,true,-1,true)
		var editing=not app.room.waiting(s.actor)
		var inset=63 if touch else 45
		var side=82 if touch else 43
		knob("property-",x+inset,y+189 if touch else y+201,-1,editing,side)
		knob("property+",x+w-inset,y+189 if touch else y+201,1,editing,side)
	var centered=touch and switches
	text(label+"   •   "+district[0].to_upper(),x+gap if centered else margin,y+151,w-2*gap if centered else inner,24 if touch else 18,Color(district[1]),BOLD,M if centered else L)
	text(space.name.to_upper(),x+gap if switches else margin,y+(191 if switches else 200),w-2*gap if switches else inner,36 if switches else 45,WHITE,BIG,M if switches else L)
	var income=str(plan.rent)
	var fee=str(plan.cut)+"%"
	if not plan.vacant or plan.complete:
		income=str(B.rent(s,index))+"   ›   "+income
		fee=str(B.cut(s,index))+"%   ›   "+fee
	var rent_title="Set rent ×%d"%C.SET_MULTIPLIER if plan.vacant and plan.complete else "Rent ×%d"%C.SET_MULTIPLIER if plan.complete else "Rent"
	_pair(rent_title,income,margin,y+252,inner,COOL if plan.complete or not plan.vacant else WHITE)
	_pair("House cut",fee,margin,y+288,inner,COOL if plan.complete or not plan.vacant else WHITE)
	stroke(Vector2(margin,y+308),Vector2(x+w-24,y+308),STROKE)
	_pair("Cash left",amount(plan.left),margin,y+335,inner,HOT if plan.left<C.MIN_STAKE else WHITE)
	# Show the three lots in board order, including a partner's title.
	# The prospective deed has a white outline. The current turn is the
	# only change considered when forecasting who hosts the finale.
	var i=s.turn
	var foot=y+(621 if touch else 568)
	panel(Rect2(x,foot-25,w,50),NAVY,14,1,STROKE)
	var first=space.district*4+1
	for n in C.SET_SIZE:
		var j=first+n
		var owner=s.lots[j].owner
		if j==index and plan.vacant:owner=i
		var box=Rect2(x+11+n*59,foot-18,54,36) if touch else Rect2(x+11+n*44,foot-15,39,30)
		var c=pc(owner) if owner>=0 else TILE
		panel(box,c,6,3 if j==index else 1,WHITE if j==index else STROKE)
		var stamp="P%d"%(owner+1) if owner>=0 else "–"
		if j==index and plan.vacant:stamp="+"+stamp
		text(stamp,box.position.x+2,foot-1,box.size.x-4,23 if touch else 18,BLACK if owner>=0 else SILVER,BOLD,M)
	var front=B.venue(s,index,i).district==space.district
	var prospect="1 rival in range" if plan.rivals==1 else "%d rivals in range"%plan.rivals
	if front:prospect="Host    •    %d in range"%plan.rivals if permit and plan.rivals else "Would host finale"
	text(prospect,x+196 if touch else x+151,foot-1,w-(211 if touch else 166),25 if touch else 19,GOLD if front else SILVER,BOLD,M)

func _permit(s: Dictionary,x: float,y: float,w: float) -> void:
	var local=s.actor in app.room.seats
	if not local:
		icon("tower",Vector2(x+w/2,y+222),42,GOLD)
		text("CITY PERMIT",x+16,y+320,w-32,39,WHITE,BIG,M)
		paragraph(s.seats[s.actor].name+" can invest before rolling.",x+26,y+377,w-52,24,SILVER,BODY,M)
		return
	var lot=s.projects[app.project_index%s.projects.size()]
	var plan=B.offer(s,s.actor,lot)
	_build_mark(lot,false,plan.vacant)
	_offer(s,lot,plan,x,y,w,true)
	_pick(s,"roll","Just roll",x,y+377,w,true)
	_pick(s,"build",("Buy & roll" if plan.vacant else "Build & roll")+"   −"+amount(plan.price),x,y+449,w,false)

func _build_mark(index: int,built: bool,vacant: bool) -> void:
	var lens=app.inspection
	if not app.stage or app.stage.trim.inspect>=0 or not lens.plates.has(index):return
	var color=COOL if built else GOLD
	var mark=lens.permit_flag(app.stage,index,built)
	var area=mark.area
	var plate: Rect2=lens.plates[index]
	# Connect to the exact deed, even on the two short sides of town.
	stroke(mark.tip,area.get_center(),BLACK,11)
	stroke(mark.tip,area.get_center(),color,5)
	draw_rect(plate.grow(2),BLACK,false,7)
	draw_rect(plate.grow(2),color,false,4)
	draw_circle(mark.tip,8,BLACK)
	draw_circle(mark.tip,5,color)
	panel(area,BLACK,11,2,color)
	var caption=("BOUGHT" if built else "BUY") if vacant else ("+1 FLOOR" if built else "BUILD")
	if vacant and built and B.set_owned(app.room.state,index):caption="FULL SET"
	text(caption,area.position.x,area.get_center().y-1,area.size.x,23,color,BOLD,M)

func seating() -> void:
	var room=app.room
	var l=room.lobby
	if l.is_empty(): return
	draw_rect(ALL,Color("020c1dd9"))
	lift(Rect2(193,65,1214,763),DARK,23,STROKE)
	banner("PRIVATE PARTY" if room.mode!="couch" else "COUCH PARTY",243,113,214)
	text("EDIT TEAMS" if l.duo else "MOVE PLAYERS",238,178,832,74,WHITE,BIG)
	button("back",Rect2(1113,117,240,66),"Done",true,true,25)
	var src=app.selected_player if app.arrange_version==room.lobby_version else -1
	var instruction="Select anyone, then another seat to swap. Their controls and executive move with them."
	if src>=0:
		instruction="Choose a seat for "+C.CAST[l.players[src].face]+". Select P%d again to cancel."%(src+1)
	elif app.selected_player>=0:
		instruction="The lobby changed. Pick a player again."
	text(instruction,245,253,1100,25,COOL if src>=0 else SILVER,BODY)
	var rows=ceili(l.count/2.0)
	for n in rows:
		var mid=515.0+(n-(rows-1)*0.5)*112.0
		var col=pc(n*2) if l.duo else SILVER
		if l.duo:
			banner("TEAM "+str(n+1),239,mid,129,col)
		else:
			var turn=str(n*2+1)+("–"+str(n*2+2) if n*2+2<=l.count else "")
			text(turn,238,mid,102,40,SILVER,BIG,M)
			chevron(Vector2(345,mid),1,SILVER,8)
		for k in 2:
			var j=2*n+k
			if j>=l.count: continue
			var p=l.players[j]
			var x=386+k*497
			var box=Rect2(x,mid-48,473,96)
			var hot=hit("slot"+str(j),box)
			var active=j==src
			panel(box,TOP if active or hot else TILE,14,4 if active else 2,GOLD if active else WHITE if hot else STROKE)
			avatar(p.face,j,Vector2(x+57,mid),36)
			text("P%d"%(j+1),x+113,mid-16,53,26,pc(j),BOLD)
			text(C.CAST[p.face],x+175,mid-17,237,28,WHITE,BOLD)
			var input="Open seat" if room.mode!="couch" else "Bot"
			if j in room.seats:
				input=app.player_input(j,true)
			elif p.group>0:
				input="Guest %d   /   Player %d"%[p.group-1,p.slot+1] if p.online else "Rejoining…"
			text(input,x+113,mid+19,297,20,COOL if j in room.seats else SILVER,BODY)
			if active:
				icon("crown",Vector2(x+429,mid),17,GOLD)
			elif src>=0:
				chevron(Vector2(x+432,mid),1,WHITE if hot else GOLD,9)
	var foot="One wallet per row. Put couch players on separate rows to compete." if l.duo else "Move seats freely. A human opens the match. Turn order changes each round." if l.practice<0 else "Move players to choose starting positions."
	text(foot,243,778,1115,23,SILVER,BODY,M)

func input_setup() -> void:
	draw_rect(ALL,Color("030f22eb"))
	var local=app.room.seats
	var high=381+102*local.size()
	var y=(900-high)/2
	lift(Rect2(204,y,1192,high),NAVY,25,STROKE)
	banner("ON THIS SCREEN",258,y+59,217,COOL)
	text("CONTROLS",256,y+132,260,62,WHITE,BIG)
	if app.room.couch_handoffs():
		button("lineup",Rect2(542,y+54,264,60),"Players & bots",false,true,23)
	button("bindings",Rect2(831,y+54,251,60),"Keys & pads",false,true,23)
	button("resume",Rect2(1102,y+54,230,60),"Done",true,true,25,GOLD,true)
	if local.size()==1:
		input_style(255,y+163,420)
		text("Your keyboard or pad stays active.",701,y+192,636,24,SILVER)
	else:
		text("Use the arrows to switch inputs. Choosing an input in use swaps two players.",259,y+202,1084,25,SILVER)
	var available=app.available_devices()
	var missing=false
	for slot in local.size():
		var i=local[slot]
		var p=app.room.lobby.players[i]
		var dev=app.device(i)
		var mid=y+301+slot*102
		var found=dev in available
		missing=missing or not found
		panel(Rect2(255,mid-45,1080,90),TILE,13,2,STROKE if found else HOT)
		avatar(p.face,i,Vector2(309,mid),33)
		text("P%d"%(i+1),372,mid,61,24,pc(i),BOLD)
		text(C.CAST[p.face],441,mid,161,29,WHITE,BOLD)
		knob("device%d-"%slot,634,mid,-1,true,54)
		knob("device%d+"%slot,1286,mid,1,true,54)
		var detail="Keyboard 1" if dev==-2 else "Keyboard 2" if dev==-1 else app.device_name(dev)
		if not found:
			detail=app.device_name(dev,true)+" disconnected"
		text(detail,693,mid-15,526,24,WHITE if found else HOT,BOLD,M)
		var actions=app.device_name(dev) if dev<0 else "Left stick   /   "+app.pad.buttons()
		text(actions if found else "Reconnect or select a free input",693,mid+16,526,21,COOL if found else SILVER,BODY,M)
	var note="Two people can share the keyboard. Connect a controller for each extra player."
	if app.pointer_mode()==Surface.TOUCH:note="Use the left stick or tap a lane. The right thumb controls actions."
	if app.pointer_mode()==Surface.MOUSE:note="Point to move or pick a lane. Use left and right clicks for actions."
	if missing:
		note="A disconnected seat stays yours. Assign a free input here or reconnect the controller."
	text(note,256,y+high-66,1088,22,GOLD if missing else SILVER,BODY)
	if app.page=="match" and app.room.mode!="couch":
		text("The match continues while you change controls.",256,y+high-31,1088,19,HOT,BOLD)

func auction(s: Dictionary) -> void:
	var sale=s.sale
	var lot=C.space(sale.lot)
	var closed=s.phase=="hammer"
	var seller=s.seats[sale.seller]
	var accent=Color(C.DISTRICTS[lot.district][1])
	draw_rect(ALL,Color("031428df"))
	banner("AUCTION CLOSED" if closed else "DEED AUCTION",65,62,260,GOLD)
	text(C.DISTRICTS[lot.district][0].to_upper(),349,62,545,23,accent,BOLD)
	text(lot.name.to_upper(),63,149,819,83,WHITE,BIG)
	text("Value   %d      /      Rent   %d      /      House cut   %d%%"%[lot.cost,lot.rent,C.HOUSE_BASE],67,222,842,25,SILVER,BOLD)
	lift(Rect2(899,64,438,178),NAVY,16,STROKE)
	avatar(seller.face,sale.seller,Vector2(970,146),46)
	text("LISTED BY",1036,97,269,23,SILVER,BOLD)
	text(seller.name,1034,141,280,38,pc(sale.seller),BOLD)
	text("Earns %d%% of the sale"%C.SALE_LISTING,1037,189,273,25,WHITE,BODY)
	clock_arc(Vector2(1426,148),s,54)
	menu_icon(1510,27,app.pointer_mode()==Surface.TOUCH)
	var num=sale.bidders.size()
	var width=(1476.0-12*(num-1))/num
	for k in num:
		var i=sale.bidders[k]
		var x=63+k*(width+12)
		var mid=x+width*0.5
		var ready=i in sale.ready
		var won=sale.winner==i
		var edge=GOLD if won else pc(i) if ready or i in app.room.seats else STROKE
		lift(Rect2(x,287,width,159),TOP if won else NAVY,15,edge)
		avatar(s.seats[i].face,i,Vector2(mid,330),31)
		text(str(k+1),x+11,315,38,23,edge,BOLD,M)
		text(team(s,i),x+5,382,width-10,24,WHITE,BOLD,M)
		var note="Locked" if ready else "Choosing…"
		if closed:
			var bid=sale.bids.get(i,0)
			note="Pass" if bid==0 else ("Sold   " if won else "")+amount(bid)
		text(note,x+10,417,width-20,22,edge if ready else SILVER,BOLD,M)
	if app.room.waits_for_players():
		valuebar(Rect2(67,476,1463,7),float(sale.ready.size())/num,COOL)
	else:valuebar(Rect2(67,476,1463,7),app.room.choice_left(s)/s.duration,COOL if closed else GOLD)
	if closed:
		var win=sale.winner
		var title="NO SALE" if win<0 else team(s,win).to_upper()+" WINS THE DEED"
		if B.completed(s):title=team(s,win).to_upper()+" OWNS "+C.DISTRICTS[sale.lot/4][0].to_upper()+"    /    RENT ×%d"%C.SET_MULTIPLIER
		var age=s.duration-s.timer
		var offset=0 if app.prefs.motion else 26*(1.0-clampf(age*4,0,1))
		lift(Rect2(169,555+offset,1262,228),NAVY,19,GOLD)
		text(title,199,628+offset,1202,61,GOLD,BIG,M)
		text(s.body,211,714+offset,1178,28,WHITE,BOLD,M)
		return
	var active=app.room.seats.filter(func(i):return i in sale.bidders)
	if active.is_empty():
		lift(Rect2(263,563,1074,185))
		var seller_here=app.room.seats.any(func(i):return B.same(s,i,sale.seller))
		var label="YOUR LISTING" if seller_here else "BIDDING IN PROGRESS"
		text(label,302,615,996,44,GOLD,BIG,M)
		var detail="The city pays you %d%% if this lot sells."%C.SALE_LISTING if seller_here else "Only one bidder per wallet. A bid starts at %d chips."%sale.reserve
		text(detail,300,685,1000,25,WHITE,BODY,M)
	else:
		var span=minf(626.0,1496.0/active.size())
		for j in active.size():
			_bid(s,active[j],808+span*(j-0.5*active.size()),span-16)
	var detail="Only the winner pays. Ties favor the leftmost tied card, ordered by lowest net worth."
	if not active.is_empty():
		if app.pointer_mode()==Surface.KEYS:
			detail="Left / right   Adjust     •     Up / down   Presets     •     "+detail
		else:
			detail="Choose a price, then seal your bid. Only the winner pays. Ties favor the leftmost tied card."
	text(detail,66,851,1469,25,SILVER,BOLD,M)
