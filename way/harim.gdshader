shader_type spatial;
uniform sampler2D trail : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D needles : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D lichen : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D detail : hint_normal,repeat_enable,filter_linear_mipmap;
uniform vec3 origin;
varying vec3 at;
varying vec3 slope;
void vertex(){
	at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-origin;
	slope=abs(normalize(MODEL_NORMAL_MATRIX*NORMAL));
}
void fragment(){
	vec3 weight=pow(slope,vec3(4.));
	weight/=max(.001,dot(weight,vec3(1.)));
	vec3 stone=texture(trail,at.xz/3.5).rgb*weight.y
		+texture(trail,at.xy/4.).rgb*weight.z+texture(trail,at.zy/4.).rgb*weight.x;
	vec3 moss=texture(lichen,at.xz/6.).rgb;
	vec3 litter=texture(needles,at.xz/4.).rgb;
	float lane=max(1.-smoothstep(.8,3.6,abs(UV2.x)),(1.-smoothstep(.8,3.,abs(UV2.y)))*(1.-smoothstep(88.,94.,at.z)))*smoothstep(35.,41.,at.z)*(1.-smoothstep(199.,219.,at.z));
	float cover=smoothstep(.62,.93,slope.y)*(1.-smoothstep(42.,90.,at.y));
	vec3 ground=mix(stone*.56,mix(moss,litter,.68)*vec3(.67,.74,.72),cover);
	float bank=1.-smoothstep(5.,14.,length((at.xz-vec2(212.,116.))*vec2(1.,.48)));
	ground=mix(ground,mix(moss*.48,stone*.35,.38),bank);
	ALBEDO=mix(ground,stone*vec3(.78,.76,.73),lane);
	NORMAL_MAP=texture(detail,at.xz/3.5).rgb;
	NORMAL_MAP_DEPTH=.42*weight.y;
	ROUGHNESS=.9;
	SPECULAR=.23;
}
