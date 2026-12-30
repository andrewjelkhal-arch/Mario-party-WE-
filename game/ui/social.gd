extends "res://ui/trials.gd"
## Reactions never occupy the decision panel. At most three are on screen.
func reactions(s: Dictionary) -> void:
	var room=app.room
	var table=room.table
	var on_board=app.inspection.in_board or app.house_view
	var watching=s.phase=="live" and _locals(s).is_empty()
	if not (on_board or s.phase=="live") or not app.prefs.reactions:
		return
	var tray=app.reaction_tray
	var roomy=on_board and app.stage.touch_board
	var button_rect=Rect2(1083,14,182,80) if roomy else Rect2(1083,27,182,53) if on_board else Strip.REACT
	if watching and app.pointer_mode()==Surface.TOUCH:
		roomy=true
		button_rect=Strip.TOUCH_REACT
	if on_board or watching:
		button("cheer",button_rect,"Close" if tray else "React" if app.pointer_mode()!=Surface.KEYS else "React   1–4",false,true,26 if roomy else 20)
	if not tray:
		# In live play, spoken captions have priority in the same reserved gap.
		if (not on_board or app.house_view) and not app.audio.booth.subtitle.is_empty():return
		var active=table.bubbles.keys().filter(func(i):return (room.ticks-table.bubbles[i].start)*C.TICK<table.DURATION)
		active.sort_custom(func(x,y):return table.bubbles[x].start>table.bubbles[y].start)
		for k in mini(3 if on_board else 1,active.size()):
			var i=active[k]
			var info=table.bubbles[i]
			var age=(room.ticks-info.start)*C.TICK
			var y=123+57*k if on_board else 48
			var x=799 if roomy else 869 if on_board else 399
			if app.house_view:
				x=743
				y+=14
			elif not app.prefs.motion:
				x+=roundi(31.0*exp(-age*17))
			var txt=table.PHRASES[info.code]
			var w=278
			var plate=Rect2(x,y-24,w,49)
			lift(plate,BLACK,14,pc(i),3)
			avatar(s.seats[i].face,i,Vector2(x+30,y),18)
			text("P%d"%(1+i),x+55,y-1,41,18,pc(i),BOLD)
			text(txt,x+93,y-1,166,22,WHITE,BOLD)
		return
	var from=app.reaction_from
	if from not in room.seats:
		from=room.seats.front()
	tray_first=cards.size()
	if app.house_view:
		_call_reactions(s,from)
		return
	var x=662 if roomy else 755 if on_board else 27
	var y=102 if on_board else 337
	tray_bounds=Rect2(x,y,410,304 if roomy else 291)
	lift(tray_bounds,BLACK,19,STROKE,5)
	avatar(s.seats[from].face,from,Vector2(x+45,y+45),24)
	text(s.seats[from].name,x+90,y+43,157,23,pc(from),BOLD)
	if room.seats.size()>1:
		button("from",Rect2(x+252,y+20,135,46),"Switch",false,true,19)
	for k in 4:
		var rect=Rect2(x+21+189*(k%2),y+86+(92 if roomy else 70)*(k/2),179,80 if roomy else 56)
		var enabled=table.allowed(from,k,room.ticks)
		button("react"+str(k),rect,table.PHRASES[k],false,enabled,25 if roomy else 21)
	var note="Give the table a moment…"
	if table.allowed(from,0,room.ticks):
		if roomy:return
		note="1–4  /  7–0   •   Pad X + direction"
	text(note,x+22,y+(279 if roomy else 251),366,21 if roomy else 19,SILVER,BODY,M)

func _call_reactions(s: Dictionary,from: int) -> void:
	# Replace just the course picture. Both actions and all amounts stay visible.
	var room=app.room
	var touch=app.pointer_mode()==Surface.TOUCH
	tray_bounds=Rect2(723,99,317,215) if touch else Rect2(723,104,317,202)
	var top=122 if touch else 137
	lift(tray_bounds,BLACK,15,STROKE,3)
	var line=app.audio.booth.subtitle
	if room.seats.size()>1:
		button("from",Rect2(733,113,90,50),"Swap P%d"%(from+1),false,true,19,pc(from))
	else:
		avatar(s.seats[from].face,from,Vector2(775,top),18 if touch else 23)
	if not line.is_empty():text(line,831,top,197,21,GOLD,BOLD,M)
	elif not room.table.allowed(from,0,room.ticks):text("One moment…",829,top,201,22,SILVER,BOLD,M)
	else:text(s.seats[from].name,829,top,201,23,pc(from),BOLD,M)
	for k in 4:
		var y=143+85*(k/2) if touch else 171+66*(k/2)
		var rect=Rect2(733+153*(k%2),y,144,80 if touch else 58)
		button("react"+str(k),rect,room.table.PHRASES[k],false,room.table.allowed(from,k,room.ticks),21)

func players() -> void:
	var room=app.room
	if room.lobby.is_empty():
		return
	var table=room.table
	draw_rect(ALL,Color("021121eb"))
	text("PLAYERS",66,88,705,73,WHITE,BIG)
	button("resume",Rect2(1313,55,211,54),"Back",true)
	var left=68
	var top=170
	var seats=room.lobby.players
	for i in seats.size():
		var p=seats[i]
		var mine=i in room.seats
		var y=top+78*i
		var rect=Rect2(left,y,711,70)
		var hot=hit("player"+str(i),rect)
		var chosen=app.subject==i
		var tag="This device" if mine else "Bot" if p.group==0 else "Host" if p.group==1 else "Guest"
		if not p.online and p.group>0: tag="Rejoining"
		panel(rect,TOP if chosen or hot else TILE,13,2,GOLD if chosen or hot else STROKE)
		text("P%d"%(1+i),left+19,y+33,55,20,pc(i),BOLD)
		avatar(p.face,i,Vector2(left+100,y+35),26)
		text(C.CAST[p.face],left+143,y+33,167,24,WHITE,BOLD)
		text(tag,left+322,y+33,148,20,SILVER,BODY)
		var status="Flagged" if table.reports.has(i) else "Blocked" if table.blocked.has(i) else "Muted" if table.muted.has(i) else ""
		text(status,left+469,y+33,209,19,HOT if status=="Flagged" else GOLD,BOLD,R)
	var i=clampi(app.subject,0,seats.size()-1)
	var player=seats[i]
	var x=814
	lift(Rect2(x,171,711,613))
	avatar(player.face,i,Vector2(x+78,251),45)
	text(C.CAST[player.face].to_upper(),x+154,249,488,55,pc(i),BIG)
	var note="Mute one seat or block all reactions from this device for the rest of the room."
	if i in room.seats:
		note="This seat is on your device. Switch off all player reactions in Settings."
	elif player.group==0:
		note="This seat is a bot. Bots never send reactions."
	elif table.reports.has(i):
		note="A guest flagged this player. Only the host sees reports. Decide whether to remove this device."
	paragraph(note,x+39,347,625,24,WHITE)
	if i not in room.seats and player.group!=0:
		var can_mute=not table.blocked.has(i)
		button("mute",Rect2(x+39,454,293,59),"Unmute seat" if table.muted.has(i) else "Mute seat",false,can_mute,23)
		button("block",Rect2(x+350,454,320,59),"Unblock device" if table.blocked.has(i) else "Block device",false,true,23)
		if room.manages():
			button("remove",Rect2(x+39,541,631,60),"Remove this device",true,true,23,HOT)
			paragraph("All its seats return to bots and the invitation key changes. Other players stay connected.",x+40,659,612,21,SILVER)
		elif player.group!=1:
			button("report",Rect2(x+39,541,631,60),"Reported to host" if table.sent.has(i) else "Report to host",false,not table.sent.has(i),23)
			paragraph("A report flags this seat for the host. No account or external moderation service is involved.",x+40,659,612,21,SILVER)
		else:
			paragraph("The host runs this private room. You can block their reactions here or leave the room.",x+40,587,612,21,SILVER)
	text("Private room    •    No voice or text chat    •    The match continues while this menu is open.",71,846,1442,22,SILVER)

func remove_confirm() -> void:
	draw_rect(ALL,Color("021021ce"))
	lift(Rect2(425,238,750,408))
	text("REMOVE DEVICE?",453,323,694,67,WHITE,BIG,M)
	paragraph("All seats from P%d’s device will become bots. The current invite stops working. Send the new one privately to anyone still joining."%(app.subject+1),500,405,600,24,SILVER)
	button("resume",Rect2(485,523,300,68),"Cancel",true)
	button("remove_now",Rect2(808,523,304,68),"Remove")
