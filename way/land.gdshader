shader_type spatial;
// Lifts flat tiles onto the map's ground and paints it by region.
uniform sampler2D ground : filter_nearest,repeat_disable;
uniform sampler2D level : filter_nearest,repeat_disable;
uniform sampler2D paint : filter_linear,repeat_disable;
uniform vec2 corner;
uniform vec3 origin;
uniform sampler2D forest_ground_04 : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D forest_leaves_04 : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D mossy_rock : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D rocky_trail : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D rock_detail : hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D grass : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D mud : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D cliff : source_color,repeat_enable,filter_linear_mipmap;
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
	vec3 trail=texture(rocky_trail,p/3.).rgb;
	vec3 soil=mix(texture(forest_ground_04,p/4.).rgb,texture(forest_leaves_04,p/3.).rgb,.35);
	vec3 turf=texture(grass,p/3.).rgb;
	vec3 moss=texture(mossy_rock,p/3.).rgb;
	// Pine forest: needles showing through moss and grass.
	vec3 needles=mix(vec3(dot(soil,vec3(.3,.59,.11))),soil,.6)*vec3(.72,.80,.52);
	vec3 color=mix(needles,mix(turf,moss,.5)*vec3(.50,.68,.36),smoothstep(.2,.55,broad)*.8);
	color=mix(color,mix(moss*vec3(.5,.78,.42),turf*vec3(.55,.85,.42),.5),zone.g*.85);
	color=mix(color,trail*vec3(.56,.5,.45),zone.b);
	color=mix(color,texture(mud,p/4.).rgb*vec3(.5,.5,.36),zone.a);
	// Harim: bare stone, then snow on what lies flat.
	float high=smoothstep(50.,64.,spot.y+broad*9.)*(1.-zone.b);
	vec3 stone=vec3(dot(trail,vec3(.3,.59,.11)))*vec3(.94,.92,.88);
	color=mix(color,stone,high*.9);
	float snow=smoothstep(80.,92.,spot.y+broad*8.)*smoothstep(.62,.85,n.y)*(1.-zone.b);
	color=mix(color,vec3(.80,.83,.87),snow*.9);
	color=mix(color,trail*vec3(.78,.72,.62),smoothstep(.15,.7,zone.r)*(1.-snow*.4));
	color=mix(color,moss*vec3(.52,.5,.42),soak*(1.-zone.a)*.8);
	// Cliffs take the rock from the side, so it does not smear down the face.
	float steep=1.-smoothstep(.62,.80,n.y);
	if(steep>.001){
		vec3 w=pow(abs(n),vec3(4.));
		w/=w.x+w.z+.0001;
		vec3 rock=texture(cliff,spot.zy/6.).rgb*w.x+texture(cliff,spot.xy/6.).rgb*w.z;
		rock=mix(mix(vec3(dot(rock,vec3(.3,.59,.11))),rock,.35),rock,zone.b);
		rock*=mix(vec3(.80,.77,.72),vec3(.62,.50,.42),zone.b);
		color=mix(color,rock,steep);
	}
	ALBEDO=color*(1.-.35*soak)*(1.-.12*wetness);
	vec2 bump=(texture(rock_detail,p/3.).xy*2.-1.)*(.35+.4*zone.b);
	NORMAL=normalize((VIEW_MATRIX*vec4(normalize(n+vec3(bump.x,0.,-bump.y)),0.)).xyz);
	ROUGHNESS=mix(.94,.6,max(soak*.7,wetness*.3));
	SPECULAR=.2;
}
