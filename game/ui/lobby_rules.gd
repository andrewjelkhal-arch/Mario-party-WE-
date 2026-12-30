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
		for j in C.ROUND_OPTIONS.size():
			var n=C.ROUND_OPTIONS[j]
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
	var with_clock=p.practice<0 and p.has("clock")
	var info=""
	if p.practice<0:
		if with_clock:button("rule_clock",Rect2(236,626,296,60),"Timer   /   "+decision_style(p.clock),false,true,23,COOL,true)
		info="Up to %d Rent Duels. Play moves on as soon as everyone decides."%p.rounds
	else:
		info=C.TWIST_TIPS[p.practice] if p.twist else C.LESSONS[p.practice]
	if p.practice>=0 and p.special:
		info=C.OBJECTIVES[p.practice]
		if p.twist: info+="   "+C.TWIST_TIPS[p.practice].get_slice(".",0)+"."
	var valid=room.Options.valid(current,p)
	if not valid: info="A guest has joined. Increase the table size to keep all occupied seats."
	text(info,556 if with_clock else 236,659,804 if with_clock else 1124,23,SILVER if valid else HOT,BODY)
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

func sharing() -> void:
	var room=app.room
	var link=room.web_link
	var here=room.address=="127.0.0.1"
	var live=link and link.started
	var masked=app.prefs.hide_key
	draw_rect(ALL,Color("011328df"))
	if app.modal=="stop_link":
		lift(Rect2(342,204,916,484),NAVY,25,STROKE,11)
		banner("BROWSER LINK",408,199,207,GOLD)
		text("STOP SHARING?",406,311,788,62,WHITE,BIG)
		var groups=link.guests(room).size() if link else 0
		var detail="This closes the link and changes your room key. Desktop guests on the direct connection can stay."
		if groups>0:
			detail="This disconnects %d linked %s and changes your room key. Direct connections stay in the room."%[groups,"device" if groups==1 else "devices"]
		paragraph(detail,410,389,775,30,SILVER)
		button("back",Rect2(407,554,375,72),"Keep sharing",true)
		button("confirm_stop",Rect2(815,554,375,72),"Stop sharing",false,true,25,HOT)
		return
	lift(Rect2(163,104,1274,681),NAVY,27,STROKE,12)
	banner("BROWSER LINK",222,99,221,COOL)
	text("INVITE FRIENDS",224,201,854,63,WHITE,BIG)
	button("back",Rect2(1159,165,215,62),"Done" if live else "Back",false,true,24)
	stroke(Vector2(224,255),Vector2(1376,255),STROKE)
	var x=229
	var w=665
	var panel_rect=Rect2(958,300,411,413)
	if live:
		heading("This computer only" if here else "On the same network",x,324)
		var help="Open the link in a browser here to test another player. A phone needs a shared Wi-Fi network." if here else "Have friends scan the code or open the link in a browser. They can join on a phone or computer without installing the game."
		if masked:help="Streamer mode hides the link and QR code. Copy the link and send it privately to friends on this network." if not here else "Streamer mode hides the link. Copy it to open another browser on this computer."
		paragraph(help,x,384,w,27,WHITE)
		panel(Rect2(x,510,w,70),BLACK,12,2,STROKE)
		text("Hidden for streaming" if masked else link.invite(room),x+15,544,w-30,26,COOL,BOLD,M)
		button("copy_link",Rect2(x,612,346,69),"Copy link",true,true,26,GOLD)
		button("end_link",Rect2(x+367,612,w-367,69),"Stop sharing",false,true,24)
		var groups=link.guests(room).size()
		text("%d linked or reserved   /   Stays open until you leave or stop sharing"%groups,x,722,w,19,SILVER,BODY)
		if link.picture and link.previous==room.pin and not masked and not here:
			# The quiet margin is baked into this locally generated texture.
			draw_texture_rect(link.picture,Rect2(956,301,414,414),false)
			return
	else:
		heading("Choose a trusted network",x,324)
		paragraph("Anyone on this network can load the game. Friends need your invite to take a seat. Keep the game open while you play.",x,384,w,27,WHITE)
		var addr="Selected network" if masked else room.address
		if here:addr="This computer only"
		var choices=room.addresses.size()
		panel(Rect2(x,510,w,70),BLACK,12,2,STROKE)
		text(addr,x+20,544,w-250 if choices>1 else w-40,27,COOL,BOLD)
		if choices>1:
			button("route",Rect2(x+w-221,518,213,54),"Network %d / %d"%[room.addresses.find(room.address)+1,choices],false,not link,21)
		button("open_link",Rect2(x,612,w,69),"Opening link…" if link else "Start sharing",true,not link,26,GOLD,true)
		text("Only local browsers can join here." if here else "Local network only    /    No public matchmaking",x,722,w,20,SILVER,BODY)
	lift(panel_rect,BLACK,17,STROKE)
	var cx=1163
	var cy=473
	var screen=Rect2(cx-128,cy-94,222,151)
	panel(screen,TILE,13,4,COOL)
	panel(Rect2(cx-26,cy+50,19,30),COOL,0)
	panel(Rect2(cx-75,cy+76,116,8),COOL,3)
	avatar(room.lobby.players[0].face,0,Vector2(cx-17,cy-19),46)
	panel(Rect2(cx+57,cy-35,88,149),BLACK,14,5,GOLD)
	panel(Rect2(cx+81,cy-27,41,5),GOLD,3)
	avatar(room.lobby.players[1].face,1,Vector2(cx+101,cy+40),27)
	sparkle(Vector2(cx+139,cy-89),18,GOLD)
	sparkle(Vector2(cx-138,cy+42),11,COOL)
	text("HIDDEN FOR STREAMING" if masked else "LOCAL TEST" if here else "PLAY IN A BROWSER",968,636,389,30,WHITE,BIG,M)
	text("Copy privately" if live and masked else "Use a second tab" if here else "Phone, tablet or computer",968,674,389,21,SILVER,BOLD,M)
