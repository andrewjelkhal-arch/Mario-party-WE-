shader_type spatial;
render_mode unshaded, cull_disabled;

varying vec2 pos;
void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}

float rand2(vec2 p) {
	return fract(sin(mod(dot(p,vec2(17.13,47.87)),6.283185))*1367.747);
}

void fragment() {
	vec2 p = pos;
	float f = sin(0.19*p.x + 0.48*p.y + TIME*0.26)*0.38 + 0.5;
	vec3 sea = mix(vec3(0.001,0.032,0.078),vec3(0.004,0.138,0.165),f);
	vec2 grid = vec2(p.x*0.84 + p.y*0.36 + TIME*0.16, p.y*5.1);
	float n = rand2(floor(grid));
	vec2 tile = abs(fract(grid)-0.5);
	float line = (1.0-smoothstep(0.32,0.48,tile.x))*(1.0-smoothstep(0.12,0.37,tile.y));
	float sparkle = smoothstep(0.4,0.95,sin(n*32.0+TIME*1.38));
	sea += line*sparkle*step(0.73,n)*vec3(0.038,0.102,0.11);
	float glow = smoothstep(6.0,23.0,-p.y)*smoothstep(-3.0,12.0,p.x);
	sea += glow*vec3(0.32,0.093,0.014);
	ALBEDO = sea;
}
