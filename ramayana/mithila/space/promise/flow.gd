extends RefCounted

const DURATION:=4.38
var time:=0.
var subtitle:="The sluice opens. The old stone road is clear."
var active:=false

func after_task(w) -> void:
	time=0.
	active=true
	w.phase="reveal"
	w.interact_lock=.22
	w.hero.stop()
	w.view.resume_render()
	w.guide.refresh()
	w.director.audio.effect("promise-timbers",-7.6)
	w.director.audio.effect("promise-outflow",-11.8)
	w.district.last_mask=w.crossing
	w.district.flow_water(0.)

func finish(w) -> void:
	if not active:return
	active=false
	w.district.flow_water(1.)
	w.phase="roam"
	w.interact_lock=.29
	w.view.yaw=0.
	w.view.pitch=.24
	w.view.frame_orbit(w.hero.position,.0,true)
	w.message_for("Cross the stone road to the island.",4.)
	w.guide.refresh()

func roll(w,dt: float) -> void:
	w.director.directed_seconds+=dt
	var cut:=time==0.
	time+=dt
	w.district.flow_water(smoothstep(.0,3.66,time))
	# Stay between the braces to see the pin fall. Lift clear of the
	# near rail before sweeping across to the exposed causeway.
	var p:=smoothstep(1.48,DURATION,time)
	var rise:=smoothstep(.44,2.49,time)
	var eye:=Vector3(33.97-.27*rise,1.6+1.23*rise,4.77).lerp(Vector3(28.8,3.55,4.38),p)
	var look:=Vector3(34.41,1.29-.79*rise,1.3).lerp(Vector3(31.,.15,-9.6),p)
	w.view.frame(eye,look,46.,dt,cut)
	if time>=DURATION: finish(w)
