extends "res://mithila/space/kosala/column.gd"

# One instanced company, two larger captains. The ordinal in the group
# determines the livery, so the two dives are readable without captions.
const SCULPT="res://mithila/space/dandaka/dandaka-host.glb"
const BRONZE=preload("res://mithila/space/dandaka/rank.gdshader")
const SASH:=[Vector3(1.8,1.24,.21),Vector3(1.51,.22,.17),Vector3(.56,.82,1.26)]
const COPPER:=[Vector3(1.26,1.21,.71),Vector3(1.13,.58,.44),Vector3(.52,.74,.91)]
const NUM:=12
const GRIP:=Vector3(-.383,1.228,.316)
const THROWERS:=[2,3]
var fist:=Vector3.ZERO
# Keep the current transforms on the CPU. Reading back the MultiMesh
# at release is expensive on WebGL and unavailable in headless mode.
var bodies:Array[Transform3D]=[]
var grips:Array[Transform3D]=[]
var hand:MultiMesh
var figures:Array[Vector3]=[]
var sky:=preload("res://mithila/space/company/sky_rank.gd").new()

func build(walk,stage:Node3D) -> void:
	w=walk
	root=Node3D.new()
	root.name="AboveTheGrove"
	stage.add_child(root)
	# Reuse the articulated rank sculpt with different air poses. It is
	# already in the mounted road pack, even when entering from Revisit.
	var packed:PackedScene=load(SCULPT)
	var sculpt:=packed.instantiate()
	var shapes:Dictionary={}
	for piece:MeshInstance3D in sculpt.find_children("*","MeshInstance3D"):shapes[String(piece.name)]=piece.mesh
	sculpt.free()
	for j in 3:
		var material:=ShaderMaterial.new()
		material.shader=BRONZE
		material.set_shader_parameter("sash",SASH[j])
		material.set_shader_parameter("copper",COPPER[j])
		batch(COATS[j],1 if j<2 else NUM-2,shapes.Captain if j<2 else shapes.Rank,material)
	var fittings=preload("res://mithila/space/ensemble/companions.gd")
	var polish=fittings.finish()
	for group in ["MarichaHost","Subahu","HermitageSlinger","HermitageLancer","HermitageShield"]:
		var mesh=fittings.jewel(group)
		if mesh:batch(group,{"MarichaHost":1,"Subahu":1,"HermitageSlinger":2}.get(group,4),mesh,polish)
	var metal:=ShaderMaterial.new()
	metal.shader=BRONZE
	batch("guard_thigh",NUM*2,shapes.Thigh,metal)
	batch("guard_calf",NUM*2,shapes.Shin,metal)
	hand=batch("Lance",NUM,shapes.Lance,metal)
	figures.resize(NUM)
	bodies.resize(NUM)
	grips.resize(NUM)
	sky.assemble(root,NUM)
	root.hide()

func rider(j:int,p:Vector3,lean:float,yaw:float,roll:float,reach:float,uniform:="",standard:=false) -> bool:
	var major:=j<2
	var scale:=1.56 if major else 1.03+.12*sin(j)
	var base:=turn(p,lean,yaw,roll).scaled_local(Vector3.ONE*scale)
	var pose:=base.translated_local(Vector3(0.,-1.26,.0))
	bodies[j]=pose
	var group="MarichaHost" if j==0 else "Subahu" if j==1 else "HermitageSlinger" if j<4 else "HermitageLancer" if j%2==0 else "HermitageShield"
	var key:String=group if uniform.is_empty() else uniform
	var throwing:bool=w.lance.rank==j and w.leg==1 and (w.lance.flying(w) or w.lance.release>=.0)
	if throwing:key="HermitageLancer"
	var fitted:=sky.enter(j,key,pose,time,lean)
	var shown:=Infantry.HIDDEN if fitted else pose
	if batches.has(group):place(group,0 if j<2 else j-2 if j<4 else (j-4)/2,shown)
	place(COATS[mini(2,j)],maxi(0,j-2),shown)
	var grip:=pose*turn(GRIP,.31+reach+.13*sin(j+time*2.2),.0,-.11)
	if fitted and (key=="HermitageSlinger" or standard or throwing):
		# Perimeter stones launch directly from this socket. During the
		# watch, carry() already offsets the centre from the fingers.
		grip=sky.missile(j,grip,reach,key=="HermitageSlinger" and w.phase=="perimeter")
	if j in THROWERS and w.phase!="perimeter":
		if w.leg==1 and w.wave!=1 and j==(2 if w.shot.side<0 else 3):
			fist=grip.origin
		grip.origin.y=-36.
	grips[j]=grip
	hand.set_instance_transform(j,Infantry.HIDDEN if fitted and not throwing else grip)
	for foot in 2:
		if fitted:
			place("guard_thigh",j*2+foot,Infantry.HIDDEN)
			place("guard_calf",j*2+foot,Infantry.HIDDEN)
			continue
		var s:float=1. if foot else -1.
		# Trail one leg as the shoulders come forward, then gather it.
		var push:=sin(time*1.86+1.27*j)
		var arc:float=s*(.12+.056*push)+.047*sin(time*1.37+j)-.113*lean
		var hip:=Vector3(.104*s,.9,.0)
		var knee:=hip+Vector3(s*.068,-.357+arc*.43,.17+arc)
		var heel:=knee+Vector3(s*.034,-.324+.048*push*s,-.295-arc*.61-.111*lean)
		place("guard_thigh",j*2+foot,pose*limb(hip,knee,.0,.444))
		place("guard_calf",j*2+foot,pose*limb(knee,heel,.0,.456))
	return fitted

func frame() -> void:
	root.visible=w.leg in [1,2,3,4] and w.phase!="calm"
	if not root.visible:return
	time=w.clock
	var downdraft:float=smoothstep(.0,1.34,w.age) if w.phase=="scattered" else .0
	for j in NUM:
		if w.phase=="perimeter" and w.perimeter.show_rank(j,self):continue
		var s:float=1. if j%2 else -1.
		var p:=Vector3(s*(3.24+.93*(j%6)),4.4+1.01*sin(j*3.12)+.16*j,43.37-j*.61)
		p+=Vector3(sin(j+time*.61)*.77,sin(j*1.42+time)*.33,.42*cos(j+time*.33))
		var lean:=.14
		var yaw:float=-s*.315
		var roll:=.087*sin(j*.93+time*.87)
		var reach:=.0
		if j<2:
			if w.leg>j+2:p.y=-36.
			elif w.leg==j+2:
				p=w.shot.seen
				if w.phase=="cast_out":
					# Manava bears Maricha over the water, still upright and alive.
					var q:=smoothstep(.0,1.87,w.age)
					p=w.shot.landing+Vector3(-17.*q,6.47*sin(q*1.72),-51.*q)
					lean=-.81*sin(q*PI)
					roll=-.24*sqrt(q)
				elif w.phase=="burned":
					var q:=smoothstep(.0,1.09,w.age)
					p=w.shot.landing+Vector3(.0,-12.5*q*q,-2.35*q)
					roll=1.87*q
				else:
					lean=.39
					yaw=-w.shot.side*(1.07 if j==1 else .14)
					reach=1.21
		elif w.leg==1 and j in THROWERS:
			p=Vector3(7.85*s,3.49+.13*sin(2.*time+j),45.7)
			if w.wave!=1 and w.shot.side==int(s) and w.phase in ["signal","attack"]:
				# The fist is part of the sculpt. Turn the chest and shift the
				# whole body behind it, planting the opposite knee on release.
				var stage:float=w.age/w.warning_time() if w.phase=="signal" else 1.
				var coil:=smoothstep(.0,.59,stage)
				var pitch:=smoothstep(.71,1.,stage)
				var recover:=smoothstep(.0,.55,w.age) if w.phase=="attack" else .0
				lean-=.65*coil-.94*pitch+.29*recover
				roll+=.35*coil-.57*pitch+.22*recover
				yaw+=.77*coil-1.21*pitch+.44*recover
				p+=Vector3(.27*s*(coil-pitch),.82*coil-.34*pitch-.48*recover,-.84*coil+1.18*pitch-.34*recover)
		elif j==w.lance.rank and w.leg==1:
			if w.lance.flying(w):
				lean=.17+.45*smoothstep(.0,.16,w.age) if w.phase=="attack" else -.25
				reach=1.14 if w.phase=="attack" else -.63*smoothstep(.0,.72,w.age)
			p=w.lance.direct(w,p,lean)
		elif w.leg==4:
			p+=Vector3(.0,-1.11,5.37+w.shot.time*.51)
		if j>=2:
			p+=Vector3(23.*s*downdraft,7.38*downdraft,-15.7*downdraft)
			roll+=s*downdraft*1.01
		figures[j]=p
		rider(j,p,lean,yaw,roll,reach)
	w.lance.frame(w,self)
