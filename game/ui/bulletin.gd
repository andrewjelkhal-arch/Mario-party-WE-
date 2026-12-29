extends "res://ui/lobby_rules.gd"
## The Bullion Post goes to print only on a headline. Its results come
## straight from the settled transaction, including assets and debt.
const Ledger=preload("res://core/ledger.gd")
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

func _forecast_result(s: Dictionary,line: PackedInt32Array,x: float,y: float,w: float) -> void:
	for j in s.market.dice.size():
		die(Vector2(x+43+j*93,y+409),s.market.dice[j],53)
	var value=0
	var label="Local return"
	if not line.is_empty() and line[Col.KIND]==Type.FORECAST:
		var teams=[]
		for j in app.room.seats:
			var team_id=s.seats[j].team
			if team_id not in teams and Ledger.involves(s,line,team_id):
				teams.append(team_id)
				value+=Ledger.change(line,team_id).net
		label=("Your net" if not s.duo else "Team net") if teams.size()==1 else "Local net"
		if teams.is_empty():
			text("No local predictions",x,y+471,w,23,SILVER,BODY,M)
			return
	else:
		for j in app.room.seats:
			if j in s.market.won:value+=C.PROP_PAY
	text(label+"   "+plus(value),x,y+471,w,26,COOL if value>0 else HOT if value<0 else WHITE,BOLD,M)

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
