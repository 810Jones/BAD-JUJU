shader_type spatial;
uniform sampler2D forest_ground_04 : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D rocky_trail : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D forest_leaves_04 : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D mossy_rock : source_color,repeat_enable,filter_linear_mipmap;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	vec2 p=local.xz;
	vec3 soil=mix(texture(forest_ground_04,p/4.).rgb,texture(forest_leaves_04,p/3.).rgb,0.35);
	vec3 path=texture(rocky_trail,p/3.).rgb;
	vec3 wet=texture(mossy_rock,p/3.).rgb;
	ALBEDO=mix(mix(soil,path,smoothstep(0.1,0.8,UV.x)),wet,smoothstep(0.1,0.8,UV.y));
	ROUGHNESS=0.92;
}
