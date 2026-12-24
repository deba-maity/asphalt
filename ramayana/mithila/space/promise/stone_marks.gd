extends RefCounted

# A fixed pool retains the results of the last few impacts until the
# player leaves the glade. Nothing is allocated on the first throw.
const SHADOW=preload("res://mithila/space/promise/dove_shadow.gdshader")
const MAX_MISSES:=5
const MAX_CHIPS:=4
var shadow:MeshInstance3D
var arrows:Array[MeshInstance3D]=[]
var fragments:Array[MeshInstance3D]=[]
var tree:int=0
var current:int=0
var archer:int=0
var terrain
var landings:=PackedVector3Array()

func build(w,f) -> void:
	terrain=w
	var plate:=PlaneMesh.new()
	plate.size=Vector2(1.,1.)
	shadow=MeshInstance3D.new()
	var ink:=ShaderMaterial.new()
	ink.shader=SHADOW
	shadow.material_override=ink
	shadow.mesh=plate
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.district.root.add_child(shadow)
	shadow.hide()
	for i in MAX_MISSES:
		var shaft:=MeshInstance3D.new()
		w.district.root.add_child(shaft)
		shaft.mesh=f.arrow.get_child(0).mesh
		shaft.material_override=f.arrow.get_child(0).material_override
		shaft.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shaft.hide()
		arrows.append(shaft)
	for i in MAX_CHIPS:
		var rock:MeshInstance3D=w.district.object("Rock",Vector3.ZERO)
		rock.scale=Vector3(.26,.176,.246)
		rock.hide()
		fragments.append(rock)

func clear() -> void:
	shadow.hide()
	for a in arrows:a.hide()
	for rock in fragments:rock.hide()
	landings.clear()
	tree=0
	archer=0
	current=0

func cast(at:Vector3) -> void:
	var height:=clampf(at.y,.0,4.1)
	shadow.scale=Vector3(.89+.16*height,1.,.82+.17*height)
	shadow.position=Vector3(at.x+.079*height,.024,at.z-.055*height)
	shadow.show()

func leave_rock(place:Vector3,force:Vector3) -> void:
	# The break leaves the largest piece on the ground beyond the impact.
	var p:=place+force.slide(Vector3.UP).normalized()*.426
	p.y=-.021
	var rock:=fragments[current]
	rock.rotation.y=atan2(force.x,force.z)+2.4*current
	rock.position=p-rock.basis*rock.get_aabb().get_center()
	rock.position.y=p.y-rock.get_aabb().position.y*rock.scale.y
	rock.show()
	landings.append(p)
	if landings.size()>MAX_CHIPS:landings.remove_at(0)
	current=(current+1)%MAX_CHIPS

func stick(shot) -> void:
	var on_tree:bool=shot.purpose=="wood"
	if not on_tree and (shot.purpose!="miss" or shot.to.y>.06):return
	var spine:=arrows[archer]
	var parent:Node3D=terrain.district.root
	if on_tree:
		if terrain.paths.remaining<=0:return
		parent=terrain.clearing.branches[terrain.paths.remaining-1]
		tree+=1
	if spine.get_parent()!=parent:spine.reparent(parent,false)
	spine.global_transform=shot.arrow.global_transform
	# Sink the point into the trunk or bank. Leave the cock feather clear.
	spine.global_position+=spine.global_basis.z*(.147 if on_tree else .086)
	spine.show()
	archer=(archer+1)%MAX_MISSES
