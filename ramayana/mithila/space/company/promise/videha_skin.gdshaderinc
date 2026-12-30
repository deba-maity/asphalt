// A shared throat response on the moving head and the skinned body.
// Use the same landmark that the body writes after the final head turn.
uniform mat4 jaw_rest;
uniform bool track_rest = false;
vec3 videha_throat(vec3 pos, vec3 n, vec3 v, vec3 key, vec3 side){
    vec4 jaw=occluders[1];
    vec3 local=(throat_frame*vec4(pos,1.)).xyz;
    vec3 radial=normalize(vec3(local.x,.006,local.z-.007));
    vec3 smooth_n=normalize(transpose(mat3(throat_frame))*radial);
    float blend=smoothstep(-.057,.018,local.y)*(1.-smoothstep(.069,.111,local.y));
    n=normalize(mix(n,smooth_n,blend*.805));
    float r=max(jaw.w,.001);
    vec3 toward=(jaw.xyz-pos)/r;
    float d=length(toward);
    float tilt=sat(dot(toward/max(d,.001),n));
    float height=smoothstep(.077,.87,toward.y);
    float underneath=(1.-smoothstep(.736,2.33,d))*height;
    float penumbra=(.735+.265*tilt)*underneath*float(jaw.w>.00001);
    float facing=sat(dot(n,v));
    vec3 horizontal=normalize(side-v*dot(side,v));
    vec3 fill=normalize(.63*v-.69*horizontal+.26*key);
    float overhead=sat((dot(n,fill)+.17)/1.17);
    float reflected=sat(dot(n,side));
    float incidence=dot(n,horizontal);
    // Filtered bands follow the animated head axis. The two tangent
    // directions give the front of the neck a distinct warm key and rim.
    vec3 delta=pos-occluders[0].xyz;
    float local_x=dot(delta,horizontal)/r;
    float across=clamp(local_x,-1.4,1.4);
    float low=smoothstep( .048,.175,-delta.y);
    float visible=float(jaw.w>.002);
    float throat_x=mix(incidence,across,.647*visible);
    float key_wrap=exp2(-2.74*pow(abs(throat_x+.422),2.));
    float side_glow=pow(abs(throat_x),2.)*.043;
    float angle_shadow=exp2(-3.34*pow(abs(throat_x-.677),2.));
    float shadow=(1.-.591*penumbra)*(1.-.12*angle_shadow);
    float muscle=abs(throat_x-.12)-mix(.86,.177,low);
    float tendon=exp2(-pow(abs(muscle)*4.22,2.));
    float notch=exp2(-pow(abs(muscle+.225)*5.96,2.));
    float muscle_relief=(tendon*.16-notch*.092)*visible;
    float profile=.645+.139*overhead+.112*key_wrap+.079*facing+.39*side_glow+.641*muscle_relief;
    // Broad shade below the jaw bridges the two skinned surfaces.
    float awning26=(1.-smoothstep(.032,.147,-delta.y))*visible;
    profile*=1.-.107*awning26;
    vec3 body=vec3(.758,.493,.36)*profile*shadow;
    body+=vec3(.018,.008,.006)*underneath;
    vec3 sky=mix(vec3(.057,.054,.058),vec3(.074,.046,.029),sunset);
    body+=sky*key_wrap*low*shadow*overhead;
    float halo=pow(1.-facing,3.6);
    float outside=pow(sat(incidence),4.1);
    body+=vec3(.094,.071,.048)*(halo+.31*outside);
    body+=vec3(.059,.032,.015)*pow(reflected,4.);
    vec2 skin_uv=vec2(dot(delta,horizontal),delta.y);
    vec3 fine=texture(pores,skin_uv*8.34).rgb-.5;
    vec3 grain=texture(pores,skin_uv*4.51+vec2(.32,.12)).rgb-.5;
    body+=vec3(.059,.045,.039)*(grain.z+.644*fine.z)
      +vec3(.024,.019,.014)*(fine.r+grain.g)
      +vec3(.025,.024,.022)*(texture(pores,skin_uv*12.7).x-.5)
      +vec3(.023,.018,.012)*pow(max(.0,1.-abs(throat_x+.24)),3.4)*low;
    // Evaluate incoming light in the moving jaw frame. This also works
    // when the body and portrait have different material assignments.
    if(track_rest){
        vec3 q=(jaw_rest*vec4(pos,1.)).xyz;
        float under=(1.-smoothstep(.031,.111,-q.y));
        float front=smoothstep(-.046,.065,q.z);
        float shadow_ext=1.-smoothstep(.0,.081,abs(q.x));
        float lobe=1.-smoothstep(.026,.086,length((q-vec3(.0,.011,.077))*vec3(.801,1.,.799)));
        float down=clamp(-q.y/.12,0.,1.);
        float cable=abs(local.x)-mix(.047,.009,down);
        float tissue=exp(-pow(abs(cable)/.008,2.))*smoothstep(.0,.061,local.z);
        float medial=exp(-pow(abs(cable+.008)/.0066,2.))*smoothstep(.008,.052,local.z);
        body*=1.+.064*tissue-.04*medial;
        body*=1.-vec3(.126,.181,.213)*under*front-vec3(.186,.217,.228)*lobe*(.37+.63*shadow_ext);
        body+=vec3(.013,.006,.003)*front*under;
    }
    return body;
}
