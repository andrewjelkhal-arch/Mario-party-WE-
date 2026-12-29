shader_type spatial;
// Stamped steel sectors, a brushed center plate and the small brass scales
// around the vault. Keep all markings in the coordinate system of the roof.
uniform vec4 steel : source_color = vec4(0.09,0.27,0.39,1.);
uniform vec4 hub : source_color = vec4(0.06,0.18,0.27,1.);
uniform vec4 rail : source_color = vec4(0.71,0.48,0.21,1.);
uniform vec4 border : source_color = vec4(0.95,0.60,0.19,1.);
uniform vec4 inset : source_color = vec4(0.13,0.17,0.22,1.);
uniform float danger=0.0;
uniform bool night=false;
varying vec2 point;
varying float side;
void vertex(){
	point=VERTEX.xz;
	side=NORMAL.y;
}
float grain(vec2 p){
	vec3 h=fract(vec3(p.xyx)*vec3(0.1031,0.1137,0.1379));
	h+=dot(h,h.zyx+31.7);
	return fract((h.x+h.y)*h.z);
}
float band(float a,float width,float aa){
	return 1.0-smoothstep(max(0.0,width-aa),width+aa,abs(a));
}
void fragment(){
	float r=length(point);
	float aa=max(0.0005,0.57*fwidth(r));
	float theta=atan(point.x+0.000001,point.y)*0.1591549431;
	float ang=abs(fract(theta*16.+0.5)-0.5)*r;
	float seam=band(ang,0.006,aa*2.55)*smoothstep(0.51,0.59,r);
	float pits=grain(floor(point*87.0))-0.5;
	float striping=sin(r*571.0)*0.019;
	float buffer=1.0-0.10*pow(1.-abs(r-0.56),17.);
	float panels=mix(0.89,1.07,fract(floor(theta*16.0)*0.5)*2.0);
	float shine=cos(theta*12.5664-0.1)*0.20+0.91;
	vec3 gold=rail.rgb*shine;
	vec3 base=mix(hub.rgb,steel.rgb,smoothstep(0.437,0.456,r));
	base*=mix(1.,panels,smoothstep(0.495,0.59,r));
	base*=buffer*(1.+pits*0.129+striping-seam*0.29);
	float recess=max(band(r-0.453,0.033,aa),band(r-0.858,0.038,aa));
	base=mix(base,inset.rgb,0.80*recess);
	float rail1=band(abs(r-0.453)-0.031,0.004,aa);
	float rail2=band(abs(r-0.858)-0.037,0.004,aa);
	float index=abs(fract(theta*96.+0.5)-0.5);
	float marks=band(index,0.076,aa*13.)*band(r-0.857,0.016,aa);
	float blocks=band(ang,0.024,aa*2.)*band(r-0.813,0.066,aa);
	float inlays=max(0.55*marks,blocks);
	float gold_mask=max(max(rail1,rail2),inlays);
	base=mix(base,gold,gold_mask);
	float shoulder=smoothstep(0.915-aa,0.915+aa,r);
	float slope=abs(fract(theta*40.+(r-0.955)*2.7+0.5)-0.5);
	float tile=band(slope,0.443,aa*6.36)*band(r-0.954,0.029,aa);
	base=mix(base,inset.rgb,shoulder);
	base=mix(base,gold*0.615,tile);
	float glass=band(slope,0.294,aa*6.36)*band(r-0.953,0.012,aa);
	float fine=max(band(r-0.917,0.004,aa),band(r-0.993,0.006,aa));
	base=mix(base,gold,fine);
	vec3 lamp=mix(border.rgb,vec3(1.0,0.064,0.02),danger);
	if(side<0.5) {
		base=inset.rgb;
		glass=0.;
		gold_mask=0.;
	}
	float trim=max(gold_mask,tile);
	float sheen=0.084*pow(max(0.,cos(18.849*theta-0.12)),8.)*smoothstep(0.4,0.87,r);
	ALBEDO=base*(1.+sheen);
	ROUGHNESS=clamp(0.67+pits*0.113-0.16*trim,0.32,0.99);
	METALLIC=0.12+0.36*trim;
	EMISSION=glass*lamp*1.50+gold_mask*rail.rgb*(night ? 0.61 : 0.27);
}
