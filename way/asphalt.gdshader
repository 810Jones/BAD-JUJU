shader_type spatial;
uniform sampler2D pavement : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D detail : hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D leaves : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D gravel : source_color,repeat_enable,filter_linear_mipmap;

void fragment(){
	vec2 metres=UV*vec2(23.,15.);
	vec2 side=min(metres,vec2(23.,15.)-metres);
	float edge=min(side.x,side.y);
	vec3 litter=texture(leaves,metres/3.).rgb;
	vec3 stones=texture(gravel,metres/3.).rgb;
	vec3 tar=texture(pavement,metres/vec2(3.3,3.)).rgb*vec3(.62,.62,.6);
	vec3 bump=texture(detail,metres/vec2(3.3,3.)).rgb;
	float wear=clamp(litter.g*2.+stones.r*.85,0.,1.);
	float shoulder=1.-smoothstep(.05,1.1,edge-wear*.55);
	if(edge<.04+wear*.46){discard;}
	ALBEDO=mix(tar,mix(stones,litter,.66)*vec3(.48,.44,.35),shoulder);
	NORMAL_MAP=bump;
	ROUGHNESS=.95;
	SPECULAR=.2;
}
