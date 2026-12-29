extends "res://ui/statement.gd"
## Post-match details are derived only from the same authoritative figures
## that paid out the contest. No saved leaderboard or personal data.

func _local_flag(pair: Array,x: float,mid: float) -> void:
	var here=[]
	for i in pair:
		if i in app.room.seats:here.append("P%d"%(i+1))
	if here.is_empty():return
	var tag="YOU" if app.room.seats.size()==1 else "+".join(here)
	slash(Rect2(x,mid-14,84,28),COOL,5)
	text(tag,x+2,mid-1,80,18,BLACK,BOLD,M)

static func _practice_stats(s: Dictionary,idx: int) -> Array:
	var a=s.arena
	var sides=s.contest.sides
	var stats=s.settlement.stats
	var pair=sides[idx]
	var hits=0
	var cleared=0
	var knockouts=0
	for i in pair:
		var actor=a.actors[i]
		hits+=actor.get("hits",0)
		cleared+=actor.score
		knockouts+=actor.get("kos",0)
	if a.game==0:
		return [hits,knockouts,str(stats.points[idx])]
	if a.game==1:
		if a.special:return [hits,cleared,str(stats.points[idx])]
		# Standard Gem Rush takes the team's furthest miner. Only count
		# cleared walls for that player when showing the depth tiebreak.
		var first=stats.order.filter(func(i):return i in pair).front()
		var miner=a.actors[first]
		return [miner.hits,miner.score,"%.2f s"%miner.finish if miner.finish>0 else "%.3f"%(Dig.depth_milli(miner)*0.001)]
	var car=a.cars[idx]
	var laps=Ride.distance_units(car)/float(Ride.LAP_WEIGHT)
	return [car.hits,"%.3f"%laps if a.special else "",str(car.stamps) if a.special else "%.3f"%laps]

func _practice_order(s: Dictionary,x: float,w: float) -> void:
	var a=s.arena
	var order=s.settlement.stats
	var count=order.sides.size()
	var spacing=mini(91,564/count)
	var columns=[["Hits","KOs","Points"],["Strikes","Cleared","Gold" if a.special else "Depth / time"],
		["Hits","Laps" if a.special else "","Gates" if a.special else "Laps"]][a.game]
	var edges=[487,588,690]
	var widths=[92,94,132]
	text("FINAL ORDER",x+4,70,365,46,WHITE,BIG)
	for j in 3:
		text(columns[j].to_upper(),x+edges[j],74,widths[j],18,GOLD if j==2 else SILVER,BOLD,R)
	for k in count:
		var idx=order.sides[k]
		var pair=s.contest.sides[idx]
		var pos=order.rank[idx]
		var top=119+k*spacing
		var mid=top+(spacing-6)*0.5
		var lead=pos==1
		panel(Rect2(x,top,w,spacing-6),TILE if lead else NAVY,11,2,GOLD if lead else STROKE)
		text(str(pos),x+8,mid-1,45,24,GOLD if lead else SILVER,BOLD,M)
		for j in pair.size():
			var i=pair[j]
			avatar(s.seats[i].face,i,Vector2(x+83+j*45,mid),23)
		var left=167 if pair.size()>1 else 122
		text(side_name(s,idx),x+left,mid-1,380-left,23,WHITE,BOLD)
		_local_flag(pair,x+398,mid)
		var row=_practice_stats(s,idx)
		for j in 3:
			text(str(row[j]),x+edges[j],mid-1,widths[j],26 if j==2 else 22,GOLD if lead and j==2 else WHITE if j==2 else SILVER,BOLD,R)
	var line=119+spacing*count+24
	var hint="Hit +%d    •    KO +%d    •    Unforced fall −%d"%[Roof.HIT,Roof.KO,Roof.FALL]
	if a.game==0 and a.special:hint="Score by staying in the gold ring. Hits and KOs only move rivals."
	if a.game==1:
		hint="First to the gem wins. Otherwise compare depth, then walls cleared." if not s.duo else "The furthest miner represents each pair. Walls cleared break ties."
		if a.special:hint="Most gold wins. Dig starred ore by hand to collect its bonus."
	if a.game==2:
		hint="The most gates wins. Distance breaks ties." if a.special else "Distance wins. Hits count shots that stunned another car."
	text(hint,x+8,line,w-16,21,SILVER,BODY,M)
	if count>4:return
	var variant=int(a.twist)+2*int(a.special)
	if app.room.manages():variant=(variant+1)%4
	var title=C.course(a.game,variant%2==1,variant>=2,"Standard course")
	var tip=C.OBJECTIVES[a.game] if variant>=2 else C.LESSONS[a.game]
	if variant%2==1:tip+=" "+C.TWIST_TIPS[a.game].get_slice(".",0)+"."
	var top=line+38
	var mid=(top+725.0)*0.5
	var width=clampf((720-top-14)*16.0/9,270,382)
	var height=width*9.0/16
	lift(Rect2(x,top,w,725-top),NAVY,16,STROKE,5)
	draw_texture_rect(app.thumbs[a.game+variant*3],Rect2(x+14,mid-height/2,width,height),false)
	var left=x+width+36
	var span=w-width-58
	text("TRY A DIFFERENT COURSE" if app.room.manages() else "YOU PLAYED",left,mid-67,span,18,COOL,BOLD)
	text(title.to_upper(),left,mid-25,span,43,WHITE,BIG)
	paragraph(tip,left,mid+19,span,21,SILVER)

# Compare the winner with the best other wallet at the end of each round.
# When several players share first place, show the top-two gap instead.
static func lead_changes(s: Dictionary,ranking: Array) -> Dictionary:
	var shared=ranking[1].rank==1
	var chosen=s.seats[ranking.front().seat].team
	var trail=[]
	var held=1
	for r in range(1,s.accounts[0].history.size()):
		var first=s.accounts[chosen].history[r][0]
		var second=-2147483648
		for j in s.accounts.size():
			if j==chosen:continue
			var value=s.accounts[j].history[r][0]
			if shared and value>first:
				second=first
				first=value
			else:second=maxi(second,value)
		trail.append(first-second)
		if first<=second:held=r+1
	return {"trail":trail,"held":held,"shared":shared}

func _closing_margin(s: Dictionary,ranking: Array,box: Rect2) -> void:
	var changes=lead_changes(s,ranking)
	var series=changes.trail
	if series.is_empty():return
	var shared=changes.shared
	var x=box.position.x
	var top=box.position.y
	var height=box.size.y
	var big=height>180.0
	var color=GOLD if shared else COOL
	var title="SHARED FIRST PLACE" if shared else "WINNING MARGIN"
	var result=amount(ranking.front().worth)+" each" if shared else "%s chip%s"%[amount(series.back()),"" if series.back()==1 else "s"]
	var largest=maxi(1,maxi(absi(series.min()),absi(series.max())))
	var caption="Top two wallets tied" if shared else "Led every round" if changes.held==1 else "Held the lead from round %d"%changes.held
	var headline="Gap between the top two" if shared else "Leader’s margin by round"
	if not shared:headline=team(s,ranking.front().seat)+"   /   Lead by round"
	panel(box,NAVY,13,2,STROKE)
	var cy=box.get_center().y
	text(title,x+23,cy-39,266,18,color,BOLD)
	text(result.to_upper(),x+21,cy,267,46,WHITE,BIG)
	text(caption,x+23,cy+42,271,19,SILVER,BODY)
	var left=x+320
	var span=box.size.x-350
	var step_x=span/series.size()
	var baseline=cy+8.0
	var bound=(height-81.0)*0.5
	if shared or series.min()>=0:
		baseline=top+height-32
		bound=height-77
	text(headline,left,top+21,span,19,WHITE,BOLD,M)
	stroke(Vector2(left,baseline),Vector2(left+span,baseline),STROKE,2)
	for j in series.size():
		var margin=series[j]
		var pos=left+(j+0.5)*step_x
		var width=minf(46.0,step_x*0.63)
		var paint=GOLD if shared or margin==0 else COOL if margin>0 else HOT
		var high=maxf(3.0,absf(margin)*bound/largest)
		var y=baseline-high if margin>=0 else baseline
		draw_rect(Rect2(pos-width*0.5,y,width,high),paint)
		if big or j in [0,series.size()-1]:
			text(str(j+1),pos-step_x*0.5,top+height-15,step_x,16,GOLD if j==series.size()-1 else SILVER,BOLD,M)
