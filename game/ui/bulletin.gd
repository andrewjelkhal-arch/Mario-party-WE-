extends "res://ui/lobby_rules.gd"
## The Bullion Post goes to print only on a headline. Its results come
## straight from the settled transaction, including assets and debt.
const Ledger=preload("res://core/ledger.gd")
const DiceMarket=preload("res://core/dice_market.gd")
const Col=Ledger.Field
const Type=Ledger.Kind

func id_name(s: Dictionary,i: int,short_name: bool=false) -> String:
	return "P"+str(i+1) if short_name else s.seats[i].name

func team(s: Dictionary,i: int) -> String:
	if not s.duo:
		return s.seats[i].name
	var seat=B.holder(s,s.seats[i].team)
	return s.seats[seat].name+" & "+s.seats[seat+1].name

func _front_page(s: Dictionary,prop) -> void:
	var age=maxf(0.0,s.duration-s.timer)
	var enter=0.0 if app.prefs.motion else exp(-age*18.0)*cos(age*20)
	var ink=Color("182d40")
	var paper=Color("fff1d0")
	var worn=Color("dfcaa5")
	var red=Color("b82631")
	var x=231
	var y=253+roundf(enter*60)
	var w=762
	var h=327
	# Offset sheets under a thick letterpress rule.
	panel(Rect2(x-4,y+18,w+8,h),Color("0615279d"),12)
	panel(Rect2(x-3,y+11,w,h),worn,6,3,ink)
	panel(Rect2(x+6,y+6,w,h),paper,6,3,ink)
	panel(Rect2(x,y,w,h),paper,6,4,ink)
	var left=x+23
	var right=x+w-23
	for gap in [67,72,h-19]:
		stroke(Vector2(left,y+gap),Vector2(right,y+gap),ink,4 if gap==67 else 2)
	banner("EXTRA",left+6,y+40,109,red,Color.WHITE,19)
	text("THE BULLION POST",x+142,y+36,w-284,47,ink,BIG,M)
	for dx in [-189,189]:sparkle(Vector2(x+w/2+dx,y+38),10,ink)
	text("ROUND  %02d"%s.round,right-121,y+37,121,19,ink,BOLD,R)
	var center=Vector2(x+148,y+190)
	var bg=[Color("ffd29b"),Color("a2e4cc"),Color("a4dfec")][prop.index%3]
	draw_circle(center,102,bg)
	draw_arc(center,109,0,TAU,84,Color(ink,0.52),2.0,true)
	for j in 2:
		var offset=Vector2(101 if j==0 else -105,-71 if j==0 else 69)
		var size=10.0 if app.prefs.motion else 10.0+sin(age*5+j*3)*3.5
		sparkle(center+offset,size,red)
	draw_texture_rect(prop.get_texture(),Rect2(center-Vector2(119,119),Vector2(238,238)),false)
	var body_x=x+282
	var column=right-body_x-8
	text(s.title.to_upper(),body_x,y+132,column,61,ink,BIG)
	stroke(Vector2(body_x,y+175),Vector2(body_x+column,y+175),Color(ink,0.5),2)
	paragraph(s.body,body_x,y+209,column,26,ink,BODY)

func _headline_result(s: Dictionary,line: PackedInt32Array,x: float,y: float,w: float) -> void:
	var who=line[Col.WHO]
	var other=line[Col.OTHER]
	var event=line[Col.TAG]
	var swap=event==5 and line[Col.LOT]>=0 and line[Col.SECOND]>=0 and other!=-1
	var pair=other>=0 and not B.same(s,who,other)
	var w1=s.seats[who].team
	var delta=Ledger.change(line,w1)
	var gain=COOL if delta.net>0 else HOT if delta.net<0 else GOLD
	var accent=GOLD if pair else gain
	var topic=["MARKET CRASH","LUNCH BILL","SIGNING BONUS","DIVIDEND","WEALTH TAX",
		"DEED SWAP" if swap else "BREAKUP FEE","ADVICE FEES",
		"FREE FLOOR" if line[Col.LOT]>=0 else "PERMIT SOLD","TEAM BONUS","TEAM FINE"][event]
	banner(topic,x+6,y+22,174 if pair else 213,accent)
	if pair:
		text("NET WORTH",x+191,y+21,w-191,17,SILVER,BOLD,R)
		for j in 2:
			var seat=who if j==0 else other
			var at=y+56+j*125
			var a=Ledger.change(line,s.seats[seat].team)
			var tint=COOL if a.net>0 else HOT if a.net<0 else SILVER
			panel(Rect2(x,at,w,112),TILE,13)
			avatar(s.seats[seat].face,seat,Vector2(x+42,at+40),28)
			text(team(s,seat),x+84,at+24,w-95,21,WHITE,BOLD)
			text(plus(a.net),x+83,at+55,w-92,38,tint,BIG)
			var info="Cash left   "+amount(B.account(s,seat).cash)
			if swap:
				var site=line[Col.SECOND if j==0 else Col.LOT]
				info="Gets "+C.space(site).name
				if s.lots[site].level>0:info+="    •    L"+str(s.lots[site].level)
			elif a.debt<0:
				info=amount(-a.debt)+" repaid on loan"
			text(info,x+15,at+89,w-30,20,SILVER,BODY,M)
		text("Buildings stay on their lots" if swap else "Highest to lowest net worth",x,y+327,w,20,SILVER,BODY,M)
		return
	var wallet=B.account(s,who)
	var mid=x+w*0.5
	var offset=43.0 if s.duo else 0.0
	var first=B.holder(s,w1)
	avatar(s.seats[first].face,first,Vector2(mid-offset,y+108),42)
	if s.duo:avatar(s.seats[first+1].face,first+1,Vector2(mid+offset,y+108),42)
	text(team(s,who),x,y+180,w,28,WHITE,BOLD,M)
	text(plus(delta.net),x,y+238,w,75,gain,BIG,M)
	var detail="Cash left   "+amount(wallet.cash)
	if delta.debt<0:
		detail="Cash "+plus(delta.cash)+"    •    Loan "+amount(delta.debt)
	elif delta.assets>0 and line[Col.LOT]>=0:
		var site=line[Col.LOT]
		detail="Rent %d   •   House cut %d%%"%[B.rent(s,site),B.cut(s,site)]
	elif event==6:
		var n=0
		for j in s.accounts.size():
			if Ledger.change(line,j).cash<0:n+=1
		detail="Paid by %d "%n+("rival" if n==1 else "rivals")
	elif event==3 and not B.portfolio(s,who).is_empty():
		var n=B.portfolio(s,who).size()
		detail="%d "%n+("lot" if n==1 else "lots")+"   ×   "+amount(C.EVENT_DIVIDEND)
	text("PROPERTY VALUE" if delta.assets else "NET WORTH",x,y+292,w,18,gain,BOLD,M)
	text(detail,x,y+329,w,22,SILVER,BODY,M)

static func local_market(s: Dictionary,seats: Array) -> Dictionary:
	var line=Ledger.latest(s)
	var total=0
	if not line.is_empty() and line[Col.KIND] in [Type.FORECAST,Type.ROLL_OFF]:
		var teams=[]
		for j in seats:
			var team_id=s.seats[j].team
			if team_id not in teams and Ledger.involves(s,line,team_id):
				teams.append(team_id)
				total+=Ledger.change(line,team_id).net
		if teams.is_empty():return {}
		var label=("Your net" if not s.duo else "Team net") if teams.size()==1 else "Local net"
		return {"label":label,"value":total}
	for j in seats:
		if j in s.market.won:total+=C.PROP_PAY
		elif s.market.has("rival") and s.market.picks.get(j,-1)>=0 and DiceMarket.outcome(s.market.dice)==DiceMarket.TIE:total+=C.PROP_COST
	return {"label":"Local return","value":total}

func _market_end(s: Dictionary,x: float,y: float,w: float) -> void:
	var view=app.stage.market_close
	var hidden=app.inspection.visible_lot(s.phase,t,use_mouse)>=0 or not view
	var live=not hidden and not view.stopped
	var mid=x+w*0.5
	if s.market.has("rival"):
		_show_roll_off(s,x,y,w,hidden,live)
		return
	var high=s.market.high
	var col=WHITE if live else GOLD if high else BLUE
	var total=s.market.dice.reduce(func(a,b):return a+b,0)
	var scores=local_market(s,app.room.seats)
	if not hidden:
		var start=Vector2(300,280)
		var box=Rect2(start,Vector2(623,264))
		lift(box,BLACK,22,col,10)
		# Small ticker lights at the sides carry the team colors.
		for side in 2:
			for k in 6:
				var hit=not live and side==int(high)
				var color=(GOLD if side else BLUE) if hit else TOP
				panel(Rect2(start.x+23+563*side,start.y+56+k*32,14,18),color,4)
		draw_texture_rect(view.get_texture(),Rect2(start+Vector2(60,11),Vector2(504,192)),false)
		var line=start.y+223
		for pick in 2:
			var win=not live and pick==int(high)
			var allowed=(GOLD if pick else BLUE)
			var edge=start.x+52+309*pick
			var label=("HIGH    %d – %d"%[C.PROP_LINE,C.PROP_DICE*C.DIE]) if pick else ("LOW    %d – %d"%[C.PROP_DICE,C.PROP_LINE-1])
			panel(Rect2(edge,line-22,210,45),allowed if win else TILE,10,2,allowed if live else BLACK)
			text(label,edge+8,line,194,24,BLACK if win else WHITE if live else SILVER,BOLD,M)
		text("?" if live else str(total),start.x+270,line-2,83,49,col,BIG,M)
		_pick_labels(s,live)
	banner("SIDE MARKET",x+5,y+165,205,col)
	text("ROLLING…" if live else "HIGH" if high else "LOW",x,y+231,w,58,col,BIG,M)
	text("Three dice" if live else "Total    "+str(total),x,y+285,w,27,WHITE,BOLD,M)
	if hidden:
		for j in s.market.dice.size():
			die(Vector2(x+59+j*96,y+352),s.market.dice[j],53)
	else:
		var n=0
		for choice in s.market.picks.values():
			if choice>=0:n+=1
		var hits=s.market.won.size()
		var copy="No predictions" if not n else "%d in play"%n if live else "%d of %d correct"%[hits,n]
		text(copy,x,y+349,w,24,SILVER,BODY,M)
	panel(Rect2(x,y+398,w,80),TILE,12)
	if live or scores.is_empty():
		text("Market closed" if live else "No local predictions",x,y+437,w,23,SILVER,BODY,M)
	else:
		var value=scores.value
		text(scores.label,x+17,y+437,w*0.53,23,WHITE,BOLD)
		text(plus(value),mid+9,y+436,w*0.5-27,43,COOL if value>0 else HOT if value<0 else WHITE,BIG,R)

func _pick_labels(s: Dictionary,waiting: bool) -> void:
	var versus=s.market.has("rival")
	var tied=versus and DiceMarket.outcome(s.market.dice)==DiceMarket.TIE
	var width=minf(278,1546.0/s.seats.size())
	var first=(1600.0-width*s.seats.size())*0.5
	for i in s.seats.size():
		var pick=s.market.picks.get(i,-1)
		if pick<0:continue
		var x=first+width*(i+0.5)-79
		var won=i in s.market.won
		var net=C.PROP_PAY-C.PROP_COST if won else -C.PROP_COST
		var accent=SILVER if tied else COOL if won else HOT
		var shade=pc(DiceMarket.seat(s,pick)) if versus else GOLD if pick else BLUE
		var size=158 if waiting else 81
		var choice="P%d"%(1+DiceMarket.seat(s,pick)) if versus and not waiting else DiceMarket.label(s,pick).to_upper()
		panel(Rect2(x,721,158,36),BLACK,10,2,shade if waiting else accent)
		text(choice,x+4,738,size-8,21,shade,BOLD,M)
		if not waiting:text("±0" if tied else plus(net),x+78,738,74,26,accent,BOLD,M)

func _quick_result(s: Dictionary,line: PackedInt32Array,x: float,y: float,w: float) -> bool:
	var j=s.seats[s.turn].pos
	var left=""
	var right=""
	var val=""
	var val2=""
	var tint=WHITE
	var tint2=GOLD
	if not line.is_empty():
		var kind=line[Col.KIND]
		var who=line[Col.WHO]
		var delta=Ledger.change(line,s.seats[who].team)
		if s.notice_key=="cash" and kind==Type.RENT:
			var other=line[Col.OTHER]
			left="Team "+str(1+s.seats[who].team) if s.duo else team(s,who)
			right="Team "+str(1+s.seats[other].team) if s.duo else team(s,other)
			val=plus(delta.net)
			val2=plus(Ledger.change(line,s.seats[other].team).net)
			tint=HOT
			tint2=COOL
		elif (s.notice_key=="audit" and kind==Type.TAX) or (s.notice_key=="cash" and kind in [Type.PAYDAY,Type.RELIEF]):
			left="Cash"
			val=plus(delta.cash)
			tint=COOL if delta.cash>0 else HOT if delta.cash<0 else WHITE
			right="Loan" if delta.debt<0 else "Balance"
			val2=amount(delta.debt if delta.debt<0 else B.account(s,who).cash)
			tint2=COOL if delta.debt<0 else GOLD
	if j%4!=0 and s.notice_key in ["home","deed"]:
		left="Rent"
		right="House cut"
		val=amount(B.rent(s,j))
		val2="%d%%"%B.cut(s,j)
		tint2=COOL
	if left.is_empty():return false
	panel(Rect2(x,y,w,95),TILE,13)
	var half=w*0.5
	stroke(Vector2(x+half,y+14),Vector2(x+half,y+81),STROKE)
	for i in 2:
		var a=x+half*i+8
		text(left if i==0 else right,a,y+24,half-16,19,SILVER,BOLD,M)
		text(val if i==0 else val2,a,y+61,half-16,39,tint if i==0 else tint2,BIG,M)
	return true

func _roll_off_cards(s: Dictionary) -> void:
	var order=app.orders
	var mine=app.room.seats
	var solo=mine.size()==1
	var can_pick=solo and not order.chosen(s,mine[0]) and not order.locked(mine[0])
	for pick in 2:
		var x=67+743*pick
		var i=DiceMarket.seat(s,pick)
		var rival=s.seats[i]
		var col=pc(i)
		var box=Rect2(x,280,724,151)
		var hot=hit("predict"+str(pick),box,can_pick)
		var selected=can_pick and order.picks[mine[0]]==pick
		var watchers=s.market.picks.keys().filter(func(j):return s.market.picks[j]==pick)
		watchers.sort()
		lift(box,TOP if hot or selected else NAVY,19,WHITE if hot else GOLD if selected else col,6 if selected else 2)
		fade(Rect2(x+6,293,257,125),Color(col,0.20),Color(col,0.0))
		avatar(rival.face,i,Vector2(x+80,355),55,true)
		banner("P%d   /   ROLLER"%(i+1),x+164,324,182,col,BLACK,19)
		text(rival.name.to_upper(),x+161,384,258,57,WHITE,BIG)
		if selected:banner("YOUR PICK",x+476,280,171,GOLD,BLACK,19)
		var count=watchers.size()
		text("1 PICK" if count==1 else "%d PICKS"%count,x+399,332 if count else 356,292,22,SILVER,BOLD,R)
		for index in count:
			var seat=watchers[index]
			avatar(s.seats[seat].face,seat,Vector2(x+665-(count-1-index)*32,381),22)
	text("The city rolls for both players. Back either one for %d chips to win %d more."%[C.PROP_COST,C.PROP_PAY-C.PROP_COST],69,475,1451,26,WHITE)

func _show_roll_off(s: Dictionary,x: float,y: float,w: float,hidden: bool,live: bool) -> void:
	var dice=s.market.dice
	var winner=DiceMarket.outcome(dice)
	var tie=winner==DiceMarket.TIE
	var col=WHITE if live else GOLD if tie else pc(DiceMarket.seat(s,winner))
	var totals=[DiceMarket.total(dice),DiceMarket.total(dice,1)]
	if not hidden:
		var start=Vector2(210,195)
		var frame=Rect2(start,Vector2(785,405))
		lift(frame,BLACK,24,STROKE,12)
		for k in 2:
			var i=DiceMarket.seat(s,k)
			var seat=s.seats[i]
			var accent=pc(i)
			var px=start.x+14+382*k
			var leading=not live and k==winner
			panel(Rect2(px,209,375,377),TOP if leading else DARK,16,5 if leading else 2,GOLD if leading else accent)
			fade(Rect2(px+5,224,365,244),Color(accent,0.21),Color(accent,0),true)
			avatar(seat.face,i,Vector2(px+60,270),39,leading)
			text("P%d"%(i+1),px+118,251,229,24,accent,BOLD)
			text(seat.name.to_upper(),px+115,290,238,47,WHITE,BIG)
			var number="?" if live else str(totals[k])
			text(number,px+20,527,335,85,GOLD if leading else WHITE,BIG,M)
		draw_texture_rect(app.stage.market_close.get_texture(),Rect2(223,251,760,290),false)
		var badge=Vector2(603,394)
		draw_circle(badge,34,BLACK,true,-1,true)
		draw_arc(badge,34,0,TAU,50,GOLD,4,true)
		text("VS",badge.x-32,badge.y-2,64,31,GOLD,BIG,M)
		_pick_labels(s,live)
	banner("ROLL-OFF",x+4,y+162,155,col)
	var title="ROLLING…" if live else "TIED ROLL" if tie else DiceMarket.label(s,winner).to_upper()+" WINS"
	text(title,x,y+229,w,50,col,BIG,M)
	for k in 2:
		var seat=DiceMarket.seat(s,k)
		var at=y+299+57*k
		var value="?" if live else str(totals[k])
		text(s.seats[seat].name,x,at,w-86,28,pc(seat),BOLD)
		text(value,x+w-72,at,69,39,WHITE,BIG,R)
	var net=local_market(s,app.room.seats)
	panel(Rect2(x,y+398,w,80),TILE,12)
	if live or tie or net.is_empty():
		var line="Two dice each" if live else "All stakes returned" if tie else "No local predictions"
		text(line,x,y+437,w,24,SILVER,BODY,M)
	else:
		text(net.label,x+17,y+437,w*0.53,23,WHITE,BOLD)
		text(plus(net.value),x+w*0.53,y+436,w*0.47-18,43,COOL if net.value>0 else HOT if net.value<0 else WHITE,BIG,R)
