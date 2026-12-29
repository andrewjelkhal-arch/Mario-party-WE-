extends RefCounted
## Detect a sustained slow browser over a visible gameplay interval.
## Menus, first-frame uploads and hidden tabs are not useful samples.
## Latch for the session to avoid flicker. Switching quality resets it.
const WARMUP=1.0
const SAMPLE=1.6
const MIN_FRAMES=10
const TARGET=22.0
const MAX_GAP=0.35
var scaled=false
var warm=0.0
var span=0.0
var frames=0

func reset() -> void:
	warm=0.0
	span=0.0
	frames=0

func observe(dt: float) -> bool:
	if scaled:return false
	if dt<=0.0 or dt>MAX_GAP:
		reset()
		return false
	if warm<WARMUP:
		warm+=dt
		return false
	span+=dt
	frames+=1
	if span<SAMPLE or frames<MIN_FRAMES:return false
	scaled=frames/span<TARGET
	span=0.0
	frames=0
	return scaled

# Leave all 2D text, input and HUD drawn to the original viewport. Low
# resolution applies only to gameplay cameras, never to the title or cast.
func scale_for(height: float) -> float:
	if not scaled or height<=0:return 1.0
	return clampf(360.0/height,0.62,1.0)

func apply(view: Window,scene: int,stage: Node3D) -> void:
	var size=view.size
	var h=minf(size.y,size.x*9.0/16.0)
	var scale_3d=scale_for(h) if scene in [1,2,4] else 1.0
	if not is_equal_approx(view.scaling_3d_scale,scale_3d):view.scaling_3d_scale=scale_3d
	if scene==3 and stage!=null:
		for lens in stage.feeds.values():
			var camera=lens.get_viewport()
			camera.scaling_3d_scale=scale_for(camera.size.y)
