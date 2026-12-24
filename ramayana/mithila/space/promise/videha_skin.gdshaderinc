// A shared throat response on the moving head and the skinned body.
// Use the same landmark that the body writes after the final head turn.
vec3 videha_throat(vec3 pos, vec3 n, vec3 v, vec3 key, vec3 side){
    vec4 jaw=occluders[1];
    float r=max(jaw.w,.001);
    vec3 toward=(jaw.xyz-pos)/r;
    float d=length(toward);
    float tilt=sat(dot(toward/max(d,.001),n));
    float height=smoothstep(.077,.87,toward.y);
    float underneath=(1.-smoothstep(.736,2.33,d))*height;
    float penumbra=(.64+.36*tilt)*underneath*float(jaw.w>.00001);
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
    float shadow=(1.-.552*penumbra)*(1.-.12*angle_shadow);
    float muscle=abs(throat_x-.12)-mix(.86,.177,low);
    float tendon=exp2(-pow(abs(muscle)*4.22,2.));
    float notch=exp2(-pow(abs(muscle+.225)*5.96,2.));
    float muscle_relief=(tendon*.16-notch*.092)*visible;
    float profile=.472+.284*overhead+.277*key_wrap+.104*facing+side_glow+muscle_relief;
    vec3 body=vec3(.758,.493,.36)*profile*shadow;
    body+=vec3(.018,.008,.006)*underneath;
    vec3 sky=mix(vec3(.057,.054,.058),vec3(.074,.046,.029),sunset);
    body+=sky*key_wrap*low*shadow*overhead;
    float halo=pow(1.-facing,3.6);
    float outside=pow(sat(incidence),4.1);
    body+=vec3(.208,.153,.117)*(halo+.52*outside);
    body+=vec3(.059,.032,.015)*pow(reflected,4.);
    vec2 skin_uv=vec2(dot(delta,horizontal),delta.y);
    vec3 fine=texture(pores,skin_uv*8.34).rgb-.5;
    vec3 grain=texture(pores,skin_uv*4.51+vec2(.32,.12)).rgb-.5;
    body+=vec3(.059,.045,.039)*(grain.z+.644*fine.z)
      +vec3(.024,.019,.014)*(fine.r+grain.g)
      +vec3(.025,.024,.022)*(texture(pores,skin_uv*12.7).x-.5)
      +vec3(.067,.046,.036)*pow(max(.0,1.-abs(throat_x+.24)),3.4)*low;
    return body;
}
