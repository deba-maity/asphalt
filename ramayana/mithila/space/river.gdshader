shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://mithila/space/skylight.gdshaderinc"
#include "res://mithila/space/weather.gdshaderinc"
#include "res://mithila/space/promise/river_view.gdshaderinc"
uniform sampler2D hills : source_color, filter_linear_mipmap, repeat_enable;
uniform bool channel=false;
uniform float cloud_dusk=0.;
uniform sampler2D videha:source_color,filter_linear_mipmap,repeat_disable,hint_default_black;
uniform bool on_approach=false;
uniform bool ferry_joined=false;
uniform sampler2D cover_map : filter_linear_mipmap, repeat_disable, hint_default_black;
varying vec3 riverbed;

// The palace elevation is baked from the actual river-facing masonry.
// Intersect the moving reflected direction with the fronts of the town
// and tree line separately. The near silhouettes break up the gold.
vec3 videha_sky(vec3 sky,vec3 p,vec3 ray,float ripple) {
    vec2 toward=vec2(.789504,.613746);
    vec2 across=vec2(toward.y,-toward.x);
    vec2 relative=p.xz+vec2(42.,26.);
    float facing=-dot(ray.xz,toward);
    float metres=(dot(relative,toward)+3.3)/max(.12,facing);
    vec2 plane=relative+ray.xz*metres;
    float u=.5+dot(plane,across)/80.;
    float v=1.-(p.y+1.+ray.y*metres)/26.25;
    vec4 front=textureLod(videha,vec2(u,v),1.07+.71*abs(ripple));
    float scope=(1.-smoothstep(.462,.5,max(abs(u-.5),abs(v-.5))))*smoothstep(.17,.62,facing);
    sky=mix(sky,front.rgb,scope*front.a*.87);
    float span=(p.x+19.84)/max(.13,-ray.x);
    float z=p.z+span*ray.z;
    float h=p.y+ray.y*span;
    float crown=4.32+1.33*sin(z*.86)+.56*cos(z*2.63)+.321*ripple;
    float cover=1.-smoothstep(crown-.731,crown+.71,h);
    float growth=cover*smoothstep(.08,.397,-ray.x)*(1.-smoothstep(19.,24.,abs(z)));
    vec3 canopy=mix(vec3(.133,.216,.126),vec3(.433,.519,.229),smoothstep(-1.,5.74,h+.62*ripple));
    return mix(sky,canopy,growth*.853);
}
void vertex() {
    riverbed=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    if(channel) {
        VERTEX.y+=.012*sin(riverbed.x*1.16-riverbed.z*1.36-TIME*2.)+.006*cos(riverbed.x*.61+riverbed.z*1.7+TIME*1.8);
    }
}
void fragment() {
    vec2 p=riverbed.xz;
    // Currents bend the long wave train. Capillary ripples follow its slope
    // and lose contrast near the horizon rather than aliasing into stripes.
    float swell=sin(dot(p,vec2(.871,.514))+TIME*.753);
    float drift=cos(dot(p,vec2(-.456,1.06))-TIME*.452);
    float a=sin(dot(p,vec2(1.394,3.842))+TIME*1.046+1.63*drift);
    float b=sin(dot(p,vec2(-3.731,6.293))-TIME*1.57+1.90*swell);
    float c=cos(dot(p,vec2(4.33,1.976))+TIME*.714-.87*drift);
    float fine=1.-smoothstep(.024,.105,length(fwidth(p)));
    float curl=sin(dot(p,vec2(9.131,17.96))+2.32*TIME+1.4*c+a);
    float stream=cos(dot(p,vec2(-13.302,12.863))-2.114*TIME+b*1.22+drift);
    vec2 slope=vec2(.017*c-.013*b+.008*swell,.023*a+.019*b+.007*drift);
    slope+=fine*vec2(.009*curl-.008*stream,.009*stream+.013*curl);
    vec3 n=normalize(vec3(slope.x,1.,slope.y));
    vec3 eye=normalize(CAMERA_POSITION_WORLD-riverbed);
    vec3 reflected=reflect(-eye,n);
    vec3 sky=valley(hills,reflected,0.,channel,1.58);
    sky=weather(sky,reflected,cloud_dusk,1.58,CAMERA_POSITION_WORLD.xz);
    if(on_approach)sky=videha_sky(sky,riverbed,reflected,stream+.36*b);
    float shore=-4.88+.48*sin(p.y*.29)+.18*cos(p.y*.74);
    float shoal=smoothstep(shore-3.0,shore-.36,p.x);
    vec3 water=mix(vec3(.105,.305,.306),vec3(.31,.44,.32),shoal);
    float glaze=.22+.56*pow(1.0-clamp(dot(eye,n),0.,1.),2.8);
    float glint=smoothstep(.80,.99,a*.54+b*.32+c*.14);
    float sand=smoothstep(.13,.98,drift*.32+a*.17+swell*.51);
    vec3 shallows=mix(water,vec3(.428,.485,.287),sand*shoal*.51);
    float sheen=smoothstep(.782,1.,.28*curl+.22*stream+.26*a+.24*c)*fine;
    vec3 highlight=vec3(1.,.926,.713)*(.082*glint+.502*sheen);
    float rim=pow(1.-clamp(dot(eye,n),.0,1.),4.);
    ALBEDO=mix(shallows,sky*vec3(.817,.936,.979),min(.86,.064+glaze))+highlight;
    ALBEDO=mix(ALBEDO,vec3(.687,.769,.835),.156*rim);
    if(channel){
        float bank=min(abs(abs(p.y-32.)-8.),min(abs(abs(p.y+7.)-12.),abs(abs(p.y+55.)-7.)));
        float edge_scale=1.+.27*sin(.633*p.x+p.y)+.17*sin(1.144*p.x-.198*p.y)+.114*cos(3.18*p.x+.646*p.y);
        float shelf=bank-.52*edge_scale;
        float shiver=sin(p.x*6.15+p.y*14.2-3.1*TIME+.43*a);
        float beat=sin(p.y*19.23-p.x*2.04+TIME*3.2+b*1.13);
        float ripple=.5+.5*sin(12.3*shelf+.62*c+TIME*2.41);
        float narrow=1.-smoothstep(.04,2.27,shelf+.29*a);
        vec3 dyke=mix(vec3(.036,.206,.239),vec3(.216,.435,.371),smoothstep(-.74,.66,a*.39+c*.27+drift*.31));
        dyke=mix(dyke,vec3(.327,.411,.271),narrow*.89);
        float catch_light=smoothstep(.77,.983,beat*.54+shiver*.19+c*.08+a*.18);
        float edge_shadow=1.-smoothstep(.018,1.94,shelf+.063*b);
        vec3 waterline=mix(dyke,sky*vec3(.873,.962,.992),glaze*(1.-.48*edge_shadow));
        waterline*=1.-edge_shadow*(.197+.127*drift+.067*curl);
        // Reflect the height of the nearer trees through the actual
        // riverside shade map. One sample approximates the grove above
        // the bank and a second follows its edge further inland.
        vec2 band=p.y>12.?vec2(24.,40.):(p.y < -31.?vec2(-62.,-48.):vec2(-19.,5.));
        float dir=sign(reflected.z);
        float z_edge=dir>0.?band.y:band.x;
        float rate=1./max(.125,abs(reflected.z));
        float ray_len=abs(z_edge-p.y)*rate;
        float crown=ray_len*reflected.y;
        vec2 hit=vec2(p.x+ray_len*reflected.x,z_edge);
        hit+=vec2(.34*a+.19*stream,.36*b+.329*c)*min(4.,1.+ray_len*.135);
        vec2 near_point=hit+vec2(-1.31,1.74+dir*1.57);
        vec2 far_point=hit+vec2(-1.57,1.93+dir*4.06)+vec2(reflected.x*rate*1.77,.0);
        float wood=texture(cover_map,near_point/192.+.5,.6).r;
        wood=max(wood,texture(cover_map,far_point/192.+.5,.81).r*.914);
        float tree=(1.-smoothstep(3.07,6.73,crown+.76*drift))*.64;
        tree*=smoothstep(.079,.223,abs(reflected.z))*smoothstep(.16,.739,wood);
        vec3 canopy=mix(vec3(.113,.172,.101),vec3(.312,.416,.177),.5+.5*drift);
        waterline=mix(waterline,canopy,tree);
        waterline=bank_reflection(waterline,riverbed,slope,.171+.923*glaze);
        // Surface ripples wrap around the causeways and the joined
        // pontoons. Hide this contact when the middle gate is flooded.
        float distance_to_pier=abs(p.x+22.)-2.19;
        if(p.y>12.){
            distance_to_pier=ferry_joined?abs(p.x+33.)-1.53:8.;
        }else if(p.y > -31.){
            distance_to_pier=abs(p.x-31.)-2.19+smoothstep(-.212,-.163,riverbed.y)*6.;
        }
        float pier=distance_to_pier+.081*a-.042*stream;
        float reach=1.-smoothstep(.0,1.31,abs(pier));
        float wake=sin(pier*19.-TIME*2.54+drift+.39*shiver);
        waterline*=1.-.31*reach*reach;
        waterline+=reach*vec3(.174,.186,.126)*smoothstep(.4,1.,wake)*(.52+.48*c)*fine;
        float breaking=narrow*smoothstep(.52,1.,ripple)*smoothstep(.18,1.21,shiver+c*.29+beat);
        float flash=catch_light*mix(.13,.638,fine)*(.736+.264*drift);
        ALBEDO=waterline+vec3(.081,.144,.15)*glint+vec3(.97,.91,.66)*flash+vec3(.312,.336,.289)*breaking*fine;
        if (p.x>33.17 && p.x<35.87 && p.y>-.7 && p.y<5.) {
            float open=clamp((.092-riverbed.y)/.34,.0,1.);
            float downstream=p.y-1.1;
            float race=clamp(open*5.7-1.06,.0,1.)*(1.-.84*smoothstep(.44,1.,open));
            float bank=abs(p.x-34.52);
            float throat=1.-smoothstep(.76,1.16,bank);
            float run=downstream+.11*shiver+.087*a;
            float boil=1.-smoothstep(.1,1.19,abs(run-.2));
            float front=1.-smoothstep(-.07,.33,run-(open-.22)*8.6);
            float trails=sin(run*14.-TIME*10.+2.1*a+c)*.3+stream*.23+curl*.37;
            float eddy=sin(p.x*41.+.71*sin(run*14.-TIME*6.)+trails*2.);
            float lace=smoothstep(.09,.87,trails+.21*eddy+.42*boil);
            float spill=smoothstep(-1.31,-.37,run)*(1.-smoothstep(2.47,3.81,run));
            ALBEDO*=1.-.43*(1.-smoothstep(.0,.27,abs(bank-1.15)))*spill;
            ALBEDO=mix(ALBEDO,vec3(.69,.86,.82),race*throat*front*spill*min(1.,lace+.22*boil));
        }
        if (riverbed.y>.10) {
            // The paddle race lives above the long channel.
            float blade=1.-smoothstep(.03,.58,abs(p.x+42.+.13*drift));
            float churn=blade*smoothstep(.04,.91,shiver*.4+beat*.4+c*.23);
            ALBEDO=mix(vec3(.086,.189,.172),ALBEDO,.54)+vec3(.48,.49,.364)*churn;
        }
    }
}
