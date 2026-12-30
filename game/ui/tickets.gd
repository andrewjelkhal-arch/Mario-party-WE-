extends "res://ui/bulletin.gd"
## Wagers and sealed bids. The amount, pool and wallet always come
## from the same rules for solo screens and shared controls.
const Auction=preload("res://core/auction.gd")
const Pad=preload("res://controls.gd")

func side_name(s: Dictionary,k: int) -> String:
	var pair=s.contest.sides[k]
	var title=s.seats[pair[0]].name
	if pair.size()>1:
		title+=" & "+s.seats[pair[1]].name
	if s.contest.proxy in pair:
		title+="'s temp"
	return title

func input_name(i: int,action: int) -> String:
	var mode=app.pointer_mode()
	if mode!=Surface.KEYS:
		var live=app.room.state.get("phase") in ["live","countdown","brief"]
		if mode==Surface.TOUCH:return "Stick" if action==6 else "Tap"
		if live and action>=Pad.A:return ["LMB","RMB","Mouse"][action-Pad.A]
		return "Click"
	return app.pad.label(app.device(i),action)

func _ticket(s: Dictionary,i: int,x: float,y: float,w: float) -> void:
	var order=app.orders
	var col=pc(i)
	var side=order.side_market
	order.refresh(s,i)
	var done=order.chosen(s,i)
	var busy=order.locked(i)
	var pick=-1 if busy and order.passing.get(i,false) else order.picks[i]
	var value=order.amounts[i]
	if done:
		pick=s.market.picks[i] if side else B.bet_of(s,i).pick
		value=C.PROP_COST if side else B.bet_of(s,i).amount
	var title=DiceMarket.label(s,pick) if side else side_name(s,maxi(pick,0))
	var movable=order.can_change(s,i)
	var code="order%d_"%i
	var confirm=order.approved.has(i)
	var single=app.room.seats.size()==1
	if single and (done or busy):
		_receipt(s,i,pick,value,title,done,y)
		return
	if not single:
		lift(Rect2(x,y,w,290),NAVY,18,col)
		banner("P%d   %s"%[i+1,s.seats[i].name],x+16,y,170,col,BLACK,19)
		text(app.player_input(i,true),x+197,y+23,w-217,18,SILVER,BOLD,R)
		if done or busy:
			text(("LOCKED IN" if pick>=0 else "PASSED") if done else "SENDING…",x+18,y+102,w-36,42,COOL if pick>=0 else SILVER,BIG,M)
			if pick>=0:
				text(title,x+15,y+164,w-30,28,WHITE,BOLD,M)
				text(amount(value)+" at stake",x+17,y+206,w-34,22,GOLD,BOLD,M)
				_live_quote(s,i,pick,value,x,y+248,w)
			else:
				text("No chips at risk",x+14,y+180,w-28,21,SILVER,BODY,M)
			return
	var choices=order.values(s,i)
	var line="Wallet   "+amount(B.account(s,i).cash)
	var tone=SILVER
	if not side:
		if B.private_pick(s,s.contest.sides,i,pick):
			line="Betrayal fund   "+amount(s.seats[i].slush)+"   /   Wallet safe"
			tone=HOT
		elif order.credit(s,i):
			line="Borrow %d   /   owe %d"%[C.LOAN,B.debt_due()]
			if order.approved.has(i):
				line+="   •   Confirm debt"
			tone=HOT
		else:
			line+="   /   Limit "+amount(B.ceiling(s,s.contest.sides,i,pick))
	var title_lock="Lock"
	if order.credit(s,i):
		title_lock="Confirm" if order.approved.has(i) else "Borrow?"
	if choices.is_empty():
		line="No stake left   •   Pass to continue"
		if not side and movable and s.duo:
			var mate=B.side_of(s.contest.sides,i^1)
			if mate>=0 and B.ceiling(s,s.contest.sides,i,1-pick)>=C.MIN_STAKE:
				line="Fund empty   •   Switch to your partner" if mate!=pick else "Try your betrayal fund or pass"
		tone=HOT
	elif order.review.has(i):
		title_lock="Review"
		line="Budget changed   •   Check new stake"
		tone=GOLD
	if single:
		_wide_ticket(s,i,y,pick,title,value,movable,choices,line,tone,title_lock)
		return
	var middle=x+w/2
	if movable:
		knob(code+"0",x+42,y+73,-1)
		knob(code+"1",x+w-42,y+73,1)
	if confirm:
		var label="Confirm loan" if order.credit(s,i) else "Accept change"
		button("confirm_order"+str(i),Rect2(x+68,y+47,w-136,50),input_name(i,Pad.A)+"   "+label,true,true,21)
	else:text(title if movable else "Back "+title,x+68,y+71,w-136,26,WHITE,BOLD,M)
	if not side:
		button(code+"3",Rect2(x+20,y+107,48,41),"−",false,choices.size()>1 and value>choices.front(),23)
		button(code+"2",Rect2(x+w-68,y+107,48,41),"+",false,choices.size()>1 and value<choices.back(),23)
	text(amount(value)+" chips",x+73,y+128,w-146,26,GOLD,BOLD,M)
	_live_quote(s,i,pick,value,x,y+166,w)
	text(line,x+12,y+193,w-24,18,tone,BODY,M)
	var span=(w-54)*0.5
	if confirm:
		text("Back "+title,x+21,y+239,span,21,WHITE,BOLD,M)
	else:
		button(code+"4",Rect2(x+21,y+214,span,50),input_name(i,Pad.A)+"   "+title_lock,true,not choices.is_empty(),20)
	button(code+"5",Rect2(middle+6,y+214,span,50),input_name(i,Pad.B)+"   Pass",false,true,20)

func _live_quote(s: Dictionary,i: int,pick: int,value: int,x: float,y: float,w: float) -> void:
	if value<C.MIN_STAKE: return
	var label="Win "+plus(C.PROP_PAY-C.PROP_COST)+"     /     Risk "+amount(C.PROP_COST)
	var shade=COOL
	if s.phase=="bet":
		var quote=B.quote(s,i,pick,value)
		if quote.is_empty():
			return
		label=("Win now " if not B.bet_of(s,i).is_empty() else "Win if locked ")+plus(quote.profit)
		if s.get("lesson",false):label="Bet profit "+plus(quote.profit)
		if quote.voided:
			label="Unmatched now"
			shade=SILVER
		elif quote.interest:
			label=("Net if won " if quote.after_interest<=0 else "Win after interest ")+plus(quote.after_interest)
			if quote.after_interest<0:shade=HOT
		label+=("     /     Max loss " if s.contest.get("matched",false) else "     /     Risk ")+amount(quote.risk)
	text(label,x+11,y,w-22,27 if app.room.seats.size()==1 else 19,shade,BOLD,M)

func _bid(s: Dictionary,i: int,x: float,w: float) -> void:
	var lot=s.sale.lot
	var space=C.space(lot)
	var orders=app.orders
	var bid=orders.amounts.get(i,s.sale.reserve)
	var cash=B.account(s,i).cash
	var cap=Auction.limit(s,i,lot)
	var y=532
	var accent=pc(i)
	var held=Auction.holdings(s,i,lot)
	var full=held==C.SET_SIZE-1
	var goal="Set rent ×%d    /    Here %s"%[C.SET_MULTIPLIER,amount(space.rent*C.SET_MULTIPLIER)] if full else "District   %d / %d"%[held,C.SET_SIZE]
	if app.room.seats.size()==1:
		_wide_bid(s,i,goal,full,bid,cash,cap,space.cost-bid)
		return
	lift(Rect2(x,y,w,265),NAVY,16,accent)
	banner("P%d   %s"%[i+1,s.seats[i].name],x+21,y,166,accent)
	text(app.player_input(i,true),x+w-156,y+21,132,17,SILVER,BOLD,R)
	if i in s.sale.ready or orders.locked(i):
		icon("tower",Vector2(x+w/2,y+86),33,accent)
		var confirmed=i in s.sale.ready
		text("LOCKED" if confirmed else "SENDING…",x+18,y+151,w-36,42,accent,BIG,M)
		text("Waiting for the reveal" if confirmed else "Waiting for the host",x+17,y+199,w-34,21,SILVER,BODY,M)
		return
	text(goal,x+16,y+49,w-32,20,COOL if full else WHITE,BOLD,M)
	var prefix="order%d_"%i
	knob(prefix+"0",x+47,y+103,-1,bid>s.sale.reserve,46)
	knob(prefix+"1",x+w-47,y+103,1,bid<cap,46)
	text("Bid   "+amount(bid),x+74,y+102,w-148,36,GOLD,BIG,M)
	var delta=space.cost-bid
	text("Cash left   "+amount(cash-bid)+"     /     Worth   "+plus(delta),x+12,y+151,w-24,19,HOT if delta<0 else SILVER,BOLD,M)
	var width=(w-51)/2.0
	button(prefix+"4",Rect2(x+19,y+185,width,54),input_name(i,Pad.A)+"   Bid",true,true,22)
	button(prefix+"5",Rect2(x+32+width,y+185,width,54),input_name(i,Pad.B)+"   Pass",false,true,22)

func _seat_ticket(s: Dictionary,i: int,y: float,h: float=290) -> void:
	lift(Rect2(65,y,1470,h),NAVY,19,pc(i))
	banner("P%d   %s"%[i+1,s.seats[i].name],89,y,216,pc(i),BLACK,24)
	var input=app.player_input(i,true)
	text(input,322,y+25,258,23,SILVER,BOLD,R)

func _label(i: int,action: int,title: String) -> String:
	if app.pointer_mode()!=Surface.KEYS:return title
	return input_name(i,action)+"    "+title

func _receipt(s: Dictionary,i: int,pick: int,value: int,title: String,done: bool,y: float) -> void:
	_seat_ticket(s,i,y)
	var positive=pick>=0
	var tint=COOL if positive else SILVER
	var status=("LOCKED IN" if positive else "PASSED") if done else "SENDING…"
	avatar(s.seats[i].face,i,Vector2(204,y+151),74)
	text(status,324,y+120,394,61,tint,BIG)
	text(title if positive else "No chips at risk",325,y+184,405,34,WHITE,BOLD)
	stroke(Vector2(766,y+36),Vector2(766,y+254),STROKE,3)
	if positive:
		text(amount(value)+" chips at stake",794,y+113,706,41,GOLD,BOLD,M)
		_live_quote(s,i,pick,value,794,y+181,706)
	else:
		text("Wallet    "+amount(B.account(s,i).cash),797,y+112,703,39,WHITE,BOLD,M)
		text("Waiting for the table" if done else "Waiting for the host",797,y+179,703,29,SILVER,BODY,M)

# Use the full width when the device has one seat. Keep +/- well clear
# of Lock, and put explicit consent outside the original offer.
func _wide_ticket(s: Dictionary,i: int,y: float,pick: int,title: String,value: int,movable: bool,choices: Array,line: String,tone: Color,lock_label: String) -> void:
	var order=app.orders
	var side=order.side_market
	var code="order%d_"%i
	var confirm=order.approved.has(i)
	_seat_ticket(s,i,y)
	stroke(Vector2(597,y+28),Vector2(597,y+263),STROKE,3)
	var target_y=y+(101 if confirm else 138)
	if movable:
		knob(code+"0",137,target_y,-1,true,96)
		knob(code+"1",525,target_y,1,true,96)
		text(title,193,target_y-1,276,38,WHITE,BOLD,M)
	else:
		var actors=s.contest.sides[pick]
		var base=149 if actors.size()==1 else 128
		for j in actors.size():
			var seat=actors[j]
			avatar(s.seats[seat].face,seat,Vector2(base+j*76,target_y),47 if actors.size()==1 else 36)
		var offset=224 if actors.size()==1 else 256
		text(title,offset,target_y-1,579-offset,39,WHITE,BOLD)
	var label="Your prediction" if side else "Back either side" if movable else "Your side only"
	if not side and B.temp_watches(s,i):label="Your temp plays. Pick either side."
	if confirm:
		var accept="Confirm loan" if order.credit(s,i) else "Accept change"
		button("confirm_order"+str(i),Rect2(106,y+172,449,94),_label(i,Pad.A,accept),true,true,35)
	else:
		text(label,90,y+234,476,28,SILVER,BODY,M)
	text(line,610,y+56,510,27,tone,BOLD,M)
	if not side and choices.size()>1:
		button(code+"3",Rect2(626,y+98,98,96),"−",false,value>choices.front(),44)
		button(code+"2",Rect2(1007,y+98,98,96),"+",false,value<choices.back(),42)
	text(amount(value)+" chips",734,y+144,262,46,GOLD,BOLD,M)
	_live_quote(s,i,pick,value,597,y+237,537)
	if confirm:
		text("Review terms",1155,y+60,349,30,HOT if order.credit(s,i) else GOLD,BOLD,M)
		text("Confirm on the left",1155,y+100,349,27,WHITE,BODY,M)
	else:
		var action=lock_label
		if action=="Lock":action="Lock pick" if side else "Lock bet"
		if action=="Borrow?":action="Review loan"
		button(code+"4",Rect2(1155,y+32,349,98),_label(i,Pad.A,action),true,not choices.is_empty(),35)
	button(code+"5",Rect2(1155,y+156,349,98),_label(i,Pad.B,"Pass"),false,true,35)

func _wide_bid(s: Dictionary,i: int,goal: String,full: bool,bid: int,cash: int,cap: int,delta: int) -> void:
	var order=app.orders
	var prefix="order%d_"%i
	var y=527
	_seat_ticket(s,i,y,282)
	var confirmed=i in s.sale.ready
	if confirmed or order.locked(i):
		# The submitted price stays sealed, even on this device.
		icon("tower",Vector2(454,y+141),57,pc(i))
		text("SEALED" if confirmed else "SENDING…",570,y+110,780,60,pc(i),BIG)
		text("Waiting for the reveal" if confirmed else "Waiting for the host",572,y+182,780,31,WHITE,BODY)
		return
	stroke(Vector2(597,y+28),Vector2(597,y+253),STROKE,3)
	text(goal,99,y+92,463,34,COOL if full else WHITE,BOLD,M)
	text("Cash left    "+amount(cash-bid),99,y+159,463,30,WHITE,BOLD,M)
	text("Net worth    "+plus(delta),99,y+212,463,30,HOT if delta<0 else COOL if delta>0 else SILVER,BOLD,M)
	knob(prefix+"0",675,y+81,-1,bid>s.sale.reserve,94)
	knob(prefix+"1",1058,y+81,1,bid<cap,94)
	text("Bid    "+amount(bid),735,y+78,261,51,GOLD,BIG,M)
	var levels=order.levels(s,i)
	if levels.size()>1:
		var span=496.0/levels.size()
		for j in levels.size():
			var txt=amount(levels[j])
			var left=619+j*span
			var rect=Rect2(left+7,y+159,span-14,90)
			button(prefix+str(order.FIRST_BID_PRESET+j),rect,txt,bid==levels[j],true,34,COOL)
	else:
		text("Only available bid",619,y+207,496,29,SILVER,BOLD,M)
	button(prefix+"4",Rect2(1155,y+29,349,98),_label(i,Pad.A,"Seal bid"),true,true,35)
	button(prefix+"5",Rect2(1155,y+152,349,98),_label(i,Pad.B,"Pass"),false,true,35)
