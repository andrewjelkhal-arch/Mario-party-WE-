extends "res://ui/social.gd"
## One mark per settled round. Draw the chosen wallet last so the path and
## its point markers remain easy to follow where fortunes intersect.

func history(s: Dictionary) -> void:
	draw_rect(ALL,Color("031427f5"))
	var through=s.accounts[0].history.size()-1
	var cursor=clampi(app.history_round,1,through)
	var wallet=B.account(s,app.sheet)
	var selected=s.seats[app.sheet].team
	var member=B.holder(s,selected)
	var col=pc(member)
	var current=wallet.history[cursor]
	var previous=wallet.history[cursor-1] if app.history_single else wallet.history[0]
	text("FOLLOW THE MONEY",63,90,838,71,WHITE,BIG)
	button("balances",Rect2(989,55,283,58),"Current standings",false,true,21)
	button("resume",Rect2(1294,55,235,58),"Back",true,true,22)
	var x=65
	lift(Rect2(x,158,880,512),NAVY,18,STROKE)
	text("NET WORTH",x+32,202,343,35,WHITE,BIG)
	var step="Round %d / %d"%[cursor,through]
	text(step,641,203,206,23,WHITE,BOLD,M)
	knob("round-",616,205,-1,cursor>1)
	knob("round+",877,205,1,cursor<through)
	var bottom=1000000
	var top=-1000000
	for row in s.accounts:
		for event in row.history:
			top=maxi(top,event[0])
			bottom=mini(bottom,event[0])
	var step_y=maxi(100,ceili((top-bottom)/400.0)*100)
	var lo=floori(float(bottom)/step_y)*step_y
	var hi=lo+step_y*5
	var left=196.0
	var right=887.0
	var gap=(right-left)/through
	var height=306.0
	var foot=575.0
	for j in 6:
		var y=foot-height*j/5
		text(amount(lo+j*step_y),79,y,98,18,SILVER,BODY,R)
		stroke(Vector2(left,y),Vector2(right+18,y),STROKE,1)
	for j in through+1:
		var point_x=left+gap*j
		text(str(j) if j else "Start",point_x-28,616,56,18,GOLD if j==cursor else SILVER,BOLD,M)
		if j==cursor:
			stroke(Vector2(point_x,foot-height-7.0),Vector2(point_x,foot+14.0),GOLD,2)
	for j in s.accounts.size()+1:
		if j==selected:continue
		var active=j==s.accounts.size()
		var idx=selected if active else j
		var color=pc(B.holder(s,idx))
		var series=s.accounts[idx].history
		var line=PackedVector2Array()
		for k in series.size():
			line.append(Vector2(left+gap*k,foot-height*float(series[k][0]-lo)/maxi(1,hi-lo)))
		if active:
			draw_polyline(line,BLACK,10,true)
		draw_polyline(line,color if active else Color(color,0.55),5.0 if active else 2.7,true)
		for k in line.size():
			if active or k==cursor:
				draw_circle(line[k],10 if active and k==cursor else 6,BLACK,true,-1,true)
				draw_circle(line[k],7 if active and k==cursor else 4.0,GOLD if active and k==cursor else color,true,-1,true)
	var panel_x=972
	lift(Rect2(panel_x,158,558,512),NAVY,18,col)
	avatar(s.seats[member].face,member,Vector2(1032,211),30)
	var who=team(s,member)
	text(who.to_upper(),1081,205,257,34,col,BIG)
	text(amount(current[0]),1327,206,169,32,GOLD,BOLD,R)
	button("whole",Rect2(1004,262,239,46),"Since start",not app.history_single,true,20,COOL)
	button("delta",Rect2(1257,262,239,46),"Round "+str(cursor),app.history_single,true,20,COOL)
	var labels=["Rent collected","Rent paid","House cut","Net bets","Finale prizes","Loan interest","City events & transfers"]
	for j in labels.size():
		var n=current[j+1]-previous[j+1]
		var y=344+j*35
		text(labels[j],1007,y,338,21,SILVER,BODY)
		text(plus(n),1348,y,146,22,HOT if n<0 else COOL if n>0 else SILVER,BOLD,R)
	stroke(Vector2(1005,584),Vector2(1495,584),STROKE,2)
	var diff=current[0]-previous[0]
	text("Total change",1005,621,276,23,WHITE,BOLD)
	text(plus(diff),1290,620,205,31,HOT if diff<0 else GOLD,BOLD,R)
	var span=1480.0/s.accounts.size()
	for j in s.accounts.size():
		var i=B.holder(s,j)
		var box=Rect2(60+span*j+5,708,span-10,98)
		var active=selected==j
		var hot=hit("account"+str(i),box)
		var color=pc(i)
		panel(box,TOP if hot or active else TILE,14,3 if active else 1,WHITE if hot else color)
		var mid=box.get_center()
		avatar(s.seats[i].face,i,Vector2(box.position.x+34,mid.y),23)
		if s.duo:
			avatar(s.seats[i+1].face,i+1,Vector2(box.position.x+82,mid.y),23)
		var indent=117 if s.duo else 67
		var width=box.size.x-indent-9
		text(team(s,i),box.position.x+indent,mid.y-18,width,19,color,BOLD)
		text(amount(s.accounts[j].history[cursor][0]),box.position.x+indent,mid.y+13,width,23,WHITE,BOLD)
	text("Select a wallet and a completed round. Purchases convert cash to property at the same value.",67,856,1466,22,SILVER,BODY)

func _books_title(label: String) -> void:
	draw_rect(ALL,Color("031427f5"))
	text(label,64,91,860,70,WHITE,BIG)
	button("balances",Rect2(1004,56,282,56),"Standings",false,true,22)
	button("resume",Rect2(1310,56,216,56),"Back",true,true,22)

func pending_rents(s: Dictionary) -> void:
	var deals=B.pending(s)
	var held=Turns.waiting(s)
	_books_title("DUEL ON HOLD" if held else "RENT AT THE BELL")
	if held:
		var claim=deals[Turns.held_index(s)]
		var name_text=s.seats[claim.guest].name
		var left=Turns.hold_turns(s,claim)
		var wait="One turn left" if left<=1 else "Up to %d turns left"%left
		text(wait+". "+name_text+" gets the duel unless a first-time landlord is challenged. Other claims go to the finale.",70,172,1448,25,WHITE,BODY)
	else:text("Beat the owner’s side in this round’s finale to skip rent. A tie costs normal rent.",70,172,1448,26,WHITE,BODY)
	var heads=["CHALLENGER","OWNER","PROPERTY","RENT","IF LOST","BOUNTY"]
	var cols=[91,394,689,976,1151,1335]
	for j in heads.size():
		text(heads[j],cols[j],252,273 if j<3 else 147,18,SILVER,BOLD,L if j<3 else R)
	for k in deals.size():
		var d=deals[k]
		var mid=317+k*67
		var ours=app.room.seats.any(func(i):return B.same(s,i,d.guest) or B.same(s,i,d.owner))
		panel(Rect2(68,mid-30,1460,60),TOP if ours else NAVY,11,2,GOLD if ours else STROKE)
		for j in 2:
			var who=d.guest if j==0 else d.owner
			avatar(s.seats[who].face,who,Vector2(cols[j]+22,mid),21)
			text(team(s,who),cols[j]+59,mid-1,218,23,WHITE,BOLD)
		if d.get("waiting",false):
			text(C.space(d.lot).name,cols[2],mid-14,279,21,WHITE,BODY)
			text("ON HOLD",cols[2],mid+13,279,17,GOLD,BOLD)
		else:text(C.space(d.lot).name if d.lot>=0 else "City lease",cols[2],mid,279,22,SILVER,BODY)
		text(amount(d.amount),cols[3],mid,147,25,WHITE,BOLD,R)
		text(amount(d.amount*C.CHALLENGE_MULT),cols[4],mid,147,25,HOT,BOLD,R)
		text(plus(C.BOUNTY) if d.bounty else "—",cols[5],mid,147,25,GOLD if d.bounty else SILVER,BOLD,R)
	text("Gold marks your wallet. Last place pays first. Ties pay together. A short wallet splits cash in proportion to rent due.",66,828,1462,22,SILVER)
	if app.room.mode!="couch":text("Online clocks keep running.",66,862,1462,21,HOT,BOLD)

func _receipt_name(s: Dictionary,r: Dictionary,side: int) -> String:
	if side<0: return "—"
	var people=[]
	for i in r.sides[side]:
		people.append(s.seats[i].name+("'s temp" if i==r.proxy else ""))
	return " & ".join(people)

func receipts(s: Dictionary) -> void:
	_books_title("RECEIPTS")
	var n=B.Bills.count(s)
	var idx=clampi(app.receipt_index,0,n-1)
	var r=B.Bills.get_bill(s,idx)
	knob("previous_bill",463,91,-1,idx<n-1)
	text("%d of %d"%[idx+1,n],492,91,143,21,WHITE,BOLD,M)
	knob("next_bill",665,91,1,idx>0)
	var event="Finale" if r.finale else "Rigged duel" if r.rig>=0 else "Rent duel   /   Temp"
	var layout=r.get("course",0)
	if layout>0:event+="    /    "+C.course(r.game,layout%2==1,layout>=2)
	text("Round %d    /    %s    /    %s"%[r.round,C.TITLES[r.game],event],68,171,833,28,GOLD,BOLD)
	var outcome="Shared first place" if r.winners.size()>1 else "Winner    "+_receipt_name(s,r,r.winners[0])
	text(outcome,906,170,611,26,WHITE,BOLD,R)
	var summary="Pool    "+amount(r.total)+"      /      Cut    "+amount(r.fee)
	if r.total==0:summary="No bets placed"
	elif r.voided:summary="Pool    "+amount(r.total)+"     /     All bets refunded"
	var excess=B.returned(r)
	if excess>0:summary+="     /     "+amount(excess)+" in unmatched chips returned"
	if r.proxy>=0 and r.fee<C.HOST_GUARANTEE:summary+="     /     City paid "+amount(C.HOST_GUARANTEE-r.fee)+" toward the house minimum"
	text(summary,70,217,1432,22,SILVER,BODY)
	var claims=r.get("claims",PackedInt32Array())
	if not claims.is_empty():
		var count=claims.size()/B.Bills.Rent.size()
		var label="1 rent claim" if count==1 else "%d rent claims"%count
		button("bill_items",Rect2(1205,788,318,62),"Show payouts" if app.rent_items else label,true,true,23,COOL,true)
		if app.rent_items:
			_rent_items(s,claims)
			return
	var headers=["PLAYER","BACKED","STAKE","BET","INTEREST","HOUSE","PRIZE","RENT","BOUNTY","TOTAL"]
	var x=[89,337,539,643,752,885,996,1106,1220,1352]
	var w=[232,193,88,96,105,88,90,99,105,145]
	for k in headers.size():
		text(headers[k],x[k],286,w[k],18,SILVER,BOLD,L if k<2 else R)
	var personal=false
	for i in s.seats.size():
		var row=r.rows[i]
		var mid=337+56*i
		var ours=i in app.room.seats
		panel(Rect2(65,mid-25,1465,50),TOP if ours else NAVY,10,2,pc(i) if ours else STROKE)
		avatar(s.seats[i].face,i,Vector2(x[0]+16,mid),18)
		var tag="T%d    "%(s.seats[i].team+1) if s.duo else ""
		text(tag+s.seats[i].name,x[0]+49,mid-1,w[0]-57,20,pc(i),BOLD)
		text(_receipt_name(s,r,row[B.Entry.PICK]),x[1],mid-1,w[1],20,WHITE,BOLD)
		var stake=row[B.Entry.STAKE]
		var private_fund=bool(row[B.Entry.PERSONAL])
		if private_fund: personal=true
		text((amount(stake)+("*" if private_fund else "")) if stake else "—",x[2],mid,w[2],21,GOLD if private_fund else WHITE,BOLD,R)
		for key in range(B.Entry.BET,B.Entry.NET+1):
			var val=row[key]
			var accent=HOT if val<0 else COOL if val>0 else SILVER
			text(plus(val) if val or key==B.Entry.NET else "—",x[key],mid,w[key],24 if key==B.Entry.NET else 20,accent,BOLD,R)
	var note="Total shows each player’s change to net worth from this game."
	if s.duo: note="Add teammates’ totals for the shared wallet."
	if personal:note+="   * Personal losses stay out of the shared total."
	text(note,67,808,1110,21,WHITE,BODY)
	var detail="Bets show profit or loss after the cut. Rent combines every claim in this contest."
	if excess>0:detail="Stake shows your original ticket. Bet shows the profit or loss after refunds and the cut."
	text(detail,67,851,1110,21,SILVER,BODY)

const STATEMENT_ROWS=7

func _line_copy(s: Dictionary,line: PackedInt32Array,wallet: int) -> Array:
	var i=line[Col.WHO]
	var k=line[Col.OTHER]
	var tag=line[Col.TAG]
	var lot=line[Col.LOT]
	var second=line[Col.SECOND]
	var us=s.seats[i].team==wallet
	var site=C.space(lot).name if lot>=0 else ""
	var other=team(s,k) if k>=0 else ""
	var who=team(s,i)
	var peer=other if us else who
	var player=s.seats[i].name
	match line[Col.KIND]:
		Type.BUY:return ["Purchase",site,BLUE]
		Type.BUILD:return ["Upgrade",site+"    /    Floor "+str(tag),BLUE]
		Type.RENT:return ["Rent paid" if us else "Rent received",site+("    /    To " if us else "    /    From ")+peer,GOLD]
		Type.AUCTION:return ["Won auction" if us else "Commission",site+"    /    "+("Listed by "+other if us else "Sold to "+who),GOLD]
		Type.PAYDAY:return ["Payday","Passed or landed on Payday",COOL]
		Type.TAX:return ["Tax audit","Fine paid to the city",HOT]
		Type.RELIEF:return ["Bailout","City aid to last place",COOL]
		Type.EVENT:
			var detail=["Market crash","Repaid expenses","Signing bonus","Dividend income",
				"To "+other if us else "From "+who,"Breakup fee","Advice sold" if us else "Paid "+who,
				"Permit sold",player+" took the credit",player+" passed the blame"][tag]
			if tag==5 and lot>=0 and second>=0:
				detail="Gave "+(site if us else C.space(second).name)+" for "+(C.space(second).name if us else site)
			if tag==7 and lot>=0:detail="Free floor at "+site
			return [C.EVENTS[tag],detail,GOLD]
		Type.ROLL_OFF:
			var a=tag/DiceMarket.RADIX
			var b=tag%DiceMarket.RADIX
			var score="%s %d  –  %d %s"%[player,a,b,s.seats[k].name]
			return ["Roll-off",score+("    /    Refund" if a==b else ""),GOLD if a!=b else SILVER]
		Type.FORECAST:return ["Forecast","Three dice    /    "+str(tag)+("    High" if tag>=C.PROP_LINE else "    Low"),BLUE]
		Type.FINALE:return ["Finale",C.TITLES[tag],COOL]
		Type.DUEL:return ["Rent Duel",C.TITLES[tag]+"    /    "+(site if site!="" else "City lease"),COOL]
	return ["","",SILVER]

func wallet_ledger(s: Dictionary) -> void:
	_books_title("WALLET LEDGER")
	var wallet=s.seats[app.sheet].team
	var rows=Ledger.statement(s,wallet)
	var end=maxi(0,(rows.size()-1)/STATEMENT_ROWS)
	var page=clampi(app.ledger_page,0,end)
	var span=1478.0/s.accounts.size()
	for j in s.accounts.size():
		var seat=B.holder(s,j)
		var area=Rect2(61+span*j+5,151,span-10,76)
		var col=pc(seat)
		var over=hit("account"+str(seat),area)
		panel(area,TOP if j==wallet or over else TILE,13,3 if j==wallet else 1,WHITE if over else col if j==wallet else STROKE)
		var mid=area.get_center()
		var dx=115 if s.duo else 67
		avatar(s.seats[seat].face,seat,Vector2(area.position.x+35,mid.y),24,j==wallet)
		if s.duo:avatar(s.seats[seat+1].face,seat+1,Vector2(area.position.x+82,mid.y),24)
		var status=("T" if s.duo else "P")+str(j+1)
		if app.room.seats.any(func(p):return s.seats[p].team==j):status+="   YOU"
		text(status,area.position.x+dx,mid.y-15,area.size.x-dx-8,17,col,BOLD)
		text(team(s,seat),area.position.x+dx,mid.y+10,area.size.x-dx-8,22,WHITE,BOLD)
	var cols=[84,203,462,913,1052,1212,1350]
	var width=[91,237,424,120,142,120,158]
	var labels=["ROUND","TRANSACTION","DETAIL","CASH","PROPERTY","DEBT","NET WORTH"]
	for j in cols.size():
		text(labels[j],cols[j],269,width[j],18,SILVER,BOLD,L if j<3 else R)
	if rows.is_empty():
		text("No transactions yet",63,495,1474,46,WHITE,BIG,M)
		text("This wallet’s purchases, bets and payouts will appear here.",67,558,1466,27,SILVER,BODY,M)
	for j in mini(STATEMENT_ROWS,rows.size()-page*STATEMENT_ROWS):
		var line=rows[page*STATEMENT_ROWS+j]
		var result=Ledger.change(line,wallet)
		var copy=_line_copy(s,line,wallet)
		var y=333+j*63
		var area=Rect2(65,y-28,1465,56)
		var bill=-1
		if line[Col.KIND] in [Type.FINALE,Type.DUEL]:
			bill=B.Bills.find(s,line[Col.ROUND],line[Col.KIND]==Type.FINALE)
		var hot=bill>=0 and hit("transaction"+str(bill),area)
		panel(area,TOP if hot else TILE if j%2==0 else NAVY,9,2 if hot else 0,GOLD)
		if bill>=0:chevron(Vector2(cols[1]-23,y),1,GOLD if hot else COOL,7,3.0)
		text(str(line[Col.ROUND]),cols[0],y-1,width[0],23,WHITE,BOLD,M)
		text(copy[0],cols[1],y-1,width[1],23,copy[2],BOLD)
		text(copy[1],cols[2],y-1,width[2],21,WHITE,BODY)
		for k in 4:
			var amount_delta=[result.cash,result.assets,result.debt,result.net][k]
			var effect=-amount_delta if k==2 else amount_delta
			var tint=COOL if effect>0 else HOT if effect<0 else SILVER
			text(plus(amount_delta) if amount_delta or k==3 else "—",cols[3+k],y-1,width[3+k],27 if k==3 else 22,tint,BOLD,R)
	var note="Select a duel or finale for its receipt. Income clears debt first."
	if app.room.mode!="couch" and s.phase!="finish":note="Online clocks keep running. Bets post at settlement."
	text(note,68,810,778,22,SILVER)
	button("latest",Rect2(873,780,154,56),"Latest",false,page>0,21)
	knob("ledger-",1084,807,-1,page>0,56)
	text("%d of %d"%[page+1,end+1],1133,807,143,24,WHITE,BOLD,M)
	knob("ledger+",1328,807,1,page<end,56)
	button("oldest",Rect2(1378,780,150,56),"Oldest",false,page<end,21)

func _rent_items(s: Dictionary,items: PackedInt32Array) -> void:
	const Rent=B.Bills.Rent
	var cols=[85,354,701,967,1111,1300]
	var width=[236,320,236,114,151,195]
	var labels=["PROPERTY","CHALLENGER","OWNER","RENT","PAID","OUTCOME"]
	for j in cols.size():
		text(labels[j],cols[j],284,width[j],18,SILVER,BOLD,L if j<3 else R)
	for k in range(0,items.size(),Rent.size()):
		var guest=items[k+Rent.GUEST]
		var owner=items[k+Rent.OWNER]
		var lot=items[k+Rent.LOT]
		var price=items[k+Rent.BASE]
		var saved=items[k+Rent.SAVED]
		var paid=items[k+Rent.PAID]
		var tied=items[k+Rent.TIE]
		var bounty=items[k+Rent.BOUNTY]
		var y=335+56*(k/Rent.size())
		var local=app.room.seats.any(func(i):return B.same(s,i,guest) or B.same(s,i,owner))
		panel(Rect2(65,y-25,1465,50),TOP if local else NAVY,10,2,GOLD if local else STROKE)
		text(C.space(lot).name if lot>=0 else "City lease",cols[0],y,width[0],21,WHITE,BOLD)
		for j in [1,2]:
			var who=guest if j==1 else owner
			avatar(s.seats[who].face,who,Vector2(cols[j]+18,y),18)
			text(team(s,who),cols[j]+52,y,width[j]-52,21,pc(who),BOLD)
		text(amount(price),cols[3],y,width[3],22,SILVER,BOLD,R)
		text(amount(paid),cols[4],y,width[4],25,HOT if paid else WHITE,BOLD,R)
		var limited=paid<price*(1 if tied else C.CHALLENGE_MULT)
		var caption="Tie" if tied else "Dodged" if saved else "Double"
		if limited and not saved:caption+="   /   capped"
		if bounty:caption+="   "+plus(bounty)
		text(caption,cols[5],y,width[5],22,COOL if saved else SILVER if tied else GOLD,BOLD,R)
	text("A win waives normal rent. A tie leaves normal rent due. A loss doubles it.",67,808,1100,21,WHITE)
	text("Capped payments use the remaining cash. A plus sign marks a city bounty.",67,851,1100,21,SILVER)
