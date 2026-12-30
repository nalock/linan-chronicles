shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;

uniform sampler2D char_tex : source_color, filter_linear_mipmap;
uniform float sway_amp = 0.015;
uniform float sway_speed = 2.6;

varying vec2 v_uv;

void vertex() {
	v_uv = UV;
	// 柔和呼吸/袍袖微动（脚底固定不动，上半身微幅呼吸）
	float top_w = clamp(1.0 - UV.y, 0.0, 1.0);
	float breath = sin(TIME * sway_speed) * sway_amp * top_w;
	VERTEX.y += breath;
	VERTEX.x += cos(TIME * sway_speed * 0.7) * sway_amp * 0.4 * top_w;

	// Y-axis cylindrical billboard facing camera
	vec3 cam_right = vec3(VIEW_MATRIX[0][0], VIEW_MATRIX[1][0], VIEW_MATRIX[2][0]);
	vec3 world_pos = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	vec3 bpos = world_pos + cam_right * (VERTEX.x * sx) + vec3(0.0, VERTEX.y * sy, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(bpos, 1.0);
}

void fragment() {
	vec4 c = texture(char_tex, v_uv);
	if (c.a < 0.42) {
		discard;
	}
	// 圆柱体积法线：打破纸片平板感，呈现立体受光弧度
	float nx = clamp((v_uv.x - 0.5) * 2.1, -0.92, 0.92);
	float nz = sqrt(max(0.08, 1.0 - nx * nx));
	float ny = clamp((0.45 - v_uv.y) * 0.45, -0.3, 0.4);
	NORMAL = normalize(vec3(nx, ny, nz));

	// 脚底接地环境光遮蔽（AO）+ 边缘暖金天光轮廓（Rim）
	float foot_ao = mix(0.68, 1.0, smoothstep(1.0, 0.78, v_uv.y));
	float rim = pow(abs(nx), 2.2) * (1.0 - smoothstep(0.55, 0.95, v_uv.y)) * 0.24;
	vec3 col = c.rgb * foot_ao + vec3(0.98, 0.86, 0.62) * rim;

	ALBEDO = clamp(col, vec3(0.02), vec3(0.98));
	ROUGHNESS = 0.72;
	METALLIC = 0.04;
	SPECULAR = 0.32;
}
