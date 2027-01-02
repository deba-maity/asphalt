extends "res://mithila/space/company/hand_prop.gd"

# Centre the rim between the two cupped palms after retargeting.
var bearer: Node3D
var recipient: Node3D
var tilt := .0
var elapsed:=.0
var drops:Array[MeshInstance3D]=[]

func prepare(source:Node3D, visitor:Node3D, kit) -> void:
	bearer=source
	recipient=visitor
	for i in 24:
		var a:=TAU*(i/24.)
		kit.bead(self,Vector3(.204*sin(a),.086,.204*cos(a)),Vector3(.018,.027,.018),"f5cf79",a)
	if not visitor:return
	for i in 16:
		var drop:MeshInstance3D=kit.bead(self,Vector3.ZERO,Vector3(.013,.029,.013),"d5f5ed" if i%3==0 else "91baba")
		drop.hide()
		drops.append(drop)

func _process(_dt:float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(bearer):return
	var l:=palm(bearer,true)*Vector3(.013,.081,.0)
	var r:=palm(bearer,false)*Vector3(-.013,.081,.0)
	var basis_now:=bearer.global_basis.orthonormalized()*Basis(Vector3.RIGHT,tilt)
	global_transform=Transform3D(basis_now,(l+r)*.5-basis_now.y*.067)
	if not is_instance_valid(recipient):return
	var cast=recipient.get_node_or_null("CampaignCast")
	var rig:Skeleton3D=cast.motion.target if cast and cast.motion else recipient.rig
	var head:=rig.to_global(rig.get_bone_global_pose(rig.find_bone("Head")).origin)
	var lip:=to_global(Vector3(.0,.137,.218))
	var crown:=head+Vector3.UP*.219+recipient.global_basis.z.normalized()*.116
	for i in drops.size():
		var drop:=drops[i]
		var u:=fposmod(elapsed*3.12+i*.0625,1.)
		drop.visible=tilt>.151+u*.099 and lip.y>crown.y
		if not drop.visible:continue
		var bend:=Vector3.UP*.286*u*(1.-u)
		drop.global_position=lip.lerp(crown,u)+bend+basis_now.x*.006*sin(4.13*i)
		var flow:=(crown-lip)+Vector3.UP*.286*(1.-2.*u)
		drop.global_basis=Basis(Quaternion(Vector3.UP,flow.normalized())).scaled_local(Vector3(.013,.026+.02*u,.013))
