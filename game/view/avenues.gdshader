shader_type spatial;
render_mode unshaded, fog_disabled;
uniform bool evening=false;
varying vec2 position_xz;
void vertex(){
	position_xz=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment(){
	vec2 p=position_xz;
	vec2 n=p/vec2(5.25,5.62);
	vec2 d=abs(fract(n)-0.5);
	float avenue=1.0-smoothstep(0.072,0.157,min(d.x,d.y));
	float paint=1.0-smoothstep(.010,.029,min(d.x,d.y));
	float walkers=step(0.75,fract((floor(n.x*3.7)+floor(n.y*3.7))*0.443));
	float radial=smoothstep(18.,96.,length(p));
	vec3 surface=mix(vec3(.39,.086,.128),vec3(.87,.24,.117),radial);
	vec3 tint=vec3(1.,.59,.225);
	if(evening){
		surface=mix(vec3(.030,.012,.126),vec3(.118,.018,.206),radial);
		tint=vec3(.27,.103,.76);
	}
	vec3 linear_color=surface*(1.-0.39*avenue)+tint*(0.095+walkers*.23)*paint;
	ALBEDO=OUTPUT_IS_SRGB ? pow(linear_color,vec3(1./2.2)) : linear_color;
}
