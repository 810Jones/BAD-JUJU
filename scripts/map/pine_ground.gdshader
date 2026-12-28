shader_type spatial;
uniform sampler2D forest_ground_04 : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D rocky_trail : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D forest_leaves_04 : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D mossy_rock : source_color,repeat_enable,filter_linear_mipmap;
uniform float wetness = 0.0;
varying vec3 local;
varying float grade;
void vertex(){local=VERTEX;grade=abs(NORMAL.y);}
void fragment(){
	vec2 p=local.xz;
	vec3 soil=mix(texture(forest_ground_04,p/4.).rgb,texture(forest_leaves_04,p/3.).rgb,0.35);
	vec3 path=texture(rocky_trail,p/3.).rgb;
	vec3 wet=texture(mossy_rock,p/3.).rgb;
	ALBEDO=mix(mix(soil,path,smoothstep(0.1,0.8,UV.x)),wet,smoothstep(0.1,0.8,UV.y));
	float dry=1.0-smoothstep(24.,40.,distance(p,vec2(67.,-62.)));
	float jungle=smoothstep(12.,74.,-p.y)*smoothstep(-14.,40.,-p.x);
	ALBEDO=mix(ALBEDO,path*vec3(0.83,0.64,0.49),dry);
	ALBEDO=mix(ALBEDO,wet*vec3(.52,.78,.49),jungle*.68*(1.-UV.x));
	// Rain settles on level low ground, excluding the river mask.
	float low=(1.-smoothstep(-.35,.55,local.y))*smoothstep(.982,.999,grade);
	float damp=low*(1.-smoothstep(.01,.12,UV.y))*wetness*(1.-dry);
	float pool=smoothstep(.18,.58,damp*texture(rocky_trail,p/13.).r*4.);
	ALBEDO*=1.-.37*pool;
	ROUGHNESS=mix(.92,.32,pool);
	SPECULAR=.24;
}
