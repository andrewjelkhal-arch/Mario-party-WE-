shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float circuit = 0.0;
uniform float harbour : hint_range(0,1) = 0.0;
uniform float dusk : hint_range(0,1) = 0.1;
uniform float night : hint_range(0,1) = 0.0;
uniform float tide_scale = 1.0;
varying vec2 pos;
void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}

float rand2(vec2 p) {
	return fract(sin(mod(dot(p,vec2(17.13,47.87)),6.283185))*1367.747);
}

void fragment() {
	float clock = TIME*tide_scale;
	vec2 p = pos;
	float swell = sin(0.19*p.x+0.48*p.y+clock*0.26)*0.16 + sin(p.x*0.35-p.y*0.772+clock*0.09)*0.13;
	float f=0.46+swell+0.19*sin(p.y*0.43+p.x*0.136+clock*0.071);
	vec3 sea = mix(vec3(0.001,0.033,0.077),vec3(0.004,0.16,0.193),f);
	vec3 eve = mix(vec3(0.009,0.012,0.082),vec3(0.047,0.064,0.182),f);
	vec3 deep = mix(vec3(0.0015,0.007,0.031),vec3(0.009,0.036,0.101),f);
	sea=mix(mix(sea,eve,dusk),deep,night);
	vec2 grid = vec2(p.x*0.72+p.y*0.47+clock*0.16, p.y*4.45+swell*0.74);
	float n = rand2(floor(grid));
	vec2 tile = abs(fract(grid)-0.5);
	float line = (1.0-smoothstep(0.27,0.5,tile.x))*(1.0-smoothstep(0.075,0.32,tile.y));
	float sparkle = smoothstep(0.4,0.95,sin(n*32.0+clock*1.38));
	sea += line*sparkle*step(0.68,n)*vec3(0.045,0.105,0.13);
	float path = abs(p.x+0.35*p.y-6.8+0.28*sin(p.y*5.0+clock*0.8));
	float glow = smoothstep(5.0,19.0,-p.y)*(1.0-smoothstep(2.0,17.0,path));
	vec3 sunset=mix(vec3(0.34,0.109,0.021),vec3(1.14,0.283,0.064),dusk);
	sea += glow*mix(sunset,vec3(0.053,0.115,0.237),night);
	sea += glow*line*sparkle*vec3(0.44,0.26,0.10);
	// Two fading lines of surf on the rounded quay. A darker strip grounds it.
	vec2 d=abs(p)-vec2(10.76,6.06);
	float edge=length(max(d,vec2(0.0)))+min(max(d.x,d.y),0.0)-5.58;
	// Oval breakwater of the motor circuit. The surf stays behind the rails.
	if(circuit>0.5){
		vec2 e=vec2(17.21,11.54);
		vec2 arc=p/e;
		edge=length(arc)*(length(arc)-1.0)/max(length(arc/e),0.001);
	}
	float scan=edge+sin(p.x*1.51+p.y*2.35-clock)*0.069+swell*0.4;
	float light=max(harbour,circuit)*(1.0-smoothstep(0.25,2.9,scan));
	float curl=1.0-smoothstep(0.031,0.107,abs(scan-0.38-sin(clock+p.x*0.83)*0.089));
	float echo=1.0-smoothstep(0.041,0.109,abs(scan-1.09+sin(p.y*0.58-clock)*0.15));
	sea*=1.0-0.49*light*(1.0-smoothstep(0.07,0.59,scan));
	sea+=light*mix(vec3(0.004,0.102,0.135),vec3(0.011,0.054,0.10),night);
	sea+=light*(curl+echo*0.26)*(0.24+sparkle*0.33)*vec3(0.056,0.248,0.293);
	ALBEDO=OUTPUT_IS_SRGB ? pow(max(sea,vec3(0.0)),vec3(1.0/2.2)) : sea;
}
