extends SceneTree
# Compare the camera with and without the companion lift on identical poses.
# Measure whether a nearby torso would cover the lead's face or upper back.
var d
var walk

func _initialize() -> void:
	call_deferred("begin")

func begin() -> void:
	d=load("res://main.tscn").instantiate()
	root.add_child(d)
	d.set_process(false)
	d.profile.path="user://verification-kosala-orbit.cfg"
	d.profile.config=ConfigFile.new()
	d.profile.quality=0
	d.focused=true
	d.route_data={"choices":{"road":"flowers"}}
	d.start_at("departure",false,0)
	walk=d.walk
	for k in 3000:
		await process_frame
		d._process(1./30.)
		if walk.ready_to_play:break
		OS.delay_msec(5)
	if not walk.ready_to_play:
		print("FAIL: no camera on departure")
		d.quit_game(1)
		return
	var before:=sweep(false)
	var after:=sweep(true)
	for i in 2:
		if not is_finite(after[i]) or after[i]>before[i]*.5:
			print("FAIL: obstruction test ",before," to ",after)
			d.quit_game(1)
			return
	print("OK: free camera, clear centre and direct steering")
	d.quit_game(0)

func obscured(eye:Vector3,focus:Vector3,cast:Array) -> bool:
	var line:Vector3=focus-eye
	for pos:Vector3 in cast:
		var p:=(pos-eye).slide(Vector3.UP)
		var ray:=line.slide(Vector3.UP)
		var u:=p.dot(ray)/maxf(.001,ray.length_squared())
		if u<.0 or u>1.:continue
		var h:=eye.y+u*line.y
		if h>pos.y+2.032:continue
		if (p-u*ray).length()<(.198 if h>pos.y+1.79 else .334):return true
	return false

func sweep(lift:bool) -> Array:
	var view=walk.view
	var lead=walk.hero
	var at:=Vector3(0.,.0,47.)
	var companion=view.actors.lakshmana
	var second=view.actors.sita
	for actor in view.actors.values():actor.hide()
	lead.show()
	lead.position=at
	view.clear_party=lift
	view.distance=3.81
	view.pitch=.17
	companion.show()
	second.show()
	var face:=0
	var body:=0
	var tested:=0
	var closest:=10.
	var max_step:=.0
	for fps:float in [20.,30.,60.]:
		for offsets in [[.85,1.989,-1.76,2.813],[-1.19,1.11,1.27,2.06],[-.77,3.1,.73,1.53]]:
			companion.position=at+Vector3(offsets[0],0.,offsets[1])
			second.position=at+Vector3(offsets[2],0.,offsets[3])
			var cast:Array=[companion.position,second.position]
			var last:=.0
			for i in int(fps*9.):
				var yaw:=wrapf(.93*i/fps-PI,-PI,PI)
				view.yaw=yaw
				view.frame_orbit(at,1./fps,i==0)
				var eye:Vector3=view.camera.position
				if view.yaw!=yaw or view.pitch!=.17 or not eye.is_finite():
					print("FAIL: camera input changed")
					return [INF,INF]
				if i>0 and absf(eye.y-last)>max_step:
					max_step=absf(eye.y-last)
					if max_step>.37:print("STEP ",max_step," at ",view.sight_yaw," eye ",eye," from ",last)
				last=eye.y
				closest=minf(closest,eye.distance_to(at+Vector3.UP*1.19))
				if obscured(eye,at+Vector3.UP*1.65,cast):face+=1
				if obscured(eye,at+Vector3.UP*1.24,cast):body+=1
				tested+=1
	print("LIFT ",lift," samples ",tested," hidden face ",face," torso ",body," min reach ",closest," peak rise ",max_step)
	if lift and (max_step>.46 or closest<2.59):return [INF,INF]
	return [face,body]
