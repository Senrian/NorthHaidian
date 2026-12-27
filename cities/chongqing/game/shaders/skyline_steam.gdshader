shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

void vertex(){
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(
		INV_VIEW_MATRIX[0]*length(MODEL_MATRIX[0].xyz),
		INV_VIEW_MATRIX[1]*length(MODEL_MATRIX[1].xyz),
		INV_VIEW_MATRIX[2],
		MODEL_MATRIX[3]);
}

void fragment(){
	vec2 d=UV-.5;
	float density=exp(-27.*dot(d,d));
	ALBEDO=vec3(.934,.856,.771);
	ALPHA=density*.171;
}
