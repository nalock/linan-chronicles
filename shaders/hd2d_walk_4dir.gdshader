shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;

uniform sampler2D sheet_tex : source_color, filter_linear_mipmap;
uniform float frame_col = 0.0; // 0..3
uniform float frame_row = 0.0; // 0=front, 1=back, 2=right, 3=left

varying vec2 v_uv;
varying vec2 v_local_uv;

void vertex() {
	v_local_uv = UV;
	v_uv = (vec2(frame_col, frame_row) + UV) / vec2(4.0, 4.0);

	// Y-axis cylindrical billboard facing camera
	vec3 cam_right = vec3(VIEW_MATRIX[0][0], VIEW_MATRIX[1][0], VIEW_MATRIX[2][0]);
	vec3 world_pos = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	vec3 bpos = world_pos + cam_right * (VERTEX.x * sx) + vec3(0.0, VERTEX.y * sy, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(bpos, 1.0);
}

void fragment() {
	vec4 c = texture(sheet_tex, v_uv);
	if (c.a < 0.42) {
		discard;
	}
	float nx = clamp((v_local_uv.x - 0.5) * 2.0, -0.9, 0.9);
	float nz = sqrt(max(0.1, 1.0 - nx * nx));
	NORMAL = normalize(vec3(nx, 0.15, nz));

	float foot_ao = mix(0.72, 1.0, smoothstep(1.0, 0.80, v_local_uv.y));
	float rim = pow(abs(nx), 2.3) * (1.0 - smoothstep(0.55, 0.95, v_local_uv.y)) * 0.20;
	ALBEDO = clamp(c.rgb * foot_ao + vec3(0.98, 0.86, 0.62) * rim, vec3(0.02), vec3(0.98));
	ROUGHNESS = 0.72;
	METALLIC = 0.03;
	SPECULAR = 0.28;
}
