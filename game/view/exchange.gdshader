shader_type spatial;
render_mode unshaded;
// Each façade is one box. The four instance channels determine floor
// count, the number of bays, the setbacks and the office lights.
uniform bool evening=false;
varying vec3 local;
varying vec3 normal;
varying vec4 office;
void vertex(){
	local=VERTEX;
	normal=NORMAL;
	office=INSTANCE_CUSTOM;
}
float rand2(vec2 p){
	vec3 q=fract(vec3(p.xy,p.y)*vec3(0.1369,0.1791,0.1625));
	q+=dot(q,q.yzx+32.9);
	return fract((q.x+q.y)*q.z);
}
void fragment(){
	float side=step(0.8,abs(normal.x));
	float cap=step(0.7,abs(normal.y));
	float x=mix(local.x,local.z,side)+0.50;
	float y=local.y+0.5;
	vec2 bay=vec2(x*office.y,y*office.x);
	vec2 f=fract(bay);
	vec2 ray=clamp(fwidth(bay)*0.50,vec2(0.012),vec2(0.49));
	float v=office.z;
	float c=office.w;
	float stripe=step(0.7,v);
	float pier=0.06+0.032*stripe;
	float sill=0.14+0.045*step(v,0.39);
	float frame=smoothstep(pier-ray.x,pier+ray.x,abs(f.x-0.5))*smoothstep(sill-ray.y,sill+ray.y,abs(f.y-0.5));
	float corner=1.0-smoothstep(0.005,0.05,min(x,1.0-x));
	float shade=mix(0.36,1.0,smoothstep(0.0,0.99,y));
	float cloud=0.87+0.20*cos(5.8*y+4.2*c);
	float bevel=mix(0.68,1.0,step(0.0,normal.z+normal.x));
	float glint=smoothstep(0.25,0.82,1.0-abs(2.32*y+x-1.88));
	vec3 border=mix(vec3(.234,.043,.089),vec3(.40,.17,.125),c);
	vec3 windows=mix(vec3(.049,.025,.084),vec3(.14,.051,.148),v);
	vec3 light=vec3(.85,.43,.14);
	if(evening){
		border=mix(vec3(.015,.024,.13),vec3(.15,.04,.21),c);
		windows=mix(vec3(.007,.014,.057),vec3(.023,.016,.104),v);
		light=mix(vec3(.85,.27,.145),vec3(.12,.42,.88),v);
	}
	float sunbeam=0.28*glint*side;
	windows=mix(windows,border,sunbeam)*cloud;
	float on=rand2(floor(bay)+vec2(v*111.0,c*237.0)+side*27.0);
	float lit=smoothstep(0.83,0.95,on)*(0.22+0.68*on);
	windows=mix(windows,light,lit);
	float trim=max(1.0-frame,corner);
	vec3 surface=mix(windows,border,trim);
	surface=mix(surface,border*1.23,cap);
	vec3 linear_color=surface*shade*mix(1.0,0.78,side)*bevel;
	ALBEDO=OUTPUT_IS_SRGB ? pow(linear_color,vec3(1.0/2.2)) : linear_color;
}
