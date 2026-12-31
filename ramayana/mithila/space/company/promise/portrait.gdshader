shader_type spatial;
uniform bool lanka=false;
#ifdef ROAD_PORTRAIT
const bool court_study=false;
#else
uniform bool court_study=false;
#endif
uniform int forest_spirit=0;
uniform vec3 diya_point=vec3(.0);
uniform float lamp_strength=1.;
uniform float nuance=.5;
uniform float lineage_tone=1.;
float sqc(float x){return x*x;}
render_mode unshaded, cull_back;
#include "res://mithila/space/company/promise/dermis.gdshaderinc"
#include "res://mithila/space/company/market_face.gdshaderinc"
#include "res://mithila/space/promise/reflection.gdshaderinc"

uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D visibility : filter_linear_mipmap, repeat_disable;

uniform bool fine_nacre = false;
uniform vec3 corneal_centre = vec3(.031,.090,.097);
uniform float eye_radius_scale = 1.;
uniform vec2 gaze5=vec2(.0);
// Chest and neck skinning frames expressed in the head's local axes.
uniform mat4 throat_pose=mat4(1.0);
uniform mat4 chest_pose=mat4(1.0);
uniform vec3 iris_tint = vec3(1.);
uniform float maturity = .0;
#ifdef ROAD_PORTRAIT
const bool videha = false;
const bool princess = false;
#else
uniform bool videha = false;
uniform bool princess = false;
#endif
uniform float close_lid = 0.;
uniform bool court_portrait = false;
uniform vec3 collar_pigment = vec3(0.);
#include "res://mithila/space/kosala/lineage.gdshaderinc"
uniform sampler2D portrait_skin : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 anatomy;
varying vec3 head_position;
varying vec3 point;
varying vec3 view_direction;
varying vec3 macro_normal;
varying vec3 tangent_axis;
varying vec3 bi_axis;

// In WebGL combine the active morphs on each vertex directly. The packed
// stream uses an offset and record count in UV2. Desktop uses native shapes.
uniform bool has_expressions = false;
uniform highp sampler2D expression_rows : filter_nearest, repeat_disable;
uniform float speech_weights[28];
uniform highp float expression_factor = 1.0;


#include "res://mithila/space/company/promise/videha_skin.gdshaderinc"



// All distances below are millimetres in head space. The field also moves
// the wet line, eyelid, iris and inner mouth after expression sampling.
float form(vec2 p,vec2 centre,vec2 extent){
    vec2 d=(p-centre)/extent;
    return exp(-dot(d,d));
}
vec3 janaki_form(vec3 q){
    vec3 a=q*1000.;
    vec2 p=vec2(abs(a.x),a.y);
    float s=sign(a.x)*smoothstep(0.,12.,p.x);
    float front=smoothstep(22.,84.,a.z)*smoothstep(-15.,7.,p.y);
    float jaw=form(p,vec2(48.,30.),vec2(28.,27.));
    float chin=form(p,vec2(7.,4.),vec2(29.,18.));
    float temple=form(p,vec2(55.,76.),vec2(24.,23.));
    float cheeks=form(p,vec2(38.,57.),vec2(29.,28.));
    float bed=form(p,vec2(31.,94.),vec2(28.,17.));
    float brow=form(p,vec2(35.,115.),vec2(22.,10.));
    float point25=form(p,vec2(3.,63.),vec2(16.,19.));
    float bridge=form(p,vec2(1.,80.),vec2(10.,22.));
    float nostril=form(p,vec2(14.,60.),vec2(9.,12.));
    float lips=form(p,vec2(5.,34.),vec2(34.,16.));
    float corner=form(p,vec2(25.,36.),vec2(11.,11.));
    float bone=smoothstep(81.,107.,a.z);
    float cheekbone=form(p,vec2(37.,72.),vec2(21.,16.));
    vec3 change=vec3(0.);
    change.x=s*(2.237*jaw+3.244*chin+.68*temple+2.318*cheeks);
    change.y=3.61*chin-1.067*jaw+.534*cheeks;
    change.z=-3.509*chin-1.079*jaw+1.44*cheekbone+.773*cheeks;
    change.x+=s*(-.183-.013*(p.x-31.))*bed;
    change.y+=(-1.079-.014*(p.y-94.)+.058*(p.x-31.))*bed;
    // Round the inner lower lid around the globe.
    change.y+=.434*form(p,vec2(16.3,90.7),vec2(5.,4.9))-.388*form(p,vec2(30.6,90.2),vec2(8.6,4.9));
    change.y+=.61*form(p,vec2(15.,110.),vec2(10.,8.));
    change.y+=(-1.883+.008*(p.x-36.)-.061*(p.y-113.))*brow;
    change.z+=.38*bed+.93*brow;
    change.x+=s*bone*(-1.17*nostril-.41*bridge);
    change.y+=bone*(1.134*point25-1.036*nostril);
    change.z+=bone*(-4.92*point25-.982*bridge-.15*nostril);
    change.x+=s*(-.761*corner-.491*lips);
    change.y+=lips*(.756+.019*(p.y-34.))+(1.38-.03*s)*corner;
    change.z+=-lips*1.69+.393*corner;
    // Softer jaw and chin, lift the cheek and keep an almond lower-lid arc.
    change.x+=s*(-1.68*jaw-.496*chin+.19*cheeks+.21*temple);
    change.y+=1.935*chin+.648*jaw+.61*cheekbone;
    change.z+=.47*chin-.21*jaw+.72*cheeks;
    change.x+=s*(.069*(p.x-31.)+.24)*bed;
    change.y+=(-.027*(p.y-94.)-.033*(p.x-31.)+.49)*bed;
    change.y+=(2.27-.016*(p.x-34.))*brow;
    change.x+=s*bone*(-1.47*nostril-.38*bridge);
    change.z+=bone*(.38*point25-.21*bridge);
    change.x+=s*(-2.159*corner-.32*lips);
    change.y+=lips*(.057*(p.y-34.)+.366)-.396*corner;
    change.z+=.88*lips-.28*corner;
    change.z+=0.43*form(p,vec2(30.,43.),vec2(8.,8.));
    change.y+=3.124*form(p,vec2(13.,110.),vec2(11.,8.1))-.96*form(p,vec2(44.,111.),vec2(14.,8.));
    float neckFall=smoothstep(-.083,-.046,q.y)*(1.-smoothstep(-.026,.004,q.y))*(1.-smoothstep(.056,.072,abs(q.x)));
    vec3 collar25=vec3(q.x*(1.-.076*neckFall),q.y,q.z-(q.z-.006)*.058*neckFall);
    float junction=(1.-smoothstep(-.015,.005,q.y))*(1.-smoothstep(.052,.076,q.z));
    // The court portrait and torso now share a fitted rim with Head weights.
    // Applying the older neck extension here would pull the lower edge apart.
    if(court_study) {
        vec3 shape=mix(q+.001*front*change,q,junction);
        if(resident>=.0)shape=resident_shape(shape,true);
        return shape;
    }
    // The edge under the chin comes from the face scan. Let its lower rows
    // turn with the neck and end just inside the independently skinned body.
    float y_neck=-q.y;
    float lower=smoothstep(.007,.062,y_neck);
    float shoulder=smoothstep(.036,.087,y_neck);
    vec3 base26=collar25;
    base26.xz*=1.-.28*lower;
    vec3 bend26=(throat_pose*vec4(base26,1.)).xyz;
    vec3 chest26=(chest_pose*vec4(base26,1.)).xyz;
    vec3 extension26=mix(bend26,chest26,shoulder);
    collar25=mix(collar25,extension26,lower);
    return mix(q+.001*front*change,collar25,junction);
}

void vertex() {
    anatomy=VERTEX;
	if(has_expressions) {
		int first = int(UV2.x);
		int count = int(UV2.y);
		float parity = sign(dot(cross(NORMAL,TANGENT),BINORMAL));
		vec3 rest_tangent = TANGENT;
		for(int j=0; j<count; j++) {
			int coord = first + j;
			ivec2 at = ivec2((coord & 255)*3,coord >> 8);
			vec4 delta = texelFetch(expression_rows,at,0);
			highp float blend = speech_weights[clamp(int(delta.w),0,27)] * expression_factor;
			vec4 axis = texelFetch(expression_rows,at+ivec2(1,0),0);
			VERTEX += blend*delta.xyz;
			vec4 bend = texelFetch(expression_rows,at+ivec2(2,0),0);
			NORMAL += blend*bend.xyz;
			TANGENT += blend*(axis.xyz + rest_tangent*bend.w);
			parity += blend*axis.w;
		}
		NORMAL = normalize(NORMAL);
		TANGENT = normalize(TANGENT);
		BINORMAL = cross(NORMAL,TANGENT)*sign(parity);
	}
    // The pin has its own isolated UV band and moves with the ala.
    if (princess && UV.x<-.65 && UV.x>-.85) {
        // Keep the return of the hoop seated inside the nostril while
        // bringing the lower arc clear of the upper lip during the smile.
        float arc16=(1.-smoothstep(.005,.012,VERTEX.x))*(1.-smoothstep(.055,.060,VERTEX.y))*smoothstep(.045,.051,VERTEX.y);
        VERTEX.z+=.00352*arc16;
        VERTEX+=NORMAL*mix(.000178,.000302,sat(UV.y));
        if(UV.y>.55 && anatomy.y<.06){
            // The original low-sided bead becomes the internal mount.
            if(fine_nacre && UV.x>-.8 && (anatomy.x<.0235 || anatomy.y>.051))VERTEX-=NORMAL*.000904;
            float drop21=1.-smoothstep(.047,.052,anatomy.y);
            VERTEX.y+=.000396*drop21;
            VERTEX.x-=.000128*(1.-drop21);
        }
    }

    if(princess && (UV.x>-.851 || UV.x<-.9)){
        // Upper lashes grow outward from the arc of the mobile upper lid.
        if (UV.x>-.306 && UV.x<-.10) {
            float sweep25=smoothstep(.012,.045,abs(anatomy.x))*smoothstep(.092,.100,anatomy.y);
            float taper25=(1.-smoothstep(.10,.99,UV.y))*smoothstep(.098,.105,anatomy.y);
            VERTEX.x+=.00173*sign(anatomy.x)*sweep25*taper25;
            VERTEX.y-=.00066*sweep25*taper25;
        }
        vec3 rest25=VERTEX;
        VERTEX=janaki_form(rest25);
        // A stable local tangent frame under all 95 expression targets.
        vec3 n25=normalize(NORMAL);
        vec3 ortho=abs(n25.y)<.85?vec3(0.,1.,0.):vec3(1.,0.,0.);
        vec3 t25=normalize(cross(ortho,n25));
        vec3 b25=cross(n25,t25);
        vec3 du=janaki_form(rest25+.00039*t25)-VERTEX;
        vec3 dv=janaki_form(rest25+.00039*b25)-VERTEX;
        vec3 wedge=cross(du,dv);
        if(dot(wedge,wedge)>1.e-16) {
            NORMAL=normalize(mix(n25,normalize(wedge),.741));
            vec3 grain25=TANGENT-dot(NORMAL,TANGENT)*NORMAL;
            if(dot(grain25,grain25)>.00001)TANGENT=normalize(grain25);
            else TANGENT=t25;
            vec3 across25=cross(NORMAL,TANGENT);
            BINORMAL=dot(BINORMAL,across25)<.0?-across25:across25;
        }
    }

    head_position = VERTEX;
	if(sculpted){
		VERTEX=facial_structure(VERTEX);
		// Carry the smooth normals with the re-sculpted planes in both
		// native blend shapes and the sparse Web speech stream. Evaluate
		// the two local derivatives only on the affected portrait heads.
		if(archer!=0 || court_portrait){
			vec3 tu=facial_structure(head_position+.00062*TANGENT)-VERTEX;
			vec3 tv=facial_structure(head_position+.00062*BINORMAL)-VERTEX;
			vec3 plane=cross(tu,tv);
			if(dot(plane,plane)>1.e-15){
				NORMAL=normalize(plane)*sign(dot(plane,NORMAL));
				TANGENT=normalize(tu);
				BINORMAL=normalize(tv-dot(TANGENT,tv)*TANGENT);
			}
		}
	}
	point = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	view_direction = CAMERA_POSITION_WORLD-point;
	macro_normal = MODEL_NORMAL_MATRIX*NORMAL;
	illumination=actor_light(point,normalize(macro_normal),1.-smoothstep(-.009,.014,VERTEX.y));
	tangent_axis = MODEL_NORMAL_MATRIX*TANGENT;
	bi_axis = MODEL_NORMAL_MATRIX*BINORMAL;
}

// The iris moves with the gaze morph. The tear film reflects a window
// in world space and stays separate from the rotating iris texture.
// The kit assumes independent iris and sclera maps. Here they share an atlas,
// and the corneal surface follows Sita's active gaze and expression channels.
vec3 mithila_eyes(vec2 q, vec3 axis, vec3 light, vec3 eye, vec3 cornea, vec3 white_light){
    vec2 gaze32=gaze5+vec2(.006,-.009)*float(head_position.x<.0);
    vec2 u=(q+gaze32)*vec2(1.429,1.327)/.376;
    if(resident>=.0)u*=vec2(.982,1.127);
    float radius=length(u);
    float aa=clamp(fwidth(radius)*.56,.012,.24);
    float limbus=1.-smoothstep(.955-aa,1.047+aa,radius);
    float dome=sqrt(max(.0,1.-sat(radius*radius)));
    vec2 refracted=u-axis.xy*vec2(.068,-.068)*dome;
    float d=length(refracted);
    float theta=atan(refracted.y,refracted.x);
    float pupil=1.-smoothstep(.448-aa,.515+aa,d);
    float chamber=exp2(-76.*(d-.535)*(d-.535));
    float step_angle=clamp(1.-.32*abs(fwidth(theta)),.0,1.);
    float grain=sin(47.*theta+4.31*d+sin(theta*13.))*sin(22.*theta-6.7*d);
    float flake=sin(33.*theta-3.*sin(theta*9.)-d*1.8);
    float spokes=(grain*.72+flake*.28)*step_angle*(1.-pupil);
    vec3 stroma=mix(vec3(.358,.179,.078),vec3(.139,.067,.035),smoothstep(.51,.96,d));
    stroma+=vec3(.093,.069,.046)*(spokes+chamber*.53);
    stroma=mix(stroma,vec3(.071,.044,.032),smoothstep(.849,1.009,radius));
    stroma=mix(stroma,vec3(.022,.014,.012),pupil);
    stroma*=mix(.53,1.116,smoothstep(-.58,.71,u.y));
    stroma+=vec3(.042,.025,.009)*(1.-pupil)*chamber*(.74+.35*spokes);
    // The corner of the eye and the base of the upper lashes occlude the dome.
    float h=(head_position.y-corneal_centre.y);
    float c=abs(head_position.x)-corneal_centre.x;
    float corner=smoothstep(.0045,.017,abs(c));
    float duct=1.-smoothstep(.011,.020,abs(head_position.x));
    float eyelid=smoothstep(-.0056,.005,h+corner*.001);
    vec3 sclera=mix(vec3(.781,.756,.732),vec3(.478,.386,.356),corner);
    sclera=mix(sclera,vec3(.47,.232,.191),duct*.88);
    float outer25=smoothstep(.039,.045,abs(anatomy.x));
    float inner25=1.-smoothstep(.013,.019,abs(anatomy.x));
    sclera=mix(sclera,vec3(.364,.187,.147),max(outer25*.955,inner25*.675));
    vec3 colour=mix(sclera*white_light,stroma,limbus);
    colour*=1.-(.289-.109*limbus)*eyelid-(.167+.081*(1.-limbus))*corner;
    float low=exp2(-74.*(u.y-.76)*(u.y-.76));
    colour+=vec3(.108,.047,.019)*low*limbus*(1.-pupil);
    vec3 env=nearby_light(reflect(-eye,cornea));
    colour+=mix(vec3(.015,.012,.01),env*.161,.61)*(.51+.49*eyelid);
    // Large, high window in the open side of the pavilion and smaller reflected oil lamp.
    vec2 box=u-vec2(-.329,wedding_fire?-.245:-.198)-vec2(1.,-1.)*(axis.xy*.216+light.xy*.088);
    vec2 a=vec2(dot(box,vec2(.913,-.406)),dot(box,vec2(.406,.913)));
    vec2 edge=abs(a)-vec2(.093,.089);
    float dist=length(max(vec2(0.),edge))+min(.0,max(edge.x,edge.y));
    float broad=exp(-dot(box,box)*8.);
    float catchlight=1.-smoothstep(-.06-aa*.43,.044+aa*.71,dist-.006+.008*(.951*sin(44.*a.x)+1.08*cos(39.*a.y)));
    float second=1.-smoothstep(.016,.083+aa*.51,length(u-vec2(.327,-.173)));
    float film=exp2(-dot(u-vec2(.1,-.51),u-vec2(.1,-.51))*3.2);
    colour+=vec3(.026,.031,.039)*film;
    colour+=vec3(.982,.953,.906)*(.99*catchlight+.059*broad);
    float caustic26=exp2(-pow((abs(u.y-.634)+.23*abs(u.x-.043))*6.,2.));
    colour+=vec3(.066,.039,.022)*caustic26*limbus*(1.-pupil);
    colour+=vec3(.651,.592,.493)*second*.81;
    float reflected_floor=exp2(-pow(abs(u.y-.744)*7.4,2.))*limbus*(1.-pupil);
    colour+=vec3(.067,.046,.034)*reflected_floor;
    float tear19=(1.-smoothstep(.0135,.0214,abs(head_position.x)))*(1.-limbus);
    float hinge19=smoothstep(.04,.046,abs(head_position.x))*(1.-limbus);
    float innerShadow19=max(tear19,.81*hinge19);
    colour=mix(colour,vec3(.489,.245,.182)*(.87+.22*(1.-eyelid)),innerShadow19*.863);
    if(resident>=.0)colour*=mix(vec3(.68,.73,.79),vec3(1.),smoothstep(.39,.87,colour.r));
    return colour;
}
// Two specular lobes. The wider lobe is a rough dielectric and
// the smaller one is the oil film on the bridge, brow and lower lip.
float sita_ggx(vec3 N,vec3 V,vec3 L,float roughness){
    vec3 H=normalize(V+L);
    float nh=sat(dot(N,H));
    float nv=clamp(dot(N,V),.027,1.);
    float nl=clamp(dot(N,L),.001,1.);
    float squared=roughness*roughness;
    float a2=squared*squared;
    float denom=1.+nh*nh*(a2-1.);
    float distribution=a2/(3.14159265*denom*denom);
    float k=.125*(roughness+1.)*(roughness+1.);
    float smith=(nv/(nv*(1.-k)+k))*(nl/(nl*(1.-k)+k));
    float fresnel=.028+.972*pow(1.-sat(dot(H,V)),5.);
    return distribution*smith*fresnel*.25/nv;
}
vec3 eye_colour(vec2 uv, vec3 eye, vec3 light, vec3 cornea, vec3 contact, mat3 to_head) {
	vec2 q = (uv-vec2(.26355,.9324))/vec2(.05628,.05710);
	if(princess){
		// The two corneal charts have the same UV orientation. Register
		// the pigment to the sculpted optical axes with opposing offsets.
		q+=vec2((wedding_fire?.009*sign(head_position.x)+.023:-.003*sign(head_position.x)+.004),(wedding_fire?.004:.006)-sign(head_position.x)*.002);
		return mithila_eyes(q,normalize(to_head*eye),normalize(to_head*light),eye,cornea,contact);
	}
	q+=gaze5;
 float r = length(q)*eye_radius_scale;
	float aa = clamp(fwidth(r),.009,.11);
	float angle = atan(q.y,q.x);
	// Two rings of pigment with the folds radiating from the pupil.
	float fold = angle*36.+3.2*sin(angle*9.)+r*8.;
	float fibres = .037*sin(fold)+.024*sin(angle*59.-r*11.+.43*sin(fold));
	fibres *= 1.-smoothstep(.018,.049,aa);
	vec3 iris = mix(vec3(.076,.041,.028),vec3(.315,.172,.075),smoothstep(-.087,.216,q.y));
	iris += vec3(.066,.027,.008)*(1.-smoothstep(.006,.051,abs(r-.216)));
	iris += vec3(1.,.714,.354)*fibres;
	// Broken amber fibres under the limbal ring. Fade the highest frequencies
	// before a wide shot turns them into moving pixel noise.
	float arc=smoothstep(.14,.25,r)*(1.-smoothstep(.28,.35,r));
	float mottling=sin(angle*13.+2.*sin(angle*3.))*sin(angle*8.+r*16.);
	iris+=vec3(.087,.054,.028)*arc*(.63+.34*mottling)*sat(.45+q.y*2.);
	iris=mix(iris,vec3(.046,.029,.021),smoothstep(.262,.353,r));
	iris = mix(vec3(.027,.017,.014),iris,smoothstep(.165-aa,.17+aa,r));
	float height = head_position.y-corneal_centre.y;
	float lid = smoothstep(-.005,.006,height);
	if(videha)lid*=princess?.71:.86;
	float corners = smoothstep(.004,.0165,abs(abs(head_position.x)-corneal_centre.x));
	float duct = 1.-smoothstep(.012,.025,abs(head_position.x));
	vec3 white = mix(vec3(.555,.491,.439),vec3(.768,.715,.661),1.-smoothstep(.22,.762,r));
	white = mix(white,vec3(.507,.263,.201),duct*.79);
    if(forest_spirit!=0){
     float firefly=smoothstep(.156,.189,r)*(1.-smoothstep(.275,.347,r));
     iris += vec3(.711,.269,.026)*firefly*(.76+.49*mottling-.31*lid);
     white *= forest_spirit==2 ? vec3(.323,.228,.23) : vec3(.763,.699,.658);
    }
	white *= (1.-.497*lid)*mix(1.,.707,corners);
	if (!videha) {
		iris*=iris_tint;
		// Keep the pupil deep in shadow, with warmer brown returning on
		// the lower iris. The sclera darkens toward the corners of the eye.
		float lower=smoothstep(-.04,.326,q.y);
		iris+=vec3(.119,.064,.021)*arc*lower*(.638+.362*mottling);
		float amber=(1.-.67*corners)*(1.-lid);
		white+=vec3(.051,.065,.081)*amber;
		white*=1.-vec3(.083,.109,.117)*maturity;
	}
	if(archer!=0){
     iris*=vec3(.73,.748,.77);
     iris*=1.-.34*(1.-smoothstep(.154,.205,r));
     white=mix(white,vec3(.72,.613,.527),.144);
    }
    vec3 c = mix(iris,white,smoothstep(.344-aa,.367+aa,r));
	c *= 1.-.25*smoothstep(.0015,.0065,height);
	vec3 reflect_dir = reflect(-eye,cornea);
	float dome = smoothstep(.08,.57,reflect_dir.y);
	float glint = smoothstep(.977,.999,dot(reflect_dir,light));
	float soft = pow(sat(dot(reflect_dir,normalize(eye+vec3(-.28,.19,.07)))),77.);
	// A broad source on the camera side remains visible behind the upper lid
	// even when the sun passes behind the performer. Project onto the cornea.
	vec3 local_eye = normalize(to_head*eye);
	vec3 local_light = normalize(to_head*light);
	vec2 centre = (princess?vec2(-.071,-.079):vec2(.064,-.027)) + vec2(1.,-1.)*(.123*local_eye.xy+.061*local_light.xy);
	if(archer!=0)centre=vec2(-.103,-.022)+vec2(1.,-1.)*(.105*local_eye.xy+.044*local_light.xy);
 float spec_r = length((q-centre)*vec2(1.,1.38));
	float window = 1.-smoothstep((princess?.022:.019),(princess?.066:.047)+aa*.38,spec_r);
	if(archer!=0)window=1.-smoothstep(.022,.056+aa*.518,spec_r);
 float second = 1.-smoothstep(.007,.021+aa*.29,length(q-centre-vec2(-.095,.013)));
	c *= contact;
 if(archer!=0)c*=vec3(.934,.902,.887);
	vec3 reflected=nearby_light(reflect_dir);
	float fresnel=.052+.21*pow(1.-sat(dot(cornea,eye)),3.);
	float moisture=1.-.69*lid;
	c += (.059*vec3(.68,.83,1.)*dome+reflected*(.071+.122*dome+fresnel))*moisture;
	float tear_band=exp(-35000.*(height+.0038)*(height+.0038));
	float highlight=smoothstep(.40,.99,dot(reflect_dir,normalize(eye+vec3(.11,.291,.0))));
	c+=vec3(.111,.105,.083)*tear_band*highlight*moisture;
	c+=vec3(.98,.941,.869)*(glint*.44+soft*.207+window*.89+second*.33);
	c+=vec3(.134,.084,.036)*arc*sat(q.y*4.2)*(.36+.64*dome)*(princess?.42:1.);
	if(!videha){
		// Reflected sky sits above a warmer, narrower image of the
		// ground. Its position changes with the eye rather than the UV.
		float horizon=1.-smoothstep(.034,.184,abs(reflect_dir.y-.11));
		float rim=smoothstep(.21,.321,r)*(1.-smoothstep(.34,.41,r));
		c*=1.-.257*rim*moisture;
		c+=vec3(.042,.058,.079)*horizon*moisture*(.5+.5*dome);
		c+=vec3(1.,.869,.671)*(.167*window+.185*second);
		if(wedding_fire){
			vec3 torch=normalize(wick_at(point,TIME));
			float ember=pow(sat(dot(reflect_dir,torch)),71.);
			c+=vec3(.846,.455,.137)*ember*moisture*flutter(TIME);
		}
	}
	return c;
}

void fragment() {
	vec3 paint = texture(pigment, UV).rgb;
 if(archer!=0 && UV.y>.083 && UV.y<.249 && abs(UV.x-.5)<.153){
  // Individual sandalwood marks. Recover the forehead hue from each
  // temple and carry the powder's edge with the moving skin.
  float x=abs(UV.x-.5);
  float y=UV.y;
  vec3 under=texture(pigment,vec2(.5+sign(UV.x-.4999)*(.104+.19*x),clamp(y,.163,.219))).rgb;
  float shade=1.-smoothstep(.054,.101,x);
  shade*=smoothstep(.106,.139,y)*(1.-smoothstep(.222,.232,y));
  float fill=smoothstep(.312,.793,paint.g);
  vec3 temple=under*vec3(1.077,1.055,1.021);
  paint=mix(paint,temple,shade*(.966+.034*fill));
 }
	if(collar_pigment.r>.0){
		paint=mix(collar_pigment,paint,smoothstep(.02,.98,COLOR.r));
	}
	if(neck_tone.r>.0) {
		float neck = (1.-smoothstep(-.012,.009,head_position.y))*(1.-smoothstep(.056,.078,head_position.z));
		if(videha) {
			// The braided hair ends behind the ears. Blend out the old nape
			// pigment below the lobes and return a little light under the lids.
			vec3 h = head_position;
			if(princess)h=(h-vec3(.0,.002,-.001))/vec3(1.107,1.111,1.074);
			float side = smoothstep(.034,.049,abs(h.x))*(1.-smoothstep(.017,.044,h.z));
			neck = max(neck,side*(1.-smoothstep(.013,.031,h.y)));
			vec3 lower = vec3(abs(h.x)-.029,h.y-.068,h.z-.084)/vec3(.022,.010,.022);
			float soft = 1.-smoothstep(.17,1.24,length(lower));
			paint = mix(paint,mix(neck_tone,vec3(.68,.365,.233),.44),.228*soft);
		}
		paint = mix(paint,neck_tone,neck);
	}
	vec3 v = normalize(view_direction);
	vec3 n = normalize(macro_normal);
	vec3 p = head_position;
	float lip_film = 0.;
    float lacquer5=0.;
	float soften_plane = 0.;
	float lower_lid = 0.;
	if(videha){
		// Work in the original complexion chart. Lip colour travels with the
		// mouth during consonants and stays off the teeth and mouth lining.
		vec2 lip_uv=vec2(abs(UV.x-.5),UV.y);
		float u=clamp(lip_uv.x/.05,0.,1.);
		// Keep the pigment on the moving lids, brows and lips. In between,
		// reduce the baked crease in the old theatrical complexion map.
		float under=UV.y+.008*smoothstep(.037,.115,lip_uv.x);
		float below_eye=smoothstep(.289,.312,under)*(1.-smoothstep(.345,.392,under));
		float above_eye=smoothstep(.242,.255,UV.y)*(1.-smoothstep(.259,.275,UV.y));
		float cheek_plane=smoothstep(.013,.043,lip_uv.x)*(1.-smoothstep(.105,.167,lip_uv.x));
		float base=cheek_plane*(below_eye+.57*above_eye);
		float jaw=(1.-smoothstep(.400,.446,abs(UV.y)))*smoothstep(.367,.395,UV.y);
		base=max(base,jaw*smoothstep(.04,.06,lip_uv.x)*(1.-smoothstep(.089,.12,lip_uv.x)));
		soften_plane=base*(princess?.22:1.-.85*expression_lines.x);
		vec3 soft_tone=neck_tone*vec3(1.045,1.036,1.039);
		vec3 pigment_average=textureLod(pigment,UV,3.).rgb;
		paint=mix(paint,mix(pigment_average,soft_tone,.54),.59*soften_plane);
		float bow=.389+.016*u*u-.003*exp(-pow(abs(u-.231)*6.,2.));
		float edge=.424-.018*u*u;
		float colour=smoothstep(bow-.004,bow+.003,lip_uv.y)*(1.-smoothstep(edge-.004,edge+.005,lip_uv.y));
		colour*=1.-smoothstep(.039,.053,lip_uv.x);
		lacquer5=colour;
        vec3 rouge=princess?vec3(1.079,.789,.761):vec3(1.086,.876,.861);
		paint=mix(paint,paint*rouge,colour*(princess?.16:.684-.294*expression_lines.x));
		lip_film=colour*smoothstep(.401,.409,lip_uv.y)*(1.-smoothstep(.417,.424,lip_uv.y));
		// Let a little light return from the cheek into the lower lid.
		// Keep the lash roots dark at either end of the eye.
		vec2 lid=(vec2(lip_uv.x,under)-vec2(.066,.314))/vec2(.047,.030);
		lower_lid=exp(-dot(lid,lid))*smoothstep(.285,.302,under);
		lower_lid*=princess?1.:.81-.59*expression_lines.x;
		paint=mix(paint,neck_tone*vec3(1.037,.982,.961),(princess?.079:.476)*lower_lid);
		// A tapered shadow under the individual brow hairs. UV space keeps
		// it registered to the skin when the brow follows the question.
		float arc_x=clamp((lip_uv.x-.024)/.107,0.,1.);
		float ridge=.248-.0123*sin(arc_x*3.4)+.007*pow(arc_x,5.);
		ridge-=.0014*smoothstep(.498,.502,UV.x);
		float radius=.0057*(1.-.68*smoothstep(.42,.99,arc_x));
		float brow=1.-smoothstep(.22,1.21,abs(UV.y-ridge)/radius);
		brow*=smoothstep(.024,.037,lip_uv.x)*(1.-smoothstep(.102,.132,lip_uv.x));
		paint=mix(paint,vec3(.121,.057,.048),(princess?.046:.192)*brow);
		if(princess){
			// The lids and eyebrow already have individual fibres on top
			// of the chart. Don't let their roots merge into a solid line.
			paint+=brow*vec3(.012,.007,.004)*(.89+.11*arc_x);
			// Keep the strand detail and warm lip edge from the new fitted
			// complexion map. The dark seam belongs to the mouth lining.
			// Break the continuous highlight at the corners.
			float lip=smoothstep(.005,.023,lip_uv.x)*(1.-smoothstep(.028,.046,lip_uv.x));
			float line=lip_uv.y-(.405-.002*u);
			float corners=smoothstep(-.008,-.002,line)*(1.-smoothstep(.009,.017,line));
			paint=mix(paint,paint*vec3(1.015,.97,.974),lip*corners);
			float kajal=smoothstep(.021,.037,lip_uv.x)*(1.-smoothstep(.088,.105,lip_uv.x));
			float fold=.298-.027*pow(abs((lip_uv.x-.057)*19.),2.);
			float root=1.-smoothstep(.0008,.0058,abs(UV.y-fold));
			paint=mix(paint,vec3(.214,.122,.081),.048*root*kajal);
		}
		// Resolve the vermilion disc on the same UV chart, even at a
		// distance where the original pigment spans only a few pixels.
		vec2 mark_centre=princess?vec2(.5,.2373):vec2(.5,.2338);
		vec2 kumkum=(UV-mark_centre)/(princess?vec2(.0047,.0051):vec2(.0051,.0059)*(.85+expression_lines.x*.31));
		float dot_radius=length(kumkum);
		float softness=clamp(fwidth(dot_radius),.12,.57);
		vec3 vermilion=mix(vec3(.659,.091,.054),vec3(.43,.032,.018),smoothstep(.23,1.,dot_radius));
		if(princess)vermilion=vec3(.647,.054,.057);
		paint=mix(paint,vermilion,1.-smoothstep(1.-softness,1.+softness,dot_radius));
		if(princess){
			// Fine gold rim around the vermilion. In a wide frame the
			// subpixel thread gives way to the solid centre.
			float halo=1.-smoothstep(.063,.21+softness*.49,abs(dot_radius-1.13));
			paint=mix(paint,vec3(.91,.601,.256),halo*.13*(1.-smoothstep(.17,.54,softness)));
		}
		if(princess)p=(p-vec3(0.,.002,-.001))/vec3(1.107,1.111,1.074);
		vec2 cheeks=vec2(abs(p.x)-.041,p.y-.059)/vec2(.031,.024);
		paint*=1.+vec3(.019,-.015,.005)*exp(-dot(cheeks,cheeks))*smoothstep(.061,.094,p.z);
	}
	vec3 transfer = (texture(visibility,UV).rgb-vec3(.50196))*2.008;
	float access = sat(length(transfer));
	// Fade the baked cheek lighting before the sparsely mapped skin
	// below the ear. Keep the shadow under the chin in front.
	float behind_jaw=1.-smoothstep(.009,.055,p.z);
	float join=1.-smoothstep(-.008+.016*behind_jaw,.018+.012*behind_jaw,p.y);
	float collar=1.-smoothstep(-.010,.010,head_position.y);
	access = mix(access,.90,join);
	if(archer!=0 && join>.0 && occluders[1].w>.0) {
		access*=mix(1.,throat_light(point,n),join);
	}
	vec3 world_bent = mat3(MODEL_MATRIX)*transfer;
	vec3 bent = normalize(mix(n,world_bent/max(length(world_bent),.001),.83*smoothstep(.06,.52,access)*(1.-join)));
	vec2 grain = texture(relief,UV).rg*2.-1.;
	vec3 detail = texture(pores,UV*6.748).rgb-.5;
	if(sculpted)paint=finish_complexion(paint,p,detail.z);
	vec2 slope = .576*grain+.865*detail.xy;
	if(!videha){
		// The orbital rim is lit indirectly by the cheek. Keep a thin
		// shadow under the lashes and a softer transition to the cheek.
		vec2 center=vec2(abs(p.x)-corneal_centre.x,p.y-corneal_centre.y);
		vec2 ring=(center+vec2(.0,.010))/vec2(.024,.012);
		float eye_area=exp(-dot(ring,ring))*smoothstep(.043,.081,p.z);
		float fade=eye_area*(1.-.54*maturity);
		access=mix(access,max(.813,access),.571*fade);
		slope*=.794+.133*maturity-.281*fade;
		vec3 cheeks=normalize(mat3(MODEL_MATRIX)*vec3(p.x*6.2,.067,1.));
		bent=normalize(mix(bent,cheeks,.159*fade));
		vec3 earth=paint*vec3(1.057,1.086,1.057)+vec3(.027,.015,.011);
		paint=mix(paint,earth,.68*fade);
	}
	if(archer!=0){
		// Brow hairs curve up from the root, then out toward the temple.
		// Keep their shadows in the moving face chart. At gameplay sizes
		// the filtered brow resolves to a single tapered stroke.
		float u=abs(UV.x-.5);
		float root=smoothstep(.022,.083,u);
		float tail=smoothstep(.083,.118,u);
		float ridge=mix(.247,.2394,root)+.0078*tail;
		float half_width=mix(.0091,.0043,tail)*(archer==1?1.:.895);
		float across=(UV.y-ridge)/half_width;
		float ends=smoothstep(.018,.03,u)*(1.-smoothstep(archer==1?.098:.088,archer==1?.127:.106,u));
		float fade=ends*(1.-smoothstep(.61,1.54,abs(across)));
		float phase=(u+.0045*across*(.228+root)+across*across*.00077+.00049*sin(952.*u+across))*315.;
		float resolve=1.-smoothstep(.143,.627,fwidth(phase));
		float tuft=.5+.5*sin(6.283185*phase);
		float comb=.43+.42*resolve*(tuft-.5)+.11*detail.z;
		vec3 ink=mix(vec3(.074,.042,.033),vec3(.201,.112,.077),comb);
		paint=mix(paint,ink,fade*(.537-.167*comb));
		vec2 zone=vec2((abs(p.x)-.029)/.023,(p.y-.111)/.009);
		float orbit=exp(-dot(zone,zone))*smoothstep(.066,.093,p.z);
		slope.y+=.077*fade*resolve*(tuft-.5);
		bent=normalize(mix(bent,n,.267*orbit+.122*smoothstep(.063,.115,p.z)));
	}
	if(videha){
		// Diffuse return from the lower orbital rim and a warm cheek plane.
		float soften=princess?.312:(.67+.24*expression_lines.x);
		slope*=soften;
		vec2 mid=vec2(abs(p.x)-.039,p.y-.056)/vec2(.026,.018);
		float blush=exp(-dot(mid,mid))*smoothstep(.052,.091,p.z);
		paint*=vec3(1.,1.029,1.049)+vec3(.038,-.005,.013)*blush;
		float sunlit=smoothstep(.028,.19,paint.r)*smoothstep(.045,.092,p.z);
		access=mix(access,max(.69,access),.28*sunlit);
	}
	if(videha){
		vec3 forward=normalize(mat3(MODEL_MATRIX)*vec3(p.x*6.8,.07,1.));
		bent=normalize(mix(bent,forward,.338*soften_plane+.324*lower_lid));
		slope*=1.-.37*soften_plane;
		access=mix(access,.96,.51*soften_plane);
	}
	vec3 du1=length(tangent_axis)<1.5?tangent_axis:vec3(.0);
 vec3 dv1=length(bi_axis)<1.5?bi_axis:vec3(.0);
 vec3 normal = normalize(n+du1*slope.x+dv1*slope.y);
	float front = smoothstep(.074,.107,p.z);
	float central = 1.-smoothstep(.012,.033,abs(p.x));
	float lips = (1.-smoothstep(.004,.010,abs(p.y-.026)))*(1.-smoothstep(.019,.030,abs(p.x)))*front;
	float bridge = central*front*smoothstep(.032,.046,p.y);
	float ear = smoothstep(.064,.078,abs(p.x))*(1.-smoothstep(.012,.027,abs(p.z)));
	float cheek = smoothstep(.016,.034,abs(p.x))*(1.-smoothstep(.045,.061,abs(p.x)));
	cheek *= smoothstep(.041,.069,p.y)*(1.-smoothstep(.072,.087,p.y))*front;
	vec3 detail_tone=texture(pores,UV*1.63).rgb-.5;
	float oil=.299+.379*bridge+.60*lips+.242*cheek+.34*detail.z+.226*detail_tone.z;
	// Derive blood flow and the cool tint below the lids in head space.
	// Leave the tilak, vermilion and painted eyes at their chart colours.
	float clear_skin=smoothstep(.066,.26,paint.r-paint.b)*smoothstep(.21,.43,paint.r);
	float nose=exp(-dot(vec2(p.x/.016,(p.y-.055)/.013),vec2(p.x/.016,(p.y-.055)/.013)))*front;
	float under_eye=smoothstep(.024,.036,abs(p.x))*(1.-smoothstep(.041,.064,abs(p.x)))
		*smoothstep(.058,.068,p.y)*(1.-smoothstep(.072,.082,p.y))*front;
	float colour_wash=clear_skin*(.83*cheek+.79*nose+.27*lips+.61*ear);
	paint*=1.+vec3(.061,-.006,.013)*colour_wash;
	paint*=1.+vec3(-.055,-.021,.039)*under_eye*clear_skin;
	paint+=clear_skin*detail_tone.z*vec3(.031,.013,.006)*smoothstep(.0,.027,p.y);
	// Local highlights above the eyelid flicker gently as the actor turns.
	oil *= smoothstep(.18,.46,paint.r)*(1.-smoothstep(.78,.94,paint.r));
	if(videha){
		// At the skin's shared neck ring both materials use the same
		// pigment, normal and roughness irrespective of costume and age.
		float transition=collar;
		paint=mix(paint,neck_tone*skin_filter,transition);
		normal=normalize(mix(normal,n,transition));
		// A smooth light falloff between the lid margin and upper cheek.
		normal=normalize(mix(normal,bent,.33*lower_lid));
		if(princess){
			// Diffuse return from the veil and the opposite cheek.
			// Preserve the nostrils, the wet lip and the lash line.
			float side=smoothstep(.018,.04,abs(p.x));
			float face=smoothstep(.025,.096,p.z);
			vec3 mask=vec3(abs(p.x)-.041,p.y-.05,p.z-.085)/vec3(.043,.048,.05);
			float cheek_soft=exp(-dot(mask,mask))*side*clear_skin;
			vec3 round_plane=normalize(mat3(MODEL_MATRIX)*vec3(p.x*9.6,(p.y-.062)*5.4,1.));
			float lower=face*(1.-smoothstep(.014,.025,p.y))*smoothstep(-.006,.005,p.y);
			float strength=.199*cheek_soft+.181*lower;
			oil*=1.-.31*cheek_soft-.28*cheek;
			bent=normalize(mix(bent,round_plane,strength));
			normal=normalize(mix(normal,round_plane,.61*strength));
			access=mix(access,.935,.53*strength);
		}
		oil=mix(oil*(1.-.61*lower_lid),.354,transition);
	}
	// Use the low-frequency component of the pore atlas for the variation
	// in pigment beneath the sheen. It follows the facial chart while the
	// eyelids, lips and tilak carry their own material response.
	float skin_zone=clear_skin*smoothstep(-.009,.022,p.y)*(1.-lip_film);
	float pigment_field=detail_tone.z+.34*detail.z;
	float fleck=smoothstep(.182,.32,-pigment_field);
	float grain_weight=skin_zone*(princess?.21:1.);
	paint+=grain_weight*(vec3(.065,.031,.018)*pigment_field-vec3(.049,.039,.024)*fleck);
	oil=clamp(oil+skin_zone*(.18*pigment_field-.075*fleck),.0,1.);
	if(archer!=0){
		// Warm the helix, nose and mouth separately from the cool plane
		// over the lower jaw. Preserve the white forehead markings.
		float beard_zone=front*(1.-smoothstep(.036,.071,p.y))*smoothstep(.012,.035,abs(p.x));
		float warmth=.84*nose+.43*ear+.47*cheek;
		vec2 mouth=(UV-vec2(.5,.405))/vec2(.052,.021);
		paint*=1.+vec3(-.034,.071,-.068)*(1.-smoothstep(.28,1.13,length(mouth)));
		paint*=1.+skin_zone*(vec3(.031,-.019,-.019)*warmth+vec3(-.046,-.022,.013)*beard_zone);
		paint*=1.+vec3(.076,-.044,-.016)*lips*clear_skin;
		// The eye socket turns into the bridge below the brow. Keep the
		// cheek diffusion from illuminating the lid crease itself.
		vec2 circle=vec2(abs(p.x)-corneal_centre.x,p.y-corneal_centre.y);
		vec2 edge=(circle+vec2(.0,.009))/vec2(.019,.007);
		float lower_rim=exp(-dot(edge,edge))*front;
		access=mix(access,max(access,.79),.37*lower_rim);
	}
	float fine = dot(normal-n,DAY_KEY);
	paint *= 1.+(.23*fine+(videha?.076:.104)*detail.z)*(1.-collar);
	if(!videha) {
		// Vary the colour and width of the chin and cheek sheen without
		// changing the eyebrows, tilak, lips or the registration at the ear.
		float beard=(1.-smoothstep(.006,.057,p.y))*smoothstep(.021,.052,abs(p.x));
		float jaw=beard*smoothstep(-.006,.016,p.y);
		paint*=1.+clear_skin*(vec3(.017,.024,.015)*cheek+vec3(-.073,-.031,.005)*jaw);
		oil*=1.-.17*maturity+.14*cheek;
		if(neck_tone.r>.0) {
			float match_tone=collar;
			paint=mix(paint,neck_tone*skin_filter,match_tone);
			normal=normalize(mix(normal,n,match_tone));
			oil=mix(oil,.354,match_tone);
		}
	}
	if(videha){
		// Broad reflected light above the courtyard floor softens the
		// shadow below the orbital rim, particularly in the evening.
		float socket=smoothstep(.048,.072,p.y)*(1.-smoothstep(.087,.108,p.y))*front;
		access=mix(access,max(.84,access),socket*.61);
	}
	float eyelid=smoothstep(.063,.08,p.y)*(1.-smoothstep(.082,.097,p.y))*cheek;
	float translucent=ear+.26*nose+.21*eyelid+.083*cheek;
	vec3 lit=dermis(paint,n,bent,normal,v,point,access,oil,translucent*(1.-collar),TIME,INV_VIEW_MATRIX[0].xyz);
	if (archer!=0 && UV.x>.0 && UV.y<.74) {
  // A high, warm side opening carries through each turn. The weaker
  // skylight under the opposite arcade brings out the lower eyelid.
  vec3 side=INV_VIEW_MATRIX[0].xyz;
  vec3 top=INV_VIEW_MATRIX[1].xyz;
  vec3 north=normalize(v*.914-side*.71+top*.61);
  vec3 wrap=normalize(v*.54+side*1.12+top*.30);
  vec3 edge=normalize(-v*.652+side*.931+top*.47);
  float a=smoothstep(.04,.97,dot(north,mix(n,bent,.22)));
  float b=smoothstep(-.45,.96,dot(wrap,bent));
  float rim=smoothstep(.05,.726,dot(edge,n));
  float back=pow(1.-sat(dot(n,v)),2.);
  vec3 soft=paint*vec3(.143,.134,.127)*a+vec3(.02,.031,.059)*b;
  float glint=pow(sat(dot(normal,normalize(v+north))),51.);
  vec3 lacquer=vec3(.164,.101,.073)*glint*(.18+.84*oil);
  vec3 amber=rim*(.61+.56*back)*vec3(.426,.213,.084);
  float side_face=smoothstep(.012,.083,p.z);
  float face_zone=smoothstep(-.021,.024,p.y);
  vec3 finish=lit*(.886+.157*a+.025*b)+soft*access+lacquer+amber;
  float tone=dot(finish,vec3(.263,.663,.074));
  finish=mix(vec3(tone),finish,.987);
  lit=mix(lit,finish,face_zone);
  float faint=smoothstep(.014,.052,p.y)*(1.-smoothstep(.091,.134,p.y));
  lit+=vec3(.028,.009,.004)*faint*side_face*clear_skin;
  if(!(lit.r>=.0) || (lit.r<.098 && p.y<.075 && abs(p.x)>.042))lit=textureLod(pigment,UV,2.).rgb*.671;
 }
 if(videha && !princess){
		float beauty=smoothstep(-.014,.023,p.y);
		lit+=paint*beauty*vec3(.094,.088,.081)*(.75+.25*sat(dot(n,v)));
		float gleam=pow(sat(dot(normal,normalize(v+vec3(-.27,.41,.63)))),32.);
		lit+=vec3(.138,.101,.083)*gleam*lip_film;
	}
    if (princess && UV.x>=0. && UV.y<.75) {
        vec3 Hp=head_position;
        vec3 right_axis=INV_VIEW_MATRIX[0].xyz;
        vec3 sky_axis=INV_VIEW_MATRIX[1].xyz;
        vec3 key=normalize(.976*v-(wedding_fire?.583:.476)*right_axis+(wedding_fire?.614:.536)*sky_axis);
        vec3 return_light=normalize(.822*v+right_axis*1.16+sky_axis*.261);
        vec3 fire=normalize(wick_at(point,TIME));
        vec3 edge=normalize(-v*.69+sky_axis*.75+right_axis*.91);
        vec3 gn=normalize(mix(mix(n,bent,.185),normal,.315));
        // Integrate light over the round plane below the orbit. The film
        // on the waterline and the actual lid margin keep their own normals.
        vec2 lower_plane=(vec2(abs(Hp.x),Hp.y)-vec2(.032,.080))/vec2(.021,.0094);
        float rounded=exp2(-dot(lower_plane*.77,lower_plane*.77))*smoothstep(.064,.089,Hp.z);
        rounded*=1.-smoothstep(.083,.091,Hp.y);
        vec3 orchard=normalize(mat3(MODEL_MATRIX)*vec3(Hp.x*13.1,.064,1.));
        gn=normalize(mix(gn,orchard,rounded*(wedding_fire?.885:.896)));
        float natural=1.-sat(dot(gn,v));
        float keycos=dot(gn,key);
        float skycos=dot(gn,return_light);
        float wrap=.491;
        float wrapped=sat((keycos+wrap)/(1.+wrap));
        float red_band=smoothstep(-wrap,.35,keycos)*(1.-smoothstep(.05,.71,keycos));
        float diffuse_return=sat((skycos+.27)/1.27);
        float thin_ear=sat(.68*ear+.17*nose+.205*cheek+.13*under_eye);
        float fringe=pow(natural,3.5)*wrapped;
        float open_light=clamp(access,.43,1.);
        float ao=mix(.879,1.,open_light);
        // Match the game shader's display-space pipeline, retaining the
        // distance lights from the original dermis on all costumes.
        vec3 warm=vec3(.972,.439,.172)*(wedding_fire?.076:.016)*sat(dot(gn,fire));
        vec3 key_tint=vec3(.81,.854,.864);
        vec3 bounce=vec3(.129,.122,.138)*diffuse_return;
        vec3 residual=vec3(.188,.179,.191);
        vec3 irradiance=residual+key_tint*wrapped+bounce+warm;
        vec3 trans=vec3(.82,.25,.11)*red_band*.28*(.23+thin_ear);
        vec3 fuzz=vec3(.942,.735,.56)*fringe*.123;
        vec3 raw=texture(pigment,UV).rgb;

        vec3 orbitDiffuse=textureLod(pigment,UV+vec2(.0,.0066),3.45).rgb;
        raw=mix(raw,orbitDiffuse,.386*rounded*smoothstep(.366,.678,raw.r));

        vec2 columella=(UV-vec2(.5,.364))/vec2(.0087,.0084);
        vec3 foundation=vec3(.663,.392,.264);
        raw=mix(raw,max(raw,foundation),.684*exp(-dot(columella,columella)));
        float illumination_zone=smoothstep(.023,.095,Hp.z)*smoothstep(-.007,.016,Hp.y);
        vec3 surface=mix(paint,raw,illumination_zone*.79);
        vec2 bindi=((UV-vec2(.5,.2373))/vec2(.0047,.0051));
        float vermilion=1.-smoothstep(.905,1.104+min(.62,fwidth(length(bindi))),length(bindi));
        surface=mix(surface,vec3(.671,.042,.051),vermilion);
        vec3 ss=surface*sqrt(max(vec3(.03),irradiance+trans))*(ao*.955);
        // A narrow scattering lobe across bridge and mouth softens small
        // pigment transitions. Skip the lashes, nostril and wet lip line.
        vec3 broader=textureLod(pigment,UV,3.31).rgb;
        float ala_zone=exp2(-dot((UV-vec2(.5,.341))*vec2(33.,39.),(UV-vec2(.5,.341))*vec2(33.,39.)));
        float deep_safe=smoothstep(.343,.513,raw.r);
        float clarity=smoothstep(.253,.302,UV.y)*(1.-smoothstep(.375,.407,UV.y));
        float spread=mix(.261,.55,ala_zone)*clarity*deep_safe;
        ss+=clamp(broader-raw,vec3(-.105),vec3(.131))*spread*vec3(.981,.857,.804);
        float melanin=smoothstep(.211,.49,surface.r)*smoothstep(.065,.171,surface.r-surface.b);
        float coat=clamp(.329+.387*bridge+.18*cheek+.128*oil+.12*detail_tone.z,.2,1.);
        float scatter=sita_ggx(gn,v,key,.493-.052*detail_tone.z);
        // The broad key leaves a soft ridge on the bridge. At noon
        // the smaller oil reflection is strongest over the cheeks.
        vec2 dorsal=vec2(Hp.x/.009,(Hp.y-.083)/.019);
        float nose_ridge=exp2(-dot(dorsal,dorsal));
        float local_rough=mix(.477,.409,sunset);
        float grease=sita_ggx(gn,v,key,local_rough-.048*detail.z+.061*nose_ridge);
        float shape=mix(.53,.931,coat);
        vec3 reflected=vec3(1.,.948,.923)*(scatter*shape*.68+grease*coat*.183)*(1.-.47*nose_ridge);
        float edge_lamp=pow(sat(dot(gn,edge)),2.45)*natural;
        ss+=(fuzz+reflected)*melanin*open_light*(1.-vermilion);
        ss+=vec3(.469,.329,.212)*edge_lamp;
        // A warm strip of light grazes the moving jaw in the ceremony.
        // Under the open sky it becomes a broader, cooler fill.
        float side_sheen=pow(sat(dot(gn,normalize(-.414*v+.899*right_axis+.294*sky_axis))),1.8);
        float hairline_shade=smoothstep(.047,.074,abs(Hp.x))*smoothstep(.069,.126,Hp.y);
        vec3 transmitted=mix(vec3(.143,.113,.091),vec3(.246,.115,.036),sunset);
        ss+=transmitted*side_sheen*melanin;
        ss*=vec3(1.)-vec3(.218,.221,.237)*hairline_shade;
        // In the morning scene a warm pool of sun reaches the far cheek,
        // balanced by blue skylight reflected from the shaded court.
        if(!wedding_fire) {
            vec3 sun=normalize(-.953*right_axis+.678*sky_axis-.081*v);
            float nl=sat((dot(gn,sun)+.31)/1.31);
            vec3 direct=vec3(.036,.028,.017)*nl*nl;
            vec3 fill=vec3(.531,.697,.981)*(.014+.043*natural)*sat(skycos+.25);
            float skyspec=pow(sat(dot(gn,normalize(v+sun))),18.)*(1.-.53*nose_ridge);
            ss*=mix(vec3(.969,.986,.991),vec3(1.006,1.004,.993),nl);
            ss+=(direct+fill+vec3(.023,.024,.025)*skyspec)*melanin*open_light*(1.-.56*nose_ridge);
        }
        // Fine colour variation in pores, lower eyelid, a softer blush toward
        // the cheek and the covered wet film above the lower lash line.
        vec2 location=vec2(abs(Hp.x),Hp.y);
        vec2 malar_offset=(location-vec2(.035,.071))/vec2(.017,.013);
        float highpoint=exp(-dot(malar_offset,malar_offset))*smoothstep(.065,.097,Hp.z);
        ss+=vec3(.017,.021,.023)*highpoint*pow(sat(dot(gn,v)),.71);
        ss+=vec3(.019,.016,.015)*(detail_tone.z+.19*detail.z)*(.62+.38*smoothstep(.023,.076,Hp.y))*melanin;
        vec2 lip_uv=(UV-vec2(.5,.405))/vec2(.057,.021);
        float cushion=1.-smoothstep(.627,1.083,length(lip_uv));
        ss*=1.-vec3(.016,.044,.05)*cushion;
        ss+=vec3(.087,.076,.062)*lip_film*(wedding_fire?1.:.675)*pow(sat(dot(gn,normalize(key+v))),19.);
        vec2 neck_roll=(location-vec2(.006,.004))/vec2(.032,.018);
        vec2 dimple=(location-vec2(.028,.041))/vec2(.006,.008);
        vec2 nose_wing=(location-vec2(.012,.057))/vec2(.007,.0035);
        float ala=exp(-dot(nose_wing,nose_wing));
        ss=mix(ss,max(ss,vec3(.334,.169,.12)),ala*.523);
        ss+=vec3(.057,.035,.022)*exp(-dot(dimple,dimple));
        vec2 soft_line=(location-vec2(.026,.041))/vec2(.006,.0065);
        float smile_fold=exp2(-dot(soft_line,soft_line))*smoothstep(.025,.061,Hp.z);
        ss=mix(ss,ss*vec3(.99,.981,.97)+vec3(.062,.052,.045)*(1.-ss),smile_fold);
        // Scatter light into the plane between the ala and upper lip.
        vec2 phil=(location-vec2(.005,.054))/vec2(.009,.0042);
        ss+=vec3(.052,.038,.03)*exp(-dot(phil,phil))*(wedding_fire?.812:.34);
        ss+=vec3(.013,.009,.006)*exp(-dot(neck_roll,neck_roll));
        vec2 mental_pad=(location-vec2(.0,.014))/vec2(.023,.011);
        ss+=vec3(.048,.067,.065)*exp(-dot(mental_pad,mental_pad))*smoothstep(.056,.088,Hp.z);
        vec2 forehead=(location-vec2(.018,.123))/vec2(.022,.008);
        ss+=vec3(.0,.035,.041)*exp(-dot(forehead,forehead))*(1.-vermilion)*melanin;
        vec2 under_nose=(location-vec2(.006,.06))/vec2(.008,.0042);
        ss+=vec3(.038,.034,.029)*exp(-dot(under_nose,under_nose));
        // A second, softer source grazes the near temple and cheek.
        float incidence=max(dot(gn,normalize(-right_axis*.773+sky_axis*.303-v*.24)),.0);
        vec3 bounce_edge=mix(vec3(.109,.123,.127),vec3(.193,.102,.048),sunset);
        ss+=bounce_edge*pow(incidence,1.68)*melanin*(1.-vermilion)*(1.-ear*.36);
        vec2 lip_offset=(location-vec2(.007,.03))/vec2(.015,.0064);
        float bottom_lip=exp(-dot(lip_offset,lip_offset))*smoothstep(.08,.102,Hp.z);
        ss*=1.-vec3(.055,.101,.091)*bottom_lip*(wedding_fire?.27:1.);
        float cheek_roll=exp(-dot((location-vec2(.041,.064))*vec2(62.,74.),(location-vec2(.041,.064))*vec2(62.,74.)));
        ss*=1.-vec3(.0,.035,.014)*cheek_roll;
        float submental=(1.-smoothstep(-.008,.005,Hp.y))*smoothstep(.029,.066,Hp.z);
        ss*=1.-.041*submental;
        // Cast shadow of the forehead pendant and the side chains.
        float temple_h=.144-.169*location.x-5.35*location.x*location.x;
        float seam=(location.y-temple_h)/.0042;
        vec2 charm=(location-vec2(.0,.1315))/vec2(.0109,.0117);
        float bindi_shadow=exp(-dot(charm,charm))*.227+.129*exp(-seam*seam);
        vec2 nath_plane=vec2((Hp.x-.01436)*1.096,Hp.y-.05377);
        float nath_distance=abs(length(nath_plane)-.00947);
        float nath_contact=exp2(-pow(nath_distance*631.,2.));
        nath_contact*=smoothstep(.087,.111,Hp.z)*(1.-smoothstep(.058,.064,Hp.y));
        bindi_shadow+=nath_contact*.134;
        float shade_veil=smoothstep(.116,.142,location.y)*.147;
        float jaw_side=smoothstep(.029,.064,location.x)*(1.-smoothstep(.054,.10,location.y));
        vec2 mouth_shade=(location-vec2(.003,.024))/vec2(.017,.0044);
        float contact=bindi_shadow*(wedding_fire?1.:.34)+shade_veil+(wedding_fire?.064:.029)*jaw_side+.029*exp(-dot(mouth_shade,mouth_shade));
        ss*=1.-contact*vec3(.898,1.02,1.075);
        vec2 bridge_glow=(location-vec2(.0,.083))/vec2(.0047,.017);
        ss+=vec3(.015,.023,.026)*exp(-dot(bridge_glow,bridge_glow))*(wedding_fire?1.:.34);
        vec2 nose_tip=(location-vec2(.002,.0652))/vec2(.0046,.0038);
        ss+=vec3(.04,.049,.054)*exp(-dot(nose_tip,nose_tip))*(wedding_fire?1.:.664);
        vec2 alar=(location-vec2(.003,.051))/vec2(.007,.0042);
        ss+=vec3(.084,.055,.032)*exp(-dot(alar,alar))*(wedding_fire?.903:.479);
        vec2 brow_hairs=(location-vec2(.031,.113))/vec2(.016,.006);
        vec2 arc_mouth=(location-vec2(.021,.035))/vec2(.009,.003);
        float lip_edge=exp(-dot(arc_mouth,arc_mouth));
        // Restore the warmer roll above the seam without lifting the mouth interior.
        float cu=abs(UV.x-.5);
        float bow_edge=.385+.010*smoothstep(.016,.042,cu);
        float vermilion_lip=smoothstep(bow_edge-.002,bow_edge+.004,UV.y)*(1.-smoothstep(.398,.404,UV.y))*(1.-smoothstep(.035,.046,cu));
        ss+=vec3(.022,.016,.013)*vermilion_lip;
        ss+=vec3(.029,.021,.016)*lip_edge;
        float brow_shine=(1.-smoothstep(.054,.4,surface.r))*exp(-dot(brow_hairs,brow_hairs));
        ss+=vec3(.044,.027,.019)*brow_shine;
        // Reflected cheek colour softens the trough below the lower lid.
        // Keep the actual rim and individual brow fibres in place.
        vec2 orbit=(location-vec2(.03,.0858))/vec2(.018,.00366);
        float gentle=exp2(-dot(orbit,orbit))*smoothstep(.068,.091,Hp.z);
        ss+=vec3(.025,.021,.019)*gentle*(wedding_fire?.89:.32);
        float temple_taper=smoothstep(.033,.053,location.x);
        ss+=vec3(.042,.03,.017)*brow_shine*temple_taper;
        vec2 commissure=(location-vec2(.028,.039))/vec2(.0058,.0079);
        float crease=exp(-dot(commissure,commissure));
        ss+=vec3(.044,.031,.021)*crease*(1.-smoothstep(.64,.89,ss.r));
        // The pigment of the outer lid stretches above the lashes on
        // closure. Give it its own soft metallic fold, following the globe.
        float width_along=(location.x-.030)/.016;
        float fold_height=(location.y-.093-.0016*width_along-abs(width_along)*.0015);
        float swept=smoothstep(.010,.018,location.x)*(1.-smoothstep(.042,.051,location.x))*smoothstep(.069,.094,Hp.z);
        float cover=smoothstep(-.0007,.0019,fold_height)*(1.-smoothstep(.0074,.0116,fold_height))*swept;
        float curved=exp2(-1.42*width_along*width_along);
        float light_lid=exp2(-pow(abs(fold_height-.0044)*302.,2.))*curved;
        vec3 shimmer=mix(vec3(.299,.134,.092),vec3(.766,.445,.278),.273+.684*light_lid);
        shimmer+=vec3(.052,.036,.023)*detail_tone.z;
        // A warm lid just above the lash roots stops bright points showing
        // between fibres as the moving eyelid rolls over the eye.
        float lash_span=(cu-.068)/.020;
        float lash_arc=.2692+.004*lash_span*lash_span;
        float kohl_width=smoothstep(.044,.055,cu)*(1.-smoothstep(.079,.087,cu))*(1.-close_lid);
        float kohl=exp2(-pow(abs(UV.y-lash_arc)*385.,2.))*kohl_width;
        ss=mix(ss,vec3(.407,.221,.149),kohl*.46);
        float lid_roll=exp2(-pow(abs(UV.y-lash_arc+.0054)*306.,2.))*kohl_width;
        ss+=vec3(.076,.041,.029)*lid_roll;
        vec2 brow_bridge=(location-vec2(.008,.107))/vec2(.006,.008);
        ss+=vec3(.086,.063,.048)*exp(-dot(brow_bridge,brow_bridge));
        ss=mix(ss,shimmer,cover*smoothstep(.34,.939,close_lid)*.954);
        // A subtle reflected accent below the lower tear film.
        vec2 tear_distance=vec2(width_along,(location.y-.089-.00226*width_along*width_along-.00121*width_along)*917.);
        ss+=vec3(.045,.032,.023)*exp(-dot(tear_distance,tear_distance))*swept*(1.-close_lid);
        // Compress bright diffuse ridges against the actual tone of the
        // surrounding skin. Keep the reflected colour in the cheeks.
        vec2 sulcus=(location-vec2(.032,.044))/vec2(.0053,.0089);
        float crease_fill=exp(-dot(sulcus,sulcus))*smoothstep(.062,.079,Hp.z);
        ss+=vec3(.036,.026,.02)*crease_fill*(1.-smoothstep(.548,.812,ss.r));
        vec2 contour=(location-vec2(.044,.054))/vec2(.013,.016);
        float shade=exp(-dot(contour,contour));
        ss*=1.-vec3(.029,.039,.024)*shade;
        vec2 cheek_line=(location-vec2(.034,.079))/vec2(.018,.005);
        float translucence=exp2(-dot(cheek_line,cheek_line));
        ss=mix(ss,ss*vec3(.986,.968,.974),translucence);
        float value=dot(ss,vec3(.38,.48,.14));
        float excess=max(.0,value-.598);
        float shoulder=excess-excess/(1.+excess*(wedding_fire?.97:1.86));
        ss-=vec3(1.132,.971,.946)*shoulder;
        ss*=mix(vec3(.99,.959,.982),vec3(.988,.971,.993),sunset);
        // UV anchor keeps the little smile crease attached to the skin.
        float around_corner=(UV.y-.398)*40.;
        float fold_arc=.054-.009*around_corner*around_corner;
        float fold_mid=exp2(-pow(abs(cu-fold_arc)*376.,2.));
        float fold_relief=fold_mid*smoothstep(.371,.385,UV.y)*(1.-smoothstep(.396,.409,UV.y));
        ss+=vec3(.058,.045,.034)*fold_relief;
        // Scatter warm light into the trough below the lower lid.
        vec2 eye_bag=(location-vec2(.028,.0829))/vec2(.0174,.0044);
        float eye_ridge=exp2(-dot(eye_bag,eye_bag))*smoothstep(.075,.091,Hp.z);
        ss+=vec3(.041,.039,.033)*eye_ridge*(wedding_fire?.83:.278);
        // Short hairs leave a penumbra that follows the face, even when
        // a fine wisp is thinner than a projected pixel.
        float side_edge=length(vec2(location.x,Hp.z-.018));
        float roots=smoothstep(.048,.061,location.x)*smoothstep(.071,.096,location.y);
        float taper=smoothstep(.065,.086,side_edge);
        ss*=vec3(1.)-vec3(.212,.309,.355)*roots*taper;
        // Contact at the stud and a penumbra on the wing below the gold wire.
        vec3 piercing=(Hp-vec3(.01194,.06378,.11468))/vec3(.00146,.00135,.0026);
        float seat=exp2(-dot(piercing,piercing));
        vec2 arc_mid=vec2(Hp.x-.0124,Hp.y-.0554);
        float hoop_dist=abs(length(arc_mid)-.0079);
        float nath=exp2(-pow(hoop_dist*883.,2.))*smoothstep(.101,.113,Hp.z);
        nath*=smoothstep(.009,.013,Hp.x)*(1.-smoothstep(.017,.022,Hp.x));
        ss*=1.-vec3(.334,.459,.522)*seat-vec3(.114,.142,.163)*nath;
        // A broad source out of the frame puts a soft glint across the
        // lower lip. Near the nose the return is warmer and less polished.
        vec2 lip_sheen=(location-vec2(.007,.0302))/vec2(.0117,.0041);
        float gloss=exp2(-dot(lip_sheen,lip_sheen))*smoothstep(.092,.101,Hp.z);
        float incidence_mouth=pow(sat(dot(gn,normalize(v+key))),10.);
        ss+=vec3(.063,.049,.041)*gloss*(.44+.56*incidence_mouth)*(1.+detail.z);
        vec2 nasal_patch=vec2(cu/.0097,(UV.y-.362)/.0074);
        float soft_center=exp2(-dot(nasal_patch,nasal_patch));
        ss+=vec3(.153,.119,.091)*soft_center;
        // At grazing angles, light picks up on the moist inner lash edge.
        vec2 shadow_arch=(location-vec2(.032,.088))/vec2(.016,.0047);
        ss+=vec3(.043,.041,.037)*exp(-dot(shadow_arch,shadow_arch))*(1.-close_lid)*(wedding_fire?.417:.379);
        vec2 sac=(location-vec2(.031,.087))/vec2(.0138,.0026);
        float roll_under=exp(-dot(sac,sac));
        ss+=vec3(.019,.016,.015)*roll_under*smoothstep(.078,.09,Hp.z)*(wedding_fire?.832:.443);
        vec2 arc_of_brow=(location-vec2(.024,.101))/vec2(.019,.006);
        float lidsheen=exp2(-dot(arc_of_brow,arc_of_brow));
        ss+=vec3(.069,.043,.023)*lidsheen*melanin;
        vec2 inner_eye=(location-vec2(.016,.094))/vec2(.005,.0046);
        ss+=vec3(.086,.049,.029)*exp2(-dot(inner_eye,inner_eye));
        // The returning sky is reflected by the cheekbone, with a
        // finer crescent over the upper nose and a soft satin lip.
        vec2 soft_cheek=(location-vec2(.041,.071))/vec2(.015,.012);
        // Fill the turn from the cheekbone to the jaw with softer light
        // from the pale courtyard paving. Preserve the crease at the lip.
        vec2 cheek_side=(location-vec2(.049,.054))/vec2(.016,.023);
        float bounce_face=exp2(-dot(cheek_side,cheek_side))*melanin;
        float reflected_terrace=smoothstep(.043,.09,Hp.z)*(.68+.32*sat(dot(v,gn)));
        ss+=vec3(.118,.081,.067)*reflected_terrace*bounce_face*(wedding_fire?.24:1.);
        vec2 midface=(location-vec2(.014,.049))/vec2(.016,.0091);
        ss*=1.-vec3(.091,.127,.119)*exp2(-dot(midface,midface))*melanin*(wedding_fire?.19:1.);
        float under_lid=exp2(-dot(lower_plane,lower_plane))*smoothstep(.08,.092,Hp.z);
        ss*=1.-vec3(.034,.047,.049)*under_lid*(wedding_fire?.21:1.);
        float away=pow(sat(dot(v,gn)),.362);
        float lustre=pow(sat(dot(normalize(key+v),gn)),13.6);
        ss+=vec3(.033,.029,.023)*exp2(-dot(soft_cheek,soft_cheek))*away*(.36+.69*lustre);
        vec2 wet_accent=(location-vec2(.003,.0311))/vec2(.008,.003);
        float wetlip=exp2(-dot(wet_accent,wet_accent));
        ss+=vec3(.026,.019,.016)*wetlip*smoothstep(.094,.106,Hp.z)*(.79+.662*detail.z);
        vec2 mouth_body=(location-vec2(.01,.035))/vec2(.009,.0048);
        ss+=vec3(.023,.011,.008)*exp2(-dot(mouth_body,mouth_body));
        vec2 lower_line=(location-vec2(.018,.032))/vec2(.006,.004);
        ss*=1.-vec3(.047,.076,.07)*exp(-dot(lower_line,lower_line));
        vec2 arch_glint=(location-vec2(.039,.107))/vec2(.014,.0029);
        ss+=vec3(.073,.053,.043)*exp(-dot(arch_glint,arch_glint))*melanin;
        float cheeks_line=smoothstep(-.019,.029,Hp.y);
        float strength=cheeks_line*(.594+.362*smoothstep(.03,.081,Hp.z));

        // A broad, cool key under open sky and a fine reflected edge from silk.
        // Weight by changing surface normals, leaving the iris and jewellery clear.
        float iris_safe=smoothstep(.235,.571,raw.r);
        float fold_light=exp2(-dot(lower_plane,lower_plane)*.49)*iris_safe;
        float day25=wedding_fire?0.:1.;
        float foot=clamp(1.-dot(gn,v),.0,1.);
        float turning=smoothstep(-.40,.54,dot(gn,normalize(v*.53-right_axis*.69+sky_axis*.47)));
        float lamp25=pow(sat(dot(gn,normalize(v*(-.63)+right_axis*.84+sky_axis*.47))),1.7);
        vec3 cool25=mix(vec3(.837,.816,.862),vec3(.761,.716,.821),day25);
        vec3 silk25=mix(vec3(1.022,1.016,1.025),vec3(1.073,1.027,.984),day25);
        vec3 lit25=ss*mix(cool25,silk25,turning);
        lit25+=vec3(.029,.021,.014)*fold_light;
        lit25+=vec3(.102,.082,.065)*pow(sat(dot(gn,normalize(v*.09-right_axis*.98+sky_axis*.49))),2.);
        lit25+=mix(vec3(.68,.402,.21),vec3(.743,.473,.234),day25)*lamp25;
        float temple25=exp2(-dot((location-vec2(.052,.083))*vec2(64.,37.),(location-vec2(.052,.083))*vec2(64.,37.)));
        lit25+=vec3(.022,.009,.006)*temple25;
        vec2 silk_blush=(location-vec2(.042,.067))/vec2(.021,.015);
        float cheek25=exp2(-dot(silk_blush,silk_blush));
        lit25+=vec3(.036,.009,.015)*cheek25;
        vec2 lip25=(UV-vec2(.5,.405))/vec2(.052,.020);
        float rouge25=1.-smoothstep(.57,1.06,length(lip25));
        lit25=lit25*mix(vec3(1.),vec3(1.04,.965,.972),rouge25);
        vec2 line25=(location-vec2(.009,.0295))/vec2(.007,.00195);
        lit25+=vec3(.037,.024,.017)*exp2(-dot(line25,line25));

        float wash=smoothstep(.503,.98,dot(gn,normalize(v*.73+right_axis*.228+sky_axis*.526)));
        float bounce25=smoothstep(.0,.88,dot(gn,-sky_axis));
        lit25+=vec3(.022,.014,.011)*wash;
        lit25+=vec3(.028,.018,.013)*bounce25;
        lit25*=1.-vec3(.085,.12,.17)*pow(foot,1.43);

        ss=mix(ss,lit25,iris_safe*(1.-vermilion)*smoothstep(.035,.091,Hp.z));


        // A secondary skin pigment chart. Coordinates are fitted to the neutral
        // head before animation. The sockets, wet line, mouth interior, nath,
        // hair, ears, kohl and forehead jewellery retain separate materials.
        vec3 mm=anatomy*1000.;
        float ax25=abs(mm.x);
        vec2 mirror25=vec2(ax25,mm.y);
        vec2 sp25=vec2(3.65*ax25,856.-3.65*mm.y);
        float top25=form(mirror25,vec2(24.,36.),vec2(12.,10.));
        sp25+=vec2(1.01,-11.738+.51*sign(mm.x))*top25;
        float side25=sign(mm.x);
        vec2 base25=vec2(800.,0.)+vec2(side25*sp25.x,sp25.y);
        vec3 local25=texture(portrait_skin,base25/1600.).rgb;
        vec3 clear25=texture(portrait_skin,vec2(800.-sp25.x,sp25.y)/1600.).rgb;
        float avoid_ring=smoothstep(37.,43.,mm.y)*(1.-smoothstep(67.,74.,mm.y))*(1.-smoothstep(37.,45.,ax25));
        local25=mix(local25,clear25,avoid_ring);
        float lowerEye25=89.+max(0.,ax25-34.)*.47+max(0.,25.-ax25)*.19;
        float upperEye25=101.9-.021*(ax25-31.)*(ax25-31.);
        float aperture25=smoothstep(7.,13.,ax25)*(1.-smoothstep(46.,55.,ax25))*smoothstep(lowerEye25-5.,lowerEye25,mm.y)*(1.-smoothstep(upperEye25,upperEye25+5.4,mm.y));
        float radius25=length(vec2(ax25,(mm.y-68.)*.31));
        float valid25=(1.-smoothstep(48.,62.,radius25))*smoothstep(58.,92.,mm.z)*smoothstep(-3.,11.,mm.y)*(1.-smoothstep(125.,143.,mm.y));
        valid25*=(1.-aperture25)*(1.-smoothstep(109.,114.,mm.y)*(1.-smoothstep(3.2,7.,ax25)));
        float browArea25=smoothstep(100.,107.,mm.y)*(1.-smoothstep(118.,124.,mm.y))*smoothstep(4.,11.,ax25);
        valid25*=1.-browArea25*.431;
        // Retain light over the turning cheek and let the reflected courtyard
        // colour reach the far side of the face. Keep real-time shadow contacts.
        vec3 sky25=normalize(.78*v+sky_axis*.445-right_axis*.75);
        float earth25=smoothstep(-.55,.906,dot(gn,sky25));
        float lamp26=pow(sat(dot(gn,normalize(-.56*v+sky_axis*.416+right_axis*.88))),1.81);
        float fan25=.457*pow(sat(dot(gn,normalize(sky25+v))),24.);
        vec3 fresh25=local25*mix(vec3(.769,.713,.744),vec3(.903,.906,.947),earth25);
        fresh25+=vec3(.03,.022,.026)*(1.-earth25);
        fresh25+=vec3(.016,.014,.012)*fan25;
        fresh25+=vec3(.78,.473,.221)*lamp26;
        fresh25*=1.-vec3(.108,.14,.178)*foot*foot;
        fresh25*=mix(.932,1.,open_light);
        fresh25+=vec3(.038,.03,.025)*(detail_tone.z+.387*detail.z);
        float eyeDiff25=smoothstep(.314,.62,raw.r);
        vec2 plum25=vec2(ax25/29.,(mm.y-34.4)/9.6);
        float lipMask25=1.-smoothstep(.74,1.16,length(plum25));
        float division25=abs(mm.y-34.45-1.72*pow(ax25/25.,2.));
        float gap25=(1.-smoothstep(1.22,2.35,division25))*lipMask25;
        valid25*=1.-.94*gap25;
        float cornerOccl=(1.-smoothstep(1.8,4.12,division25))*smoothstep(12.,23.,ax25)*(1.-smoothstep(24.,32.,ax25));
        valid25*=1.-.73*cornerOccl;
        fresh25*=mix(vec3(1.),vec3(1.007,.962,.938),lipMask25);
        float philtrum21=form(mirror25,vec2(.5,44.1),vec2(10.2,4.6));
        float natural21=mix(.71,.92,eyeDiff25);
        ss=mix(ss,fresh25,valid25*(1.-vermilion)*mix(natural21,.951,philtrum21));

        vec2 lipBottom25=(vec2(ax25,mm.y)-vec2(3.,23.3))/vec2(14.9,3.65);
        float underLip25=exp(-dot(lipBottom25,lipBottom25));
        ss+=vec3(.06,.037,.033)*underLip25;
        // Let the lip pigment thin out toward the corners and return
        // warm diffuse light through the small fold above each corner.
        vec2 crease25=(mirror25-vec2(30.,41.1))/vec2(5.1,5.84);
        float glance25=exp2(-dot(crease25,crease25))*smoothstep(64.,86.,mm.z);
        ss=mix(ss,ss*.679+vec3(.273,.179,.132),glance25);
        vec2 balm25=(mirror25-vec2(6.1,29.7))/vec2(9.5,1.95);
        ss+=vec3(.044,.032,.028)*exp2(-dot(balm25,balm25))*(.78+.48*detail_tone.z);
        vec2 trough25=(vec2(ax25,mm.y)-vec2(31.,87.3))/vec2(16.,4.8);
        float sunken25=exp(-dot(trough25,trough25))*(1.-close_lid);
        ss+=vec3(.052,.044,.038)*sunken25;
        // Dark return at the lower lash roots and the warm tear duct.
        float water16=89.15+.007*(ax25-30.)*(ax25-30.)+.117*max(0.,26.-ax25);
        float fold16=exp2(-pow(abs(mm.y-water16)*.679,2.))*smoothstep(12.,17.,ax25)*(1.-smoothstep(42.,48.,ax25));
        ss*=1.-vec3(.135,.161,.177)*fold16;
        vec2 upper16=(mirror25-vec2(29.,103.6))/vec2(18.,4.94);
        ss+=vec3(.037,.025,.019)*exp2(-dot(upper16,upper16));
        float lower26=form(mirror25,vec2(39.,84.),vec2(14.,4.7))*smoothstep(65.,87.,mm.z);
        ss+=vec3(.018,.017,.015)*lower26;
        float ear18=smoothstep(56.,66.,ax25)*(1.-smoothstep(36.,53.,mm.z))*(1.-smoothstep(66.,94.,mm.y));
        ss=mix(ss,vec3(.704,.395,.261)*(.851+.295*sat(dot(gn,v))),ear18*.381);
        // Reflected red silk and sun on the malar eminence.
        float high18=form(mirror25,vec2(39.,72.),vec2(19.4,13.4))*smoothstep(60.,87.,mm.z);
        ss+=vec3(.024,-.002,-.005)*high18;
        float highBeam=.64*pow(sat(dot(gn,normalize(v-.375*right_axis+.385*sky_axis))),23.);
        ss+=vec3(.035,.028,.024)*high18*highBeam;
        float aura18=form(mirror25,vec2(46.,48.),vec2(13.,24.))*smoothstep(45.,73.,mm.z);
        ss+=vec3(.019,.003,-.003)*aura18;
        float sunEdge25=pow(sat(dot(gn,normalize(-.46*v-.91*right_axis+.56*sky_axis))),1.35);
        ss+=vec3(.539,.305,.154)*sunEdge25*foot*smoothstep(.003,.041,Hp.y);
        float crease5=form(mirror25,vec2(29.,43.),vec2(7.8,8.3))*(1.-lacquer5)*smoothstep(62.,89.,mm.z);
        vec3 diffuse5=mix(vec3(.804,.535,.404),vec3(.677,.405,.327),smoothstep(.04,.78,foot));
        ss=mix(ss,diffuse5*vec3(1.,1.,1.055),crease5*.669);
        float front5=smoothstep(46.,83.,mm.z);
        float cheek5=form(mirror25,vec2(45.,62.8),vec2(23.,14.7))*front5;
        ss=mix(ss,ss*vec3(1.013,.964,.969)+vec3(.007,.0,.006),cheek5);
        float paint5=smoothstep(.13,.32,ss.r-ss.g)*.38+.62;
        ss=mix(ss,ss*vec3(1.034,.772,.800)+vec3(.021,.006,.014),lacquer5*front5);
        float kohl5=form(mirror25,vec2(37.,103.),vec2(20.,6.5))*front5;
        ss*=vec3(1.)-kohl5*vec3(.087,.151,.136);
        ss+=vec3(.017,.015,.014)*front5;
        float form5=form(mirror25,vec2(14.,59.),vec2(59.,82.))*front5;
        float rim5=pow(sat(dot(gn,normalize(-right_axis*.925+sky_axis*.33+v*.009))),2.4);
        ss+=vec3(.111,.075,.034)*rim5*form5;
        float soft5=front5*form(mirror25,vec2(37.,70.),vec2(26.,16.));
        ss=mix(ss,ss*vec3(1.,.97,1.008),soft5);
        ss+=vec3(.065,.055,.051)*exp(-dot(balm25,balm25)*1.6)*lacquer5;
        ss*=vec3(1.,.981,.98);
        // Delicate grazing return under the veil, with a warmer point
        // on the lower lip. Keep the centre of the face diffuse.
        float glancing=pow(1.-sat(dot(gn,v)),3.2);
        float w_light=smoothstep(-.24,.818,dot(gn,normalize(-v*.38+.58*sky_axis+right_axis)));
        float plane28=smoothstep(.012,.069,Hp.z)*smoothstep(-.008,.058,Hp.y);
        ss+=glancing*mix(vec3(.048,.066,.104),vec3(.302,.164,.063),w_light)*plane28;
        float soft28=smoothstep(-.48,1.,dot(gn,normalize(.71*v+.391*sky_axis-.588*right_axis)));
        ss*=1.+(.127*(soft28-.724))*plane28;
        float lip28=form(mirror25,vec2(4.5,30.2),vec2(7.94,1.716));
        ss+=vec3(.116,.077,.057)*lip28*front5;
        ss+=vec3(.087,.074,.061)*pow(sat(dot(normal,normalize(v*.953+.276*sky_axis-.236*right_axis))),67.)*plane28;
        float circle28=dot(ss,vec3(.24,.67,.09));
        ss=mix(vec3(circle28),ss,1.064);
        float collar28=smoothstep(.005,.047,Hp.y);
        ss+=vec3(.043,.033,.025)*max(.0,dot(gn,normalize(v*.18+sky_axis*.72-right_axis*.55)))*collar28;
        // The veil shades the temples. Warm light from the floor reaches
        // the chin and the moist inner rim, with one soft highlight per cheek.
        float cover28=form(mirror25,vec2(45.,110.),vec2(23.,24.))*front5;
        float eyelid28=form(mirror25,vec2(37.,99.),vec2(18.,9.1))*front5;
        float arch28=form(mirror25,vec2(32.,106.),vec2(22.,4.4))*front5;
        float bridge28=form(mirror25,vec2(3.,70.),vec2(6.,15.))*front5;
        float cheek28=form(mirror25,vec2(36.,72.),vec2(23.,12.))*front5;
        float jaw28=form(mirror25,vec2(36.,27.),vec2(26.,24.))*front5;
        float lift28=form(mirror25,vec2(17.,52.),vec2(15.,17.))*front5;
        ss*=1.-vec3(.054,.061,.073)*cover28-vec3(.043,.078,.091)*jaw28;
        ss+=vec3(.049,.039,.027)*arch28+vec3(.011,.004,.012)*eyelid28;
        ss+=vec3(.022,.018,.009)*bridge28+vec3(.022,.018,.008)*lift28;
        ss*=vec3(1.)-lacquer5*vec3(.012,.027,.015);
        float sheer=pow(sat(dot(gn,normalize(v+.54*sky_axis-.408*right_axis))),13.);
        ss+=vec3(.045,.036,.036)*cheek28*sheer;
        float shadow28=smoothstep(.0,.83,dot(gn,normalize(v*.625+right_axis*.658-sky_axis*.36)));
        ss*=1.-.094*shadow28*plane28;
        float temple28=pow(sat(dot(gn,normalize(v*.71-right_axis*.923+sky_axis*.319))),2.);
        ss+=vec3(.092,.06,.038)*plane28*temple28*sat((mm.z-61.)/53.);
        float feather28=pow(1.-sat(dot(gn,v)),1.857);
        vec3 kicker28=normalize(right_axis*.879+sky_axis*.46-v*.52);
        vec3 rim28=vec3(.882,.473,.206)*feather28*pow(sat(dot(gn,kicker28)),1.531);
        ss+=rim28*plane28;
        float cheekPore=form(mirror25,vec2(32.,66.),vec2(32.,21.))*front5;
        ss+=vec3(.051,.044,.041)*cheekPore*(detail_tone.z+.478*detail_tone.y);
        ss*=1.-.051*form(mirror25,vec2(53.,54.),vec2(19.,32.))*front5;
        // Open court at the left, warm bounce at the right. Preserve the
        // diffuse skin and keep the reflected highlights on the high planes.
        vec3 court_key32=normalize(.36*v-.91*right_axis+.44*sky_axis);
        float wrapped32=smoothstep(-.48,.79,dot(gn,court_key32));
        float face_window32=front5*smoothstep(-6.,40.,mm.y);
        float frame_l32=1.-smoothstep(38.,71.,ax25);
        vec3 reflectance32=mix(vec3(.656,.625,.696),vec3(1.097,1.061,1.016),wrapped32);
        vec3 volume32=ss*reflectance32;
        float socket32=form(mirror25,vec2(31.,96.),vec2(21.,10.));
        float glabella32=form(mirror25,vec2(13.,81.),vec2(6.8,21.));
        float trough32=form(mirror25,vec2(29.,84.2),vec2(14.8,3.6));
        float mouth32=form(mirror25,vec2(7.,34.),vec2(20.,9.));
        float brow_shadow32=smoothstep(105.,148.,mm.y);
        volume32*=1.-.12*socket32-.109*glabella32-.088*trough32-.159*brow_shadow32;
        float shine32=pow(sat(dot(normal,normalize(.87*v+court_key32))),41.);
        volume32+=vec3(.11,.089,.072)*shine32*(.73+.41*frame_l32);
        float pores_window32=texture(pores,Hp.xy*5.5+vec2(.283,.12)).r-.49;
        volume32+=vec3(.133,.119,.098)*(pores_window32+.71*detail_tone.z+.31*detail.z);
        volume32*=1.-.052*mouth32;
        volume32+=vec3(-.008,.053,.027)*mouth32;
        volume32*=1.-.17*form(mirror25,vec2(9.,22.8),vec2(16.,4.8));
        volume32+=vec3(.038,.031,.028)*pow(sat(dot(normal,normalize(v+.26*sky_axis-.19*right_axis))),71.);
        ss=mix(ss,volume32,face_window32*.57);
        ss*=1.-.089*form(mirror25,vec2(12.4,58.9),vec2(5.8,4.1))*front5;
        ss+=vec3(.038,.026,.021)*form(mirror25,vec2(.0,65.),vec2(4.6,2.8))*front5;
        lit=mix(lit,ss,strength);
        vec3 throat=videha_throat(point,n,v,normalize(v-.656*right_axis+.554*sky_axis),normalize(v+1.34*right_axis+.164*sky_axis));
        float neck_blend=1.-smoothstep(-.017,.016,Hp.y);
        float chin_slope=1.-smoothstep(.049,.083,Hp.z);
        float under29=1.-smoothstep(.005,.034,Hp.y);
        float slope29=under29*(1.-smoothstep(.058,.077,Hp.z));
        float neck30=max(slope29,neck_blend*chin_slope);
        // Wrap the warm bounce across the mobile underside of the jaw.
        float cone = smoothstep(.045,.091,Hp.z);
        float underside = (1.-smoothstep(-.007,.021,Hp.y-.015*smoothstep(.018,.059,abs(Hp.x))));
        neck30=max(neck30,underside*(1.-.594*cone));
        float subdark = max(.0,-dot(gn,sky_axis));
        lit *= 1.-(.16+.23*subdark)*underside*cone;
        vec3 warm_return=vec3(.674,.389,.252);
        lit = mix(lit,warm_return,.084*underside);
        lit += vec3(.031,.028,.024)*front5*form(mirror25,vec2(31.,83.),vec2(18.,8.));
        float blush37 = form(mirror25,vec2(34.,58.),vec2(27.,21.))*front5;
        float curve37 = form(mirror25,vec2(22.,39.),vec2(12.,13.))*front5;
        float matte37 = form(mirror25,vec2(5.,33.),vec2(21.,9.))*front5;
        lit += vec3(.032,-.002,.006)*blush37+vec3(.034,.017,.011)*curve37;
        lit+=vec3(.022,.014,.006)*matte37;
        lit+=vec3(.042,.033,.021)*form(mirror25,vec2(3.,54.),vec2(8.,5.))*front5;
        lit+=vec3(.035,.032,.023)*form(mirror25,vec2(25.,108.),vec2(20.,9.))*front5;
        float shadow30=1.-smoothstep(-.018,.012,Hp.y);
        // Satin return on the lower lip, oil on the cheek and a
        // fine skin grain that stays on the actor as her head turns.
        vec2 lower40=(UV-vec2(.5,.414))/vec2(.031,.0067);
        float mouth40=exp(-dot(lower40,lower40))*front5;
        vec2 texel40=UV*8.114+vec2(.11,.07);
        vec3 flesh40=texture(pores,texel40).rgb-.5;
        float shimmer40=pow(sat(dot(normal,normalize(v+sky_axis*.322-right_axis*.194))),16.);
        float scatter40=pow(sat(dot(normal,normalize(v+sky_axis*.41-right_axis*.57))),12.);
        float satin40=1.-smoothstep(.0,.97,abs(sin(mm.x*1.53+.114*mm.y)));
        lit+=mouth40*vec3(.136,.097,.074)*(.54+.46*satin40)*(.37+.63*shimmer40);
        float pad40=form(mirror25,vec2(31.,68.),vec2(15.,13.))*front5;
        float chin40=form(mirror25,vec2(.0,11.),vec2(12.,8.))*front5;
        lit+=vec3(.059,.045,.036)*scatter40*(pad40+.283*chin40);
        lit+=vec3(.062,.053,.047)*(flesh40.z+.391*flesh40.y)*smoothstep(28.,63.,mm.z)*smoothstep(11.,31.,mm.y);
        lit=mix(lit,throat,neck30);
    }
    if (UV.x<-.9) {
		// A narrow patch of reflected light from the lip on the incisal edge.
		// The gum and the unlit back of the arch stay in the mouth's shadow.
		vec3 primary = normalize(mix(DAY_KEY,normalize(wick_at(point,TIME)),sunset));
		float glass = pow(sat(dot(n,normalize(v+primary))),31.);
		vec3 ivory = mix(vec3(.67,.595,.53),vec3(.726,.534,.386),sunset);
		vec3 enamel = mix(vec3(.129,.061,.053),ivory,pow(sat(UV.y),.665));
		enamel *= .692 + .216*sat(dot(n,primary))+.18*sat(dot(n,v));
		if(princess){
			// Warm diffuse light from the lower lip, brightest across
			// the incisal edge and fading back into the sides of the arch.
			float edge=smoothstep(.043,.637,UV.y);
			float mid=1.-smoothstep(.007,.024,abs(head_position.x));
			float upper=smoothstep(-1.402,-1.325,UV.x);
			vec3 ivory_light=mix(vec3(.262,.119,.09),vec3(.935,.881,.807),sqrt(edge));
			float soft_light=.621+.212*sat(dot(n,v))+.167*sat(dot(n,primary));
			enamel=mix(enamel,ivory_light*soft_light,(.16+.43*upper)*mid);
            float glint=exp(-pow(abs(UV.y-.854)*7.77,2.));
            enamel*=.573+.167*smoothstep(.37,.799,UV.y)+.107*mid;
            enamel+=vec3(.069,.057,.042)*glint*mid*pow(sat(dot(n,v)),6.);
		}
		lit = UV.x< -1.72 ? vec3(.138,.052,.043) : enamel + .119*glass*UV.y;
	} else if (princess && UV.x<-.65) {
		// The pin shares skin morphs while the gold and pearl reflect
		// the court and fire in the same space as her other ornaments.
		vec3 ray=reflect(-v,n);
		vec3 key=normalize(mix(DAY_KEY,normalize(wick_at(point,TIME)),sunset));
		vec3 env=nearby_light(ray);
		float flash=pow(sat(dot(ray,key)),36.);
		float wrap=sat(.54+.46*dot(n,key));
		vec3 gilt=vec3(.944,.623,.275)*(.223+.553*wrap+.52*env);
		vec3 pearl=vec3(.977,.95,.874)*(.251+.541*wrap)+.142*env;
        float nacre=pow(sat(dot(ray,normalize(v-.436*INV_VIEW_MATRIX[0].xyz+.55*INV_VIEW_MATRIX[1].xyz))),12.);
        pearl+=vec3(.92,.883,.855)*nacre;
        float glint21=pow(sat(dot(n,normalize(v-.453*INV_VIEW_MATRIX[0].xyz+.43*INV_VIEW_MATRIX[1].xyz))),31.);
        pearl+=vec3(.594,.544,.497)*glint21;
		float sparkle=sat(dot(ray,normalize(v+.36*INV_VIEW_MATRIX[0].xyz)));
		sparkle=sparkle*sparkle;
		lit=mix(gilt,pearl,sat(UV.y))+vec3(1.,.942,.811)*(.881*flash+.275*sparkle*sparkle);
        if(UV.x<-.85){
            float band=1.-smoothstep(.014,.189,abs(ray.y+.194*ray.x-.363));
            float reflection=pow(sat(dot(ray,normalize(v-.67*INV_VIEW_MATRIX[0].xyz+.54*INV_VIEW_MATRIX[1].xyz))),26.);
            if(UV.y<.5)lit=vec3(.941,.602,.236)*(.289+.552*wrap+.28*env)+vec3(.592,.468,.316)*(band+.294*glint21);
            if(UV.y>1.5)lit=vec3(.737,.021,.079)*(.4+.67*wrap+.21*band);
            lit+=vec3(.786,.644,.417)*reflection;
        }
	} else if (UV.x<-.1) {
		// Actual lid margins, including a narrow meniscus that moves in a blink.
		vec3 lashes = mix(vec3(.204,.112,.078),vec3(.068,.038,.029),UV.y);
		if(princess) {
            // A taper narrower than a screen pixel reflects the warm lid
            // through the gaps between the tips of neighbouring lashes.
            float tip=1.-smoothstep(.225,.83,UV.y);
            float faint=smoothstep(.13,.53,fwidth(UV.y));
            vec3 lid_reflex=mix(vec3(.42,.23,.162),vec3(.476,.265,.18),close_lid);
            lashes=mix(lashes,lid_reflex,sat(tip*.57+faint*.546));
        }
		float wet = pow(sat(dot(v,n)),5.);
		vec3 tear = mix(vec3(.249,.102,.081),vec3(.582,.393,.285),wet*UV.y);
		float line = sat(dot(normalize(v+DAY_KEY),n));
		tear += vec3(.285,.232,.187)*pow(line,39.)*UV.y;
        if(princess){
            // The lower waterline is lit mostly by the adjacent cheek.
            float inner=1.-smoothstep(.016,.023,abs(head_position.x));
            tear=mix(tear,vec3(.49,.285,.222),.481+.106*inner);
            tear+=vec3(.136,.103,.094)*pow(line,26.)*UV.y;
            float side_tear=dot(n,normalize(v-.331*INV_VIEW_MATRIX[0].xyz+.541*INV_VIEW_MATRIX[1].xyz));
            tear+=vec3(.196,.182,.169)*pow(sat(side_tear),19.)*(.36+.64*UV.y);
        }
		lit = UV.x<-.4 ? tear : lashes;
		if (UV.x>-.4 && UV.x<-.306) {
			// Brow filaments rise above the pigment and turn with the ridge.
			vec3 hair = mix(vec3(.274,.157,.099),vec3(.079,.047,.032),UV.y);
			lit = hair*(.76+.51*sat(dot(n,DAY_KEY)))+line*line*vec3(.024,.019,.014);
			if(princess)lit=mix(vec3(.233,.167,.126),vec3(.132,.085,.064),smoothstep(.009,.019,abs(head_position.x)))*(.971+.251*UV.y+.147*line);
			if(archer!=0)lit+=vec3(.081,.059,.047)*(.79+.36*line);
		}
	}
	vec2 eye_zone = abs(UV-vec2(.26355,.9324));
	if (eye_zone.x<.05641 && eye_zone.y<.05753) {
		vec3 orb = head_position-vec3(sign(p.x)*corneal_centre.x,corneal_centre.yz);
		vec3 lens = normalize(mat3(MODEL_MATRIX)*normalize(orb));
		vec3 glow = mix(DAY_KEY,normalize(wick_at(point,TIME)),sunset);
		vec3 white = mix(vec3(.94,.946,.976),vec3(.97,.827,.72),sunset);
		lit = eye_colour(UV,v,normalize(glow),lens,white,transpose(mat3(MODEL_MATRIX)));
	}
	if(archer>0 && UV.x>=.0 && UV.y<.67){
    vec3 mm=p*1000.;
    float u=abs(mm.x);
    float skin25=smoothstep(.25,.51,lit.r)*smoothstep(57.,89.,mm.z);
    vec2 tear25=vec2((u-28.)/16.,(mm.y-80.+.009*(u-26.)*(u-26.))/5.41);
    float lid25=exp(-dot(tear25,tear25))*(1.-smoothstep(84.,86.,mm.y));
    vec3 rest=vec3(.816,.529,.385)*(lit.r*.62+.528);
    lit=mix(lit,rest,(archer==1?.798:.661)*lid25*skin25);
    if(archer==1){
     vec2 eye_base=vec2((u-28.)/20.,(mm.y-82.+.009*(u-28.)*(u-28.))/5.08);
     float valley=exp(-dot(eye_base,eye_base))*smoothstep(71.,89.,mm.z)*(1.-smoothstep(85.,88.,mm.y));
     vec3 reflected=vec3(.709,.455,.332)*(.785+.315*lit.r)+vec3(.116,.057,.046)*smoothstep(.631,.96,lit.r);
     lit=mix(lit,reflected,valley*.824);
     vec2 bridge=vec2((u-6.)/7.2,(mm.y-68.)/14.);
     float root=exp(-dot(bridge,bridge))*skin25;
     lit*=vec3(1.)-.081*root;
     vec2 ridge26=vec2((u-27.)/20.,(mm.y-112.-.115*(u-22.))/5.);
     lit*=1.-.179*exp(-dot(ridge26,ridge26))*smoothstep(67.,87.,mm.z);
     float brow=exp(-pow(abs((mm.y-110.-.118*(u-22.))*.135),2.))*smoothstep(4.,15.,u)*(1.-smoothstep(43.,57.,u));
     lit*=1.-brow*smoothstep(81.,101.,mm.z)*.113;
     float blade=exp(-pow(abs((mm.y-152.+u*.02)*.062),2.))*smoothstep(77.,86.,mm.z);
     lit*=1.-.163*blade;
     float temple=smoothstep(44.,71.,u)*smoothstep(31.,67.,mm.z);
     lit*=1.-.144*temple;
     vec3 honey=vec3(.423,.149,.063)*pow(max(.0,dot(n,normalize(-v*.351+INV_VIEW_MATRIX[0].xyz+.33*INV_VIEW_MATRIX[1].xyz))),1.53);
     lit+=honey*.593*pow(max(.0,1.-abs(dot(n,v))),.62);
    }
    vec2 cheek25=vec2((u-45.)/17.,(mm.y-69.)/9.8);
    lit+=vec3(.052,.014,.016)*skin25*exp(-dot(cheek25,cheek25));
    vec2 nostril25=vec2((u-11.)/4.,(mm.y-56.)/6.);
    lit*=1.-.103*exp(-dot(nostril25,nostril25))*skin25;
    vec3 ray25=normalize(INV_VIEW_MATRIX[0].xyz*.79+INV_VIEW_MATRIX[1].xyz*.28-INV_VIEW_MATRIX[2].xyz*.61);
    lit+=vec3(.337,.164,.089)*pow(max(.0,dot(n,ray25)),1.96)*skin25;
    // Filtered light from the gate. Use a grazing shoulder light separately
    // to retain the side plane of the jaw in silhouette.
    vec3 key33=normalize(v*.44+INV_VIEW_MATRIX[1].xyz*.63+INV_VIEW_MATRIX[0].xyz*(archer==1?-.962:.873));
    float entry33=smoothstep(-.41,.88,dot(n,key33));
    float mask33=smoothstep(-9.,37.,mm.y)*smoothstep(6.,63.,mm.z);
    vec3 table33=mix(vec3(.642,.625,.681),vec3(1.144,1.107,1.056),entry33);
    float sheen33=pow(sat(dot(normal,normalize(key33+v))),32.);
    float outer33=pow(1.-sat(dot(n,v)),2.86);
    float fire33=sat(dot(n,normalize(v*(-.21)-key33*.85+INV_VIEW_MATRIX[1].xyz*.533)));
    float taper33=form(vec2(u,mm.y),vec2(40.,59.),vec2(20.,11.));
    vec3 chamber33=lit*table33;
    chamber33+=vec3(.102,.085,.071)*sheen33;
    chamber33+=vec3(.339,.182,.089)*outer33*fire33;
    chamber33*=1.-.139*taper33;
    chamber33*=1.-.091*form(vec2(u,mm.y),vec2(12.,84.),vec2(6.,13.));
    chamber33+=vec3(.041,.032,.025)*form(vec2(u,mm.y),vec2(8.,27.),vec2(11.,3.));
    lit=mix(lit,chamber33,(archer==1?.625:.733)*mask33);
    lit*=vec3(.977,.961,.943);
    // A softer occlusion at the corners of the mouth, warm reflected
    // light under the cheekbones, a broken oil film on the upper planes.
    float awake=smoothstep(49.,98.,mm.z)*smoothstep(.21,.58,lit.r);
    float canthus=form(vec2(u,mm.y),vec2(15.,92.),vec2(9.,6.4));
    float arch=form(vec2(u,mm.y),vec2(32.,103.),vec2(17.,6.));
    float bridge=form(vec2(u,mm.y),vec2(.0,69.),vec2(7.,23.));
    float alar=form(vec2(u,mm.y),vec2(14.,59.),vec2(6.,6.));
    float smile=form(vec2(u,mm.y),vec2(24.,33.),vec2(9.,5.));
    float highlight=form(vec2(u,mm.y),vec2(41.,70.),vec2(19.,9.));
    float volume=form(vec2(u,mm.y),vec2(44.,52.),vec2(24.,26.));
    float flesh=form(vec2(u,mm.y),vec2(22.,43.),vec2(9.,23.));
    lit*=1.+awake*(.09*canthus+.08*highlight-.088*arch-.09*alar+.024*smile+.111*flesh);
    lit+=awake*vec3(.091,.055,.047)*volume;
    lit+=awake*vec3(.031,.026,.023)*bridge;
    float jawband=smoothstep(14.,53.,u)*(1.-smoothstep(19.,63.,mm.y));
    lit*=1.-jawband*awake*.084;
    vec3 streak=normalize(v+key33);
    float sheen=pow(sat(dot(normal,streak)),58.);
    lit+=vec3(.117,.107,.08)*sheen*awake;
    lit*=1.-.104*form(vec2(u,mm.y),vec2(33.,111.),vec2(31.,8.))*awake;
    float lacrimal=form(vec2(u,mm.y),vec2(11.,94.),vec2(8.5,12.));
    float glabella=form(vec2(u,mm.y),vec2(16.,102.),vec2(13.,9.));
    vec3 light34=vec3(.725,.478,.317)*(.464+.636*lit.r);
    lit=mix(lit,light34,.459*max(lacrimal,glabella)*smoothstep(.058,.093,p.z));
    lit*=1.-.075*form(vec2(u,mm.y),vec2(6.,59.),vec2(11.,26.));
    lit+=vec3(.043,.026,.014)*form(vec2(u,mm.y),vec2(9.,47.),vec2(12.,3.));
    float plane35=form(vec2(u,mm.y),vec2(34.,49.),vec2(29.,21.));
    lit+=vec3(.042,.022,.011)*plane35*awake;
    float duct35=form(vec2(u,mm.y),vec2(10.,87.),vec2(9.,13.));
    lit+=vec3(.063,.031,.019)*duct35*awake;
    float gloss35=form(vec2(u,mm.y),vec2(4.,28.),vec2(12.,2.4));
    lit+=vec3(.072,.052,.039)*gloss35*smoothstep(.38,.771,lit.r);
    lit*=1.-.084*form(vec2(u,mm.y),vec2(46.,84.),vec2(11.,7.));
    lit*=1.-.092*form(vec2(u,mm.y),vec2(19.,42.),vec2(6.,6.));
    if(mm.y>101. && mm.y<158. && mm.z>61. && u<28.){
     float a=u+.069*sin(mm.y*2.39)+.088*detail.x;
     float j=mm.y+detail.z*.284+.118*sin(mm.x*1.53);
     float w=clamp(fwidth(j)*.513,.144,.876);
     float vertical=smoothstep(109.,116.,j)*(1.-smoothstep(142.,145.,j));
     float y35=clamp((j-119.)/28.,0.,1.);
     float bow35=length(vec2(a,min(.0,j-121.)*.801));
     float stem=abs(bow35-8.32-3.21*y35+.573*sin(y35*3.8));
     float edge35=mix(2.,.542,y35*y35);
     float paint35=(1.-smoothstep(edge35-w,edge35+w+.31,stem))*vertical;
     if(archer==2)paint35*=.0;
     vec3 mineral=vec3(1.,.919,.723)*(.915+.063*detail.x)*(.623+.41*lit.r);
     lit=mix(lit,mineral,paint35*.857);
     float vermilion35=archer==1?abs(a-.0)/mix(2.53,.516,y35):abs(a-.0)/mix(3.48,.322,y35);
     float end35=archer==1?118.85:110.12;
     float core35=1.-smoothstep(.72,1.14+.136*w,vermilion35);
     if(j<end35)core35=1.-smoothstep(1.75-w,2.12+w,distance(vec2(a,j),vec2(0.,end35)));
     float top35=archer==1?142.:143.;
     core35*=1.-smoothstep(top35-4.,top35,j);
     vec3 cinnabar=vec3(.696,.113,.045)*(.673+.389*lit.r)+vec3(.121,.066,.007)*detail.x;
     lit=mix(lit,cinnabar,core35*.962);
     if(archer==2){
      vec2 ell35=vec2(a,j-121.);
      float gilt=1.-smoothstep(.198,.806+w,abs(length(ell35)-5.93));
      lit=mix(lit,mineral,.991*gilt);
     }
    }
    float browdet=smoothstep(.077,.09,p.z)*form(vec2(u,mm.y),vec2(27.,111.),vec2(29.,8.));
    float dash35=sin(628.3185*(UV.x*2.48+UV.y*1.22*sign(p.x))+.81*sin(mm.y*.72));
    lit+=browdet*(1.-smoothstep(.46,1.36,fwidth(dash35)))*dash35*.034;
    // Minute changes of pigment also serve to break the flat line at the lip.
    vec2 aa38=vec2(u,mm.y);
    float nasal38=form(aa38,vec2(8.,56.),vec2(15.,13.));
    float muzzle38=form(aa38,vec2(21.,32.),vec2(11.,12.));
    vec3 accent38=vec3(.761,.477,.343)*(.71+.483*lit.r);
    float mask38=smoothstep(77.,104.,mm.z);
    float root38=smoothstep(.13,.524,lit.r);
    lit=mix(lit,accent38,(.263*nasal38+.282*muzzle38)*root38*mask38);
    float p38=sin(mm.x*2.474+mm.y*5.867+detail.x*14.);
    float gleam38=pow(sat(dot(normal,normalize(v+key33))),27.);
    lit+=vec3(.088,.067,.063)*gleam38*skin25;
    float beard38=1.-smoothstep(24.,max(25.,53.-.17*u),mm.y);
    float lip38=form(aa38,vec2(9.,33.),vec2(17.,6.65));
    beard38*=1.-lip38;
    lit*=vec3(1.)-beard38*skin25*vec3(.069,.05,.038)*(.933+.194*p38+.573*detail.x);
    lit+=vec3(.032,-.007,.008)*lip38*root38;
    float c38=1.-smoothstep(.16,.36,abs(dot(normal,v)));
    lit+=vec3(.058,.062,.079)*c38*skin25;
    float iris38=form(aa38,vec2(28.,90.),vec2(20.,7.));
    lit*=1.-.094*iris38;
    float brow38=112.+(u-24.)*.071-.0094*(u-25.)*(u-25.)+.098*detail.x;
    float strand38=sin(9.91*u-6.54*mm.y+.145*mm.y*u+.781*detail.y);
    float band38=form(vec2(u,mm.y-brow38),vec2(29.,.0),vec2(20.,5.));
    float edge38=1.-smoothstep(.97,2.726,fwidth(strand38));
    lit+=band38*mask38*(vec3(.084,.058,.043)*edge38*strand38-vec3(.039,.024,.015));
    lit*=1.-skin25*.107*form(aa38,vec2(41.,126.),vec2(25.,21.));
    lit*=vec3(.991,.979,.989);

 }
 if(archer!=0 && p.y<.057)lit=archer_throat(lit,point,n);
 if(lanka){
  bool eye26=eye_zone.x<.05641 && eye_zone.y<.05753;
  vec3 mm=p*1000.;
  float ax=abs(mm.x);
  vec3 left=normalize(vec3(-.871,.683,.497));
  vec3 back=normalize(vec3(1.,.079,-.723));
  float pool=smoothstep(-.39,.821,dot(n,left));
  float wrap=sat(dot(n,back));
  float edge=pow(1.-sat(abs(dot(n,v))),1.84);
  float sweat=pow(sat(dot(normal,normalize(left+v))),26.);
  float ember=sat(1.-abs(dot(n,v)));
  if(!eye26){
   float flesh=smoothstep(.147,.421,paint.r);
   float line=mm.y-108.-.125*ax;
   float shadow=smoothstep(.0,28.,line)*smoothstep(32.,93.,mm.z);
   vec3 key=vec3(.543,.521,.603)+pool*vec3(.64,.567,.417);
   lit*=key*(1.-.453*shadow);
   lit+=vec3(.149,.123,.071)*flesh*sweat;
   lit+=vec3(1.,.317,.061)*(edge*.99+.154)*wrap;
   lit+=vec3(.121,.184,.326)*edge*sat(-n.x);
   vec2 ell=vec2((ax-29.)/22.,(mm.y-92.)/10.);
   lit*=1.-.248*exp(-dot(ell,ell))*smoothstep(71.,82.,mm.z);
   float stripe=mm.y-.0032*ax*ax+.183*sin(mm.x*1.3);
   float ash=1.-smoothstep(1.12,2.3,min(min(abs(stripe-119.9),abs(stripe-126.)),abs(stripe-132.1)));
   ash*=(1.-smoothstep(22.,29.,ax))*smoothstep(82.,92.,mm.z);
   lit=mix(lit,vec3(.831,.672,.558)*key,ash*(.439+.26*paint.r));
   float vertical=mm.y-122.1;
   float stroke=(1.-smoothstep(2.04,3.13,ax+abs(vertical)*.179))*smoothstep(81.,93.,mm.z);
   lit=mix(lit,vec3(.579,.051,.018)*key,stroke);
   float rootline=(1.-smoothstep(16.,28.,mm.y))*smoothstep(75.,92.,mm.z);
   lit*=1.-.167*rootline;
   float hairline36=form(vec2(ax,mm.y),vec2(53.,27.),vec2(21.,23.));
   float cheek36=form(vec2(ax,mm.y),vec2(41.,65.),vec2(22.,13.));
   float throat36=(1.-smoothstep(-20.,9.,mm.y))*(1.-smoothstep(43.,86.,mm.z));
   lit*=1.-vec3(.246,.298,.28)*hairline36;
   float jaw37=mm.y-9.-.0047*ax*ax-12.7*pow(ax/60.,4.);
   float stubble37=(1.-smoothstep(-3.,9.,jaw37+detail.x*3.3+detail.y*3.1))*smoothstep(6.,22.,ax);
   lit=mix(lit,vec3(.087,.053,.044)+.119*lit,.798*stubble37);
   float inner37=mm.y-46.+.255*ax;
   float moustache37=(1.-smoothstep(-.0,3.8,inner37))*(1.-smoothstep(36.,53.,ax))*smoothstep(32.,41.,mm.y);
   lit*=1.-moustache37*.446;
   float iris37=form(vec2(ax,mm.y),vec2(29.,92.),vec2(18.,12.));
   lit+=iris37*vec3(.056,.039,.035);
   if(mm.y<53. && mm.y>3. && ax<35. && UV.x<.241 && mm.z>46.){
    // Recess the incisor bed under the lip. The arch on this particular
    // head has its own UV island and requires a low, warm diffuse term.
    float recess37=smoothstep(87.,105.,mm.z);
    lit=vec3(.046,.014,.016)+recess37*min(vec3(.288,.193,.158),lit*.186);
   }
   lit*=1.-.084*form(vec2(ax,mm.y),vec2(22.,111.),vec2(21.,11.));
   vec3 side37=normalize(vec3(-.633,.221,-.431));
   lit+=vec3(.139,.211,.38)*pow(sat(dot(n,side37)),3.4);
   float age37=sin(411.*atan(mm.y-91.,ax-29.));
   float patch37=form(vec2(ax,mm.y),vec2(47.,82.),vec2(13.,5.));
   lit*=1.+.016*age37*patch37;
   lit*=1.-.126*form(vec2(ax,mm.y),vec2(52.,54.),vec2(13.,12.));
   lit+=vec3(.046,.029,.026)*form(vec2(ax,mm.y),vec2(11.,27.),vec2(12.,2.6));
   lit*=1.-.08*cheek36;
   lit+=vec3(.067,.021,.017)*cheek36*flesh;
   lit=mix(lit,lit*vec3(.38,.218,.193)+vec3(.049,.016,.014),throat36);
   vec3 rim36=normalize(vec3(.614,.77,-.84));
   lit+=vec3(.67,.231,.052)*pow(sat(dot(n,rim36)),3.);

  }else {
   lit=lit*vec3(.874,.73,.61)+vec3(.009,.006,.003);
  }
 }
 // Identity, stage colour and age on supporting portraits. The local
 // coordinates follow the moving expressions. Keep the lashes, corneas,
 // mouth interior and throat out of the complexion pass.
 if (court_study && UV.x>=0. && UV.y<.75) {
  vec3 mmc=head_position*1000.;
  vec2 pq=vec2(abs(mmc.x),mmc.y);
  float face_field=smoothstep(24.,81.,mmc.z)*smoothstep(-3.,29.,mmc.y);
  float maturity0=smoothstep(.09,.97,maturity);
  float hue0=nuance-.46;
  vec3 weight=vec3(.91,.872,.842)+vec3(.059,.12,.137)*hue0;
  weight*=mix(.764,1.06,clamp((lineage_tone-.55)/.58,0.,1.));
  vec3 raw_court=lit;
  float cheek=form(pq,vec2(38.,64.),vec2(25.,21.));
  float lip=form(pq,vec2(11.,34.),vec2(18.,8.));
  vec3 base_court=lit*weight;
  float tone=dot(base_court,vec3(.3,.54,.16));
  base_court=mix(base_court,vec3(tone)*vec3(1.204,.891,.714),clamp(.114+.312*cheek+.22*maturity0,.0,.62));
  base_court*=vec3(1.,1.038,.976)+vec3(.044,-.015,.012)*lip;
  vec2 orbit=pq-vec2(30.,94.);
  float pocket=form(orbit,vec2(.0,-7.),vec2(18.,5.));
  float contour=exp(-sqc((orbit.y+10.-.015*orbit.x*orbit.x)*.669)-sqc(orbit.x*.066));
  float mouth_curve=pq.x-26.+.354*(pq.y-36.);
  float smile=form(vec2(mouth_curve,pq.y),vec2(.0,45.),vec2(1.68,14.));
  float naso=form(vec2(mouth_curve,pq.y),vec2(6.,43.),vec2(5.,17.));
  float forehead=form(pq,vec2(21.,133.),vec2(36.,12.));
  float arc=sin(.93*mmc.y+.058*pq.x+.33*sin(.24*mmc.x)+.002*mmc.x*mmc.x);
  float corner=form(orbit,vec2(23.,-3.),vec2(7.,8.));
  float wrink=sin((mmc.y-93.)*1.77-.29*mmc.x);
  base_court*=1.-maturity0*(.224*smile+.095*contour+.129*pocket-.086*naso+.054*forehead*arc+.097*wrink*corner);
  base_court*=1.-.096*form(pq,vec2(6.,79.),vec2(13.,29.))-.067*form(pq,vec2(29.,31.),vec2(12.,11.));
  base_court*=1.-.081*smoothstep(103.,149.,pq.y);
  if(forest_spirit!=0) {
   float coal=form(orbit,vec2(-1.,.6),vec2(28.,11.7));
   base_court*=vec3(.972,.918,.895)*(1.-.35*coal-.26*contour-.15*lip);
   float crack=pq.x-39.+.161*orbit.y+1.46*sin(orbit.y*.154);
   float crease=.261*exp(-sqc(crack/1.27))-.1*exp(-sqc((crack-1.82)/1.18));
   base_court*=1.-crease*smoothstep(.0,6.,mmc.x)*form(orbit,vec2(.0,-17.),vec2(42.,28.))*(1.-coal);
   if(forest_spirit==2){
    float strokes=0.;
    for(int j=0;j<3;j++){
     float k=float(j);
     float stroke=orbit.y+13.+k*5.84-.41*orbit.x+.006*sqc(orbit.x)+.6*sin(.4*pq.x+k);
     strokes+=exp(-sqc(stroke/1.36)-sqc((orbit.x-18.)/14.));
    }
    float tear=exp(-sqc((orbit.x-8.+.124*orbit.y-sin(.27*pq.y)*.73)/1.31)-sqc((orbit.y+15.)/18.));
    base_court*=vec3(.877,.765,.854)*(1.-.63*coal-.27*lip-.27*cheek);
    base_court=mix(base_court,vec3(.027,.011,.019),min(.91,.89*strokes+.69*tear));
   }
  }
  lit=mix(raw_court*weight,base_court,face_field);
  if(resident>=.0)lit=resident_pigment(lit,head_position,true);
 }
 if(court_study && head_position.y<.004) {
  // Match the final skin pass at the shared ring, including the two night palettes.
  vec3 key_jaw=normalize(v-.656*INV_VIEW_MATRIX[0].xyz+.554*INV_VIEW_MATRIX[1].xyz);
  vec3 side_jaw=normalize(v+1.34*INV_VIEW_MATRIX[0].xyz+.164*INV_VIEW_MATRIX[1].xyz);
  vec3 join_tint=vec3(.91,.872,.842)+vec3(.059,.12,.137)*(nuance-.46);
  join_tint*=mix(.764,1.06,clamp((lineage_tone-.55)/.58,0.,1.));
  join_tint*=mix(vec3(1.),vec3(.699,.527,.509),forest_spirit==2?1.:(forest_spirit==1?.46:0.));
  vec3 neckline=videha_throat(point,n,v,key_jaw,side_jaw)*join_tint;
  lit=mix(neckline,lit,smoothstep(-.018,.004,head_position.y));
 }
 if(diya_point.y>.47) {
  vec3 incident=diya_point-point;
  float d=length(incident);
  vec3 ray=normalize(mat3(VIEW_MATRIX)*incident);
  float soft=max(0.,.316+.694*dot(ray,n));
  float lampGlow=1./(.049+6.5*d*d);
  lit+=lamp_strength*vec3(.24,.105,.018)*soft*lampGlow;
 }
 ALBEDO=lit;
}
