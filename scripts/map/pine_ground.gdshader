shader_type spatial;
uniform sampler2D forest_ground_04 : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D rocky_trail : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D forest_leaves_04 : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D mossy_rock : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D grass_ground_diff : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D grass_ground_nor_gl : hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D mud_cracked_dry_riverbed_002_diff : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D mud_cracked_dry_riverbed_002_nor_gl : hint_normal,repeat_enable,filter_linear_mipmap;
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
	float glade=1.-smoothstep(10.,20.,length((p-vec2(-28.,73.))*vec2(.76,1.12)));
	NORMAL_MAP=vec3(.5,.5,1.);
	if(glade>.001){
		ALBEDO=mix(ALBEDO,texture(grass_ground_diff,p/3.).rgb*.76,glade*(1.-UV.x));
		NORMAL_MAP=mix(NORMAL_MAP,texture(grass_ground_nor_gl,p/3.).rgb,glade*.52);
	}
	float dry=1.0-smoothstep(24.,40.,distance(p,vec2(67.,-62.)));
	float jungle=smoothstep(12.,74.,-p.y)*smoothstep(-14.,40.,-p.x);
	ALBEDO=mix(ALBEDO,path*vec3(.58,.54,.49),dry);
	ALBEDO=mix(ALBEDO,wet*vec3(.52,.78,.49),jungle*.68*(1.-UV.x));
	if(UV2.x>.001){
		ALBEDO=mix(ALBEDO,texture(mud_cracked_dry_riverbed_002_diff,p/4.).rgb*.78,UV2.x);
		NORMAL_MAP=mix(NORMAL_MAP,texture(mud_cracked_dry_riverbed_002_nor_gl,p/4.).rgb,UV2.x*.75);
	}
	// Rain settles on level low ground, excluding the river mask.
	float low=(1.-smoothstep(-.35,.55,local.y))*smoothstep(.982,.999,grade);
	float damp=low*(1.-smoothstep(.01,.12,UV.y))*wetness*(1.-dry);
	float pool=smoothstep(.18,.58,damp*texture(rocky_trail,p/13.).r*4.);
	ALBEDO*=1.-.37*pool;
	ROUGHNESS=mix(.92,.32,pool);
	SPECULAR=.24;
}
