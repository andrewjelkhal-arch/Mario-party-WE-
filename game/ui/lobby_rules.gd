extends "res://ui/menus.gd"
## Activity and rules can change while the group stays in the same room.
func room_rules() -> void:
	var room=app.room
	var current=room.lobby
	var p=app.proposal
	draw_rect(ALL,Color("021327d5"))
	lift(Rect2(182,63,1236,777),NAVY,25,STROKE,10)
	text("ROOM RULES",233,142,625,63,WHITE,BIG)
	var occupied=current.players.filter(func(player):return player.group!=0).size()
	var layout="%d joined or reserved"%occupied if room.mode!="couch" else "%d on this screen"%occupied
	text(layout,862,140,490,24,COOL,BOLD,R)
	heading("Choose an activity",237,220)
	for k in 4:
		var label="Board match" if k==0 else C.TITLES[k-1]
		var key="board" if k==0 else "arena"+str(k-1)
		button("rule_"+key,Rect2(237+k*285,249,269,61),label,p.practice==k-1,true,23,COOL)
	heading("Table size",237,370)
	heading("Competition",834,370)
	var minimum=room.Options.minimum(current,p.duo)
	_stepper("rule_seats",237,426,524,"%d players"%p.count,p.count>minimum,p.count<C.MAX_PLAYERS)
	button("rule_single",Rect2(834,395,252,59),"Free for all",not p.duo,true,23,COOL)
	button("rule_pairs",Rect2(1105,395,255,59),"Duos",p.duo,true,23,COOL)
	heading("Match length" if p.practice<0 else "Course",237,516)
	if p.practice<0:
		for j in 4:
			var n=[4,8,12,15][j]
			button("rule_rounds%d"%n,Rect2(237+134*j,545,120,60),"%d rounds"%n,n==p.rounds,true,20,COOL)
	else:
		for j in 4:
			var choice=["regular","alternate","extra","combined"][j]
			var score_mode=j>=2
			var hazard=j%2==1
			var label=C.course(p.practice,hazard,score_mode)
			button("rule_"+choice,Rect2(237+268*(j%2),536+50*(j/2),255,43),label,p.twist==hazard and p.special==score_mode,true,20,COOL)
	heading("Bot difficulty",834,516)
	_stepper("rule_bots",834,575,526,C.DIFFICULTY[p.skill])
	var info=C.planning_time(p.count,p.rounds) if p.practice<0 else C.TWIST_TIPS[p.practice] if p.twist else C.LESSONS[p.practice]
	if p.practice<0:info+="    /    "+("Each pair shares a wallet." if p.duo else "Highest net worth wins.")
	if p.practice>=0 and p.special:
		info=C.OBJECTIVES[p.practice]
		if p.twist: info+="   "+C.TWIST_TIPS[p.practice].get_slice(".",0)+"."
	var valid=room.Options.valid(current,p)
	if not valid: info="A guest has joined. Increase the table size to keep all occupied seats."
	text(info,236,659,1124,23,SILVER if valid else HOT,BODY)
	stroke(Vector2(236,700),Vector2(1360,700),STROKE)
	var note="Changing rules resets guest confirmations." if room.mode!="couch" else "All local players keep their inputs."
	if p.count<current.count:note="Only empty seats will be removed. Check the new order."
	text(note,236,763,511,21,SILVER,BOLD)
	button("resume",Rect2(782,730,218,65),"Cancel")
	button("apply_rules",Rect2(1020,730,339,65),"Apply rules",true,valid,25,GOLD,true)

func lineup_menu() -> void:
	draw_rect(ALL,Color("021327d5"))
	lift(Rect2(189,68,1222,760),NAVY,25,STROKE,10)
	text("PLAYERS & BOTS",240,147,745,68,WHITE,BIG)
	var preview=app.lineup
	var devices=app.available_devices()
	var lobby=app.room.lobby
	var count=preview.players.size()
	var limit=mini(lobby.count,app.device_limit())
	text("%d / %d local players"%[count,limit],996,143,359,24,COOL,BOLD,R)
	text("Select a seat to take over from a bot or give it back. Keep at least one local player.",242,219,1108,23,SILVER)
	for i in lobby.count:
		var x=241+563*(i%2)
		var y=263+96*(i/2)
		var row=lobby.players[i]
		var slot=preview.players.find(i)
		var human=slot>=0
		var rect=Rect2(x,y,548,82)
		var enabled=preview.can_toggle(i,devices)
		var hot=hit("take"+str(i),rect,enabled)
		var col=pc(i)
		panel(rect,TOP if hot or human else TILE,15,3 if hot else 2,GOLD if hot else col if human else STROKE)
		avatar(row.face,i,Vector2(x+52,y+41),30)
		text("P%d"%(1+i),x+98,y+42,49,22,col,BOLD)
		text(C.CAST[row.face],x+150,y+41,167,27,WHITE if enabled or human else SILVER,BOLD)
		var title="Bot"
		if human:
			var device=preview.devices[slot]
			title=app.device_name(device,true) if device in devices else "Disconnected"
		text(title,x+304,y+42,175,22,COOL if human else SILVER,BOLD,R)
		if enabled: text("−" if human else "+",x+484,y+42,58,32,GOLD,BOLD,M)
	var fits=preview.valid(devices)
	var help="Existing cash, property and bets stay with each seat."
	if not fits: help="Remove the disconnected controller or go back and change its input."
	elif count>=limit and count<lobby.count:help="Free an input or connect a pad to add a player."
	paragraph(help,243,711,548,22,SILVER if fits else HOT)
	button("resume",Rect2(825,699,214,67),"Cancel")
	button("apply_lineup",Rect2(1055,699,295,67),"Apply players",true,fits,24,GOLD,true)
