shader_type spatial;
render_mode cull_disabled;
// River, streams, falls, lakes and swamp, all from the map's own water surface.
uniform sampler2D ground : filter_nearest,repeat_disable;
uniform sampler2D level : filter_nearest,repeat_disable;
uniform sampler2D paint : filter_linear,repeat_disable;
uniform vec2 corner;
uniform vec3 origin;
uniform sampler2D panorama : filter_linear_mipmap,repeat_enable;
uniform sampler2D surface_detail : hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D spray : repeat_enable,filter_linear_mipmap;
varying vec3 spot;
varying float here;
varying float under;
varying float drop;

float top(ivec2 c,float other){float h=texelFetch(level,clamp(c,ivec2(0),textureSize(level,0)-1),0).r;return h>-50.?h:other;}
void vertex(){
	vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-origin;
	ivec2 c=ivec2(round(world.xz-corner));
	float h=texelFetch(level,clamp(c,ivec2(0),textureSize(level,0)-1),0).r;
	here=h>-50.?1.:0.;
	h=max(h,-20.);
	float bed=texelFetch(ground,clamp(c,ivec2(0),textureSize(ground,0)-1),0).r;
	under=h-bed;
	vec2 fall=vec2(top(c-ivec2(1,0),h)-top(c+ivec2(1,0),h),top(c-ivec2(0,1),h)-top(c+ivec2(0,1),h))*.5;
	drop=length(fall);
	VERTEX.y=h;
	NORMAL=normalize(vec3(fall.x,1.,fall.y));
	spot=vec3(world.x,h,world.z);
}
void fragment(){
	if(here<.999||under<-.35) discard;
	float marsh=texture(paint,(spot.xz-corner+.5)/vec2(textureSize(paint,0))).a;
	vec2 rip=vec2(sin(spot.x*1.7+TIME*.9)+sin(spot.z*2.3-TIME*.7),cos(spot.z*1.9+TIME*.8)+sin(spot.x*2.9+TIME))*.012*(1.-marsh*.7);
	// Reuse the fine wind-scoured relief from the ridge at two scales.
	vec2 flow=vec2(.096,.037)*TIME*(1.-.77*marsh);
	vec2 detail=texture(surface_detail,(spot.xz+flow)/5.4).rg*2.-1.;
	vec2 crosswind=texture(surface_detail,(spot.zx-flow)/2.7).gr*2.-1.;
	rip+=(detail+.48*crosswind)*mix(.21,.065,marsh)*smoothstep(.0,.42,under);
	vec3 n=normalize(NORMAL+(VIEW_MATRIX*vec4(rip.x,0.,rip.y,0.)).xyz);
	NORMAL=n;
	float deep=smoothstep(0.,1.1,under);
	vec3 color=mix(mix(vec3(.085,.18,.16),vec3(.032,.115,.135),deep),mix(vec3(.17,.23,.14),vec3(.06,.10,.07),smoothstep(.4,.95,under)),marsh);
	vec3 r=normalize(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n));
	vec3 sky=textureLod(panorama,vec2(atan(r.x,-r.z)/TAU+.5,acos(clamp(r.y,-1.,1.))/PI),2.).rgb;
	float grazing=pow(1.-clamp(dot(VIEW,n),0.,1.),3.);
	color=mix(color,sky/(vec3(1.)+sky),(.065+.45*grazing)*(1.-marsh*.6));
	ALPHA=clamp(mix(.45,.86,deep)+marsh*.12+grazing*.15,0.,1.)*smoothstep(-.02,.10,under);
	ROUGHNESS=mix(.23,.44,marsh);
	// Use the waterfall spray texture along exposed, moving shallows.
	float rush=smoothstep(.18,1.15,drop);
	float bank=(1.-smoothstep(.04,.48,under))*(1.-marsh)*smoothstep(.025,.18,drop);
	float froth=bank*smoothstep(.19,.71,texture(spray,spot.xz/3.8-flow).r);
	color=mix(color,vec3(.42,.52,.49),froth*.48);
	ROUGHNESS+=.16*bank+.19*rush;
	ALPHA=mix(ALPHA,.85,froth*.55);
	if(rush>.001){
		vec2 uv=vec2(spot.x+spot.z*.35,spot.y-spot.z*.2+TIME*5.);
		float foam=.55*texture(spray,uv/vec2(.83,19.)).r+.5*texture(spray,(uv+vec2(.7,TIME*2.))/vec2(1.71,31.)).r+.45*texture(spray,(uv+vec2(3.1,TIME))/vec2(5.3,13.)).r;
		color=mix(color,vec3(.41,.47,.48),rush*clamp(.18+foam*.86,0.,.94));
		ALPHA=mix(ALPHA,.95,rush);
	}
	ALBEDO=color;
}
