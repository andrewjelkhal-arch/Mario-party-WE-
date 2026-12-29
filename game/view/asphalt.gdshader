shader_type spatial;
render_mode cull_disabled;
// Coordinates follow the course, so the running line stays continuous
// through both hairpins. Small aggregate is fixed to the road surface.
uniform vec4 paint : source_color = vec4(0.19,0.24,0.31,1.0);
uniform vec4 lamps : source_color = vec4(0.055,0.16,0.20,1.0);
varying vec2 ground;
void vertex() {
	ground = VERTEX.xz;
}
float grit(vec2 p) {
	vec3 h=fract(vec3(p.xyx)*vec3(0.1043,0.1299,0.0987));
	h+=dot(h,h.yzx+33.33);
	return fract((h.x+h.y)*h.z);
}
void fragment() {
	float t=UV.x*6.2831853;
	float lane=UV.y;
	float inset=1.0-abs(lane);
	float edge=1.0-smoothstep(0.0,0.113,inset);
	float corner=pow(abs(sin(t)),6.0);
	// Narrow shadow against the curbs. Stray rain marks and rubber
	// are subtle enough to keep a moving projectile clear in low detail.
	float fine=grit(floor(ground*17.0))-0.5;
	float stone=grit(floor(ground*6.74))-0.5;
	float bend=lane+0.31*corner-0.115*sin(4.0*t);
	float tyre=abs(abs(bend)-0.237);
	float line=1.0-smoothstep(0.025,0.093,tyre);
	float rubber=corner*(0.07*line+0.063*(1.0-smoothstep(0.08,0.51,abs(bend))));
	float marks=0.054*stone+0.147*fine;
	float stops=abs(fract(UV.x*16.0+0.5)-0.5);
	float joint=1.0-smoothstep(0.0,0.011+fwidth(stops),stops);
	float glare=pow(max(0.0,cos(11.0*t-1.57)),10.0)*smoothstep(0.15,0.96,lane);
	ALBEDO=paint.rgb*(1.0+marks-0.39*edge-0.114*joint-rubber);
	ROUGHNESS=clamp(0.718+marks-0.245*glare,0.46,0.946);
	METALLIC=0.036;
	EMISSION=lamps.rgb*glare*0.55;
}
