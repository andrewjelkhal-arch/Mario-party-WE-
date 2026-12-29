shader_type spatial;
// A light painted on the tile gets occluded by a buyer or building.
// Antialias the bevel even on the smaller browser 3D buffer.
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
uniform vec4 trim : source_color = vec4(1.0);
uniform float wash = 0.0;
void fragment() {
	vec2 q = abs(UV * 2.0 - 1.0) - vec2(0.756);
	float r = min(max(q.x,q.y),0.) + length(max(q,vec2(0.0))) - 0.082;
	float w = clamp(fwidth(r)*0.46,0.011,0.068);
	float channel = 1.0 - smoothstep(0.045-w, 0.045+w, abs(r));
	float edge = 1.0 - smoothstep(0.153-w, 0.153+w, abs(r));
	ALBEDO = mix(vec3(0.008,0.022,0.036),trim.rgb * 1.65,max(channel,step(r,-0.18)));
	ALPHA = trim.a * max(edge, wash*step(r,0.0));
}
