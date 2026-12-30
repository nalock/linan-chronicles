shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;

uniform sampler2D atlas_tex : source_color, filter_linear_mipmap;
uniform vec2 grid_size = vec2(10.0, 10.0);

varying vec2 v_uv;
varying vec2 v_local_uv;

void vertex() {
	// INSTANCE_CUSTOM: x = col (0..9), y = row (0..9), z = walk_phase, w = flip_x (-1 or +1)
	float col = floor(INSTANCE_CUSTOM.x + 0.5);
	float row = floor(INSTANCE_CUSTOM.y + 0.5);
	float flip = INSTANCE_CUSTOM.w < 0.0 ? -1.0 : 1.0;

	vec2 local_uv = UV;
	if (flip < 0.0) {
		local_uv.x = 1.0 - local_uv.x;
	}
	v_local_uv = local_uv;
	v_uv = (vec2(col, row) + local_uv) / grid_size;

	// Cylindrical Y-axis billboard with subtle walking bob & upper-body sway
	vec3 cam_right = vec3(VIEW_MATRIX[0][0], VIEW_MATRIX[1][0], VIEW_MATRIX[2][0]);
	vec3 world_pos = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float scale_x = length(MODEL_MATRIX[0].xyz);
	float scale_y = length(MODEL_MATRIX[1].xyz);

	float phase = TIME * 5.2 + INSTANCE_CUSTOM.z;
	float bob = abs(sin(phase)) * 0.08;
	float top_w = clamp(VERTEX.y + 0.5, 0.0, 1.0);
	float sway = sin(phase) * 0.035 * top_w;
	vec3 billboard_pos = world_pos + cam_right * ((VERTEX.x + sway) * scale_x) + vec3(0.0, (VERTEX.y + 0.5) * scale_y + bob, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(billboard_pos, 1.0);
}

void fragment() {
	vec4 c = texture(atlas_tex, v_uv);
	if (c.a < 0.45) {
		discard;
	}
	// 圆柱立体法线 + 脚底环境光遮蔽 + 暖金轮廓光，彻底告别扁平纸片感
	float nx = clamp((v_local_uv.x - 0.5) * 2.1, -0.92, 0.92);
	float nz = sqrt(max(0.08, 1.0 - nx * nx));
	float ny = clamp((0.45 - v_local_uv.y) * 0.42, -0.3, 0.4);
	NORMAL = normalize(vec3(nx, ny, nz));

	float foot_ao = mix(0.66, 1.0, smoothstep(1.0, 0.78, v_local_uv.y));
	float rim = pow(abs(nx), 2.2) * (1.0 - smoothstep(0.55, 0.95, v_local_uv.y)) * 0.22;
	ALBEDO = clamp(c.rgb * foot_ao + vec3(0.98, 0.86, 0.62) * rim, vec3(0.02), vec3(0.98));
	ROUGHNESS = 0.72;
	METALLIC = 0.03;
	SPECULAR = 0.30;
	ALPHA = 1.0;
}
