extends RefCounted
## Reserve the last 130 pixels, even between call windows. The two competitors
## keep the same controls throughout. Split tunnels keep theirs on their side.
const FOOT=Rect2(0,770,1600,130)
const REACT=Rect2(27,826,183,53)
const SPEED=Rect2(1204,795,369,85)
const TOUCH_REACT=Rect2(27,795,183,85)

# A sole spectator has the full bottom strip. Keep its three panels
# stable at all four desk stages, including during a 4× speed change.
static func solo(speed: bool) -> Rect2:
	return Rect2(231 if speed else 324,774,952,110)

static func choice(desk: Rect2,side: int) -> Rect2:
	return Rect2(desk.position.x+side*708,781,244,96)

static func controls(active: int,index: int) -> Rect2:
	if active==1:return Rect2(24,FOOT.position.y,476,115)
	return Rect2(24 if index==0 else 1142,FOOT.position.y,434,115)

static func calls(active: int,watchers: int) -> Rect2:
	var left=[224,512,470][active]
	var right=1130 if active==2 else 1576
	var width=minf(right-left,maxf(660.0,534.0*watchers))
	var x=(left+right-width)*0.5
	if active==0:x=maxf(left,(1600.0-width)*0.5)
	return Rect2(x,FOOT.position.y,width,115)

static func ticket(desk: Rect2,n: int,index: int) -> Rect2:
	var share=desk.size.x/n
	return Rect2(desk.position.x+4+index*share,desk.position.y+44,share-8,71)

static func option(cell: Rect2,side: int) -> Rect2:
	var width=(cell.size.x-72)*0.5
	return Rect2(cell.position.x+54+side*(width+6),cell.position.y+7,width,42)
