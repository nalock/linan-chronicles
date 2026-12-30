shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;

uniform sampler2D atlas_tex : source_color, filter_linear_mipmap;
uniform vec2 grid_size = vec2(10.0, 10.0);

varying vec2 v_uv;

void vertex() {
	// INSTANCE_CUSTOM: x = col (0..9), y = row (0..9), z = walk_phase, w = flip_x (-1 or +1)
	float col = floor(INSTANCE_CUSTOM.x + 0.5);
	float row = floor(INSTANCE_CUSTOM.y + 0.5);
	float flip = INSTANCE_CUSTOM.w < 0.0 ? -1.0 : 1.0;

	vec2 local_uv = UV;
	if (flip < 0.0) {
		local_uv.x = 1.0 - local_uv.x;
	}
	v_uv = (vec2(col, row) + local_uv) / grid_size;

	// Cylindrical Y-axis billboard (always faces camera horizontally, stays upright on ground)
	vec3 cam_right = vec3(VIEW_MATRIX[0][0], VIEW_MATRIX[1][0], VIEW_MATRIX[2][0]);
	vec3 world_pos = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float scale_x = length(MODEL_MATRIX[0].xyz);
	float scale_y = length(MODEL_MATRIX[1].xyz);

	// Subtle walking bounce animation
	float bob = abs(sin(TIME * 5.2 + INSTANCE_CUSTOM.z)) * 0.08;
	vec3 billboard_pos = world_pos + cam_right * (VERTEX.x * scale_x) + vec3(0.0, (VERTEX.y + 0.5) * scale_y + bob, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(billboard_pos, 1.0);
	NORMAL = normalize(CAMERA_POSITION_WORLD - world_pos);
}

void fragment() {
	vec4 c = texture(atlas_tex, v_uv);
	if (c.a < 0.45) {
		discard;
	}
	ALBEDO = c.rgb;
	ROUGHNESS = 0.78;
	ALPHA = 1.0;
}
