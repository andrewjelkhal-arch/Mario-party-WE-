extends "res://ui/coach.gd"
const Strip=preload("res://ui/duel_strip.gd")
const Press=preload("res://core/press.gd")
const Arena=preload("res://arenas/contest.gd")
const Dig=preload("res://arenas/mine.gd")
const Pace=preload("res://ui/mine_pace.gd")
const Verdict=preload("res://ui/verdict.gd")
const Roof=preload("res://arenas/rooftop.gd")
const Ride=preload("res://arenas/ride.gd")
const TIP=[
	"Shove for %d points. Knock a rival off for %d. Counter when their gold arc appears.",
	"Hold to dig. Pick low numbers or open tracks. Striped crates refill dynamite. Dodge red lanes.",
	"Point where you want to go. Turbo smashes crates. A pulse hits nearby cars."
]
const Placards=preload("res://ui/placards.gd")
var placards=Placards.new()

func _locals(s: Dictionary) -> Array:
	return app.room.seats.filter(func(i):return i in s.contest.roster and i!=s.contest.proxy)

func contest(s: Dictionary) -> void:
	match s.phase:
		"brief":
			if app.room.training():drill_card(s)
			else:brief(s)
		"countdown","live":
			gauges=Vector2.ONE
			match s.contest.game:
				0:roof(s)
				1:mine(s)
				2:ride(s)
			if app.room.training():coach_strip(s)
			elif s.phase=="countdown":
				countdown(s)
			elif s.arena.t<0.57:
				text("GO!",640,365,320,116,GOLD,BIG,M,10)
			menu_icon(1519,16,app.pointer_mode()==Surface.TOUCH)
			if buttons_alive and app._playing_pointer():
				var i=app.room.seats.front()
				if app.pointer_mode()==Surface.TOUCH:touch_overlay(s,i,_scheme(s,i))
				else:mouse_overlay(s,i)
		"result":result(s)

func _rig_label(s: Dictionary) -> void:
	var i=s.contest.rig
	var perk=C.perk(s.contest.game,s.contest.twist,s.contest.special,true)
	lift(Rect2(18,17,355,63),NAVY,13,GOLD,4)
	text("P%d   %s   /   RIGGED"%[i+1,s.seats[i].name],33,32,325,20,GOLD,BOLD,M)
	text(perk,33,60,325,23,WHITE,BOLD,M)

func _scheme(s: Dictionary,i: int) -> Array:
	if s.contest.game==0:
		return ["Move","Shove","Counter"]
	elif s.contest.game==1:
		return ["Lane","Toggle dig" if app.prefs.dig_toggle else "Hold to dig","Blast"]
	var c=s.arena.cars[s.arena.actors[i].side]
	return ["Drive","Turbo","Pulse"] if c.driver==i else ["Aim","Fire","Pulse"]

func _brief_controls(s: Dictionary,i: int,x: float,y: float,w: float) -> void:
	var side=s.arena.actors[i].side
	var pair=s.contest.sides[side]
	var labels=_scheme(s,i)
	lift(Rect2(x,y,w,176),NAVY,15,pc(i))
	avatar(s.seats[i].face,i,Vector2(x+52,y+43),31)
	text(id_name(s,i,true)+"   "+s.seats[i].name,x+101,y+35,w-119,24,pc(i),BOLD)
	var note="On your own"
	if pair.size()>1:
		var mate=pair[1] if i==pair[0] else pair[0]
		note="With "+s.seats[mate].name
		if s.contest.game==2:
			note=("Drive   /   "+s.seats[mate].name+" aims") if labels[0]=="Drive" else ("Aim   /   "+s.seats[mate].name+" drives")
	elif s.contest.game==2:
		note="Driving   /   Auto fire"
	text(note,x+101,y+63,w-121,17,SILVER,BODY)
	for k in 3:
		var mid=x+12+(w-24)*(k+0.5)/3.0
		var name_text=input_name(i,[6,Pad.A,Pad.B][k])
		if s.contest.game==1 and k==0:
			name_text=_lane_keys(i)
		if app.pointer_mode()==Surface.MOUSE:
			name_text=["Point","Left","Right"][k]
		if app.pointer_mode()==Surface.TOUCH:
			name_text=["Lanes" if s.contest.game==1 else "Stick","A","B"][k]
		var cap=103 if name_text.length()>6 else 80
		keycap(name_text,mid-cap*0.5,y+108,cap,33)
		text(labels[k],mid-52,y+145,104,19,WHITE,BOLD,M)

func brief(s: Dictionary) -> void:
	var game=s.contest.game
	var accent=[GOLD,COOL,HOT][game]
	fade(Rect2(0,0,1600,477),Color("030f25e8"),Color("05122200"),true)
	fade(Rect2(0,291,1600,609),Color("05122100"),Color("031328f7"),true)
	var type="PRACTICE" if s.practice>=0 else ("ROUND "+str(s.round)+" FINALE" if s.contest.finale else "RENT DUEL   /   %ds"%int(s.arena.duration))
	banner(type,54,61,249,accent)
	if s.contest.get("twist",false) or s.contest.get("special",false):
		banner(C.course(game,s.contest.twist,s.contest.special).to_upper(),335,61,283,HOT)
	if not app.movie_mode:
		if app.room.practice_skip() or app.room.waits_for_players():
			var keys=[]
			for seat in app.room.seats:
				var key=input_name(seat,Pad.A)
				if key not in keys:keys.append(key)
			var prompt="Start now" if app.pointer_mode()!=Surface.KEYS else "Start    /    "+" or ".join(keys)
			button("practice_ready",Rect2(880,33,409,52),prompt,true,app.room.practice_skip(),22)
		else:
			text("Use Mark to bookmark a play" if app.pointer_mode()!=Surface.KEYS else "F8  /  Y     Mark a highlight",654,61,439,19,WHITE,BOLD,L,5)
	text(C.TITLES[game].to_upper(),52,143,1025,94,WHITE,BIG,L,7)
	var temporary=game==2 and not s.duo and s.contest.sides.front().size()>1
	var goal="One car, two wallets. Finish together to both win." if temporary else C.LESSONS[game]
	if game==1 and s.contest.sides.front().size()>1:
		goal="First partner to the gem wins. Striped crates supply both miners."
	if s.contest.get("special",false):goal=C.OBJECTIVES[game]
	text(goal,55,226,1355,32,WHITE,BOLD,L,4)
	menu_icon()
	if s.get("lesson",false):
		button("lesson_ready",Rect2(1063,104,472,68),"Start duel" if app.pointer_mode()!=Surface.KEYS else "Start duel    /    "+input_name(0,Pad.A),true,true,24,GOLD,true)
	else:
		clock_arc(Vector2(1409,101),s,55)
	var active=_locals(s)
	if active.is_empty():
		var line=side_name(s,0)+"    vs    "+side_name(s,1)
		text(line,185,499,1230,55,WHITE,BOLD,M,7)
		lift(Rect2(329,614,943,160))
		banner("SPECTATING",686,611,228,COOL)
		var instruction="Follow your bet from the sidelines."
		if s.contest.proxy in app.room.seats:
			instruction="Your temp is playing for the rent. You take the cut."
		text(instruction,360,668,880,28,WHITE,BOLD,M)
		var next="Make a free call. Pick who scores more in the next %d seconds."%int(C.CALL_LENGTH) if game==0 else "Make a free call during the duel. Your prediction costs no chips."
		text(next,355,723,892,24,SILVER,BODY,M)
	else:
		var w=minf(567,1498.0/active.size())
		for k in active.size():
			_brief_controls(s,active[k],807+(k-active.size()*0.5)*w,600,w-14)
	var tip=TIP[game] if game!=0 else TIP[0]%[Roof.HIT,Roof.KO]
	if game==2 and s.contest.sides[0].size()>1:
		tip="Point to steer or aim. Pulse shields both seats. Roles switch automatically halfway."
	if s.contest.get("twist",false):
		tip=C.TWIST_TIPS[game]+("    /    Roles switch automatically halfway." if game==2 and s.contest.sides[0].size()>1 else "")
	if s.contest.get("special",false) and game==0:
		tip="Hold the ring. Shoves move rivals out. Only time in the ring scores."
		if s.contest.twist:tip+="    /    Dodge the swinging safe!"
	if s.contest.get("special",false) and game==1:
		tip="+%d per row. Dig a star for +%d extra. Blasts lose the bonus. First to the gem gets +%d."%[Dig.ROW_GOLD,Dig.SEAM_BONUS,Dig.EXIT_BONUS]
		if s.duo:tip+=" Team gold adds up."
	if s.contest.get("special",false) and game==2:
		tip="Drive through gold gates to score and boost. One point per gate each lap."
		if s.contest.sides[0].size()>1:tip+=" Roles switch automatically halfway."
	if s.contest.rig>=0:
		var rig=s.contest.rig
		var playing_rig=active==[rig]
		if s.contest.special:
			var owner=s.seats[rig].name
			tip=["Score inside the moving ring." if not s.contest.twist else "Score inside the ring. Dodge the safe.",
				"Dig stars. Blasts lose the bonus. Gem +%d."%Dig.EXIT_BONUS if not s.contest.twist else "Dig stars. Blast locked doors. Gem +%d."%Dig.EXIT_BONUS,
				"Gates boost you. Laps break ties." if not s.contest.twist else "Hit gates. Dodge vans. Laps break ties."][game]
			tip+="    /    "+owner+"    •    "+C.perk(game,s.contest.twist,true,true)
		elif game==0:
			var hint="Your first fall triggers a parachute. Landing sends a shockwave."
			if not playing_rig:
				hint="Counter the shockwave when %s lands."%s.seats[rig].name
			tip=("Dodge the swinging safe. " if s.contest.twist else "Shove for %d. Knockouts score %d. "%[Roof.HIT,Roof.KO])+hint
		else:
			tip+="    /    "+s.seats[rig].name+"    •    "+C.perk(game,s.contest.twist,false,true)
	if game==1 and app.prefs.dig_toggle:
		tip=tip.replace("Hold to dig.","Tap once to dig, again to stop.")
	text(tip,62,832,1478,25,WHITE,BOLD,M,3)

func countdown(s: Dictionary) -> void:
	var v=ceili(s.timer)
	var progress=1.0-(v-s.timer)
	var size_px=roundi(131+progress*progress*34) if not app.prefs.motion else 147
	var p=Vector2(800,425) if s.contest.game!=1 else Vector2(800,150)
	draw_circle(p,77,Color("07162cce"),true,-1,true)
	draw_arc(p,77,-PI*0.5,-PI*0.5+TAU*maxf(0.001,progress),64,GOLD,6,true)
	text(str(v),p.x-118,p.y-7,236,size_px,GOLD,BIG,M,6)

func _clock(s: Dictionary,x: float=740,y: float=18) -> void:
	if app.room.training():return
	var left=s.timer if s.phase=="live" else s.arena.duration
	var color=HOT if left<=5.0 else WHITE
	panel(Rect2(x,y,120,65),NAVY,16,2,color)
	text("0:%02d"%ceili(left),x+6,y+28,108,43,color,BIG,M)
	valuebar(Rect2(x+14,y+52,92,5),left/s.arena.duration,color)

func _ident(s: Dictionary,tag: String) -> void:
	if app.room.training():return
	if app.message_time>0 and app.modal=="" and not app.message.is_empty():
		lift(Rect2(18,17,355,63),NAVY,13,GOLD,4)
		var notice=app.message
		if BOLD.get_string_size(notice,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x>330:
			var end=notice.rfind(" ",notice.length()/2+3)
			if end>0:
				text(notice.left(end),31,33,329,18,WHITE,BOLD,M)
				text(notice.substr(end+1),31,60,329,18,WHITE,BOLD,M)
				return
		text(notice,33,46,325,20,WHITE,BOLD,M)
		return
	if s.contest.rig>=0 and (s.phase=="countdown" or s.arena.t<2.5):
		_rig_label(s)
		return
	lift(Rect2(18,17,355,63),NAVY,13,STROKE,4)
	text(C.TITLES[s.contest.game].to_upper(),34,45,212,29,WHITE,BIG)
	if s.phase=="live" and app.pointer_mode()!=Surface.KEYS:
		var touch=app.pointer_mode()==Surface.TOUCH
		button("mark_play",Rect2(251,7,122,80) if touch else Rect2(254,22,112,51),"Mark",true,true,26 if touch else 22,COOL)
	else:
		banner(tag,266,48,95,GOLD,BLACK,15)

# Place every card before drawing any of them. A leader can never cut
# across another number, even when two vehicles come together at speed.
func _markers(s: Dictionary,local: Array) -> void:
	var labels=placards.arrange(s,app.stage,local,step)
	for label in labels:
		var pos=label.point
		var accent=pc(label.partner) if label.partner in local and label.seat not in local else pc(label.seat)
		if label.box.get_center().distance_to(pos)>23:
			stroke(label.box.get_center(),pos,BLACK,4.5)
			stroke(label.box.get_center(),pos,accent,2)
		if label.focus:
			draw_circle(pos,6.5,BLACK,true,-1,true)
			draw_circle(pos,4.5,accent,true,-1,true)
	for label in labels:
		var box=label.box
		if label.focus:panel(box.grow(2),BLACK,10,2,WHITE)
		if label.partner>=0:
			panel(box,BLACK,8)
			for j in 2:
				var p=label.seat if j==0 else label.partner
				var field=Rect2(box.position+Vector2(j*44,0),Vector2(42,box.size.y))
				_badge(field,p,p in local,false)
		else:_badge(box,label.seat,label.focus,label.temp)

func _badge(box: Rect2,i: int,lit: bool,temp: bool) -> void:
	var col=pc(i)
	panel(box,col if lit else NAVY,8,2,col)
	var caption="TEMP" if temp else "P"+str(i+1)
	text(caption,box.position.x+2,box.get_center().y-1,box.size.x-4,18,BLACK if lit else col,BOLD,M)

func _spectators(s: Dictionary) -> void:
	var watchers=app.room.seats.filter(func(i):return Press.watches(s,i))
	if watchers.is_empty():return
	var active=_locals(s).size()
	var solo=active==0 and watchers.size()==1
	var can_speed=app.can_fast_duel()
	var desk=Strip.solo(can_speed) if solo else Strip.calls(active,watchers.size())
	if can_speed:
		var key=input_name(watchers.front(),Pad.A)+"   " if app.pointer_mode()==Surface.KEYS else ""
		var speed="Watch at 1×" if app.fast_duel else "Fast forward %d×"%C.WATCH_SPEED
		if app.fast_duel and app._watching_call():speed="%d× queued   /   Cancel"%C.WATCH_SPEED
		button("watch_speed",Strip.SPEED,key+speed,app.fast_duel,true,27,COOL)
	if s.phase=="live" and s.desk.get("phase") in ["open","watch","reveal"]:
		if solo:_one_call(s,watchers.front(),desk)
		else:_calls(s,watchers,desk)
		return
	var bets=[]
	for i in watchers:
		var ticket=B.bet_of(s,i)
		if not ticket.is_empty() and ticket.amount>0:
			bets.append("P%d   %d on %s"%[i+1,ticket.amount,side_name(s,ticket.pick)])
	var txt="Spectating" if bets.is_empty() else "     •     ".join(bets)
	var width=minf(desk.size.x-14,BOLD.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+80)
	var x=desk.get_center().x-width/2
	panel(Rect2(x,826,width,52),NAVY,13,2,GOLD)
	text(txt,x+12,851,width-24,20,WHITE,BOLD,M)

func _powers(i: int,a: float,b: float,names: Array,x: float,w: float) -> void:
	gauges=Vector2(a,b)
	var top=814
	panel(Rect2(x,top,w,71),NAVY,11,2,pc(i))
	banner("P"+str(i+1),x+13,top+34,55,pc(i))
	var width=(w-99)*0.5
	for j in 2:
		var left=x+79+(width+9)*j
		var value=a if j==0 else b
		var c=WHITE if value>=0.99 else SILVER
		var key=["A","B"][j] if app.pointer_mode()==Surface.TOUCH else input_name(i,Pad.A+j)
		var cap=61 if key.length()>=4 else 48
		keycap(key,left,top+27,cap,29,c)
		text(names[j],left+cap+6,top+26,width-cap-6,19,c,BOLD)
		valuebar(Rect2(left,top+49,width,7),value,COOL if value>=0.99 else GOLD)

func _wave_warning(s: Dictionary,local: Array) -> void:
	var owner=s.contest.rig
	if owner<0:return
	var a=s.arena
	var eta=a.actors[owner].rescue
	if eta<=0:return
	var hint="Shockwave in %.1f s"%eta
	var tint=GOLD
	for i in local:
		if i==owner:continue
		var fighter=a.actors[i]
		var lag=minf(0.20,app.room.rtt*0.001) if app.room.mode=="client" else 0.0
		var wait=eta-lag
		if fighter.guard>eta or fighter.safe>eta:
			hint="Shockwave    /    Shield up"
			tint=COOL
		elif fighter.gcd>eta or fighter.out>0:
			hint="Shockwave in %.1f s    /    Guard down"%eta
			tint=HOT
		elif wait<=Roof.GUARD-C.TICK*2:
			hint="COUNTER NOW    /    "+input_name(i,Pad.B)
			tint=COOL
		else:
			hint="Counter wave in %.1f s"%maxf(0,wait-Roof.GUARD)
		break
	panel(Rect2(1081,22,403,66),NAVY,11,2,tint)
	text(hint,1095,49,375,23,tint,BOLD,M)
	valuebar(Rect2(1103,72,359,6),1.0-eta/Roof.RETURN_TIME,tint)

func _fighter(s: Dictionary,i: int) -> String:
	return "Temp" if s.contest.proxy==i else s.seats[i].name

func _roof_news(s: Dictionary,local: Array) -> void:
	var a=s.arena
	var falls=[]
	for i in a.actors:
		if a.actors[i].out>0:falls.append(i)
	falls.sort_custom(func(i,j):
		var ours=i in local or a.actors[i].hit_by in local
		var theirs=j in local or a.actors[j].hit_by in local
		if falls.size()>3 and ours!=theirs:return ours
		return a.actors[i].out>a.actors[j].out)
	var next=106
	for i in falls.slice(0,3):
		var part=a.actors[i]
		var hit=part.hit_by
		var x=1220
		var accent=pc(hit) if hit>=0 else HOT
		panel(Rect2(x,next,347,61),NAVY,12,2,accent)
		var y=next+30
		if hit>=0:
			avatar(s.seats[hit].face,hit,Vector2(x+30,y),19)
			text(_fighter(s,hit),x+55,y-1,91,21,accent,BOLD)
			var reward="KO" if a.special else "KO  +%d"%Roof.KO
			banner(reward,x+149,y,94,GOLD,BLACK,19)
			text(_fighter(s,i),x+251,y-1,86,20,SILVER,BOLD)
		else:
			avatar(s.seats[i].face,i,Vector2(x+30,y),19)
			text(_fighter(s,i),x+55,y-1,107,21,pc(i),BOLD)
			banner("FELL" if a.special else "FELL   -%d"%Roof.FALL,x+199,y,129,HOT)
		next+=70
	if a.event.is_empty() or a.t-a.event.t>0.79 or a.event.type in ["hit","fall"] or falls.size()>=3:return
	var e=a.event
	var call={"wave":"SHOCKWAVE!","counter":"COUNTER!","rescue":"SAVED!","vault":"SLAMMED!","brace":"BLOCKED!"}.get(e.type,"")
	var i=e.j if e.j>=0 else e.i
	if e.type=="wave" and e.get("blocked",-1) in a.actors:
		i=e.blocked
		call="WAVE BLOCKED!"
	if call.is_empty():return
	if falls.size()>0:
		panel(Rect2(1243,next,324,61),NAVY,12,2,pc(i))
		text(call,1255,next+30,169,23,WHITE,BOLD)
		text(_fighter(s,i),1430,next+30,120,23,pc(i),BOLD,R)
	else:
		banner(call,1273,150,281,pc(i),BLACK,26)
		text(_fighter(s,i),1290,202,254,29,WHITE,BOLD,M,5)

func roof(s: Dictionary) -> void:
	var a=s.arena
	var stats=Arena.standings(a)
	var local=_locals(s)
	_markers(s,local)
	if a.get("special",false):
		var here=[]
		for i in local:
			if Roof.inside(a,a.actors[i]):here.append("P%d"%(i+1))
		var label=("Watch the gold ring" if local.is_empty() else "Get in the gold ring") if here.is_empty() else "Scoring    "+", ".join(here)
		if s.contest.rig>=0:
			var owner=s.contest.rig
			var left=C.RIG_RING_TICKS-a.actors[owner].score/2
			if left>0 and Roof.inside(a,a.actors[owner]):
				label="P%d   /   DOUBLE SCORE    ×%d left"%[owner+1,left]
		lift(Rect2(1115,21,364,56),NAVY,11,GOLD if here.is_empty() else COOL)
		text(label,1124,46,343,22,GOLD if here.is_empty() else COOL,BOLD,M)
	_wave_warning(s,local)
	_ident(s,"RING" if a.get("special",false) else "CRANE" if a.get("twist",false) else "BRAWL")
	_clock(s)
	for k in (0 if app.trial.id>=0 else stats.sides.size()):
		var idx=stats.sides[k]
		var i=s.contest.sides[idx][0]
		var y=104+k*57
		var x=21
		var place=stats.rank[idx]
		var pair=s.contest.sides[idx]
		var ours=pair.any(func(j):return j in local)
		var edge=pc(i) if ours else GOLD if place==1 else STROKE
		panel(Rect2(x,y,281,50),TILE if ours else NAVY,13,3 if ours else 2,edge)
		text(str(place),x+6,y+23,25,21,GOLD if place==1 else SILVER,BOLD,M)
		for j in pair.size():
			var f=pair[j]
			avatar(s.seats[f].face,f,Vector2(x+55+40*j,y+24),18)
		if pair.size()==1:
			var chip=Rect2(x+80,y+10,38,29)
			panel(chip,pc(i) if ours else BLACK,7)
			text("P"+str(1+i),x+82,y+23,34,18,BLACK if ours else pc(i),BOLD,M)
			text(_fighter(s,i),x+124,y+23,89,20,WHITE if ours else pc(i),BOLD)
		else:
			text("P%d + P%d"%[i+1,pair[1]+1],x+121,y+23,91,20,WHITE if ours else pc(i),BOLD)
		text(amount(stats.points[idx]),x+215,y+23,56,23,WHITE,BOLD,R)
	_roof_news(s,local)
	var swing=Roof.swing(a) if a.get("twist",false) else {}
	var wind_eta=Roof.WIND_START-fmod(a.t,Roof.WIND_PERIOD)
	var forecast=swing.is_empty() and wind_eta<=Roof.WIND_WARNING and wind_eta<a.duration-a.t
	if forecast or swing.get("warning",false):
		var source=Vector2(1444,396)
		draw_circle(source,65,NAVY,true,-1,true)
		var dir=swing.get("direction",Roof.gust_dir(a))
		draw_set_transform(source,dir.angle())
		stroke(Vector2(-38,0),Vector2(40,0),GOLD,7)
		chevron(Vector2(30,0),1,GOLD,26,7)
		draw_set_transform(Vector2.ZERO)
		var call="GUST" if forecast else "DODGE!"
		if forecast and wind_eta>0: call+=" IN %.1f"%wind_eta
		text(call,1321,484,245,27,WHITE,BOLD,M,4)
	var shared=local.size()<app.room.seats.size()
	var span=Strip.controls(local.size(),0).size.x+10 if shared else minf(461.0,1544.0/maxi(1,local.size()))
	for k in local.size():
		var i=local[k]
		var f=a.actors[i]
		var left=Strip.controls(local.size(),k).position.x if shared else 805+(k-0.5*local.size())*span
		if f.out>0 or f.rescue>0:
			var wait=f.out if f.out>0 else f.rescue
			panel(Rect2(left,814,span-10,71),NAVY,11,2,pc(i))
			banner("P"+str(i+1),left+13,848,55,pc(i))
			var label="Back in %.1fs"%wait if f.out>0 else "Rescue    /    %.1fs"%wait
			if f.out>0:
				var source="KO by "+_fighter(s,f.hit_by) if f.hit_by>=0 else "Fell" if a.special else "Fell  -%d"%Roof.FALL
				label=source+"   /   "+label
			text(label,left+83,840,span-114,22,WHITE,BOLD,M)
			valuebar(Rect2(left+83,863,span-114,7),1.0-wait/(Roof.FALL_TIME if f.out>0 else Roof.RETURN_TIME),pc(i))
		else:
			_powers(i,1.0-f.cd/Roof.SWING,1.0-f.gcd/Roof.GUARD_RESET,["Shove","Counter"],left,span-10)
	_spectators(s)

static func _race_laps(distance: float) -> String:
	var hundredths=roundi(distance*100)
	return ("%.2f lap" if absi(hundredths)==100 else "%.2f laps")%(hundredths*0.01)

func _gates(n: int) -> String:
	return "1 gate" if n==1 else "%d gates"%n

func _handoff(s: Dictionary,local: Array) -> void:
	var a=s.arena
	var before=a.duration*0.5-a.t
	var seconds=maxi(1,ceili(before-0.0001))
	if absf(before)>3.0:
		if not a.swap:banner("ROLES %ds"%seconds,883,45,138,COOL)
		return
	var line="ROLES SWITCH IN %ds"%seconds
	var seats="Keep your controls"
	var color=GOLD
	if a.swap:
		line="ROLES REVERSED!"
		if app.audio.booth.key=="crew" and not app.audio.booth.subtitle.is_empty():
			line=app.audio.booth.subtitle.to_upper()
		var drivers=PackedStringArray()
		var gunners=PackedStringArray()
		for i in local:
			var c=a.cars[a.actors[i].side]
			var list=drivers if c.driver==i else gunners
			list.append("P"+str(i+1))
		if local.size()==1:
			color=pc(local.front())
			seats="You aim   /   Hold to fire" if drivers.is_empty() else "You drive   /   Point to steer"
		elif not local.is_empty():
			var labels=PackedStringArray()
			if not drivers.is_empty():labels.append("Drive   "+" + ".join(drivers))
			if not gunners.is_empty():labels.append("Aim   "+" + ".join(gunners))
			seats="     /     ".join(labels)
	# Keep instructions in the infield, clear of cars and the outside line.
	panel(Placards.HANDOFF,BLACK,14,3,GOLD)
	text(line,639,405,322,37,GOLD,BIG,M)
	text(seats,642,452,316,22,color,BOLD,M)

func ride(s: Dictionary) -> void:
	var a=s.arena
	var table=Arena.standings(a)
	var order=table.sides
	var local=_locals(s)
	var duos=a.cars[0].crew.size()>1
	_markers(s,local)
	var express=a.get("special",false)
	_ident(s,"GATES" if express else "RUSH" if a.get("twist",false) else "RACE")
	_clock(s)
	if app.trial.id in [9,11]:
		if duos:_handoff(s,local)
	elif not app.room.training():
		var lead=a.cars[order[0]]
		var km=lead.dist
		var txt=side_name(s,lead.side) if a.t>0 else "Starting grid"
		if a.t>0 and table.winners.size()>1: txt="Tied for first"
		panel(Rect2(1042,17,458,55),NAVY,12,2,GOLD)
		icon("crown",Vector2(1074,43),17,GOLD)
		text(txt,1107,43,227,21,WHITE,BOLD)
		var course_lead=(_gates(lead.stamps) if express else _race_laps(km)) if a.t>0 else "Go right   > "
		text(course_lead,1324,42,156,22,GOLD,BOLD,R)
		if duos:_handoff(s,local)
	var shared=local.size()<app.room.seats.size()
	var span=Strip.controls(local.size(),0).size.x+10 if shared else minf(500.0,1544.0/maxi(1,local.size()))
	for k in local.size():
		var i=local[k]
		var idx=a.actors[i].side
		var c=a.cars[idx]
		var left=Strip.controls(local.size(),k).position.x if shared else 805+(k-local.size()*0.5)*span
		var drive=c.driver==i
		var first="Turbo" if drive else "Fire"
		var charge=1.0-c.cd/Ride.TURBO_CD if drive else 1.0-c.gcd/Ride.ASSIST_DELAY
		var held=a.swap and drive and c.get("hold_fire",false)
		_powers(i,0.0 if held else charge,1.0-c.pcd/Ride.PULSE_CD,[first,"Pulse"],left,span-10)
		var role="DRIVE" if drive else "AIM"
		var cue=role
		var accent=pc(i)
		if express:
			if c.gate_flash>0:
				cue="+1 GATE"
				accent=GOLD
			elif c.gate_flash<0:
				cue="GATE MISSED"
				accent=HOT
		if c.stun>0:
			cue="HIT!    /    "+role
			accent=GOLD
		elif drive and c.f.dot(Ride.tangent(c.theta))< -0.42:
			cue="Wrong way! Release"
			accent=HOT
		elif held:
			cue="Release, then Turbo"
			accent=GOLD
		elif a.t<1.15:
			cue="Start right   >" if drive else "Aim   /   Hold fire"
		elif duos and absf(a.duration/2.0-a.t)<3.1:
			if not a.swap:
				cue=role+" > "+("AIM" if drive else "DRIVE")+" in %d"%maxi(1,ceili(a.duration/2.0-a.t))
			else:
				cue="Drive   /   Steer" if drive else "Aim   /   Hold fire"
			accent=GOLD
		# Keep place and progress anchored through hits, gates and role swaps.
		var bar=Rect2(left+7,770,span-24,38)
		var pos=table.rank[idx]
		var badge=GOLD if pos==1 else pc(i)
		var progress=_gates(c.stamps) if express else _race_laps(c.dist)
		panel(bar,NAVY,9)
		panel(Rect2(bar.position.x+4,773,54,32),badge,7)
		text("#%d"%pos,bar.position.x+5,788,52,22,BLACK,BOLD,M)
		text(cue,bar.position.x+66,788,bar.size.x-200,21,accent,BOLD,M)
		text(progress,bar.end.x-128,788,116,22,WHITE,BOLD,R)
	_spectators(s)

func _lane_keys(i: int) -> String:
	if app.pointer_mode()!=Surface.KEYS:return "Tap" if app.pointer_mode()==Surface.TOUCH else "Point"
	var dev=app.device(i)
	if dev>=0: return "Stick"
	if app.device_name(dev,true)=="Arrows":return "Arrows"
	var left=input_name(i,Pad.L)
	var right=input_name(i,Pad.R)
	return left+(" / " if left.length()+right.length()<5 else "/")+right

# A one-row survey makes route planning available through an opaque wall.
# The current obstacle is always in world space. Gates change with time,
# so their preview describes the obstacle without promising a free lane.
func _survey(a: Dictionary,actor: Dictionary,x: float,y: float) -> void:
	var row=actor.score+1
	if row>=Dig.depth(a): return
	var width=336
	panel(Rect2(x,y,width,61),NAVY,12,2,STROKE)
	text("NEXT ROW",x+17,y+30,109,19,SILVER,BOLD)
	if a.rows[row*3]==Dig.DOOR:
		banner("MOVING GATE",x+142,y+30,174,GOLD)
		return
	for k in 3:
		var code=a.rows[row*3+k]
		var at=x+136+k*65
		var rich=k==Dig.seam(a,row)
		var dye=GOLD if rich else COOL if code==0 or code==7 else TOP
		var box=Rect2(at,y+9,57,43)
		panel(box,dye,8)
		var txt="GO" if code==0 else "2+" if code==7 else str(code)
		if rich:
			var star=PackedVector2Array()
			for k2 in 10:
				var spike=Vector2.UP.rotated(TAU*k2/10)
				star.append(Vector2(at+15,y+30)+spike*(12 if k2%2==0 else 5))
			draw_colored_polygon(star,BLACK)
		text(txt,at+3+(18 if rich else 0),y+30,33 if rich else 51,25,BLACK if rich or code in [0,7] else WHITE,BOLD,M)
		if actor.lane==k:
			stroke(Vector2(at+7,y+56),Vector2(at+50,y+56),WHITE,3)

func mine(s: Dictionary) -> void:
	var a=s.arena
	var order=Arena.standings(a)
	var local=_locals(s)
	var race=Pace.read(a,order)
	var split=app.stage.areas.size()
	var shared=local.size()<app.room.seats.size()
	for i in app.stage.areas:
		var box=app.stage.areas[i]
		var p=box.position
		var top=p.y+14 if p.y>0 else 93
		var w=box.size.x
		var bottom=box.end.y
		var x=p.x+18
		var mid=box.get_center().x
		var feed=app.stage.feeds[i]
		var actor=a.actors[i]
		var col=pc(i)
		if split>1:
			draw_rect(box.grow(-2),BLACK,false,4.0)
			draw_rect(box.grow(-4),col,false,1.5)
		var rank=order.rank[actor.side]
		var label="P%d   %s"%[i+1,s.seats[i].name]
		if i==s.contest.proxy:
			label+="  /  Temp"
		var running=actor.score>=Dig.depth(a)
		var plate=Pace.plate(box,running)
		panel(plate,NAVY,13,2,col)
		avatar(s.seats[i].face,i,Vector2(x+39,top+30),22)
		var pace=race.by_side[actor.side]
		var record="#%d   /   %d of %d"%[rank,actor.score,Dig.depth(a)]
		var joint=s.duo and s.contest.finale
		if a.get("special",false):
			record="#%d   /   %d gold"%[rank,actor.gold]
			if joint:
				label="P%d   %d gold"%[i+1,actor.gold]
				record="Team %d    %d    /    #%d"%[1+actor.side,order.points[actor.side],rank]
		elif joint:
			record="Team %d    #%d    /    %d clear"%[1+actor.side,rank,actor.score]
		if plate.size.x<400:
			var who="P%d"%(i+1)
			if i==s.contest.proxy:who="Temp"
			if joint:who+="  T%d"%(1+actor.side)
			text(who,x+71,top+16,70,20,col,BOLD)
			text("#%d"%rank,x+144,top+16,39,22,WHITE,BOLD,R)
			text(pace.label,x+71,top+42,115,18,COOL if pace.lead>0 else SILVER,BOLD)
		else:
			var split_x=198 if joint else 221
			text(label,x+72,top+17,split_x-79,21,col,BOLD)
			text(record,x+split_x,top+17,381-split_x,20,GOLD if a.get("special",false) else WHITE,BOLD,R)
			var rail=Rect2(x+73,top+38,170,10)
			var run=Dig.depth(a)+1
			valuebar(rail,actor.z/run,col)
			# In a crew the rail shows your own tunnel, the margin is for
			# your whole side. The pin tracks the other crew's fastest miner.
			var pin=rail.position.x+rail.size.x*pace.rival/run
			draw_rect(Rect2(pin-4,rail.position.y-5,8,20),BLACK)
			draw_rect(Rect2(pin-2,rail.position.y-3,4,16),WHITE)
			text(pace.label,x+253,top+43,129,18,COOL if pace.lead>0 else SILVER,BOLD,R)
		if i in local and s.phase=="live":
			_survey(a,actor,p.x+w-356,top)
		var avoid=Dig.threatened(a,actor)
		if not running:
			var center=Pace.cursor(box,feed.target,shared)
			var tri=PackedVector2Array([center+Vector2(-14,-10),center+Vector2(14,-10),center+Vector2(0,9)])
			draw_polyline(PackedVector2Array([tri[0],tri[1],tri[2],tri[0]]),WHITE,5.5,true)
			draw_colored_polygon(tri,col)
			draw_polyline(PackedVector2Array([tri[0],tri[1],tri[2],tri[0]]),BLACK,2.0,true)
		var footer=bottom-(139 if shared else 68)
		if i in local and app.pointer_mode()==Surface.TOUCH:
			# Never hide the lane warning, even when a far wall projects
			# underneath the steering hand or the dynamite button.
			footer=bottom-275
		var front_row=actor.score
		if running:
			if avoid or actor.stun>0:
				var alert=Pace.alert(box)
				var locked=actor.stun>0
				var cue="CAVE-IN!" if locked else ["LEFT","CENTER","RIGHT"][a.alarm]+" UNSAFE"
				var until=actor.stun/Dig.STUN_TIME if locked else (Dig.QUAKE_INTERVAL-fmod(a.t,Dig.QUAKE_INTERVAL))/Dig.ALERT
				panel(alert,NAVY,13,2,HOT)
				var at=alert.position
				text(cue,at.x+8,at.y+20,182,22,HOT,BOLD,M)
				valuebar(Rect2(at.x+16,at.y+40,166,9),until,HOT)
		elif a.rows[front_row*3]==Dig.DOOR:
			var open=Dig.opening(a,front_row)
			var lane_x=clampf(p.x+w*feed.cross[open].x,p.x+137,box.end.x-137)
			banner(["LEFT","CENTER","RIGHT"][open]+"   OPEN",lane_x-122,footer-62,244,COOL,BLACK,22)
			valuebar(Rect2(lane_x-113,footer-36,226,7),1-fmod(a.t,Dig.GATE_TIME)/Dig.GATE_TIME,COOL)
		elif actor.stun>0.0:
			banner("CAVE-IN!",mid-137,footer-60,274,HOT,BLACK,23)
			valuebar(Rect2(mid-127,footer-35,254,8),actor.stun/Dig.STUN_TIME,HOT)
		elif avoid:
			var target_x=clampf(p.x+w*feed.cross[a.alarm].x,p.x+101,box.end.x-101)
			var warning=["LEFT","CENTER","RIGHT"][a.alarm]
			var sign=warning+"   UNSAFE"
			banner(sign,target_x-99,footer-54,198,HOT,BLACK,20)
			var until=(Dig.QUAKE_INTERVAL-fmod(a.t,Dig.QUAKE_INTERVAL))/Dig.ALERT
			valuebar(Rect2(target_x-89,footer-29,178,7),until,HOT)
		elif actor.get("shine",0.0)>0.0:
			banner("STAR    +%d GOLD"%Dig.SEAM_BONUS,mid-118,footer-52,236,GOLD)
		elif actor.supply>0.0:
			banner("+1 FROM PARTNER",mid-119,footer-52,238,COOL)
		elif actor.crate>0.0:
			banner("+ DYNAMITE",mid-101,footer-52,202,COOL)
		if i in local:
			var span=572.0 if split==1 else 464.0
			if shared:
				var strip=Strip.controls(local.size(),local.find(i))
				span=strip.size.x
				mid=strip.get_center().x
			footer=bottom-68
			var left=mid-span*0.5
			panel(Rect2(left,footer,span,52),NAVY,12,2,col)
			if running:
				if avoid and actor.stun<=0:
					keycap(_lane_keys(i),left+12,footer+26,98,30)
					var prompt="Dodge now!" if a.alarm==actor.lane else "Stay in this lane"
					text(prompt,left+123,footer+25,span-141,23,HOT if a.alarm==actor.lane else COOL,BOLD,M)
					continue
				var dash="Gem   +%d gold"%Dig.EXIT_BONUS if a.get("special",false) else "Auto-run"
				if actor.stun>0:dash="Stunned"
				text(dash,left+13,footer+25,155,21,HOT if actor.stun>0 else WHITE,BOLD,M)
				var amount=clampf(actor.z-Dig.depth(a),0,1)
				var end=left+span-31
				var start=left+185
				valuebar(Rect2(start,footer+21,end-start,10),amount,COOL)
				sparkle(Vector2(end,footer+26),19,COOL)
				draw_circle(Vector2(lerpf(start,end,amount),footer+26),8.0,WHITE,true,-1,true)
				continue
			var lane=_lane_keys(i)
			var cap=minf(106,span*0.5-123) if lane.length()>6 else 66
			keycap(lane,left+10,footer+26,cap,30)
			text("Lane",left+cap+16,footer+25,39,18,WHITE,BOLD)
			keycap("A" if app.pointer_mode()==Surface.TOUCH else input_name(i,Pad.A),mid-62,footer+26,59,30)
			var toggled=app.prefs.dig_toggle
			var digging=toggled and app.pad.digging.get(app.device(i),false)
			text(("Stop" if digging else "Start") if toggled else "Dig",mid+3,footer+25,44,18,COOL if digging else WHITE,BOLD)
			keycap("B" if app.pointer_mode()==Surface.TOUCH else input_name(i,Pad.B),left+span-164,footer+26,63,30)
			var armed=actor.armed>0.0
			text("Armed" if armed else "Blast ×"+str(actor.blasts),left+span-94,footer+25,88,18,COOL if armed else GOLD if actor.blasts>0 else SILVER,BOLD)
	if not app.room.training():
		_ident(s,"GOLD" if a.get("special",false) else "VAULT" if a.get("twist",false) else "MINE")
		_clock(s)
		var front=a.actors[race.first]
		var to_gem=Dig.depth(a)-front.score
		if to_gem<=Dig.FINAL_ROWS:
			var title="P%d   /   "%(race.first+1) if race.first!=s.contest.proxy else "TEMP   /   "
			title+="GEM DASH!" if to_gem<=0 else ("%d TO THE GEM"%to_gem)
			if app.audio.booth.subtitle.is_empty():
				banner(title,399,43,312,COOL,BLACK,22)
			else:
				banner("DASH!" if to_gem==0 else "%d TO GEM"%to_gem,877,43,130,COOL,BLACK,20)
		var leader=order.order[0]
		panel(Rect2(1024,17,469,54),NAVY,12,2,GOLD)
		icon("crown",Vector2(1057,43),17,GOLD)
		var pace="Tied for first" if order.winners.size()>1 else ("Temp" if leader==s.contest.proxy else s.seats[leader].name)+" leads"
		if a.get("special",false) and order.winners.size()==1:
			pace=(("Team %d"%(order.sides[0]+1)) if s.duo and s.contest.finale else side_name(s,order.sides[0]))+" leads"
		text(pace,1090,43,213,21,WHITE,BOLD)
		var remaining=maxi(0,Dig.depth(a)-a.actors[leader].score)
		var distance="Final dash!" if remaining==0 else ("1 row left" if remaining==1 else "%d rows left"%remaining)
		if a.get("special",false):distance="%d gold"%order.points[order.sides[0]]
		text(distance,1307,43,163,22,GOLD,BOLD,R)
	_spectators(s)

func _score_text(s: Dictionary,idx: int) -> String:
	var a=s.arena
	var actor=a.actors[s.contest.sides[idx][0]]
	var order=s.settlement.stats
	match a.game:
		0:return str(order.points[idx])+" pts"
		1:
			if a.get("special",false):return "%d gold"%order.points[idx]
			for i in order.order:
				if a.actors[i].side==idx:
					actor=a.actors[i]
					break
			return Verdict.mine_score(actor)
		_:
			var c=a.cars[idx]
			var distance=Ride.distance_units(c)/float(Ride.LAP_WEIGHT)
			if a.get("special",false):return "%s • %.3f laps"%[_gates(c.stamps),distance]
			return "%.3f laps"%distance

func _ranks(s: Dictionary,x: float,y: float,w: float,spacing: int,show_prizes: bool) -> void:
	var r=s.settlement
	for k in r.stats.sides.size():
		var idx=r.stats.sides[k]
		var pair=s.contest.sides[idx]
		var top=y+k*spacing
		var mid=top+(spacing-6)*0.5
		var place=r.stats.rank[idx]
		var accent=GOLD if place==1 else STROKE
		panel(Rect2(x,top,w,spacing-6),TILE if place==1 else NAVY,11,2,accent)
		text(str(place),x+8,mid-1,45,24,GOLD if place==1 else SILVER,BOLD,M)
		for j in pair.size():
			var i=pair[j]
			avatar(s.seats[i].face,i,Vector2(x+81+j*44,mid),21)
		var left=111 if pair.size()==1 else 165
		var gap=316 if show_prizes else 248
		var ours=pair.any(func(i):return i in app.room.seats and i!=s.contest.proxy)
		var mark=0.0
		if ours:
			mark=65.0
			var device="YOU" if app.room.seats.size()==1 else "LOCAL"
			panel(Rect2(x+w-gap-mark,mid-15,mark-4,30),COOL,7)
			text(device,x+w-gap-mark+2,mid-1,mark-8,16,BLACK,BOLD,M)
		text(side_name(s,idx),x+left,mid-1,w-left-gap-mark,22,WHITE,BOLD)
		text(_score_text(s,idx),x+w-gap,mid-1,208,21,SILVER,BOLD,R)
		if show_prizes and r.prizes.has(pair[0]):
			text(plus(r.prizes[pair[0]]),x+w-92,mid-1,73,21,COOL,BOLD,R)

# Resolve both stakes in the same frame. The certificate is the result of
# the rent challenge. The ledger on the right settles bettors and the house.
func _rent_receipt(s: Dictionary) -> void:
	var d=s.settlement.deals[0]
	var guest=s.seats[d.guest].name
	var owner=s.seats[d.owner].name
	var voided=d.saved>0
	var due=s.contract.amount*(1 if d.tie else C.CHALLENGE_MULT)
	var fully_paid=d.amount>=due
	var note="BASE RENT" if d.tie else "RENT WAIVED" if voided else "DOUBLE RENT" if fully_paid else "CASH LIMIT"
	var value=d.saved if voided else d.amount
	var mark="VOID" if voided else "PAID" if fully_paid else "SHORT"
	var stamp=Color("117661") if voided else Color("ad3b2e")
	var sheet=Color("fff2cb")
	var rule=Color("c6ad7b")
	var ink=Color("10253a")
	var lot=C.space(s.contract.lot).name if s.contract.lot>=0 else "City lease"
	var age=s.duration-s.timer
	var still=app.prefs.motion
	var rise=0.0 if still else -22*pow(1.0-clampf(age*4.0,0.0,1.0),3)
	draw_set_transform(Vector2(67,432+rise))
	panel(Rect2(0,8,776,353),Color("735634"),14)
	panel(Rect2(0,0,776,353),sheet,14)
	panel(Rect2(16,15,744,323),sheet,7,2,rule)
	text("BULLION BAY     /     RENT DUEL",39,48,420,21,ink,BOLD)
	text(lot.to_upper(),464,47,273,21,ink,BOLD,R)
	stroke(Vector2(36,81),Vector2(739,81),rule,2.0)
	avatar(s.seats[d.guest].face,d.guest,Vector2(106,171),56)
	text(note,192,132,354,48,ink,BIG)
	coin(Vector2(220,202),26)
	text(amount(value),260,201,238,65,ink,BIG)
	var line=guest+" kept the rent" if voided else guest+" paid "+owner
	if d.bounty>0:line+="    •    Bounty +"+amount(d.bounty)
	if not fully_paid and not voided:line+="    •    "+amount(value)+" of "+amount(due)
	text(line,38,278,690,27,ink,BOLD)
	var by=owner+" played rigged" if s.contest.rig>=0 else owner+" took the house cut"
	if s.contest.rig>=0:
		by+="    /    "+C.perk(s.contest.game,s.contest.twist,s.contest.special).get_slice(" • ",0)
	else:
		by+="    /    "+str(s.contest.cut)+"% with a "+str(C.HOST_GUARANTEE)+" minimum"
	text(by,39,315,696,21,ink,BODY)
	for j in 2:
		var x=0 if j==0 else 776
		draw_circle(Vector2(x,81),10,BLACK,true,-1,true)
	var press=1.0 if still else clampf((age-0.15)*7.0,0.0,1.0)
	if press>0.0:
		var scale_mark=1.0+0.24*pow(1.0-press,2)-0.046*sin(press*PI)
		draw_set_transform(Vector2(67+620,432+rise+176),-0.165,Vector2.ONE*scale_mark)
		draw_rect(Rect2(-112,-49,224,98),stamp,false,6,true)
		draw_rect(Rect2(-101,-38,202,76),stamp,false,2,true)
		text(mark,-88,0,176,63,stamp,BIG,M)
	draw_set_transform(Vector2.ZERO)

func _ledger(s: Dictionary) -> Array:
	var r=s.settlement
	var rows=[]
	for d in (r.deals if s.contest.finale else []):
		var name_text=s.seats[d.guest].name
		if d.saved>0:
			var what=name_text+" dodged "+amount(d.saved)+" rent"
			if d.bounty>0:
				rows.append([what+"   /   Bounty",plus(d.bounty),GOLD])
			else:
				rows.append([name_text+" dodged rent",amount(d.saved),COOL])
		else:
			rows.append([name_text+" paid "+s.seats[d.owner].name+("   /   Tie" if d.tie else ""),amount(d.amount),HOT])
	if not r.pool.is_empty():
		for i in r.pool.hosts:
			if r.pool.hosts[i]>0:
				var held=s.contest.proxy==i and r.pool.fee<C.HOST_GUARANTEE
				rows.append([s.seats[i].name+("   /   House minimum" if held else " took a cut"),plus(r.pool.hosts[i]),GOLD])
		if r.pool.voided:
			if r.pool.total>0: rows.append(["Bets refunded",amount(r.pool.total),SILVER])
		else:
			var shown=[]
			for i in app.room.seats+r.pool.net.keys():
				var net=r.pool.net.get(i,0)
				var label="Bet"
				if not s.get("receipts",[]).is_empty():
					var row=s.receipts.front().rows[i]
					if row[B.Entry.INTEREST]:
						net+=row[B.Entry.INTEREST]
						label="After interest"
					elif row[B.Entry.PERSONAL]:
						label="Personal stake" if net<0 else "Personal win"
					var back=B.returned(s.receipts.front(),i)
					if back>0:label+="  •  "+amount(back)+" back"
				if i in shown or (net==0 and label=="Bet"):
					continue
				shown.append(i)
				rows.append([s.seats[i].name+"   /   "+label,plus(net),COOL if net>0 else HOT if net<0 else SILVER])
	return rows

func _my_change(s: Dictionary) -> void:
	var changes=B.impacts(s,s.receipts.front(),app.room.seats)
	if changes.is_empty():return
	text("Net change",331,825,118,21,SILVER,BOLD)
	var cell=minf(262.0,810.0/changes.size())
	var x=457.0
	for team_id in changes:
		var value=changes[team_id]
		var shade=COOL if value>0 else HOT if value<0 else SILVER
		var who=B.holder(s,team_id)
		var badge="Team "+str(team_id+1) if s.duo else ("You" if changes.size()==1 else "P"+str(who+1))
		panel(Rect2(x,801,cell-12,48),NAVY,12,2,pc(who))
		text(badge,x+14,824,76,21,WHITE,BOLD)
		text(plus(value),x+90,824,cell-119,28,shade,BOLD,R)
		x+=cell

func result(s: Dictionary) -> void:
	var r=s.settlement
	var practice=s.practice>=0
	draw_rect(ALL,Color("02112bd5"))
	banner(C.TITLES[s.contest.game].to_upper(),67,80,251,COOL)
	if s.contest.twist or s.contest.special:
		banner(C.course(s.contest.game,s.contest.twist,s.contest.special).to_upper(),347,80,295,GOLD)
	var header=side_name(s,r.winner)+" wins!"
	if s.finalists.size()>1:
		header=side_name(s,r.winner)+" win!"
	if r.tie:
		header="Dead heat!" if not s.contest.finale else "Shared first place!"
	text(header.to_upper(),64,165,1270,86,GOLD,BIG)
	text(Verdict.reason(s),69,233,1431,26,WHITE,BOLD)
	clock_arc(Vector2(1409,118),s,47)
	menu_icon()
	if practice:
		_ranks(s,326,274,943,65,false)
		text("Practice complete",325,833,942,25,SILVER,BODY,M)
		return
	_ranks(s,67,272,776,66,true)
	if not s.contest.finale and not r.deals.is_empty() and not s.contract.is_empty():
		_rent_receipt(s)
	var rows=_ledger(s)
	var size_px=clampi(382/maxi(rows.size(),1),18,49)
	var y=271
	lift(Rect2(865,y,666,515))
	var title="Betting pool    "+amount(r.pool.total)
	if not s.get("receipts",[]).is_empty():
		var back=B.returned(s.receipts.front())
		if back>0:title="Staked "+amount(r.pool.total)+"    /    "+amount(back)+" returned"
	if r.pool.total==0: title="No bets placed"
	elif r.tie: title="Dead heat    /    Stakes returned"
	text(title,898,y+48,577,30,WHITE,BOLD)
	stroke(Vector2(898,y+86),Vector2(1495,y+86),STROKE)
	for k in rows.size():
		var row=rows[k]
		var mid=y+101+size_px*(k+0.4)
		text(row[0],898,mid,423,mini(23,size_px-4),SILVER,BOLD)
		text(row[1],1324,mid,163,mini(25,size_px-3),row[2],BOLD,R)
	var after="Lesson summary" if s.get("lesson",false) else "Back to the city"
	if s.contest.finale:
		after="Final standings" if s.round==s.rounds else "Round "+str(s.round+1)
	if not s.get("receipts",[]).is_empty():
		button("receipts",Rect2(69,802,232,48),"Full receipt",false,true,20)
		_my_change(s)
	text(after,1275,825,244,22,SILVER,BOLD,R)
	valuebar(Rect2(68,862,1459,7),s.timer/s.duration,COOL)

func _delta(s: Dictionary,value: int) -> String:
	match s.contest.game:
		0:return "%+d pts"%value
		1:return "%+d gold"%value if s.contest.get("special",false) else "%+.1f rows"%(value*0.1)
	if s.contest.get("special",false):return ("%+d gate" if absi(value)==1 else "%+d gates")%value
	return "%+.2f laps"%(value*0.01)

func _one_call(s: Dictionary,i: int,desk: Rect2) -> void:
	var d=s.desk
	var phase=d.phase
	var c=s.contest
	var time=maxf(d.until-s.arena.t,0.0)
	var total=C.CALL_PICK if phase=="open" else C.CALL_LENGTH if phase=="watch" else C.CALL_SHOW
	var selected=d.picks.get(i,-1)
	var choosing=phase=="open" and selected<0
	var gains=Press.gains(s)
	var span=Rect2(desk.position.x+256,desk.position.y,440,desk.size.y)
	var bet=B.bet_of(s,i)
	var names=[]
	for side in 2:
		var first=c.sides[side].front()
		var name_text="Temp" if first==c.proxy else side_name(s,side)
		names.append(name_text)
		var box=Strip.choice(desk,side)
		var accent=pc(first)
		var hot=choosing and hit("call_%d_%d_%d"%[i,side,d.window],box)
		var edge=WHITE if hot else accent
		var ink=GOLD if selected==side else WHITE
		lift(box,TILE.lightened(0.12) if hot else TILE if choosing or selected==side else NAVY,15,edge,6.0)
		avatar(s.seats[first].face,first,box.position+Vector2(48,48),35)
		var x=box.position.x+89
		text(name_text,x,box.position.y+29,144,29,ink,BOLD,M)
		if choosing:
			keycap(input_name(i,side),x+15,box.position.y+66,114,35,accent)
		else:
			var small="Your pick" if selected==side else "Rival"
			if not gains.is_empty():small=_delta(s,gains[side])
			text(small,x,box.position.y+66,143,24,ink,BOLD,M)
	var topic=["scores more","digs farther","drives farther"][c.game]
	if c.special:topic=["scores more","mines more gold","hits more gates"][c.game]
	var tint=GOLD if phase=="open" else COOL
	var head="Free call   •   %ds"%ceili(time)
	var body="Who %s in %ds?"%[topic,int(C.CALL_LENGTH)]
	if not choosing:
		head="Watching" if selected<0 else "You picked "+names[selected]
		body="Starts in %d…"%ceili(time) if phase=="open" else "Live   •   %ds left"%ceili(time)
		if phase=="reveal":
			body="Draw" if d.winner<0 else names[d.winner]+" wins the call"
			if selected>=0 and d.winner>=0:
				body="Good call!   +1" if d.winner==selected else "Missed it"
				tint=COOL if d.winner==selected else HOT
	var ticket="No chips at stake" if bet.get("amount",0)==0 else "Bet   %d on %s"%[bet.amount,names[bet.pick]]
	lift(span,NAVY,15,tint,5)
	text(head,span.position.x+8,797,424,24,tint,BOLD,M)
	text(body,span.position.x+8,829,424,27,WHITE,BOLD,M)
	text(ticket,span.position.x+8,858,424,21,SILVER,BOLD,M)
	valuebar(Rect2(span.position.x+16,875,408,5),clampf(time/total,0,1),tint)

func _calls(s: Dictionary,watchers: Array,desk: Rect2) -> void:
	var d=s.desk
	var phase=d.phase
	var remaining=maxf(d.until-s.arena.t,0.0)
	var percent=clampf(remaining/[C.CALL_PICK,C.CALL_LENGTH,C.CALL_SHOW][["open","watch","reveal"].find(phase)],0,1)
	var topic=["scores more","digs farther","drives farther"][s.contest.game]
	if s.contest.special:topic=["scores more","mines more gold","hits more gates"][s.contest.game]
	var title="Free call   /   Who "+topic+" in the next %d s?"%int(C.CALL_LENGTH)
	var gains=Press.gains(s)
	var names=[]
	for idx in 2:
		names.append("Temp" if s.contest.proxy in s.contest.sides[idx] else side_name(s,idx))
	var color=GOLD if phase=="open" else COOL
	if not gains.is_empty():
		var action="Live   %ds"%ceili(remaining)
		if phase=="reveal":
			action="Tied" if d.winner<0 else names[d.winner]+" wins the call"
		title="%s    •    %s  %s    /    %s  %s"%[action,names[0],_delta(s,gains[0]),names[1],_delta(s,gains[1])]
	var header=Rect2(desk.position.x+5,desk.position.y,desk.size.x-10,40)
	panel(header,BLACK,11,1,STROKE)
	text(title,header.position.x+10,header.position.y+17,header.size.x-20,20,color,BOLD,M)
	valuebar(Rect2(header.position.x+12,header.end.y-5,header.size.x-24,4),percent,color)
	for k in watchers.size():
		var i=watchers[k]
		var area=Strip.ticket(desk,watchers.size(),k)
		var p=area.position
		panel(area,NAVY,13,2,pc(i))
		text("P"+str(i+1),p.x+7,p.y+29,43,19,pc(i),BOLD,M)
		if phase=="open" and not d.picks.has(i):
			for option in 2:
				var key=input_name(i,option)
				var rect=Strip.option(area,option)
				button("call_%d_%d_%d"%[i,option,d.window],rect,key+"   "+names[option],false,true,19)
		else:
			var pick=d.picks.get(i,-1)
			var label="Watching"
			var ink=SILVER
			if pick>=0:
				label="Called   •   "+names[pick]
				ink=WHITE
				if phase=="reveal":
					label="Draw" if d.winner<0 else "Good call!   +1" if d.winner==pick else "Missed it"
					ink=SILVER if d.winner<0 else COOL if d.winner==pick else HOT
			text(label,p.x+50,p.y+24,area.size.x-62,22,ink,BOLD,M)
		var bet=B.bet_of(s,i)
		var ticket="No bet" if bet.get("amount",0)==0 else "%d on %s"%[bet.amount,names[bet.pick]]
		text(ticket,p.x+10,p.y+60,area.size.x-20,15,SILVER,BOLD,M)
