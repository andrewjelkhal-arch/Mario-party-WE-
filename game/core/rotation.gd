extends RefCounted
## Rotate the four courses within a sport. The two draws share their
## history so playing or watching a duel changes what comes up next.
## There is no new RNG draw, network field or checkpoint dependency.
const C=preload("res://core/config.gd")
const Bills=preload("res://core/receipts.gd")
const Head=Bills.Head
const COURSES=[0,2,1,3] # Start without a hazard. Alternate win conditions.

static func history(s: Dictionary,game: int) -> Dictionary:
	var record={"finales":[],"duels":[],"all":[]}
	var packed=s.get("archive",[])
	for index in range(packed.size()-1,-1,-1):
		var slip=packed[index]
		if slip[Head.GAME]!=game:continue
		var target=record.finales if slip[Head.FINALE] else record.duels
		target.append(slip[Head.COURSE])
		record.all.append(slip[Head.COURSE])
	for index in range(s.receipts.size()-1,-1,-1):
		var bill=s.receipts[index]
		if bill.game!=game:continue
		var target=record.finales if bill.finale else record.duels
		target.append(bill.get("course",0))
		record.all.append(bill.get("course",0))
	return record

static func _prefer(options: Array,rule: Callable) -> Array:
	var eligible=options.filter(rule)
	return options if eligible.is_empty() else eligible

static func _cycle(played: Array) -> Array:
	return played.slice(played.size()-played.size()%COURSES.size())

static func draw(record: Dictionary,finale: bool) -> int:
	if record.all.is_empty():return COURSES.front()
	var mine=_cycle(record.finales if finale else record.duels)
	var other=_cycle(record.duels if finale else record.finales)
	var last=record.all.back()
	# All players, even those who sit out every duel, must play all
	# four layouts once per cycle. A duel leaves the last unused finale
	# in reserve, so it never forces the very next visit to repeat it.
	var options=COURSES.filter(func(k):return k not in mine if finale else k!=last)
	if finale:options=_prefer(options,func(k):return k!=last)
	if other.size()==COURSES.size()-1:
		options=_prefer(options,func(k):return k in other)
	if not finale:options=_prefer(options,func(k):return k not in mine)
	options=_prefer(options,func(k):return k not in record.all)
	if mine.size()%2:
		options=_prefer(options,func(k):return k/2!=mine.back()/2)
	if record.all.size()==1:options=_prefer(options,func(k):return k%2==0)
	options=_prefer(options,func(k):return k/2!=last/2)
	return options.front()

static func course(s: Dictionary,game: int,finale: bool,visits: int) -> int:
	if s.practice>=0:return visits%COURSES.size()
	var logbook=history(s,game)
	var prior=logbook.finales if finale else logbook.duels
	# Older local saves could retain only the eight most recent receipts.
	if prior.size()!=visits:return visits%COURSES.size()
	return draw(logbook,finale)

static func share_cars(s: Dictionary,visits: int,course_id: int) -> bool:
	var index=visits%C.SHARED_RACES.size()
	if index<2 or course_id<0:return C.SHARED_RACES[index]
	var past=history(s,2).finales
	if past.size()!=visits:return C.SHARED_RACES[index]
	# One paired and one solo race per objective where the rent claims
	# allow pairing. First race in crews, second alone. Reverse those
	# assignments as the two objectives return on the other track.
	var first=past[visits-index]
	return course_id/2!=first/2
