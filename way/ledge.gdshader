shader_type spatial;
uniform sampler2D cliff : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D detail : hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D snow : source_color,repeat_enable,filter_linear_mipmap;
uniform vec3 origin;
varying vec3 p;
varying vec3 n;
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-origin;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec3 w=pow(abs(n),vec3(4.));
	w/=max(.001,dot(w,vec3(1.)));
	vec3 stone=texture(cliff,p.zy/6.).rgb*w.x+texture(cliff,p.xz/6.).rgb*w.y+texture(cliff,p.xy/6.).rgb*w.z;
	vec3 layer=texture(cliff,p.zy/18.).rgb*w.x+texture(cliff,p.xz/18.).rgb*w.y+texture(cliff,p.xy/18.).rgb*w.z;
	ALBEDO=mix(stone,layer,.52)*vec3(.65,.61,.55);
	if(p.y>76.){
		float cap=smoothstep(78.,92.,p.y)*smoothstep(.28,.86,normalize(n).y);
		vec3 slate=vec3(dot(ALBEDO,vec3(.30,.59,.11)))*vec3(.74,.81,.91);
		ALBEDO=mix(slate,texture(snow,p.xz/5.).rgb*vec3(.55,.58,.61),cap*.94);
	}
	vec2 side=texture(detail,p.zy/6.).rg*2.-1.;
	vec2 front=texture(detail,p.xy/6.).rg*2.-1.;
	vec3 relief=vec3(front.x*w.z,-side.y*w.x-front.y*w.z,side.x*w.x);
	NORMAL=normalize((VIEW_MATRIX*vec4(normalize(n+relief*.57),0.)).xyz);
	ROUGHNESS=.92;
	SPECULAR=.16;
}
