shader_type spatial;
// Lifts flat tiles onto the map's ground and paints it by region.
uniform sampler2D ground : filter_nearest,repeat_disable;
uniform sampler2D level : filter_nearest,repeat_disable;
uniform sampler2D paint : filter_linear,repeat_disable;
uniform sampler2D canopy : filter_nearest,repeat_disable,hint_default_black;
varying float cover;
varying float shelter;
uniform vec2 corner;
uniform vec3 origin;
uniform sampler2D forest_ground_04 : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D forest_leaves_04 : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D mossy_rock : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D rocky_trail : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D rock_detail : hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D grass : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D mud : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D cliff_normal : hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D cliff : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D burned_ground_01_diff : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D burned_ground_01_nor_gl : hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D snow_02_diff : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D snow_02_nor_gl : hint_normal,repeat_enable,filter_linear_mipmap;
uniform float wetness = 0.0;
varying vec3 spot;
varying vec3 up;
varying float soak;

float lift(ivec2 c){return texelFetch(ground,clamp(c,ivec2(0),textureSize(ground,0)-1),0).r;}
void vertex(){
	vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-origin;
	ivec2 c=ivec2(round(world.xz-corner));
	float h=lift(c);
	up=normalize(vec3(lift(c-ivec2(1,0))-lift(c+ivec2(1,0)),2.,lift(c-ivec2(0,1))-lift(c+ivec2(0,1))));
	VERTEX.y=h-UV.x*8.;
	// Average opposing uphill slopes. A uniform incline cancels out.
	vec2 bowls=vec2(lift(c+ivec2(6,0))+lift(c-ivec2(6,0)),lift(c+ivec2(0,6))+lift(c-ivec2(0,6)))-2.*h;
	shelter=dot(clamp(bowls/9.,vec2(0.),vec2(1.)),vec2(.5));
	cover=texelFetch(canopy,clamp(c,ivec2(0),textureSize(canopy,0)-1),0).r;
	NORMAL=up;
	spot=vec3(world.x,h-UV.x*8.,world.z);
	float w=texelFetch(level,clamp(c,ivec2(0),textureSize(level,0)-1),0).r;
	soak=w>-50.?1.-smoothstep(-.1,.7,h-w):0.;
}
void fragment(){
	vec2 p=spot.xz;
	vec3 n=normalize(up);
	vec4 zone=texture(paint,(p-corner+.5)/vec2(textureSize(paint,0)));
	float broad=texture(rocky_trail,p/37.).r;
	float patch=texture(forest_leaves_04,p/13.).g;
	vec3 trail=texture(rocky_trail,p/3.).rgb;
	vec3 soil=mix(texture(forest_ground_04,p/4.).rgb,texture(forest_leaves_04,p/3.).rgb,.35);
	vec3 turf=texture(grass,p/3.).rgb;
	vec3 moss=texture(mossy_rock,p/3.).rgb;
	// Pine forest: needles showing through moss and grass.
	vec3 needles=mix(vec3(dot(soil,vec3(.3,.59,.11))),soil,.6)*vec3(.72,.80,.52);
	vec3 color=mix(needles,mix(turf,moss,.5)*vec3(.46,.51,.37),smoothstep(.08,.45,broad+patch*.45)*.76);
	color=mix(color,mix(moss*vec3(.38,.54,.36),turf*vec3(.43,.59,.40),.5),zone.g*.85);
	vec2 bump=(texture(rock_detail,p/3.).xy*2.-1.)*.32;
	float ash=zone.b*smoothstep(39.,60.,spot.y);
	if(zone.b>.001){
		vec3 scar=texture(burned_ground_01_diff,p/4.6).rgb;
		float coverage=ash*mix(.42,.78,smoothstep(.05,.4,broad));
		color=mix(color,trail*vec3(.48,.43,.39),zone.b);
		color=mix(color,scar*vec3(.54,.56,.57),coverage);
		bump=mix(bump,(texture(burned_ground_01_nor_gl,p/4.6).xy*2.-1.)*.72,coverage);
	}
	color=mix(color,texture(mud,p/4.).rgb*vec3(.5,.5,.36),zone.a);
	// Exposed soil underneath the wreck and the two fire pits.
	float wreck=length((p-vec2(156.,106.))*vec2(.75,1.15));
	float fire=min(distance(p,vec2(259.4,346.4)),distance(p,vec2(201.2,429.6)));
	float disturbed=1.-smoothstep(.5,1.1,min(wreck/6.,fire/2.5)+patch*.62);
	color=mix(color,mix(soil,trail,.32)*vec3(.37,.31,.26),disturbed);
	// Harim: bare stone, then snow on what lies flat.
	float high=smoothstep(50.,64.,spot.y+broad*9.)*(1.-zone.b);
	vec3 stone=vec3(dot(trail,vec3(.3,.59,.11)))*vec3(.49,.51,.53);
	color=mix(color,stone,high*.9);
	float snow=smoothstep(80.,92.,spot.y+broad*8.)*smoothstep(.62,.85,n.y)*(1.-zone.b);
	if(snow>.001){
		vec3 drift=texture(snow_02_diff,p/5.).rgb;
		color=mix(color,drift*vec3(.55,.58,.61),snow*.94);
		bump=mix(bump,(texture(snow_02_nor_gl,p/5.).xy*2.-1.)*.72,snow);
	}
	// Broken margins between exposed trail, leaf litter and wet banks.
	// Break the straight path edges with the luminance of the imported
	// leaf litter, leaving the central route readable in canopy shade.
	float litter=texture(forest_leaves_04,p.yx/1.55).g;
	float fringe=4.*zone.r*(1.-zone.r);
	float path=smoothstep(.05,.87,zone.r+(patch-.18)*.31+fringe*clamp((litter-.15)*1.45,-.20,.27));
	vec3 fines=texture(rocky_trail,p.yx/1.22).rgb;
	trail=mix(trail,fines,.32);
	color=mix(color,soil*vec3(.62,.54,.41),fringe*.46*(1.-snow)*(1.-zone.a));
	color=mix(color,mix(soil,trail,.8)*vec3(.58,.55,.51),path*(1.-snow*.4)*(1.-ash*.35));
	color=mix(color,mix(moss,soil,.37)*vec3(.38,.45,.39),smoothstep(.03,.6,soak)*(1.-zone.a));
	color=mix(color,moss*vec3(.52,.5,.42),soak*(1.-zone.a)*.8);
	// Cliffs take the rock from the side, so it does not smear down the face.
	// Extend side projection over the rounded lip using interpolated slopes.
	// Keep the transition continuous across adjacent terrain triangles.
	float steep=1.-smoothstep(.58,.91,n.y+.09*(patch-.32));
	vec3 relief=vec3(0.);
	if(steep>.001){
		vec3 w=pow(abs(n),vec3(4.));
		w/=w.x+w.z+.0001;
		vec3 rock=texture(cliff,spot.zy/6.).rgb*w.x+texture(cliff,spot.xy/6.).rgb*w.z;
		vec3 strata=texture(cliff,spot.zy/18.).rgb*w.x+texture(cliff,spot.xy/18.).rgb*w.z;
		rock=mix(rock,strata,.36);
		vec3 ledge=texture(mossy_rock,spot.zy/2.4).rgb*w.x+texture(mossy_rock,spot.xy/2.4).rgb*w.z;
		rock=mix(rock,ledge,.52*(1.-zone.b));
		vec2 side=texture(cliff_normal,spot.zy/6.).rg*2.-1.;
		vec2 front=texture(cliff_normal,spot.xy/6.).rg*2.-1.;
		relief=vec3(front.x*w.z,-side.y*w.x-front.y*w.z,side.x*w.x);
		rock=mix(mix(vec3(dot(rock,vec3(.3,.59,.11))),rock,.35),rock,zone.b);
		rock*=mix(vec3(.80,.77,.72),vec3(.65,.61,.55),zone.b);
		color=mix(color,rock,steep);
	}
	// Let the original leaf and trail scans break up the canopy edge.
	float shade=cover*(1.-steep)*(.86+.14*smoothstep(.04,.36,patch));
	color=mix(color,soil*vec3(.49,.43,.32),shade*.42*(1.-path)*(1.-snow)*(1.-zone.a));
	color*=mix(vec3(1.),vec3(.57,.64,.69),shade);
	color*=mix(vec3(1.),vec3(.68,.72,.76),shelter);
	// Expose the bank at the waterline in the low marsh instead of
	// tinting the entire island with one uniformly dry mud material.
	float bank=zone.a*(1.-smoothstep(.08,.94,spot.y+patch*.45));
	color=mix(color,mix(moss,soil,.52)*vec3(.28,.34,.25),bank*.74);
	float damp=smoothstep(.04,.88,soak+(patch-.18)*soak*.55);
	ALBEDO=color*(1.-.39*damp)*(1.-.12*wetness);

	NORMAL=normalize((VIEW_MATRIX*vec4(normalize(n+mix(vec3(bump.x,0.,-bump.y),relief*.57,steep)),0.)).xyz);
	ROUGHNESS=mix(.94,.48,max(damp,wetness*.55));
	SPECULAR=.2;
}
