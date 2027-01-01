shader_type spatial;
uniform sampler2D cliff : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D path : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D moss : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D detail : hint_normal,repeat_enable,filter_linear_mipmap;
varying vec3 p;
varying vec3 grade;
void vertex(){
	p=VERTEX;
	grade=abs(NORMAL);
}
void fragment(){
	vec3 w=pow(grade,vec3(3.));
	w/=max(.001,w.x+w.y+w.z);
	vec3 ledge=texture(cliff,p.zy/8.).rgb*w.x+texture(cliff,p.xy/8.).rgb*w.z+texture(cliff,p.xz/8.).rgb*w.y;
	vec3 trail=texture(path,p.xz/3.6).rgb;
	vec3 bank=texture(moss,p.xz/4.7).rgb;
	float levelness=smoothstep(.56,.94,grade.y);
	float damp=smoothstep(.0,3.,p.y)*(1.-smoothstep(5.,11.,p.y));
	ALBEDO=mix(ledge*.65,mix(trail*.73,bank*.74,damp*.8),levelness);
	NORMAL_MAP=texture(detail,p.xz/3.6).rgb;
	NORMAL_MAP_DEPTH=.52*levelness;
	ROUGHNESS=.9;
	SPECULAR=.2;
}
