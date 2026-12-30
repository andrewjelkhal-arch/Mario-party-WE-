extends "res://ui/recap.gd"
## The course illustration identifies the arena. Replay footage is always
## reconstructed from the actual public match frames.
const Call=preload("res://replay/call.gd")

func _remove_clip() -> void:
	var drive=app.reel
	var clip=drive.clip
	var recent=app.library.source.any(func(c):return is_same(clip,c))
	var c=clip.info.contest
	draw_rect(ALL,Color("031220d0"))
	lift(Rect2(341,242,918,416),NAVY,24,HOT)
	banner("KEPT ON THIS DEVICE",677,304,246,HOT)
	text("REMOVE THIS REPLAY?",390,380,820,68,WHITE,BIG,M)
	var course=C.course(c.game,c.twist,c.special,C.TITLES[c.game])
	text(course+"     /     "+Call.action(clip.info,clip.moment),390,444,820,27,GOLD,BOLD,M)
	var copy="Your exported videos will stay where they are."
	if recent:copy="This play stays in the current reel. Exported videos are safe."
	text(copy,381,496,838,24,SILVER,BODY,M)
	button("stay_cut",Rect2(399,551,385,67),"Keep replay",true,true,25,COOL)
	button("remove_cut",Rect2(814,551,385,67),"Remove from device",false,true,24,HOT)

func _replay_grid() -> void:
	var drive=app.reel
	var shelf=app.library.shelf
	var n=drive.collection.size()
	var active=hover if use_mouse else focus
	var k=int(active.trim_prefix("play_cut")) if active.begins_with("play_cut") else drive.selected
	k=clampi(k,0,n-1)
	var clip=drive.collection[k]
	var info=clip.info
	var c=info.contest
	var rows=ceili(n/4.0)
	draw_rect(ALL,Color("051529fa"))
	text("HIGHLIGHT REEL",69,68,529,71,WHITE,BIG)
	if not shelf.folder.is_empty():
		banner("%d OF %d KEPT"%[shelf.entries.size(),shelf.LIMIT],601,71,205,COOL)
	button("stay_cut",Rect2(1293,39,235,56),"Back to play",false,true,22)
	var hero=Rect2(70,133,1460,[363,314,246,199][rows-1])
	var art=Rect2(84,147,(hero.size.y-28)*16.0/9.0,hero.size.y-28)
	var theme=[HOT,GOLD,COOL][c.game]
	panel(hero,NAVY,20,2,STROKE)
	draw_texture_rect(app.thumbs[c.game+3*int(c.twist)+6*int(c.special)],art,false)
	var label="Practice" if info.practice>=0 else ("Finale" if c.finale else "Rent duel")+"    /    Round "+str(info.round)
	var left=art.end.x+42
	var width=hero.end.x-left-40
	var mid=hero.get_center().y
	var spread=minf(93.0,hero.size.y*0.308)
	var title=C.course(c.game,c.twist,c.special,C.TITLES[c.game])
	var note=info.summary.outcome
	if note.is_empty():note=info.summary.get("margin","")
	if info.summary.get("unfinished",false):note="Bookmarked before the result"
	elif info.summary.tie:note="Dead heat    /    "+note
	elif not info.summary.name.is_empty():
		var result=info.summary.name
		if note.begins_with("Won by "):note=result+" won by "+note.trim_prefix("Won by ")
		else:note=result+(" win" if " & " in result else " wins")+("    /    "+note if note!="" else "")
	text(title.to_upper()+"     /     "+label.to_upper(),left,mid-spread,width-124,23,theme,BOLD)
	text("%.1f s"%(clip.end-clip.start),left+width-115,mid-spread,115,23,SILVER,BOLD,R)
	text(Call.action(info,clip.moment).to_upper(),left,mid-3,width,mini(80,int(hero.size.y*0.30)),WHITE,BIG)
	text(note,left,mid+spread,width,23,SILVER,BODY)
	var pitch=[148,147,126,111][rows-1]
	var start=hero.end.y+26
	for j in n:
		var candidate=drive.collection[j]
		var card=candidate.info
		var face=candidate.moment.i
		var kept=shelf.has(candidate)
		var x=70+370*(j%4)
		var y=start+(j/4)*pitch
		var block=Rect2(x,y,350,pitch-15)
		var hot=hit("play_cut"+str(j),block)
		var edge=GOLD if hot else COOL if j==drive.selected else STROKE
		var lit=hot and contrast
		var ink=BLACK if lit else WHITE
		panel(block,GOLD if lit else TOP if hot else TILE,16,4 if hot else 2,edge)
		var center=block.get_center().y
		var shift=mini(24,int(pitch*0.16))
		avatar(card.seats[face].face,face,Vector2(x+51,center),34)
		var sub="Practice" if card.practice>=0 else "Round "+str(card.round)
		var tag="Kept" if kept else "Bookmark" if candidate.manual else "Recent"
		text(C.TITLES[candidate.game].to_upper(),x+102,center-shift,225,31,ink,BIG)
		text(tag+"    /    "+sub,x+102,center+shift,224,20,BLACK if lit else COOL if kept else SILVER,BOLD)
	if app.message_time>0:
		text(app.message,76,835,1448,25,GOLD,BOLD,M)
	else:
		var tip="Pick a replay to watch it."
		if shelf.folder.is_empty():tip+="    /    Local storage is unavailable."
		elif shelf.entries.size()>=shelf.LIMIT:tip+="    /    Open a kept replay to remove it and free a slot."
		else:tip+="    /    Choose Keep replay in the player to watch again after quitting."
		text(tip,76,835,1448,24,SILVER,BODY,M)
