extends RefCounted

# A drooping limb has a horizontal spray and a turned lower comb. Both
# follow the same centre line and stay attached to the trunk in the wind.
const NEEDLES:=5./255.
static func plume(m,base:Vector3,knee:Vector3,tip:Vector3,wing:Vector3,dye:Color) -> void:
	var start:int=m.points.size()
	for i in 3:
		var core:Vector3=[base,knee,tip][i]
		var part:float=[.0,.613,1.][i]
		var width:float=[.671,1.,.348][i]
		var green:=Color(dye*(.563+.437*part),NEEDLES)
		m.points.append(core-wing*width)
		m.points.append(core+wing*width)
		m.colours.append(green)
		m.colours.append(green)
		m.uv.append(Vector2(-1.,part))
		m.uv.append(Vector2(1.,part))
	var k:=start+2
	var blade:=Vector3.DOWN*wing.length()*.933
	m.points.append(base-blade*.846)
	m.points.append(base+blade*.787)
	m.points.append(tip-blade*.681)
	m.points.append(tip+blade*.929)
	m.colours.append(Color(dye*.732,NEEDLES))
	m.colours.append(Color(dye*.366,NEEDLES))
	m.colours.append(Color(dye,NEEDLES))
	m.colours.append(Color(dye*.716,NEEDLES))
	m.uv.append(Vector2(-1.,.0))
	m.uv.append(Vector2(1.,.0))
	m.uv.append(Vector2(-1.,1.))
	m.uv.append(Vector2(1.,1.))
	m.indices.append_array(PackedInt32Array([start,start+1,k,start+1,k+1,k,
		k,k+1,k+2,k+1,k+3,k+2,k+4,k+5,k+6,k+5,k+7,k+6]))

static func build(m,identity:int,quality:int) -> void:
	var phase:=1.214+identity*2.881
	var dye:=Color("446048").lerp(Color("879760"),.428+.39*cos(3.136*phase))
	var bark:=Color("554136").lerp(Color("756447"),.38+.348*cos(phase))
	var foot:=.217+.073*cos(phase*1.341)
	var girth:=.019+.0047*sin(phase*2.18)
	var root:=Vector3.UP*foot
	m.branch(Vector3.DOWN*.163,root,girth*1.381,girth,bark,5)
	m.branch(root,Vector3.UP*.951,girth,.004,bark,5)
	var levels:=8 if quality else 6
	var count:=6 if quality else 5
	var size:=.218+.057*sin(phase*1.718)
	for i in levels:
		var fraction:=float(i)/(levels-1)
		var spin:=phase+i*2.671+.296*sin(i*phase)
		var high:=lerpf(foot,.914,fraction)
		var reach:=size*(1.-fraction*.718)
		for j in count:
			var angle:=spin+TAU*j/count+.162*cos(j*3.81+spin*1.217)
			var ray:=Vector3(cos(angle),.0,sin(angle))
			var length:=reach*(.913+.21*cos(1.347*angle+phase))
			var down:=lerpf(.314,-.637,fraction*fraction)+.241*cos(3.194*angle)
			var at:=Vector3.UP*(high+.027*sin(angle*2.311))
			var rim:=at+ray*length-Vector3.UP*down*length
			var bud:=at.lerp(rim,.613)+Vector3.UP*.067*length
			var wing:=ray.cross(Vector3.UP)*(.667+.128*sin(4.287*angle))
			wing+=Vector3.UP*.149*cos(angle*6.186)
			var leaf:=dye*(.724+.276*fraction+.126*sin(2.391*angle))
			plume(m,at,bud,rim,wing*length,leaf)
			# A few bare low branches make the trunk legible on the shaded side.
			if i<2 and j%2==0:m.branch(at,bud,girth*.496,.001,bark,3)
	var end:=Vector3.UP*1.056
	for i in 3:
		var wing:=Vector3(cos(phase+i*1.093),.0,sin(phase+i*1.093))
		plume(m,Vector3.UP*.897,Vector3.UP*.965,end,wing*.04,dye.lightened(.066))
