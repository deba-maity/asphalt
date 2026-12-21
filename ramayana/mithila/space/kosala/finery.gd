extends RefCounted

# Fit the household's jewellery separately from the palace timbers.
# Only actor-owned attachments receive this material.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const WORK=preload("res://mithila/space/kosala/adornment.gdshader")
const GOLD:=Color("d7a252")
const LIGHT:=Color("f0c274")
const COPPER:=Color("904722")
const PEARL:=Color("f4e1c0")
const JADE:=Color("16856e")
const RUBY:=Color("b62848")
var alloy:ShaderMaterial

func make(props,id:String) -> void:
	alloy=ShaderMaterial.new()
	alloy.shader=WORK
	alloy.set_shader_parameter("grain",props.material.get_shader_parameter("bark"))
	alloy.set_shader_parameter("silk",props.material.get_shader_parameter("fabric"))
	alloy.set_shader_parameter("dusk",props.w.view.pigments.sunset)
	var dye:Vector3={"guha":Vector3(.68,.86,.891),"kausalya":Vector3(.89,.93,.987),"manthara":Vector3(.793,.863,1.027),"sumantra":Vector3(.82,.751,.692)}.get(id,Vector3.ONE)
	alloy.set_shader_parameter("wool",dye)

func attach(g,parent:Node3D,title:String,code:float) -> void:
	var item:MeshInstance3D=g.finish(parent)
	item.name=title
	item.material_override=alloy.duplicate()
	item.material_override.set_shader_parameter("finish",code)

func oval(g,center:Vector3,r:float,ink:Color) -> void:
	g.oval(center,Vector3(.94,1.16,.42)*r,COPPER,7)
	g.oval(center+Vector3.BACK*r*.17,Vector3(.86,1.08,.43)*r,LIGHT,6)
	g.oval(center+Vector3.BACK*r*.41,Vector3(.66,.84,.48)*r,ink,8)

func crown(parent:Node3D,id:String) -> void:
	parent.material_override=alloy
	if id in ["kausalya","mother","manthara"]:
		parent.material_override=alloy.duplicate()
		parent.material_override.set_shader_parameter("veil",true)
	if id=="guha":river_wrap(parent)
	elif id=="kaikeyi":leaves(parent)
	elif id=="bharata":princes(parent)
	elif id=="kausalya":pearls(parent)

func leaves(parent:Node3D) -> void:
	# The large leaf settings carry smaller granulated arches beneath
	# their points, inset into the original diamond-shaped coronet.
	var g:=FORM.new()
	for j in range(-8,9):
		var a:=.142*j
		var along:=Vector3(sin(a),0.,cos(a))
		var width:=Vector3(cos(a),0.,-sin(a))
		var p:=Vector3(.099*sin(a),.115+.008*cos(a),.109*cos(a)+.009)+along*.0026
		var height:=.024+.028*exp(-pow(a/.42,2.))+.008*cos(9.*a)
		var mid:=p+Vector3.UP*(height*.52+.01)
		if j%2!=0:g.oval(mid,Vector3(.0045,.008,.003),RUBY if abs(j)!=3 else JADE,6)
		for side in [-1.,1.]:
			var u:Vector3=width*side
			var root:=p+Vector3.UP*.009
			var edge:=mid+u*.0069
			g.rod(root,edge,.0012,.00085,GOLD,5)
			g.rod(edge,p+Vector3.UP*(height+.007),.00085,.0011,GOLD,5)
			if abs(j)<7:
				for i in 3:g.oval(edge.lerp(root,float(i)*.26),Vector3.ONE*.00129,PEARL,4)
	# The principal green stone sits inside a halo of garnet and gold.
	for j in 24:
		var a:=TAU*j/24.
		var p:=Vector3(.0147*sin(a),.159+.018*cos(a),.125)
		g.oval(p,Vector3.ONE*.0023,PEARL if j%3==0 else GOLD,4)
	oval(g,Vector3(.0,.118,.122),.0076,RUBY)
	attach(g,parent,"GranulatedLeafSettings",2.)

func princes(parent:Node3D) -> void:
	var g:=FORM.new()
	for side in [-1.,1.]:
		var last:=Vector3(0,.123,.123)
		for i in range(1,21):
			var a:float=i*.055*side
			var p:=Vector3(.12*sin(a),.116+.019*cos(a)-.011*absf(sin(3.04*a)),.127*cos(a)-.006)
			g.rod(last,p,.0014,.0014,GOLD,5)
			if i%3==0:g.oval(p,Vector3(.0023,.0034,.0025),PEARL,4)
			last=p
	oval(g,Vector3(0,.133,.126),.0086,RUBY)
	attach(g,parent,"HeirloomBrowCord",2.)

func pearls(parent:Node3D) -> void:
	var g:=FORM.new()
	for side in [-1.,1.]:
		var last:=Vector3(0,.125,.109)
		for i in range(1,17):
			var a:float=i*.059*side
			var p:=Vector3(.091*sin(a),.122+.022*absf(a),.105*cos(a)+.005)
			g.rod(last,p,.0015,.0015,GOLD,5)
			g.oval(p,Vector3.ONE*(.002 if i%4 else .0032),PEARL if i%4 else JADE,4)
			last=p
	oval(g,Vector3(.0,.122,.11),.0068,JADE)
	attach(g,parent,"PearlParting",2.)

func pleat(a:float,v:float) -> Vector3:
	var wave:=.00212*sin(v*32.+a)+.00087*sin(v*53.+4.*a)
	# The wrap rolls back into the hair on the upper edge. At the brow
	# the lower fold tucks under the plume pin, leaving the eyes clear.
	var fold:=sin(v*PI)
	var r:=.119+.009*v+.007*fold+.004*cos(a-.45)+wave
	var low:=.103+.021*cos(a+.81)-.005*sin(2.*a)
	var high:=.143+.019*cos(a+.48)+.008*sin(a-.21)
	var y:=lerpf(low,high,v)+fold*(.003*sin(a*2.)+.003*sin(a+.43))
	return Vector3(r*sin(a),y,(r+.009)*cos(a)-.006)

func river_wrap(parent:Node3D) -> void:
	# A broad crossing fold breaks up the parallel coils above Guha's
	# brow. Turn the loose end back under a hammered temple clasp.
	var cloth:=FORM.new()
	var trim:=FORM.new()
	const COLORS:=[Color("28544c"),Color("286254"),Color("337262"),Color("2c675c")]
	for j in 52:
		var a:float=TAU*j/52.
		var b:float=TAU*(j+1)/52.
		for i in 12:
			var t:float=i/12.
			var u:float=(i+1)/12.
			var c:Color=COLORS[(i/2)%4]
			cloth.section(pleat(a,t),pleat(b,t),pleat(b,u),pleat(a,u),c,c.lightened(.073))
		for v in [.0,.08,.927,1.]:
			trim.rod(pleat(a,v),pleat(b,v),.00135,.00135,GOLD if v in [.0,1.] else COPPER,5)
		if j%2==0:trim.oval(pleat(a,.17),Vector3.ONE*.002,PEARL,4)
	var center:=Vector3(.108,.132,.092)
	var axis:=Vector3(.812,.0,.584)
	var tangent:=Vector3(.584,.0,-.812)
	for i in 13:
		var a:=TAU*i/13.
		var p:=center+Vector3.UP*(.018*sin(a))+tangent*(.018*cos(a))
		trim.rod(center,p,.005,.003,GOLD if i%2 else COPPER,6)
		trim.oval(p,Vector3.ONE*.0027,PEARL,4)
	trim.oval(center+axis*.003,Vector3(.014,.015,.013),LIGHT,8)
	trim.oval(center+axis*.01,Vector3(.009,.012,.009),RUBY,8)
	attach(cloth,parent,"RiverCotton",3.)
	attach(trim,parent,"TempleClasp",2.)

# The original dyers supply every spectator role. River villages keep
# indigo, paler bleached cotton and clay, the palace receives deeper silk.
const COURT:=["be7142","a43228","79253e","355979","127363","b35f43","815469","d5a657","c97923","ceae83","3b5d4e","f0d5a7","74382c","703862","304f82"]
const RIVER:=["ba7d4a","893c24","783b29","587575","29695b","995d3d","6e615c","d7bb7e","b77830","c4a571","3b5945","e6d6b5","8e4e3c","70534c","354e68"]
const WOOD:=["9c5c2d","8d4328","6c4832","676853","305347","a66948","665051","cf9753","bd6d31","bb9663","3a4f35","d6c39b","80462b","674541","485358"]

static func gathering(crowd,area:String) -> void:
	var shades:=WOOD
	if area in ["ayodhya","sarayu","farewell","departure","bereft","council","nandigrama"]:shades=COURT
	elif area in ["ganga","tamasa","ingudi","prayaga","sringavera"]:shades=RIVER
	var yarn:=PackedVector3Array()
	for hex:String in shades:
		var c:=Color(hex)
		yarn.append(Vector3(c.r,c.g,c.b))
	for ink in crowd.inks:ink.set_shader_parameter("silks",yarn)
