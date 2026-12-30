extends "res://ui/ink.gd"
## Front end and room setup.
const Surface=preload("res://surface.gd")
const Emblem=preload("res://view/emblem.gd")
var emblem: Emblem
var opening_age=0.0

func update_title(dt: float) -> void:
	if app.page!="home" or app.movie_mode:
		if emblem:
			emblem.free()
			emblem=null
		opening_age=0.0
		return
	if not emblem:
		emblem=Emblem.new()
		add_child(emblem)
		emblem.setup(app.prefs.low)
	opening_age+=minf(dt,0.12)
	emblem.present(opening_age,app.prefs.motion)


func input_style(x: float,y: float,w: float) -> void:
	var mode=app.pointer_mode()
	button("style",Rect2(x,y,w,58),"Play with    /    "+Surface.STYLES[mode],false,true,22,COOL,true)
func home() -> void:
	draw_texture_rect(ART,ALL,false)
	fade(Rect2(0,0,840,900),Color("031a30b2"),Color("031a3000"))
	fade(Rect2(0,667,1600,233),Color("04162900"),Color("021427d6"),true)
	_wordmark(true)
	_pitch()
	var opts=[["local","PLAY LOCAL","gamepad"],["host","HOST ONLINE","host"],["join","JOIN ROOM","join"],["arcade","PRACTICE","practice"]]
	if app.guest_only:opts=[opts[2],opts[0],opts[3]]
	var saved=app.saves.has_entries()
	if saved: opts.push_front(["continue","SAVED GAMES" if app.saves.slots.is_empty() else "CONTINUE","gamepad"])
	else:opts.append(["learn","GUIDED DUEL","tower"])
	for k in opts.size():
		var x=84.0
		var y=395.0+k*74
		var item=opts[k]
		var hot=hit(item[0],Rect2(x,y,444,72))
		var display=Rect2(x+(9.0 if hot else 0.0),y,435,63)
		var primary=hot or (k==0 and (hover if use_mouse else focus).is_empty())
		var fg=BLACK if primary else WHITE
		slash(Rect2(display.position+Vector2(1,6),display.size),Color("c97421") if primary else BLACK)
		slash(display.grow(2.0),WHITE if hot else GOLD if primary else Color("5d8aa0"))
		slash(display,GOLD if primary else Color("15445e") if hot else Color("0c283e"))
		icon(item[2],display.position+Vector2(50,34),18.5,fg if primary else GOLD)
		stroke(display.position+Vector2(81,17),display.position+Vector2(75,51),Color(fg,0.22))
		text(item[1],display.position.x+103,y+32,248,37,fg,BIG)
		chevron(display.position+Vector2(389,34),1,fg if hot or primary else SILVER,10.5,4)
	for item in [["guide","How to play",87,147],["settings","Settings",262,105],["quit","Quit",414,66]]:
		if item[0]=="quit" and (app.browser or app.tablet): continue
		var hot=hit(item[0],Rect2(item[2]-11,769,item[3]+22,80))
		text(item[1],item[2],807,item[3],25,GOLD if hot else WHITE,BOLD)
		if hot:
			stroke(Vector2(item[2],831),Vector2(item[2]+item[3]-13,831),GOLD,3)
	for x in [239,386]:
		if x==386 and (app.browser or app.tablet): continue
		sparkle(Vector2(x,809),4)
	var clips=app.library.count(app.last_clips)
	_quick_match(clips)
	if not app.reports.is_empty():
		var y=752 if clips==0 else 677
		var report_box=Rect2(1142,y,385,63)
		var lit=hit("recent_reports",report_box)
		slash(report_box.grow(2),WHITE if lit else COOL,9)
		slash(report_box,COOL if lit else NAVY,9)
		var ink=BLACK if lit else WHITE
		icon("tower",Vector2(1180,y+31),15,BLACK if lit else COOL)
		text("MATCH REPORTS",1206,y+29,233,31,ink,BIG)
		text(str(app.reports.size()),1455,y+29,47,30,BLACK if lit else COOL,BIG,M)
	if clips>0:
		var box=Rect2(1142,752,385,63)
		var hot=hit("previous_match",box)
		slash(box.grow(2),WHITE if hot else GOLD,9)
		slash(box,GOLD if hot else NAVY,9)
		var ink=BLACK if hot else WHITE
		draw_colored_polygon(PackedVector2Array([Vector2(1172,772),Vector2(1172,795),Vector2(1191,783)]),BLACK if hot else GOLD)
		text("HIGHLIGHT REEL",1206,781,233,31,ink,BIG)
		text(str(clips),1455,781,47,30,BLACK if hot else GOLD,BIG,M)
	text("BULLION BAY    /    PLAYTEST  "+str(ProjectSettings.get_setting("application/config/version")),1080,851,462,16,Color("edf3eae0"),BOLD,R,2)

func _quick_match(clips: int) -> void:
	var row=int(not app.reports.is_empty())+int(clips>0)
	var y=719-75*row
	var box=Rect2(1142,y,385,96)
	var hot=hit("quick",box)
	var ink=BLACK if hot else WHITE
	var accent=BLACK if hot else COOL
	slash(box.grow(2),WHITE if hot else COOL,11)
	slash(box,COOL if hot else NAVY,11)
	for k in 2:
		var p=Vector2(1173+16*k,y+46)
		draw_colored_polygon(PackedVector2Array([p+Vector2(0,-13),p+Vector2(0,13),p+Vector2(16,0)]),accent)
	text("QUICK MATCH",1224,y+33,280,39,ink,BIG)
	var detail="%d rounds   •   You vs. %d bots"%[C.QUICK,C.QUICK_TABLE-1]
	text(detail,1224,y+69,280,21,accent,BOLD)

func _pitch() -> void:
	var x=84.0
	for pair in [["Own the block.",WHITE],["Rig the game.",WHITE],["Take the house cut.",GOLD]]:
		var w=BOLD.get_string_size(pair[0],L,-1,22).x
		text(pair[0],x,353,w+1,22,pair[1],BOLD,L,4)
		x+=w+7

func _wordmark(main: bool=false) -> void:
	var factor=0.944 if main else 1.0
	var offset_xy=Vector2(4,-15) if main else Vector2.ZERO
	# Four ink layers give the original display type a chunky physical edge.
	for layer in 5:
		var x=74.0
		var y=109.0
		var offset=[14,10,6,1,0][layer]
		var col=[BLACK,Color("b24a22"),Color("f2992c"),Color("fff5bd"),WHITE][layer]
		var outline=[16,10,8,7,0][layer]
		draw_set_transform(offset_xy+Vector2(x,y+offset)*factor,-0.068,Vector2.ONE*factor)
		if outline>0:
			draw_string_outline(BIG,Vector2(0,108),"CAPITALIST",L,-1,133,outline,col)
			draw_string_outline(BIG,Vector2(3,250),"PARTY",L,-1,186,outline,col if layer!=3 else Color("ffe894"))
		draw_string(BIG,Vector2(0,108),"CAPITALIST",L,-1,133,col)
		draw_string(BIG,Vector2(3,250),"PARTY",L,-1,186,GOLD if layer==4 else col)
		draw_set_transform(Vector2.ZERO)
	draw_set_transform(offset_xy,0.0,Vector2.ONE*factor)
	var motion=main and not app.prefs.motion
	var beat=sin(opening_age*2.7) if motion else 0.0
	if main and emblem:
		draw_texture_rect(emblem.get_texture(),emblem.frame,false)
	else:
		draw_set_transform(Vector2.ZERO)
		die(offset_xy+Vector2(623,249)*factor,5,73*factor,WHITE,BLACK,0.275)
		draw_set_transform(offset_xy,0.0,Vector2.ONE*factor)
	sparkle(Vector2(560,163),16+3*beat,WHITE)
	sparkle(Vector2(686,153) if main else Vector2(678,218),9-3*beat,GOLD)
	sparkle(Vector2(575,315) if main else Vector2(596,312),12+4*beat,GOLD)
	# Sunburst and horizontal ticks above the title.
	stroke(Vector2(91,90),Vector2(259,79),GOLD,3.5)
	stroke(Vector2(99,81),Vector2(245,71),GOLD,1.7)
	stroke(Vector2(348,73),Vector2(515,62),GOLD,3.5)
	stroke(Vector2(361,64),Vector2(506,54),GOLD,1.7)
	draw_set_transform(Vector2.ZERO)
	icon("crown",offset_xy+Vector2(305,67)*factor,24*factor,GOLD)
	if motion:
		for spot in [[1186,163,1.41],[695,320,3.39],[295,36,5.6]]:
			var size_px=1.0-absf(fposmod(opening_age,7.6)-spot[2])*3.5
			if size_px>0.23:sparkle(Vector2(spot[0],spot[1]),16*size_px*size_px,WHITE)

func bg(title: String, eyebrow: String="CAPITALIST PARTY", back: bool=true,title_width: int=1380) -> void:
	draw_texture_rect(ART,ALL,false)
	draw_rect(ALL,Color("041626da"))
	fade(Rect2(0,0,1200,900),Color("061d2eea"),Color("061d2e00"))
	fade(Rect2(0,570,1600,330),Color("06172900"),Color("071724f2"),true)
	banner(eyebrow,65,64,232)
	text(title.to_upper(),62,141,title_width,86,WHITE,BIG)
	if back:
		button("back",Rect2(1361,48,166,52),"Back",false,true,22)

func heading(txt: String,x: float,y: float,col: Color=SILVER) -> void:
	text(txt.to_upper(),x,y,597,18,col,BOLD)

func _stepper(key: String,x: float,y: float,width: float,txt: String,before: bool=true,after: bool=true) -> void:
	knob(key+"-",x+22,y,-1,before)
	text(txt,x+52,y,width-104,29,WHITE,BOLD,M)
	knob(key+"+",x+width-22,y,1,after)

func decision_style(seconds: int=-1) -> String:
	if seconds<0:seconds=app.prefs.decision_seconds
	return "No limit" if seconds==0 else "%d sec"%seconds

func setup_clock(local: bool) -> int:
	return app.prefs.decision_seconds if local else C.online_clock(app.prefs.decision_seconds)

func match_time(count: int,rounds: int,local: bool) -> String:
	var seconds=setup_clock(local)
	if seconds==0:return "Untimed decisions"
	if seconds!=C.DECISION_SECONDS:return "%d sec decisions"%seconds
	return C.planning_time(count,rounds)

func length_tip(count: int,rounds: int,local: bool) -> String:
	if rounds==C.QUICK:
		if count>=C.QUICK:return "Try %d rounds for more chances to play landlord."%C.ROUNDS
		return "One duel per round. Other claims go to the finale."
	if local and app.prefs.decision_seconds==0:return "Take your time. Minigames still have a clock."
	if rounds==C.MAX_ROUNDS:
		return "Get an extra building permit in round %d."%C.PERMIT_ROUNDS.back()
	if rounds==C.MIN_ROUNDS:
		return "Invest before rolling in rounds %d and %d."%C.PERMIT_ROUNDS.slice(0,2)
	if count>=C.LARGE_TABLE:
		return "Play moves on as soon as everyone decides."
	return "More chances to play landlord and build a district."

# Already holding a complete private invitation from the URL fragment.
# Keep the room key hidden and keep joining an explicit user action.
func invitation() -> void:
	draw_texture_rect(ART,ALL,false)
	fade(Rect2(0,0,810,900),Color("031a30ad"),Color("031a3000"))
	fade(Rect2(0,376,1600,440),Color("02132700"),Color("021327ff"),true)
	draw_rect(Rect2(0,816,1600,84),DARK)
	_wordmark()
	banner("PRIVATE ROOM",78,480,259,COOL,BLACK,27)
	text("YOU’RE INVITED",74,559,891,80,WHITE,BIG,L,5)
	var hint="Stay on the host’s Wi-Fi and keep this tab open." if app.guest_only else "Keep this tab open until the end of the match."
	text(hint,79,629,1085,33,WHITE,BODY,L,4)
	button("back",Rect2(78,701,212,108),"Back",false,true,34)
	button("edit_invite",Rect2(311,701,429,108),"Edit setup",false,true,34)
	button("connect",Rect2(796,695,725,120),"Join room",true,true,48,GOLD,true)
	text("1 player    •    Touch controls    •    Play sideways",797,857,724,27,SILVER,BOLD,M)

func options() -> void:
	if app.compact_invite():
		invitation()
		return
	var is_join=app.page=="join"
	var is_practice=app.practice>=0 and not is_join
	var title="Join a private room" if is_join else C.TITLES[app.practice] if is_practice else "Host online" if app.online else "Local party"
	bg(title,"ROOM SETUP" if not is_practice else "PRACTICE",true,565 if is_practice else 1380)
	if is_practice:
		var tint=[GOLD,COOL,HOT][app.practice]
		var view=Rect2(647,36,264,148)
		lift(view.grow(5),BLACK,8,tint,4)
		draw_texture_rect(app.thumbs[app.practice+3*app.course_choice],view,false)
		banner("%d SEC"%int(C.DURATION[app.practice]),view.position.x+6,view.end.y-9,100,tint,BLACK,17)
	if not is_join:
		text("BOT DIFFICULTY",963,60,350,18,GOLD,BOLD,M)
		_stepper("skill",956,118,364,C.DIFFICULTY[app.skill])
	lift(Rect2(65,217,716,590))
	lift(Rect2(815,217,710,590))
	if is_join:
		var entered=app.join_code.get_slice("#",1) if app.join_code.contains("#") else app.join_code
		var linked=app.browser and entered.length()==8 and entered.is_valid_hex_number(false)
		heading("Invitation loaded" if linked else "Direct invitation",105,268,COOL if linked else GOLD)
		var hint="Type the eight-character room key or paste the invitation link." if app.browser else "Paste the host’s full address and room key or a private browser link."
		if linked:hint="Your room key is filled in. Check your controls and choose Join room."
		paragraph(hint,105,328,608,26,WHITE)
		var box=Rect2(104,422,630,72)
		var toggle=not app.prefs.hide_key and not app.join_code.is_empty()
		var hot=hit("type",Rect2(104,422,463,72) if toggle else box)
		panel(box,BLACK,12,2,GOLD if hot else STROKE)
		var txt=app.join_code
		if toggle:
			button("show_invite",Rect2(574,431,149,54),"Show" if app.join_masked else "Hide",false,true,22)
		if (app.prefs.hide_key or app.join_masked) and not txt.is_empty():
			txt="Private invitation" if txt.contains("#") else "%d characters hidden"%txt.length()
		if txt.is_empty():
			txt="Room key" if app.browser else "Address:port#key"
		if txt.length()>35:
			# Keep the host prefix and edited suffix in view together.
			txt=txt.left(15)+"…"+txt.right(17)
		if int(t*2)%2==0:
			txt+="|"
		text(txt,125,457,426 if toggle else 575,24,SILVER if app.join_code.is_empty() else WHITE,BODY)
		button("paste",Rect2(106,517,237,54),"Paste invite",false,true,22)
		button("clear",Rect2(361,517,127,54),"Clear",false,true,22)
		button("keypad",Rect2(505,517,228,54),"Keypad",false,true,22)
		paragraph("Keep this tab open. Stay on the host’s network until the match ends." if app.guest_only else "Join a room on this server. Desktop guests can paste the full browser invitation in Join Room." if app.browser else "Use a LAN or reachable host address for direct play. Browser invitations include the full link.",105,636,586,22,SILVER)
	else:
		heading("Table size",103,269)
		_stepper("count",102,323,633,"%d players"%app.count,app.count>(4 if app.duo else 2),app.count<C.MAX_PLAYERS)
		stroke(Vector2(102,371),Vector2(736,371),STROKE)
		heading("Competition",103,412)
		button("ffa",Rect2(104,446,295,58),"Free for all",not app.duo,true,24,COOL)
		button("duo",Rect2(422,446,310,58),"Duos",app.duo,true,24,COOL)
		var note="Pairs share a wallet. A teammate can bet against you." if app.duo else "One fortune per executive. Everyone for themselves."
		if is_practice:note=course_goal(app.practice,app.course_choice,app.duo)
		text(note,106,545,626,22,SILVER)
		stroke(Vector2(102,585),Vector2(736,585),STROKE)
		if is_practice:
			var variant=app.course_choice
			heading("Course   /   %d of 4"%(variant+1),102,618)
			_stepper("course",102,670,630,C.course(app.practice,variant%2==1,variant>=2))
			button("practice_local",Rect2(103,728,303,51),"Local",not app.online,true,23,COOL)
			button("practice_online",Rect2(420,728,313,51),"Private online",app.online,not app.guest_only,23,COOL)
		else:
			heading("Match length",102,622)
			button("set_decision_seconds",Rect2(409,592,326,55),"Timer    /    "+decision_style(setup_clock(not app.online)),false,true,23,COOL,true)
			for k in C.ROUND_OPTIONS.size():
				var n=C.ROUND_OPTIONS[k]
				button("length"+str(n),Rect2(104+160*k,654,145,57),str(n)+" rounds",app.rounds==n,true,21,COOL)
			var estimate=match_time(app.count,app.rounds,not app.online)
			text(estimate+"    /    Up to %d Rent Duels"%app.rounds,106,742,627,22,WHITE,BOLD)
			text(length_tip(app.count,app.rounds,not app.online),106,778,627,22,SILVER)
	heading("On this screen",854,269)
	button("bindings",Rect2(1267,236,218,49),"Edit controls",false,true,21)
	var limit=app.device_limit() if is_join else mini(app.count,app.device_limit())
	_stepper("locals",853,323,630,"1 local player" if app.locals==1 else str(app.locals)+" local players",app.locals>1,app.locals<limit)
	stroke(Vector2(852,371),Vector2(1484,371),STROKE)
	for j in app.locals:
		var y=425+j*62
		banner("SEAT "+str(j+1),856,y,122,pc(j))
		if app.pointer_mode()!=Surface.KEYS:
			text("On-screen controls" if app.pointer_mode()==Surface.TOUCH else "Point and click",1000,y,473,25,WHITE,BOLD,M)
			continue
		var enabled=app.available_devices().size()>1
		knob("device%d-"%j,1024,y,-1,enabled,40)
		knob("device%d+"%j,1457,y,1,enabled,40)
		text(app.device_name(app.devices[j]),1054,y,370,22,WHITE,BOLD,M)
	if app.locals==1:
		input_style(851,492,633)
	if app.pointer_mode()==Surface.KEYS and app.locals<limit and app.locals<4:
		var free_pad=app.available_devices().any(func(id):return id>=0 and id not in app.devices)
		var can_add=app.locals<C.MAX_LOCAL and (is_join or app.locals<app.count)
		if can_add and (free_pad or app.locals==1):
			var hint="Press Menu / Start on another controller to join." if free_pad else "Connect a controller and press Menu / Start to join."
			if app.pad_blocked:hint="This page can’t access gamepads. Use the app or HTTPS."
			text(hint,859,612,609,21,COOL,BOLD,M)
	var copy="Two people can share one keyboard."
	if not is_join:
		copy+=" Empty seats fill with bots."
	if app.locals>2:
		copy="Each player uses a different input." if is_join else "Each player uses a different input. Empty seats fill with bots."
	if app.pointer_mode()==Surface.TOUCH:
		copy="Play sideways. Left thumb moves, right thumb acts."
		var hint="Press Menu / Start on a controller to play with it."
		if app.pad_blocked:hint="For gamepads, use the app or a trusted HTTPS link."
		text(hint,859,612,609,21,COOL,BOLD,M)
	elif app.pointer_mode()==Surface.MOUSE:
		copy="Point to move or pick a lane. Use left and right clicks for actions. One mouse player per screen."
	paragraph(copy,855,657,616,20,SILVER)
	var label="Join room" if is_join else "Open room" if app.online else "Choose your cast"
	button("connect",Rect2(849,714,639,68),label,true,not is_join or not app.join_code.is_empty(),27,GOLD,true)
	if not is_join and app.online:
		text("Private service    •    Invite by link or room key    •    No public matchmaking" if app.browser else "Direct UDP    •    Invite by address and private key    •    No public matchmaking",67,852,1435,21,SILVER)

# Touch players have no hover state. Keep the objective beside the
# selected course until the host chooses the room and controller setup.
static func course_goal(game: int,layout: int,duo: bool) -> String:
	match game:
		0:
			if layout>=2:
				return "Hold the ring. Dodge the swinging safe." if layout==3 else "Stay inside the moving ring to score."
			return "Score knockouts. Dodge the swinging safe." if layout==1 else "Score with hits and knockouts."
		1:
			if layout>=2:
				return "Dig up stars. Blast locks. Most gold wins." if layout==3 else "Mine stars by hand for gold. Most gold wins."
			if layout==1:return "Blast locks or follow the green gate."
			return "Either partner can claim the gem for the team." if duo else "Dig through the softest rock. Reach the gem first."
		_:
			if duo:return ("Hit gold gates." if layout>=2 else "Lead the race.")+" Swap jobs halfway."
			if layout>=2:return "Hit gold gates. Avoid the vans." if layout==3 else "Hit the most gold gates. Laps break ties."
			return "Dodge cash vans. Lead when time runs out." if layout==1 else "Drive the furthest. Your gun fires automatically."

func arcade() -> void:
	bg("Practice","ARCADE")
	button("challenges",Rect2(1016,113,511,66),"Solo challenges    /    %d of 12"%app.practice_book.total(),false,true,25,GOLD,true)
	var names=["Rooftop brawl","First-person mining","Armored getaway"]
	var actions=["Learn shoves and counters","Learn digging and blasts","Learn both seats"]
	var active=hover if use_mouse else focus
	for i in 3:
		var x=64+i*498
		var key="course"+str(i)
		var variant=int(active[-1]) if active.begins_with(key) else 0
		var accent=[GOLD,COOL,HOT][i]
		var highlighted=active=="game"+str(i) or active.begins_with(key)
		hit("game"+str(i),Rect2(x,211,472,394))
		lift(Rect2(x,211,472,568),TILE if highlighted else NAVY,19,accent if highlighted else STROKE)
		draw_texture_rect(app.thumbs[i+variant*3],Rect2(x+8,220,456,256),false)
		fade(Rect2(x+8,364,456,112),Color("06162700"),Color("061627d5"),true)
		banner(names[i].to_upper(),x+23,457,256,accent)
		text(C.TITLES[i].to_upper(),x+23,511,426,51,WHITE,BIG)
		var tip=C.OBJECTIVES[i] if variant>1 else C.LESSONS[i]
		if variant%2:tip=C.TWIST_TIPS[i] if variant==1 else ["Hold the gold ring. Dodge the safe.","Dig for stars. Blast through locked gates.","Hit gold gates. Watch for oncoming vans."][i]
		paragraph(tip,x+24,556,423,22,SILVER)
		for n in 4:
			var box=Rect2(x+20+221*(n%2),613+58*(n/2),211,47)
			button(key+str(n),box,C.course(i,n%2==1,n>=2),highlighted and variant==n,true,20,accent)
		var finished=app.practice_book.drills[i]
		if finished>0:actions[i]="Drills complete    /    Replay" if finished==3 else "Resume drills    /    %d of 3 complete"%finished
		button("drill"+str(i),Rect2(x+20,727,432,43),actions[i],false,true,20,accent,true)
	text("Play a course with friends or learn the moves in three solo drills.",66,841,920,24,WHITE,BODY)
	button("learn",Rect2(1045,813,481,55),"Try a guided Rent Duel",true,true,22,GOLD,true)

func accessibility() -> void:
	bg("Accessibility","PREFERENCES")
	lift(Rect2(63,202,1469,597))
	var fixed=app.page in ["lobby","match"] and app.room.mode!="couch"
	var timer_tip="Rolls, property choices, bids and bets. No limit is local only."
	if fixed:timer_tip="The host can change this in Room Rules before the match."
	elif app.page=="match":timer_tip="Changes apply to the next decision. No limit pauses choices now."
	var rows=[
		["contrast","High contrast","Darker panels, brighter text and clearer button outlines."],
		["large","Larger small print","Enlarge small labels wherever space allows."],
		["dig_toggle","Tap to dig","In Gem Rush, press once to dig continuously. Press again to stop."],
		["decision_seconds","Decision timer",timer_tip]
	]
	for k in rows.size():
		var row=rows[k]
		var y=251+k*143
		if k>0:stroke(Vector2(104,y-41),Vector2(1490,y-41),STROKE)
		text(row[1],112,y,866,33,WHITE,BOLD)
		text(row[2],112,y+50,907,24,SILVER)
		var enabled=app.prefs[row[0]]
		var label=decision_style() if k==3 else ("On" if enabled else "Off")
		if k==3 and fixed:label=decision_style(app.room.lobby.get("clock",C.DECISION_SECONDS))
		button("set_"+row[0],Rect2(1062,y-11,420,71),label,false,k!=3 or not fixed,28)
	text("You can also change reduced motion and captions in Settings, or remap your controls under Keys & pads.",70,842,1456,23,SILVER)

func settings() -> void:
	bg("Settings","PREFERENCES")
	button("access",Rect2(779,48,269,52),"Accessibility",false,true,22)
	button("bindings",Rect2(1079,48,253,52),"Keys & pads",false,true,22)
	lift(Rect2(63,202,1470,598))
	for k in 10:
		var x=106+(k%2)*738
		var y=231+(k/2)*106
		var key=["music","fx","voice","subtitles","motion","low","hide_key","fullscreen","auto_roll","reactions"][k]
		heading(["Music","Sound effects","Announcer","Announcer captions","Reduced motion","Graphics","Streamer mode","Display","Auto roll on this device","Player reactions"][k],x,y)
		if k<3:
			_stepper(key,x,y+46,602,str(app.prefs[key])+"%",app.prefs[key]>0,app.prefs[key]<100)
			valuebar(Rect2(x,y+78,602,6),app.prefs[key]*0.01,COOL)
		else:
			var value="On" if app.prefs[key] else "Off"
			if key=="low":
				value="Performance   /   Adaptive 3D" if app.budget.scaled else "Performance" if app.prefs.low else "Quality"
			elif key=="fullscreen":
				if app.tablet:
					text("Landscape    /    iPad",x,y+48,597,25,WHITE,BOLD)
					continue
				value="Fullscreen" if app.prefs.fullscreen else "Windowed"
			button("set_"+key,Rect2(x,y+21,604,54),value,false,true,24)
	text("Auto roll waits one second. It always stops for a building permit, purchase, challenge or bet.",108,757,1376,21,SILVER)
	var detail="Performance mode reduces shadows and detail."
	if app.browser:detail="Performance adjusts 3D detail on slow devices. Quality keeps full resolution."
	text("Streamer mode hides room invitations. "+detail,69,844,1400,22,SILVER)

func guide() -> void:
	bg("How to play","FIELD GUIDE")
	var page=app.guide_page
	if app.modal=="":
		button("learn",Rect2(1035,125,486,60),"Try a guided Rent Duel",true,true,24,GOLD,true)
	var rows=[
		[["Buy the block","Buy lots and add floors when you visit. In rounds %s, invest before rolling. Use the arrows or tap a + lot, then confirm. Own all three lots for double rent."%", ".join(C.PERMIT_ROUNDS)],
		["Fight the rent","Pay or fight. Win to skip rent. Lose and pay double. Ties cost normal rent. One duel per round, then the finale settles claims. The city can lend you a lot for a duel."],
		["Win the city","Everyone plays the round finale. The district with the most floors hosts it. Finish with the most cash plus property and floors, minus debt. You stay in even if you run out of cash."]],
		[["Cut or rig","Send a temp to defend your rent and collect a cut of losing bets, at least %d chips. Or play with a perk instead. Pass on a lot to auction it when offered. A sale earns you %d%%."%[C.HOST_GUARANTEE,C.SALE_LISTING]],
		["Back a winner","Minimum %d chips, limit %d%% of cash. With a temp and 3+ seats, pick either side. When everyone backs their own side, a side staking 30 takes up to 30 from each rival before fees."%[C.MIN_STAKE,C.MAX_STAKE_PCT]],
		["Share a wallet","Duos split one betting limit. Spectating partners can bet against their teammate with a separate %d chips. If short, you may borrow %d and repay %d from future income."%[C.BETRAYAL_BUDGET,C.LOAN,B.debt_due()]]],
		[[C.TITLES[0],"Shove rivals off the roof. Counter as a gold arc appears. In Market Share, only time inside the moving ring scores. Dodge the swinging safe."],
		[C.TITLES[1],"Dig low numbers, dodge red lanes and blast locked doors. Be first to the gem. In Pay Dirt, dig stars for extra gold. Blasting loses the bonus."],
		[C.TITLES[2],"Steer through gates or turbo through crates. Your gunner aims and fires. Jobs switch automatically halfway. Solo guns fire on their own."]],
		[["Your seat","K1     "+app.device_name(-2)+"\nK2     "+app.device_name(-1)+"\nPad    Stick / "+app.pad.buttons()+"\nChange keys or swap gamepad buttons in Settings."],
		["Make a choice","Use directions and confirm with the first action. When betting, choose left or right, adjust the stake up or down, then lock. The second action passes."],
		["Shortcuts","Tab   Check standings\n[  ]   Inspect properties\nF8 or Y   Mark a highlight\nEsc or Start   Open the menu\nF11   Toggle fullscreen\nOnline clocks keep running."]]
	]
	if app.pointer_mode()!=Surface.KEYS:
		var touch=app.pointer_mode()==Surface.TOUCH
		rows[3]=[
			["Your seat","Use the left stick to move or aim. Tap the right buttons for actions. In Gem Rush, tap a lane or a rock face." if touch else "Point to move, steer or aim. Left click for the main action, right click for the other. Point at a rock to pick a lane."],
			["Make a choice","Select a lot to inspect it. Use the arrows to pick a winner and adjust the stake before you lock in. You can always pass."],
			["Controls","Select Mark during a game to save a highlight. Open the pause menu to switch controls. Online clocks keep running."]]
	for k in 3:
		var x=65+497*k
		lift(Rect2(x,215,467,493))
		_guide_art(page,k,x)
		text(rows[page][k][0].to_upper(),x+30,405,408,44,WHITE,BIG)
		paragraph(rows[page][k][1],x+30,464,407,23,SILVER)
	if page>0:button("prev",Rect2(68,763,212,58),"Previous")
	for k in app.CHAPTERS.size():
		button("chapter"+str(k),Rect2(332+229*k,762,213,58),app.CHAPTERS[k],k==page,true,22,COOL)
	button("next",Rect2(1280,756,241,66),"Done" if page==app.CHAPTERS.size()-1 else "Next",true,true,25,GOLD,true)

func _guide_art(page: int,k: int,x: float) -> void:
	var center=Vector2(x+233,303)
	var col=[GOLD,COOL,HOT][k]
	var area=Rect2(x+11,226,445,147)
	if page==2:
		var tex=app.thumbs[k]
		var dim=tex.get_size()
		var crop=dim.x*area.size.y/area.size.x
		draw_texture_rect_region(tex,area,Rect2(0,(dim.y-crop)*0.5,dim.x,crop))
		fade(area,Color("06162700"),Color("0616279c"),true)
		banner(["SHOVE  /  COUNTER","DIG  /  BLAST","TURBO  /  PULSE"][k],x+27,348,197,col,BLACK,17)
		return
	panel(area,col.darkened(0.82),11)
	if page==0:
		if k==0:
			die(center+Vector2(-100,0),5,71,WHITE,BLACK,-0.16)
			chevron(center,1,GOLD,13,5)
			icon("tower",center+Vector2(96,0),47,col)
		elif k==1:
			avatar(0,0,center-Vector2(99,0),51)
			text("VS",center.x-40,center.y,80,48,GOLD,BIG,M,5)
			avatar(1,1,center+Vector2(99,0),51)
		else:
			for j in [0,2,1]:
				var pt=center+Vector2((j-1)*83,12)
				avatar(j+1,j+1,pt,46 if j==1 else 37)
			icon("crown",center+Vector2(0,-47),20,GOLD)
	elif page==1:
		if k==0:
			icon("tower",center-Vector2(104,0),42,col)
			chevron(center,1,GOLD,13,5)
			coin(center+Vector2(104,0),42)
		elif k==1:
			for j in 3:
				var point=center+Vector2((j-1)*92,0)
				for v in [2,4,3][j]:
					coin(point+Vector2(0,21-v*14),30)
		else:
			avatar(0,0,center-Vector2(98,0),48)
			avatar(4,4,center+Vector2(98,0),48)
			coin(center,30)
	else:
		if k==0:
			icon("gamepad",center,56,col)
		elif k==1:
			for j in 3:
				keycap(app.pad.label(-2,[app.Pad.L,app.Pad.D,app.Pad.R][j]),x+111+j*84,329,74,44)
			keycap(app.pad.label(-2,app.Pad.U),x+195,274,74,44)
		else:
			keycap("F8",x+108,303,110,56,col)
			text("/",x+220,302,28,29,SILVER,BOLD,M)
			keycap("Y",x+250,303,110,56,col)

func saved_matches() -> void:
	bg("Saved games","LOCAL MATCHES")
	var tip="Choose a match to open it paused." if not app.saves.slots.is_empty() else "No readable matches on this device."
	text(tip,530,149,792,25,SILVER,BOLD)
	for k in 2:
		var id=app.saves.SLOTS[k]
		var slot=app.saves.slots.get(id,{})
		var x=70+746*k
		var accent=COOL if k==0 else GOLD
		lift(Rect2(x,234,705,462),NAVY,20,accent)
		banner("AUTOMATIC" if k==0 else "MANUAL SAVE",x+36,287,229,accent)
		if slot.is_empty() and app.saves.damage.has(id):
			text("Save unavailable",x+36,396,629,39,WHITE,BOLD)
			paragraph("This file is damaged or from another version. No backup could be opened. You can keep it, delete it or start a new match.",x+36,458,601,25,SILVER)
			button("delete_"+id,Rect2(x+35,587,321,68),"Delete file",false,true,22)
			continue
		if slot.is_empty():
			text("No match here",x+36,396,629,39,WHITE,BOLD)
			var hint="Starting a new local board match fills this slot." if k==0 else "Choose Save a copy from the pause menu. This slot stays until you replace or delete it."
			paragraph(hint,x+36,465,603,26,SILVER)
			continue
		text(slot.when.left(16),x+270,286,397,21,SILVER,BOLD,R)
		text("ROUND  %d  /  %d"%[slot.round,slot.rounds],x+35,366,622,65,WHITE,BIG)
		var phase=C.TITLES[slot.game] if slot.game>=0 else "City board"
		text(phase+"    /    "+("Duos" if slot.duo else "Free-for-all"),x+39,430,612,28,accent,BOLD)
		var players="%d local   +   %d CPU    /    %s"%[slot.locals,slot.count-slot.locals,C.DIFFICULTY[slot.skill]]
		text(players,x+39,483,612,25,WHITE,BOLD)
		if app.device_limit()<slot.locals:
			text("Connect %d more or let bots fill in."%(slot.locals-app.device_limit()),x+39,540,622,21,GOLD,BOLD)
		elif app.saves.damage.has(id):
			text("One copy failed. This one passed checks.",x+39,540,622,21,GOLD,BOLD)
		button("read_"+id,Rect2(x+35,587,413,68),"Open match",true,true,24,accent,true)
		button("delete_"+id,Rect2(x+470,587,198,68),"Delete",false,true,22)
	paragraph("New local matches replace the automatic save. Your board, wallets and controls carry over. Highlights start fresh and resumed games are excluded from playtest reports.",105,756,1390,23,SILVER,BODY,M)

func save_confirm() -> void:
	draw_rect(ALL,Color("021021ce"))
	lift(Rect2(370,221,860,459))
	var action=app.save_target
	var title="Open manual save?"
	var body="Resuming this copy will replace the current automatic save. The manual copy stays available."
	var yes="Open match"
	if action in ["new_match","quick"]:
		title="Start a quick match?" if action=="quick" else "Start a new match?"
		var existing=app.saves.slots.auto
		body="Starting will replace your automatic save from round %d of %d. Your manual save stays available."%[existing.round,existing.rounds]
		yes="Start match"
	elif action=="manual_write":
		var slot=app.saves.slots.get("manual",{})
		title="Save this match?" if slot.is_empty() else "Replace manual save?"
		body="Keep this position on this device, even if you start a new game." if slot.is_empty() else "This replaces your manual copy from %s, round %d of %d."%[slot.when.left(16),slot.round,slot.rounds]
		yes="Save a copy" if slot.is_empty() else "Replace"
	elif action.begins_with("delete_"):
		title="Delete saved match?"
		body="The "+("manual" if action=="delete_manual" else "automatic")+" save will be permanently removed from this device."
		yes="Delete"
	text(title.to_upper(),417,307,766,59,WHITE,BIG,M)
	paragraph(body,455,390,690,26,SILVER,BODY,M)
	button("resume",Rect2(437,541,349,70),"Cancel",true)
	button("save_approve",Rect2(812,541,349,70),yes)

func key_setup() -> void:
	var input=app.editing
	var waiting=not app.listen_key.is_empty()
	buttons_alive=not waiting
	bg("Keys & pads","INPUT SETTINGS",false)
	button("test_pad",Rect2(829,48,330,56),"Test controller",true,true,23,COOL)
	button("restore_keys",Rect2(1183,48,342,56),"Restore defaults",false,true,23)
	lift(Rect2(63,207,870,531))
	lift(Rect2(965,207,563,531))
	for bank in 2:
		text("KEYBOARD "+str(bank+1),325+292*bank,253,276,21,COOL,BOLD,M)
		for k in 6:
			var y=288+k*72
			if bank==0:
				text(input.ACTIONS[k],104,y+26,208,25,WHITE,BOLD)
			var id="map%d%d"%[bank,k]
			button(id,Rect2(326+292*bank,y,272,52),input.label(bank-2,k),false,true,25)
	heading("Gamepads",1012,255,COOL)
	text("Button order",1012,306,454,26,WHITE,BOLD)
	button("pad_sides",Rect2(1012,327,467,54),input.buttons(),false,true,25)
	text("Primary action first. Applies to every pad.",1012,409,460,21,SILVER,BODY)
	stroke(Vector2(1012,435),Vector2(1480,435),STROKE)
	text("Stick dead zone",1012,477,443,26,WHITE,BOLD)
	_stepper("zone",1011,533,469,"%d%%"%input.deadzone,input.deadzone>input.ZONES.front(),input.deadzone<input.ZONES.back())
	text("Raise it to reduce drift.",1012,583,460,21,SILVER,BODY)
	stroke(Vector2(1012,608),Vector2(1480,608),STROKE)
	if OS.has_feature("web"):
		var note_web="Gamepads need the app or HTTPS here." if app.pad_blocked else "Press a button to wake your controller."
		text(note_web,1012,674,460,22,SILVER,BODY)
	else:
		button("pad_vibe",Rect2(1012,631,467,54),"Vibration    /    "+input.VIBRATION[input.vibration],false,true,25)
		text("During play on supported controllers.",1012,714,460,21,SILVER,BODY)
	var note="Pick a key to change it. Reusing one on the same keyboard swaps the two actions."
	if app.page=="match" and app.room.mode!="couch":note="Online play continues while you edit. Save once to apply changes to this device."
	paragraph(note,67,796,827,22,SILVER)
	button("cancel",Rect2(965,783,225,68),"Cancel")
	button("save_keys",Rect2(1213,783,315,68),"Save controls",true,true,25,GOLD,true)
	if waiting:
		buttons_alive=true
		draw_rect(ALL,Color("011323d7"))
		lift(Rect2(393,241,814,428),NAVY,24,STROKE)
		text("PRESS A KEY",424,332,752,66,WHITE,BIG,M)
		var title="Keyboard %d     /     %s"%[1+int(app.listen_key[3]),input.ACTIONS[int(app.listen_key[4])]]
		text(title,435,410,730,29,COOL,BOLD,M)
		var help="Use one key. Esc cancels." if app.binding_tip=="" else app.binding_tip
		text(help,447,486,706,23,HOT if app.binding_tip!="" else SILVER,BODY,M)
		button("cancel",Rect2(628,552,345,61),"Cancel",false,true,25)

func invite_entry() -> void:
	var pad=app.keypad
	var hidden=app.prefs.hide_key
	draw_rect(ALL,Color("03101eea"))
	lift(Rect2(245,52,1110,792),NAVY,24,STROKE)
	banner("PRIVATE ROOM",290,103,206,COOL)
	text("ROOM KEY" if pad.browser else "ENTER INVITATION",288,166,745,55,WHITE,BIG)
	button("cancel",Rect2(1112,93,183,52),"Cancel",false,true,22)
	panel(Rect2(297,219,1004,71),BLACK,13,2,GOLD if pad.ready() else STROKE)
	text(pad.preview(hidden),317,254,967,32,SILVER if pad.draft.is_empty() else WHITE,BOLD,M)
	text(pad.hint(),297,326,1004,24,COOL if pad.ready() else SILVER,BOLD,M)
	for k in pad.DIGITS.length():
		var ch=pad.DIGITS[k]
		var x=297+151*(k%4)
		var y=373+86*(k/4)
		button("key_"+ch,Rect2(x,y,132,66),ch,false,true,32)
	var r=912
	if not pad.browser:
		for j in 3:
			var ch=[".",":","#"][j]
			button("key_"+ch,Rect2(r+j*134,373,121,66),ch,ch=="#",true,31,COOL)
		var scheme="Direct LAN" if pad.scheme()=="" else pad.scheme().trim_suffix("://").to_upper()
		button("key_scheme",Rect2(r,459,389,66),"Type    /    "+scheme,false,true,22,COOL,true)
	else:
		icon("join",Vector2(r+191,444),43,COOL)
		text("0–9   /   A–F",r,506,389,22,COOL,BOLD,M)
	button("key_delete",Rect2(r,545,220,66),"X   Delete",false,true,22)
	button("key_clear",Rect2(r+238,545,151,66),"Clear",false,true,22)
	button("use_invite",Rect2(r,631,389,66),"Use invite    /    Start",true,pad.ready(),24,GOLD,true)
	var tip="On-screen button presses are visible. Use Paste invite while streaming." if hidden else "Select a character to enter it. Cancel keeps your previous invitation."
	text(tip,297,770,1004,22,GOLD if hidden else SILVER,BODY,M)
