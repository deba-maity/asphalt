extends RefCounted
# Janaka remembers the earlier assemblies (Bala Kanda 66). Both men
# reach for the SAME resting bow. Neither owns or animates the stave.
const ACTOR=preload("res://mithila/space/performer.gd")
const CREST=preload("res://mithila/space/promise/crest.gd")
const FILES=preload("res://mithila/space/assets.gd")
const BOW=preload("res://scripts/ceremonial_bow.gd")
const START:=1.327
const CHANGE:=3.981
const END:=7.076
const TIDY:=8.661
var hand:=preload("res://mithila/space/kosala/grip.gd").new()
var stance_body:=preload("res://mithila/space/kosala/family.gd").new()
var attendance:={}
var court_position:Transform3D
var stood:=false
var in_hand:=false
var contact:=.0
var contender:ACTOR
var rig:Skeleton3D
var crowns:Array[MeshInstance3D]=[]
var textiles:Array[ShaderMaterial]=[]
var patch:MeshInstance3D
var shadow:=preload("res://scripts/ground_shadow.gd").new()
var take:=-1
var force:=.0
var grip:=.0
var slipped:=.0
var stance:Transform3D
var arms:Array[PackedInt32Array]=[]
var legs:Array[PackedInt32Array]=[]
var eyes:Vector3
var anchor:Vector3
var brace:Vector3

func chain(names:Array,side:String) -> PackedInt32Array:
	var links:=PackedInt32Array()
	for label in names:links.append(rig.find_bone(label+side))
	return links

func prepare(view,cache:Dictionary) -> void:
	# The retired musician's skeleton includes both wrist and finger
	# controls. No instrument or interactive task is created here.
	contender=ACTOR.new()
	view.world.add_child(contender)
	contender.assemble("ketu","janaka",cache)
	contender.stave=view.bow
	contender.name="EarlierPrinces"
	view.pigments.finish_tree(contender,"ketu")
	view.silhouette.cast_actor(contender,cache[FILES.silhouette_path(FILES.files("ketu","janaka")[0])])
	patch=MeshInstance3D.new()
	view.world.add_child(patch)
	rig=contender.rig
	shadow.bind(patch,rig,view.sun)
	for side:String in ["_l","_r"]:
		arms.append(chain(["upperarm","lowerarm","hand"],side))
		legs.append(chain(["thigh","calf","foot"],side))
	for mesh:MeshInstance3D in contender.find_children("*","MeshInstance3D",true,false):
		for i in mesh.mesh.get_surface_count():
			var mat:=mesh.get_active_material(i) as ShaderMaterial
			if mat and mat.shader and mat.shader.resource_path.ends_with("brocade.gdshader"):
				textiles.append(mat)
	for other in [false,true]:
		var crown:=CREST.new().make(view.pigments,other,true)
		contender.portrait.add_child(crown)
		crowns.append(crown)
	contender.hide()
	patch.hide()
	stance=view.bow.global_transform
	anchor=stance*BOW.REST
	brace=stance*(BOW.REST+BOW.orientation(.0)*view.bow.curve(.229,-1.,.0))

func change(view,which:int) -> void:
	if take==which:return
	clear_king(view)
	take=which
	view.bow_table.powder(-1.)
	view.bow_table.shift(.0)
	var present:=which<0
	view.figure_root.visible=present
	view.staff.visible=present
	for plane in view.shadow_planes.values():plane.visible=present and view.quality==0
	contender.visible=not present
	patch.visible=not present and view.quality==0
	view.silhouette.accumulated=1.
	if present:
		view.public_gallery.alarm=-2.
		view.public_gallery.remember(-1.)
		return
	contender.studio_fit.assign(contender,["earlierprince","rivalprince","thirdclaimant"][clampi(which,0,2)])
	if which==2:return
	contender.face_acting.cue()
	var second:=which==1
	contender.portrait.scale=Vector3(1.089,.967,1.036) if second else Vector3(.967,1.031,.987)
	preload("res://mithila/space/promise/court_attire.gd").claimant(contender,second,textiles)
	crowns[0].visible=not second and not contender.studio_fit.resource
	crowns[1].visible=second and not contender.studio_fit.resource
	for silk in textiles:
		silk.set_shader_parameter("procession",false)
		silk.set_shader_parameter("royal_blue",second)

func rotate_joint(index:int,goal:Basis) -> void:
	var parent:=rig.get_bone_parent(index)
	var upstream:=rig.get_bone_global_pose(parent).basis.orthonormalized()
	rig.set_bone_pose_rotation(index,(upstream.inverse()*goal.orthonormalized()).get_rotation_quaternion().normalized())

func pin(links:PackedInt32Array,target:Vector3,wrist:Basis) -> void:
	# Two rigid lengths, using the animated joint as a pole vector. The
	# ends stay on the original handle and on the ground through the pull.
	var a:=rig.get_bone_global_pose(links[0])
	var b:=rig.get_bone_global_pose(links[1])
	var c:=rig.get_bone_global_pose(links[2])
	var upper:=b.origin-a.origin
	var lower:=c.origin-b.origin
	var ray:=target-a.origin
	var length:=clampf(ray.length(),absf(upper.length()-lower.length())+.0001,upper.length()+lower.length()-.00005)
	var along:=(upper.length_squared()-lower.length_squared()+length*length)/(2.*length)
	var forward:=ray.normalized()
	var pole:=upper.slide(forward).normalized()
	var joint:=a.origin+forward*along+pole*sqrt(maxf(.0,upper.length_squared()-along*along))
	var turn:=Basis(Quaternion(upper.normalized(),(joint-a.origin).normalized()))
	rotate_joint(links[0],turn*a.basis)
	var bend:=Basis(Quaternion(lower.normalized(),(target-joint).normalized()))
	rotate_joint(links[1],bend*b.basis)
	rotate_joint(links[2],wrist)

func act(t:float,dt:float) -> void:
	var broad:=take==1
	var crouch:=smoothstep(.0,.7 if broad else .59,t)
	var loose:=2.16 if broad else 1.67
	slipped=smoothstep(loose,loose+.22,t)
	grip=crouch*(1.-slipped)
	var backswing:=smoothstep(loose+.073,loose+.67,t)
	var recoil:=sin(backswing*PI)
	var pull:=smoothstep(.73,1.23,t)
	if broad:
		pull*=1.-.74*smoothstep(1.23,1.5,t)
		pull+=.74*smoothstep(1.51,1.91,t)
	force=pull*(1.-slipped)
	var time:=lerpf(.177,.88,crouch)-(.123 if broad else .17)*force-.806*backswing
	var stumble:=smoothstep(loose+.27,loose+1.08,t)
	contender.global_transform=stance
	contender.scale=Vector3(1.113,1.,1.042) if broad else Vector3(.983,1.,.973)
	contender.pose("chapter/CeremonialLift",clampf(time,.021,.91),.0)
	# Save the animated wrist angles before shifting the weight. Drive
	# the strong foot down, let the trailing foot catch the recoil.
	var feet:Array[Transform3D]=[]
	var hands:Array[Transform3D]=[]
	for i in 2:
		feet.append(rig.get_bone_global_pose(legs[i][2]))
		hands.append(rig.get_bone_global_pose(arms[i][2]))
	var hip:=rig.find_bone("pelvis")
	var transfer:=Vector3((-.013 if broad else .061)*force,(.0 if broad else .011)*force,(-.014 if broad else -.036)*force)
	transfer+=Vector3(-.052*stumble,-.048*recoil,-.295*stumble)
	var jitter:=(.0035*sin(42.*t)+.002*sin(25.*t))*force
	transfer+=Vector3(jitter,jitter,.0)
	var root:=rig.get_bone_global_pose(rig.get_bone_parent(hip))
	rig.set_bone_pose_position(hip,rig.get_bone_pose_position(hip)+root.basis.inverse()*transfer)
	var back:=contender.torso
	var lift:=Basis(Vector3.RIGHT,.119*recoil-.027*force)
	var twist:=Basis(Vector3.UP,(.197 if broad else -.19)*force-.23*recoil)
	rotate_joint(back,twist*lift*rig.get_bone_global_pose(back).basis)
	for i in 2:
		var step:=smoothstep(loose+.22+i*.35,loose+.64+i*.35,t)
		var retreat:=Vector3(-.043*step,.084*sin(step*PI),-(.38 if i==0 else .225)*step)
		pin(legs[i],feet[i].origin+retreat,feet[i].basis)
	# First man's free hand reaches out to balance. The second clamps
	# both hands to the stave, unloading only when the second pull fails.
	var wrap:=smoothstep(.66,.88,crouch)*(1.-slipped)
	contender.bearing=Vector3(wrap,wrap if broad else .0,.0)
	for i in 2:
		if i==1 and not broad:
			var arm:=arms[1][0]
			var counter:=Basis(Vector3.BACK,-.61*grip+.174*recoil)
			rotate_joint(arm,counter*rig.get_bone_global_pose(arm).basis)
			continue
		var target:=rig.to_local(anchor if i==0 else brace)
		var marker:=ACTOR.HAND.marker(ACTOR.HAND.COURT_RADIUS) if i==0 else Vector3(.0,.084,.018)
		var original:=rig.get_bone_global_pose(arms[i][2])
		var basis:=original.basis.slerp(hands[i].basis,wrap)
		var slide:=Vector3(.0,.127*slipped,-.153*slipped)*(1.-backswing)
		var reach:=original.origin.lerp(target-basis*marker,wrap)+slide
		pin(arms[i],reach,basis)
	contender.gaze_weight=.8
	var gaze:=anchor.lerp(anchor+Vector3(-1.86,1.13,-2.31),stumble)
	contender.finish_pose(dt,t,{},.0,"alarm" if slipped>.07 else "resolve",gaze)
	var face=contender.face_acting
	face.shape("Concern",.17+.67*force)
	face.shape("Notice",.1+.59*recoil)
	face.shape("Smile",.0)
	face.shape("Mouth14",.06+.29*force+.38*recoil)
	face.shape("Blink",.59*force+.92*sin(PI*slipped))
	face.submit()
	eyes=contender.eye_position()

# Janaka stays with the unmoved bow for a moment after the last
# prince backs away. The same tassel stays under his fingers as it turns.
func clear_king(view) -> void:
	hand.restore()
	stance_body.restore()
	if not stood:return
	for key:String in view.actors:view.actors[key].visible=attendance[key]
	view.actors.janaka.transform=court_position
	view.actors.janaka.face_acting.cue()
	attendance.clear()
	stood=false

func attend(story,t:float,dt:float) -> void:
	var view=story.view
	var king=view.actors.janaka
	var table=view.bow_table
	change(view,2)
	hand.restore()
	stance_body.restore()
	if not stood:
		for key:String in view.actors:
			attendance[key]=view.actors[key].visible
			view.actors[key].visible=key=="janaka"
		court_position=king.transform
		stood=true
		view.figure_root.show()
		view.staff.hide()
		contender.hide()
		patch.hide()
		view.public_gallery.alarm=-2.
		view.public_gallery.remember(3.)
	var near:Vector3=table.right_tip
	king.position=near+Vector3(-.079,-near.y,-.464)
	king.rotation.y=.06
	var hand_in:=smoothstep(.0,.391,t)*(1.-smoothstep(.993,1.457,t))
	var straighten:=smoothstep(.428,.938,t)
	table.shift(1.-straighten)
	var target:Vector3=table.tassel()
	var lean:=smoothstep(.0,.479,t)*(1.-smoothstep(1.08,1.621,t))
	king.acting(king.rest_clip,dt,t,t,{},.0,"resolve",target,true)
	var limbs=stance_body.body(king)
	limbs.lower(.868,.439+.269*lean,true,false,.047)
	limbs.bend("neck_01",-.291)
	limbs.bend("Head",-.217)
	var touching:float=hand.touch(king,true,target,Vector3.RIGHT,Vector3(.18,-.51,.976),hand_in,.548)
	if hand_in>.99:
		contact=maxf(contact,touching)
		in_hand=true
	view.sync_shadow("janaka")
	# Start on the corner, then include Janaka's face as he releases it.
	var ease:=smoothstep(.936,1.523,t)
	var eye:=near+Vector3(.562,.203,.161).lerp(Vector3(.721,.473,1.187),ease)
	var focus:Vector3=target.lerp(king.eye_position(),.075+.658*ease)
	story.frame_performance(14,eye,focus,29.71+8.727*ease,dt,false)
	story.court_glass.rack(view,focus,.543)

func play(story,dt:float) -> bool:
	var view=story.view
	var clock:float=story.clock
	if story.line_index!=0 or clock<START or clock>=TIDY or view.manual_camera:
		change(view,-1)
		return false
	view.orbit_input(dt)
	if view.manual_camera:
		change(view,-1)
		return false
	if clock>=END:
		attend(story,clock-END,dt)
		return true
	var second:=clock>=CHANGE
	var t:=clock-(CHANGE if second else START)
	change(view,1 if second else 0)
	act(t,dt)
	view.bow_table.powder(t-.79 if not second else -1.)
	view.bow_table.shift(.25+.75*smoothstep(1.618,2.11,t) if second else .25*smoothstep(1.41,1.793,t))
	view.public_gallery.alarm=t-(2.16 if second else 1.67)
	view.public_gallery.remember(t)
	if view.quality==0:shadow.sample(contender.position)
	# Start across the open end of the bow. Cut to the opposite side
	# on the firmer second grip, then open the shot to see him stagger.
	var out:=smoothstep(1.73,2.74,t) if not second else smoothstep(2.22,3.14,t)
	var eye:=Vector3(-1.32,1.19,-2.23).lerp(Vector3(-.98,.93,-1.92),smoothstep(.0,1.65,t))
	if second:eye=Vector3(1.84,.79,-1.83).lerp(Vector3(1.48,.71,-1.58),smoothstep(.0,1.94,t))
	eye+=Vector3(.35 if second else -.22,.48,-.46)*out
	var center:=anchor.lerp(eyes,.47+.08*out)+Vector3.UP*.055
	var lens:=38.-4.*force+3.*out
	if not second:
		var down:=smoothstep(.58,.98,t)*(1.-smoothstep(1.534,1.963,t))
		center.y-=.331*down
		lens+=15.2*down
	story.frame_performance(12+take,eye,center,lens,dt,false)
	story.court_glass.rack(view,center,.69)
	return true
