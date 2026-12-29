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
		button("rule_regular",Rect2(237,545,218,60),"Standard",not p.twist,true,23,COOL)
		button("rule_alternate",Rect2(471,545,290,60),C.TWISTS[p.practice],p.twist,true,23,COOL)
	heading("Bot difficulty",834,516)
	_stepper("rule_bots",834,575,526,C.DIFFICULTY[p.skill])
	var info=C.planning_time(p.count,p.rounds) if p.practice<0 else C.TWIST_TIPS[p.practice] if p.twist else C.LESSONS[p.practice]
	if p.practice<0:info+="    /    "+("Each pair shares a wallet." if p.duo else "Highest net worth wins.")
	var valid=room.Options.valid(current,p)
	if not valid: info="A guest has joined. Increase the table size to keep all occupied seats."
	text(info,236,659,1124,23,SILVER if valid else HOT,BODY)
	stroke(Vector2(236,700),Vector2(1360,700),STROKE)
	var note="Changing rules resets guest confirmations." if room.mode!="couch" else "All local players keep their inputs."
	if p.count<current.count:note="Only empty seats will be removed. Check the new order."
	text(note,236,763,511,21,SILVER,BOLD)
	button("resume",Rect2(782,730,218,65),"Cancel")
	button("apply_rules",Rect2(1020,730,339,65),"Apply rules",true,valid,25,GOLD,true)
