extends RefCounted

# Low-resolution equivalents of the curved SeaPalm trunks on the shore.
# Keep each compound leaf attached to its rib at all four arc segments.
const PALM:=14./255.

static func leaf(m,root:Vector3,angle:float,lift:float,span:float,dye:Color,steps:int) -> void:
	var ray:=Vector3(cos(angle),.0,sin(angle))
	var side:=ray.cross(Vector3.UP)
	var twist:=.137*sin(angle*2.931)
	var start:int=m.points.size()
	for i in steps+1:
		var u:=float(i)/steps
		var p:=root+(ray*u+side*twist*u*u+Vector3.UP*u*(lift+1.339*(1.-u)))*span
		var width:=span*(.043+.288*u*(1.-u)+.047*(1.-u))
		for k:float in [-1.,.0,1.]:
			var edge:=side*k+Vector3.DOWN*(absf(k)*.481+twist*k)
			m.points.append(p+width*edge)
			var shade:=(.694+.396*u)*(1.-absf(k)*.197)
			m.colours.append(Color(dye*shade,PALM))
			m.uv.append(Vector2(k,u))
		if i==0:continue
		for j in 2:
			var k:=start+3*i+j
			m.indices.append_array(PackedInt32Array([k-3,k,k+1,k+1,k-2,k-3]))

static func build(m,identity:int,quality:int) -> void:
	var phase:=2.419*identity+.169
	var root:=Vector3.DOWN*.176
	var crown:=Vector3(.151+.143*sin(phase),.984,-.063+.113*cos(phase))
	var bark:=Color("94724e").lerp(Color("625040"),.493+.427*cos(2.216*phase))
	for i in 4:
		var part:=(i+1)*.25
		var bow:=Vector3(.043*sin(phase),.0,.137)*sin(part*PI)
		var stop:=crown*part+bow
		var radius:=.027-.0027*i
		m.branch(root,stop,radius if i else .048,radius-.0027,bark,5)
		root=stop
	m.branch(crown-Vector3.UP*.082,crown+Vector3.UP*.073,.051,.023,Color("765430"),5)
	var count:=14 if quality else 11
	for i in count:
		var u:=float(i)/count
		var angle:=phase+i*2.382+.162*sin(3.163*i+phase)
		var growth:=-.891+u*1.927+.112*cos(angle*1.361)
		var reach:=.436-.243*absf(2.*u-1.)+.031*sin(1.911*angle)
		var shade:=Color("34552e").lerp(Color("acc968"),.184+.416*u+.132*sin(1.29*angle))
		if i<2:shade=Color("847040")
		leaf(m,crown,angle,growth,reach,shade,4 if quality else 3)
