extends RefCounted

# Brief reaction shots after a puzzle. The checkpoint is written before the
# cut. Completing or skipping it exposes the same walkable geometry.
var perform: String=""
var time:=.0
var duration:=.0
var subtitle: String=""
var sounded:=false
var old_yaw:=.0
var old_pitch:=.0

func after_task(w,code: String) -> void:
	match code:
		"rope1":
			perform="boats"
			duration=5.82
			subtitle="The ferrymen draw their boats together."
		"canal2":
			perform="weir"
			duration=5.06
			subtitle="The water falls away from the old road."
		"canal4":
			perform="fountain"
			duration=4.22
			subtitle="Water runs beneath the market again."
		"lamps5":
			perform="street"
			duration=4.87
			subtitle="The two families have lit the way."
		_: return
	sounded=false
	time=.0
	w.phase="reveal"
	w.interact_lock=.22
	w.hero.stop()
	old_yaw=w.view.yaw
	old_pitch=w.view.pitch
	w.view.resume_render()
	w.guide.refresh()
	w.director.audio.effect("promise-stream" if perform!="street" else "promise-kindle",-11.)

func finish(w) -> void:
	if perform=="":return
	w.district.last_mask=-1
	w.district.effects(.0,w.crossing,w.leg)
	w.phase="roam"
	w.interact_lock=.29
	w.view.yaw=old_yaw
	w.view.pitch=old_pitch
	w.view.frame_orbit(w.hero.position,.0,true)
	w.guide.refresh()
	if perform=="boats":w.message_for("Cross the ferries to the reeds.",4.)
	if perform=="weir":w.message_for("Cross the old road to the island.",4.)
	perform=""

func roll(w,dt: float) -> void:
	w.director.directed_seconds+=dt
	var d=w.district
	var view=w.view
	var instant:=time<.001
	time+=dt
	var p:=smoothstep(.0,duration,time)
	var eye: Vector3
	var look: Vector3
	var lens:=42.
	if not sounded and time>duration*.69:
		sounded=true
		w.director.audio.effect("promise-arrival",-14.)
	match perform:
		"boats":
			for i in d.pontoons.size():
				var hull: Node3D=d.pontoons[i]
				var u:=smoothstep(.12+float(i)*.3,3.72+float(i)*.34,time)
				var run: float=d.mooring(i)
				hull.position.x+=run*(1.-u)
				hull.rotation.y+=signf(run)*sin(u*PI)*.21
				hull.rotation.z+=.023*sin(u*PI*3.)
			eye=Vector3(-41.48,4.8,41.41).lerp(Vector3(-35.92,2.1,42.72),p)
			look=Vector3(-33.6,.03,32.9).lerp(Vector3(-32.82,.36,32.07),p)
			lens=48.-3.*p
		"weir":
			d.flow_water(smoothstep(.35,3.87,time))
			eye=Vector3(27.51,1.67,5.64).lerp(Vector3(31.2,3.21,3.25),p)
			look=Vector3(31.,-.05,1.86).lerp(Vector3(31.,.5,-12.8),p)
			lens=45.2
		"fountain":
			var rise:=smoothstep(.24,1.98,time)
			d.spring.scale.y=.01+.99*rise+.079*sin(time*8.02)*rise*(1.-p)
			look=Vector3(25.7,.64+1.04*rise,0.)
			eye=Vector3(19.23,1.15,1.59).lerp(Vector3(21.63,1.83,2.88),p)
			lens=36.+p*4.
		"street":
			for i in d.lamps.size():
				var lamp=d.lamps[i]
				var delay:=absf(lamp.position.z+24.)*.112+absf(lamp.position.x)*.048
				var size:=smoothstep(delay,delay+.32,time)
				lamp.scale.y*=size
				lamp.visible=lamp.visible and size>.01
				d.shimmers[i].visible=lamp.visible
			eye=Vector3(1.56,1.07,-16.56).lerp(Vector3(-.66,3.09,-20.12),p)
			look=Vector3(0,1.36,-30.26).lerp(Vector3(0,1.67,-40.51),p)
			lens=49.
	view.frame(eye,look,lens,dt,instant)
	if time>=duration:finish(w)
