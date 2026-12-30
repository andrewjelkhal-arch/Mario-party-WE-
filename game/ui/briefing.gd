extends "res://ui/coach.gd"
## The three visible cues belong to the current rules. Keep the hazard
## even when a different scoring objective and an owner perk are active.
const Fighter=preload("res://arenas/rooftop.gd")
const Miner=preload("res://arenas/mine.gd")

static func brief_goal(c: Dictionary,duo: bool) -> String:
	var crew=c.sides[0].size()>1
	if c.game==0:
		if c.special:return "Stay in the moving ring. Every half second inside scores."
		return "Score the most points. Knock rivals off the roof."
	if c.game==1:
		if c.special:
			return "Collect the most gold together. Dig stars by hand." if crew else "Collect the most gold. Dig stars by hand."
		if crew:return "First to the gem wins for both. Crates supply your partner too."
		return "Reach the gem first. Low numbers take fewer hits."
	if c.special:
		if crew and not duo:return "Share a car. Hit the most gates together. Laps break ties."
		return C.OBJECTIVES[2]
	if crew and not duo:return "One car, two wallets. Lead at the bell to both win."
	return "Lead at the closing bell. Steer where you want to go."

# Three short phrases leave room for mapped controls and a clear playfield.
static func cues(c: Dictionary) -> Array:
	var cards=[]
	match c.game:
		0:
			cards.append(["ring","Shove rivals out"] if c.special else ["case","Hit +%d   /   KO +%d"%[Fighter.HIT,Fighter.KO]])
			cards.append(["safe","Dodge the swinging safe"] if c.twist else ["wind","Counter weakens gusts"])
			cards.append(["guard","Counter the gold arc"])
		1:
			if c.special:
				cards.append(["star","Mine a star for +%d extra"%Miner.SEAM_BONUS])
				cards.append(["lock","Blast locked doors"] if c.twist else ["unsafe","Dodge red lanes"])
				cards.append(["gem","+%d per row   /   Gem +%d"%[Miner.ROW_GOLD,Miner.EXIT_BONUS]])
			else:
				cards.append(["green","Take the green gate"] if c.twist else ["number","Pick low numbers"])
				cards.append(["lock","Blast locked doors"] if c.twist else ["unsafe","Dodge red lanes"])
				cards.append(["supply","Crates refill dynamite"])
		2:
			cards.append(["gate","Gates give a speed boost"] if c.special else ["start","Start to the right"])
			cards.append(["van","Watch for oncoming vans"] if c.twist else ["crate","Turbo smashes crates"])
			cards.append(["swap","Swap jobs halfway"] if c.sides.front().size()>1 else ["pulse","Pulse hits nearby cars"])
	if c.rig>=0:
		# A duel never has a shared driver. Preserve the gold breakdown
		# when the third slot becomes the rigged owner's advantage.
		if c.game==1 and c.special:cards[0]=["star","Star +%d   /   Gem +%d"%[Miner.SEAM_BONUS,Miner.EXIT_BONUS]]
		cards[2]=["rig",C.perk(c.game,c.twist,c.special,true)]
	return cards

func _brief_strip(s: Dictionary,active: Array) -> void:
	var c=s.contest
	var content=cues(c)
	var height=82
	var mid=840
	panel(Rect2(55,mid-height/2,1490,height),Color("021326ed"),15,2,STROKE)
	for k in 3:
		var x=62+k*492
		if k>0:stroke(Vector2(x,816),Vector2(x,864),STROKE,2.0)
		var item=content[k]
		if item[0]=="rig":
			var label=item[1]
			if c.game==0 and not c.special:
				label="First fall triggers shockwave" if active==[c.rig] else "Counter first landing wave"
			icon("crown",Vector2(x+52,mid),24,GOLD)
			text(s.seats[c.rig].name.to_upper()+"   /   RIGGED",x+101,822,365,19,GOLD,BOLD)
			text(label,x+101,853,371,25,WHITE,BOLD)
			continue
		var width=minf(372,BOLD.get_string_size(item[1],L,-1,26).x)
		var origin=x+246-(width+76)*0.5
		_cue_art(item[0],Vector2(origin+27,mid))
		text(item[1],origin+76,mid-1,width+9,26,WHITE,BOLD)

# Miniatures use the same colors and symbols as the arena props.
func _cue_art(kind: String,at: Vector2) -> void:
	draw_set_transform(at)
	var center=Vector2.ZERO
	match kind:
		"case":
			panel(Rect2(-9,-20,18,9),DARK,3,3,GOLD)
			panel(Rect2(-24,-12,48,34),Color("b14520"),6,2,GOLD)
			panel(Rect2(-24,-12,48,19),GOLD,4)
			panel(Rect2(-6,2,12,11),WHITE,2,2,BLACK)
			for x in [-17,14]:stroke(Vector2(x,-10),Vector2(x,19),Color("743520"),3.4)
		"ring":
			draw_circle(center,23,Color("b77716"),true,-1,true)
			draw_arc(center,23,0,TAU,48,GOLD,4,true)
			draw_arc(center,10,0,TAU,36,WHITE,3,true)
			for j in 8:
				var radial=Vector2.RIGHT.rotated(j*PI/4)
				stroke(radial*17,radial*21,WHITE,2.8)
		"guard":
			var shield=PackedVector2Array([Vector2(-14,-13),Vector2(0,-18),Vector2(14,-13),Vector2(13,5),Vector2(0,18),Vector2(-13,5),Vector2(-14,-13)])
			draw_colored_polygon(shield,Color("168e91"))
			draw_polyline(shield,COOL,3,true)
			stroke(Vector2(0,-10),Vector2(0,9),WHITE,3.4)
			draw_arc(center,24,-PI/3.0,PI/3.0,24,GOLD,6,true)
		"wind":
			for j in 3:
				var start=Vector2(-21+6*(j%2),-10+11*j)
				var finish=Vector2(10 if j==1 else 16,start.y)
				stroke(start,finish,WHITE if j==1 else COOL,4)
				draw_arc(finish+Vector2(0,-6),6,-PI*0.83,PI/2,18,WHITE if j==1 else COOL,4,true)
		"safe":
			stroke(Vector2(0,-29),Vector2(0,-16),STROKE,6)
			panel(Rect2(-20,-17,40,40),TOP,6,3,GOLD)
			panel(Rect2(-13,-10,26,26),BLACK,3,2,SILVER)
			draw_circle(Vector2(0,3),9,GOLD,true,-1,true)
			for i in 6:
				var dir=Vector2.RIGHT.rotated(i*PI/3)
				stroke(Vector2(0,3)+dir*4,Vector2(0,3)+dir*11,WHITE,2.7)
			draw_circle(Vector2(0,3),5,BLACK,true,-1,true)
		"number","supply":
			panel(Rect2(-23,-22,46,44),Color("1a95c2") if kind=="number" else Color("108b78"),7)
			if kind=="supply":
				_hazard_tape()
				stroke(Vector2(0,-13),Vector2(0,-3),COOL,4)
				stroke(Vector2(-5,-8),Vector2(5,-8),COOL,4)
				text("2",-16,6,32,26,WHITE,BIG,M,2)
			else:
				panel(Rect2(-14,-15,28,30),DARK,5)
				text("1",-14,-1,28,32,WHITE,BIG,M)
		"unsafe":
			for side in [-1,1]:
				stroke(Vector2(18*side,-19),Vector2(25*side,20),HOT,4.0)
				stroke(Vector2(11*side,-10),Vector2(-13*side,14),HOT,7.0)
		"green","lock":
			var shut=kind=="lock"
			panel(Rect2(-22,-23,44,46),Color("593343") if shut else Color("0c403b"),6,3,HOT if shut else COOL)
			if shut:
				draw_arc(Vector2(0,-6),9,PI,TAU,20,WHITE,4,true)
				panel(Rect2(-13,-6,26,21),GOLD,4)
				draw_circle(Vector2(0,4),3,BLACK,true,-1,true)
			else:
				stroke(Vector2(0,14),Vector2(0,-14),COOL,6)
				for side in [-1,1]:stroke(Vector2(12*side,-2),Vector2(0,-14),COOL,6)
		"star":
			var star=PackedVector2Array()
			for j in 10:star.append(Vector2.UP.rotated(PI*0.2*j)*(26 if j%2==0 else 13))
			draw_colored_polygon(star,GOLD)
			star.append(star[0])
			draw_polyline(star,WHITE,2.4,true)
			sparkle(Vector2(0,-1),9,WHITE)
		"gem":
			var gem=PackedVector2Array([Vector2(-25,-5),Vector2(-14,-19),Vector2(14,-19),Vector2(25,-5),Vector2(0,23)])
			draw_colored_polygon(gem,Color("2489b4"))
			draw_colored_polygon(PackedVector2Array([gem[1],gem[2],gem[3],gem[0]]),COOL)
			draw_colored_polygon(PackedVector2Array([Vector2(-11,-5),Vector2(11,-5),gem[4]]),Color("9dffe2"))
			stroke(gem[0],gem[3],WHITE,3)
			sparkle(Vector2(8,-14),11,WHITE)
		"gate","start":
			var gates=kind=="gate"
			if gates:slash(Rect2(-25,-19,51,38),Color("bc7213"),7)
			for j in 2:chevron(Vector2(19*j-6,0),1,WHITE if gates else COOL,15,6)
		"crate":
			panel(Rect2(-23,-23,46,46),BLACK,5,3,Color("755f37"))
			_hazard_tape()
			text("!",-15,-1,30,34,WHITE,BIG,M)
		"van":
			for x in [-19,10]:
				for y in [-17,9]:panel(Rect2(x,y,9,14),SILVER,3)
			panel(Rect2(-20,-20,40,40),HOT,6)
			panel(Rect2(-16,-18,32,13),BLACK,4)
			for x in [-14,6]:panel(Rect2(x,13,8,5),GOLD,2)
			for side in [-1,1]:stroke(Vector2(side*11,1),Vector2(0,8),WHITE,5)
		"swap":
			for side in [-1,1]:
				var tip=Vector2(20*side,9*side)
				stroke(Vector2(-tip.x,tip.y),tip,COOL if side==1 else GOLD,5)
				chevron(tip,side,COOL if side==1 else GOLD,9,5)
		"pulse":
			draw_circle(center,7,WHITE,true,-1,true)
			for radius in [15,24]:draw_arc(center,radius,0,TAU,46,COOL,4,true)
	draw_set_transform(Vector2.ZERO)

func _hazard_tape() -> void:
	for y in [-21,15]:
		draw_rect(Rect2(-20,y,40,6),GOLD)
		for j in 5:slash(Rect2(-20+8*j,y,7,6),BLACK,3.0)
