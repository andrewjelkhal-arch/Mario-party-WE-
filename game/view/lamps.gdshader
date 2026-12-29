shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float power = 0.0;
void vertex() {
	// Local quads face the lens. Use the model basis length for their diameter.
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = mat4(vec4(size,0.,0.,0.),vec4(0.,size,0.,0.),vec4(0.,0.,size,0.),VIEW_MATRIX*MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p=UV*2.0-1.0;
	float dist=dot(p,p);
	float spill = exp(-5.3*dist)*0.16+exp(-31.0*dist)*0.48 + exp(-126.0*dist)*0.56;
	ALBEDO = COLOR.rgb;
	ALPHA = power*spill*COLOR.a*(1.0-smoothstep(0.65,1.0,dist));
}
