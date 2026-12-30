extends "res://ui/contest.gd"
## Local-only challenges. Keep the targets, marks and personal best
## separate from the underlying sport's team and match rankings.
const Solo=preload("res://core/trial.gd")
const FOIL=[SILVER,Color("f5985f"),Color("bbdef3"),GOLD]
const INLAY=[STROKE,Color("6d3017"),Color("244468"),Color("703708")]

func _medal(pos: Vector2,r: float,n: int,earned: bool=true) -> void:
	var face=FOIL[n] if earned else TOP
	var ink=INLAY[n] if earned else BLACK
	var rim=face.lightened(0.45) if earned else STROKE
	var flag=[HOT,COOL,Color("428cfc")][maxi(0,n-1)] if earned else STROKE
	for d in [-1,1]:
		var tip=Vector2(d*0.67,1.52)
		var points=PackedVector2Array()
		for v in [Vector2(d*0.26,0.3),Vector2(d,1.55),tip-Vector2(d*0.06,0.24),Vector2(d*0.34,1.74),Vector2(-d*0.28,0.3)]:
			points.append(pos+v*r)
		draw_colored_polygon(points,flag.darkened(0.16 if d==-1 else 0.03))
		stroke(pos+Vector2(0.33*d,0.77)*r,pos+Vector2(0.59*d,1.31)*r,flag.lightened(0.34),maxf(1,r/10))
	draw_circle(pos+Vector2(0,r*0.12),r*1.08,BLACK,true,-1,true)
	draw_circle(pos+Vector2(0,r*0.08),r,ink,true,-1,true)
	draw_circle(pos,r,face,true,-1,true)
	draw_arc(pos,r*0.93,-PI,-0.3,32,rim,r*0.1,true)
	draw_circle(pos,r*0.78,ink,true,-1,true)
	draw_arc(pos,r*0.74,0.2,PI,24,face.lightened(0.28),r*0.055,true)
	var star=PackedVector2Array()
	for i in 10:
		star.append(pos+Vector2.UP.rotated(i*TAU/10.0)*r*(0.64 if i%2==0 else 0.31))
	draw_colored_polygon(star,face)
	for i in 5:
		draw_colored_polygon(PackedVector2Array([pos,star[i*2],star[i*2+1]]),rim)
	if r>32 and earned:
		sparkle(pos+Vector2(0.64,-0.69)*r,r*0.25,WHITE)

func _goal(k: int,grade: int) -> String:
	var target=Solo.score_text(k,C.TRIAL_TARGETS[k][grade-1])
	if k==4 and grade==3:return "≤ "+target
	return target

func _goals(k: int,score: int,box: Rect2) -> void:
	var grade=Solo.medal(k,score)
	var width=(box.size.x-24)/3
	for i in 3:
		var n=i+1
		var qualified=grade>=n
		var rect=Rect2(box.position.x+i*(width+12),box.position.y,width,box.size.y)
		var tint=FOIL[n]
		panel(rect,TILE if qualified else BLACK,15,3 if qualified else 2,tint if qualified else STROKE)
		var center=rect.get_center().x
		_medal(Vector2(center,rect.position.y+38),25,n,qualified)
		text(Solo.RANKS[n].to_upper(),center-width/2+8,rect.position.y+98,width-16,19,tint,BOLD,M)
		text(_goal(k,n),center-width/2+8,rect.position.y+136,width-16,36,WHITE,BIG,M)

func _stamp(k: int,score: int) -> String:
	if score<0:return "No score"
	if k==4 and score>=Solo.GEM:return Solo.score_text(k,score)
	if k==3:return Solo.score_text(k,score)
	var word=Solo.UNITS[k].to_lower()
	if score==1 and word.ends_with("s"):word=word.left(-1)
	return Solo.score_text(k,score)+" "+word

func challenges() -> void:
	bg("Solo challenges","PRACTICE")
	var record=app.practice_book
	var k=app.trial_choice
	var game=k/4
	var tone=[GOLD,COOL,HOT][game]
	text("%d OF %d MEDALS"%[record.total(),Solo.COUNT],752,148,246,23,WHITE,BOLD,R)
	for n in 3:
		var left=1040+n*168
		_medal(Vector2(left,141),19,n+1)
		text(str(record.total(n+1)),left+32,146,93,31,FOIL[n+1],BOLD)
	for j in 3:
		button("trial_tab"+str(j),Rect2(64+j*266,212,254,62),C.TITLES[j],j==game,true,22,tone)
	for i in 4:
		var slot=game*4+i
		var y=294+131*i
		var row=Rect2(64,y,786,117)
		var active=hit("trial_slot"+str(i),row)
		var best=record.scores[slot]
		var grade=Solo.medal(slot,best)
		lift(row,TOP if slot==k else TILE if active else NAVY,17,WHITE if active else tone if slot==k else STROKE,5)
		if slot==k:panel(Rect2(72,y+14,7,89),tone,3)
		draw_texture_rect(app.thumbs[game+i*3],Rect2(90,y+11,169,95),false)
		text(Solo.TITLES[slot].to_upper(),282,y+38,389,42,WHITE,BIG)
		text(Solo.course(slot),284,y+82,409,24,tone if slot==k else SILVER,BOLD)
		if grade>0:
			_medal(Vector2(772,y+49),29,grade)
		else:
			text("Tried" if best>=0 else "New",703,y+56,124,21,SILVER,BOLD,M)
	if record.failed or record.damaged:
		text(record.note(),66,848,794,22,HOT,BOLD)
	else:
		text(record.note(),66,848,794,22,SILVER)
	var score=record.scores[k]
	var badge=Solo.medal(k,score)
	lift(Rect2(880,212,647,655),NAVY,22,STROKE)
	banner("CHALLENGE %02d"%[k+1],911,255,211,tone)
	var bot_count=C.TRIAL_SEATS[k]-1
	var rivals="%d bots"%bot_count if bot_count>1 else "1 bot"
	text(C.DIFFICULTY[C.NORMAL]+"    /    "+rivals+"    /    %d s"%int(C.DURATION[game]),1139,254,356,21,SILVER,BOLD,R)
	text(Solo.TITLES[k].to_upper(),909,328,580,61,WHITE,BIG)
	paragraph(Solo.GOALS[k],913,401,575,26,WHITE,BODY)
	text(Solo.UNITS[k].to_upper(),913,510,262,23,tone,BOLD)
	text("Best    /    "+_stamp(k,score),1145,510,346,21,FOIL[badge],BOLD,R)
	_goals(k,score,Rect2(911,543,584,169))
	button("trial_start",Rect2(911,746,584,83),"Start challenge" if score<0 else "Play again" if k==5 and badge==3 else "Try for a new best",true,true,30,GOLD,true)

func _trial_brief(s: Dictionary) -> void:
	var k=app.trial.id
	var tone=[GOLD,COOL,HOT][s.practice]
	fade(Rect2(0,0,1600,455),Color("031327f5"),Color("05122200"),true)
	fade(Rect2(0,338,1600,562),Color("05122100"),Color("031328f7"),true)
	banner("CHALLENGE %02d"%(k+1),53,60,229,tone)
	text(C.TITLES[s.practice]+"    /    "+Solo.course(k),314,57,592,24,WHITE,BOLD,L,4)
	text(Solo.TITLES[k].to_upper(),52,145,1236,91,WHITE,BIG,L,7)
	text(Solo.GOALS[k],55,235,1483,32,WHITE,BOLD,L,4)
	var start="Start now" if app.pointer_mode()!=Surface.KEYS else "Start    /    "+input_name(0,Pad.A)
	button("practice_ready",Rect2(951,30,351,62),start,true,app.room.practice_skip(),25,GOLD,true)
	clock_arc(Vector2(1402,74),s,45)
	menu_icon()
	var best=app.practice_book.scores[k]
	_brief_controls(s,0,67,616,588)
	text(Solo.UNITS[k].to_upper(),694,583,358,26,WHITE,BOLD,L,4)
	text("Best    /    "+_stamp(k,best),1012,583,516,24,tone,BOLD,R,4)
	_goals(k,best,Rect2(691,618,838,169))
	text(Solo.TIPS[k],62,840,1478,25,WHITE,BOLD,M,4)

func _ident(s: Dictionary,tag: String) -> void:
	var k=app.trial.id
	if k<0 or app.modal=="reel" or (app.message_time>0 and app.modal=="" and not app.message.is_empty()):
		super._ident(s,tag)
		return
	var run=app.trial
	var tier=run.grade()
	var goal=mini(3,tier+1)
	var target=C.TRIAL_TARGETS[k][goal-1]
	var ratio=clampf(float(run.value)/target,0.0,1.0)
	# Reaching the gem awards silver. Gold compares the finish time.
	var what=Solo.UNITS[k]
	var score=Solo.score_text(k,run.value)
	if k==4 and tier>=2:what="Gem"
	lift(Rect2(18,12,355,71),NAVY,13,FOIL[goal],4)
	var prompt="Gold earned" if tier==3 else Solo.RANKS[goal]+"    /    "+_goal(k,goal)
	text(what+"    "+score,33,29,209,22,WHITE,BOLD)
	text(prompt,33,53,209,20,FOIL[goal],BOLD)
	valuebar(Rect2(33,69,200,6),ratio,FOIL[goal])
	if s.phase=="live" and app.pointer_mode()!=Surface.KEYS:
		var touch=app.pointer_mode()==Surface.TOUCH
		button("mark_play",Rect2(251,7,122,80) if touch else Rect2(254,22,112,51),"Mark",true,true,26 if touch else 22,COOL)
	else:
		_medal(Vector2(309,40),20,maxi(1,tier),tier>0)
	if k==3:
		lift(Rect2(19,103,268,53),NAVY,12,COOL,4)
		text("Streak now    /    "+Solo.score_text(k,run.chain),30,128,246,22,COOL,BOLD,M)

func trial_contest(s: Dictionary) -> void:
	var run=app.trial
	var k=run.id
	match s.phase:
		"brief":_trial_brief(s)
		"countdown","live":
			contest(s)
			if k in [9,11]:
				var counter="Clean stretch    /    "+_stamp(k,run.chain) if k==9 else "%d gates    +    %d hits    /    %d pairs"%[run.pairs.x,run.pairs.y,run.value]
				if s.phase=="countdown":counter="Drive right to start"
				panel(Rect2(1042,17,458,55),NAVY,12,2,COOL)
				text(counter,1054,43,434,22,WHITE,BOLD,M)
		"result":
			var tier=run.grade()
			var tone=FOIL[tier]
			draw_rect(ALL,SHADE)
			lift(Rect2(374,272,852,346),NAVY,24,tone)
			_medal(Vector2(530,417),85,maxi(1,tier),tier>0)
			banner("SOLO CHALLENGE",686,342,247,tone)
			var head=Solo.RANKS[tier]+"!" if tier>0 else "Run over" if run.played else "No input"
			text(head.to_upper(),686,435,495,88,WHITE,BIG)
			text(_stamp(k,run.value) if run.played else "Try moving or using a tool.",689,538,490,34,tone,BOLD)

func trial_finish(_s: Dictionary) -> void:
	var run=app.trial
	var k=run.id
	var tier=run.grade()
	var tone=FOIL[tier]
	var mark=Solo.RANKS[tier]+" medal" if tier>0 else "No medal"
	var fresh=run.played and run.value>run.before
	var tagline="New best!" if fresh and run.before>=0 else "First score" if fresh else "No input" if not run.played else "Result"
	var caption="This run    /    "+_stamp(k,run.value) if run.played else "Move or use a tool to score."
	vault_title(mark,"SOLO CHALLENGE",tone)
	cast_title(tagline,caption,tier>0,tone)
	if not app.reel.collection.is_empty():
		button("moments",Rect2(159,846,411,42),"Watch highlights",false,true,21,COOL,true)
	banner("CHALLENGE %02d"%[k+1],718,61,220,tone)
	text(C.TITLES[k/4]+"    /    "+Solo.course(k),959,59,561,23,WHITE,BOLD,R)
	text(Solo.TITLES[k].to_upper(),715,143,796,73,WHITE,BIG)
	text(Solo.UNITS[k].to_upper(),718,237,269,23,SILVER,BOLD)
	text(("Previous    /    "+_stamp(k,run.before)) if fresh and run.before>=0 else ("Best    /    "+_stamp(k,run.best)),994,236,526,26,tone,BOLD,R)
	_goals(k,run.value if run.played else -1,Rect2(718,275,800,171))
	var copy=Solo.TIPS[k]
	if tier==3:
		copy="All targets cleared. Try another course or replay this one."
		if k==5:copy="Perfect run! You blasted every vault lock."
		if app.practice_book.total(3)==Solo.COUNT:copy="Complete set! You’ve earned gold in all twelve challenges."
	paragraph(copy,719,496,787,26,WHITE)
	text(app.practice_book.note(),720,613,788,20,HOT if app.practice_book.failed or app.practice_book.damaged else SILVER)
	button("again",Rect2(719,666,800,88),"Retry challenge",true,true,31,GOLD,true)
	button("trial_back",Rect2(719,779,376,75),"All challenges",false,true,24)
	button("trial_next",Rect2(1116,779,403,75),"Next challenge",false,true,24,COOL,true)
