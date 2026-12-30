extends "res://ui/surface.gd"
## Read the actual device and mapping. A player can change either between
## two attempts, or turn on tap-to-dig while paused inside the drill.
const Coach=preload("res://core/drill.gd")
const SKILLS=[
	["Land a shove","Counter a shove","Get a knockout"],
	["Find the easy rock","Break a lock","Collect a star"],
	["Smash a crate","Pulse a rival","Take the gun"]
]
const CLEARED=[
	["Shove landed","Shove reflected","Knockout!"],
	["One-hit break","Lock broken","Star collected"],
	["Crate smashed","Rival stunned","Shot landed"]
]

func _coaching(game: int,part: int) -> Array:
	var input=app.pointer_mode()
	var steer=input_name(0,6)
	var a=input_name(0,Pad.A)
	var b=input_name(0,Pad.B)
	if input==Surface.TOUCH:
		steer="Lane" if game==1 else "Stick"
		a="A"
		b="B"
	if input==Surface.MOUSE:steer="Point"
	var first="Tap" if app.prefs.dig_toggle else "Hold"
	var key=steer+"    +    "+a
	var tool="Move, then shove"
	var tip=""
	var cue=""
	match game*Coach.COUNT+part:
		0:
			tip="You’re P1, on the left. Move right toward Vix. When you’re close, shove in her direction."
			cue="Move right. Shove when close."
		1:
			key=b
			tool="Counter"
			tip="Vix will attack. Stay still. Counter the moment you see the gold arc in front of her."
			cue="Wait for Vix’s gold arc."
		2:
			tip="Get close and shove Vix over the right edge. Stop moving before you go over too."
			cue="Send Vix off the right edge."
		3:
			tool="Left lane, then dig"
			tip="Each number is a hit count. Pick the left track, then "+first.to_lower()+" Dig to clear it in one hit."
			cue="Go left. "+first+" Dig."
		4:
			key=steer+"    +    "+b
			tool="Left lane, then blast"
			tip="The middle is open. Move left instead. Blast the red lock before the gate changes."
			cue="Go left. Blast the red lock."
		5:
			tool="Right lane, then dig"
			tip="Dodge the center cave-in. "+first+" Dig at the gold star on the right. Blasting forfeits the bonus."
			cue="Go right. "+first+" Dig for gold."
		6:
			tool="Drive and turbo"
			tip="You’re driving the red car. Aim right and hit Turbo to smash the crate without slowing down."
			cue="Steer right and hit Turbo."
		7:
			key=steer+"    +    "+b
			tool="Chase, then pulse"
			tip="Drive right to catch up. Pulse as you reach the other car. The wave only hits at close range."
			cue="Drive right. Get close to pulse."
		8:
			tool="Aim and fire"
			tip="Halfway through a team race you switch seats. Your partner drives now. Aim right and hold Fire to stun the other car."
			cue="Aim right and hold Fire."
	return [key,tool,tip,cue]

func drill_card(s: Dictionary) -> void:
	var d=s.drill
	var mode=s.practice
	var tint=[GOLD,COOL,HOT][mode]
	var done=d.state=="done"
	var win=d.state in ["pass","done"]
	var missed=d.state=="miss"
	var n=mini(d.earned,Coach.COUNT-1)
	var words=_coaching(mode,n)
	var label=CLEARED[mode][d.part] if win else SKILLS[mode][n]
	var tag="SET COMPLETE" if done else "DRILL %d OF %d"%[n+1,Coach.COUNT]
	fade(Rect2(0,0,1600,338),Color("031228f5"),Color("03122800"),true)
	fade(Rect2(0,491,1600,409),Color("03122800"),Color("031228f9"),true)
	banner(tag,60,58,213,COOL if done else tint,BLACK,20)
	text(C.TITLES[mode].to_upper(),302,56,560,25,WHITE,BOLD,L,3)
	for k in Coach.COUNT:
		var box=Rect2(1038+k*94,47,85,17)
		panel(box,COOL if k<d.earned else tint if k==n else TILE,7,2,WHITE if k==n and not done else BLACK)
	button("drill_back",Rect2(1326,27,182,57),"Practice",false,true,22)
	menu_icon(1527,26)
	text(label.to_upper(),58,144,1470,83,COOL if win else WHITE,BIG,L,6)
	var intro="CLEARED    /    "+str(d.earned)+" OF "+str(Coach.COUNT) if win else "TRY AGAIN" if missed else "SOLO DRILL"
	var info=d.reason if missed else "Next    /    "+SKILLS[mode][n] if win and not done else intro
	if done:info="All three drills cleared"
	lift(Rect2(59,683,1482,199),NAVY,22,COOL if win else HOT if missed else STROKE)
	text(info,88,714,941,26,HOT if missed else COOL if win else tint,BOLD)
	if done:
		paragraph("Ready for a full round? Play the standard course with bots or try the drills again.",89,769,862,28,WHITE)
		button("drill_play",Rect2(1040,704,466,77),"Play "+C.TITLES[mode],true,true,26,GOLD,true)
		button("drill_again",Rect2(1040,793,466,64),"Repeat drills",false,true,22)
	else:
		paragraph(words[2],88,753,921,26,WHITE)
		var span=clampf(BOLD.get_string_size(words[0],L,-1,23).x+46,84,511)
		keycap(words[0],88,838,span,42)
		text(words[1],span+111,837,506,25,tint,BOLD)
		if d.state=="pass":
			button("drill_go",Rect2(1062,704,444,78),"Next drill",true,true,27,GOLD,true)
			button("drill_retry",Rect2(1062,798,444,56),"Repeat that move",false,true,22)
		else:
			button("drill_go",Rect2(1062,716,444,86),"Retry" if missed else "Try it",true,true,29,GOLD,true)
			if d.state=="intro" and d.part>0:
				button("drill_again",Rect2(1062,814,444,48),"Start at drill 1",false,true,21)
				return
			text("Watch for the attack" if mode==0 and n==1 else "Starts on your first move",1064,836,440,21,SILVER,BOLD,M)

func coach_strip(s: Dictionary) -> void:
	var d=s.drill
	var game=s.practice
	var move=_coaching(game,d.part)
	var ink=[GOLD,COOL,HOT][game]
	var hint=move[3]
	var cue=move[0]
	var f=s.arena.actors[0]
	var progress=-1.0
	if d.release:
		hint="Release the button to start."
		cue="READY"
	elif d.state in ["hit","replay"]:
		ink=COOL if d.state=="hit" else HOT
		hint=CLEARED[game][d.part] if d.state=="hit" else "Try that again"
		cue="YES!" if d.state=="hit" else "RESET"
	elif game==0:
		var rival=s.arena.actors[1]
		if d.part==1:
			progress=clampf(s.arena.t/Coach.CHARGE,0,1)
			if rival.charge>0:
				hint="Counter now!"
				ink=COOL
		elif f.p.distance_to(rival.p)<Coach.Roof.ATTACK_RANGE:
			hint="Shove now!"
			ink=COOL
	elif game==1:
		if d.part==1 and f.lane==0:hint="Blast now!"
		elif d.part!=1 and f.lane==(0 if d.part==0 else 2):hint="Tap Dig once." if app.prefs.dig_toggle else "Hold Dig."
	elif game==2 and d.part==1:
		var cars=s.arena.cars
		if cars[0].p.distance_to(cars[1].p)<Coach.Ride.PULSE_RADIUS:
			hint="Pulse now!"
			ink=COOL
	panel(Rect2(18,14,1474,64),NAVY,14,2,ink)
	banner("DRILL   %d / %d"%[d.part+1,Coach.COUNT],36,45,187,ink,BLACK,20)
	text(hint,250,43,705,30,WHITE,BOLD)
	var w=clampf(BOLD.get_string_size(cue,L,-1,22).x+48,85,457)
	keycap(cue,1464-w,45,w,39)
	if progress>=0:valuebar(Rect2(249,68,689,6),progress,ink)
