shader_type canvas_item;
// 《临安风云》宋代工笔全身像 2D 假 Live2D 分区骨骼微动着色器
// 按标准全身像解剖 UV 分区驱动：双靴锁地(0.90..1.0) / 袍摆广袖微拂(0.45..0.90) / 胸肩呼吸与作揖(0.26..0.60) / 头部独立微倾点头(0.0..0.26)

uniform float u_time = 0.0;
uniform float u_phase = 0.0;
uniform float u_bow = 0.0;        // 0..1 拱手作揖/躬身行礼幅度
uniform float u_nod = 0.0;        // -1..1 点头奏对幅度
uniform float u_salute = 0.0;     // 0..1 抬笏/抱拳微举幅度
uniform float u_hover = 0.0;      // 0..1 鼠标悬停微亮
uniform float u_depth_dim = 0.0;  // 0..0.25 远处大臣柔和景深暗化
uniform vec4 u_ambient_tint : source_color = vec4(1.0, 0.96, 0.89, 1.0);

void fragment() {
	vec2 uv = UV;
	float t = u_time + u_phase;

	// 1. 脚踝以下严格锁地（绝不漂浮滑步）
	float ground_mask = 1.0 - smoothstep(0.84, 0.95, uv.y);

	// 2. 胸腔与双肩自然呼吸起伏
	float chest_mask = smoothstep(0.62, 0.42, uv.y) * smoothstep(0.18, 0.30, uv.y);
	float breath = sin(t * 1.75);
	uv.y += breath * 0.0042 * chest_mask;
	uv.x += (uv.x - 0.5) * (-breath * 0.010) * chest_mask;

	// 3. 广袖与袍摆/披风微风拂动（仅作用于身体外侧与下摆）
	float edge_mask = smoothstep(0.14, 0.36, abs(uv.x - 0.5));
	float skirt_mask = smoothstep(0.36, 0.58, uv.y) * ground_mask;
	float cloth_wave = sin(t * 2.1 + uv.y * 7.5 + uv.x * 3.0) * 0.0055
	                 + sin(t * 3.4 - uv.y * 11.0) * 0.0022;
	uv.x += cloth_wave * edge_mask * skirt_mask;
	uv.y += cos(t * 1.9 + uv.x * 6.0) * 0.0025 * edge_mask * skirt_mask;

	// 4. 抬笏 / 抱拳奏对动作（胸前双臂区域轻微上提）
	float arm_mask = smoothstep(0.56, 0.42, uv.y) * smoothstep(0.24, 0.36, uv.y) * (1.0 - smoothstep(0.22, 0.38, abs(uv.x - 0.5)));
	uv.y += u_salute * 0.018 * arm_mask;

	// 5. 拱手作揖 / 躬身行礼（腰部以上前倾下压 + 轻微内收）
	float upper_mask = 1.0 - smoothstep(0.46, 0.66, uv.y);
	uv.y -= u_bow * 0.042 * upper_mask;
	uv.x += (uv.x - 0.5) * (u_bow * 0.025) * upper_mask;

	// 6. 头部独立微倾 + 点头奏对（围绕颈部枢轴 (0.5, 0.27) 柔顺旋转）
	float head_mask = 1.0 - smoothstep(0.21, 0.29, uv.y);
	float idle_tilt = sin(t * 0.85) * 0.024 + sin(t * 0.43 + 1.1) * 0.012;
	float total_rot = idle_tilt + u_bow * 0.045;
	vec2 pivot = vec2(0.5, 0.27);
	vec2 rel = uv - pivot;
	float cs = cos(total_rot);
	float sn = sin(total_rot);
	vec2 rot_uv = pivot + vec2(rel.x * cs - rel.y * sn, rel.x * sn + rel.y * cs);
	uv = mix(uv, rot_uv, head_mask);
	uv.y -= (u_nod * 0.016 + sin(t * 1.75) * 0.0025) * head_mask;

	// 防止越界采样出现边缘拖影
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		COLOR = vec4(0.0);
	} else {
		vec4 col = texture(TEXTURE, uv);
		// 垂拱殿暖金环境光融合 + 纵深景深暗化 + 右窗柔光勾边 + 悬停微亮
		float rim = smoothstep(0.55, 0.82, uv.x) * (1.0 - u_depth_dim * 2.0) * 0.07;
		vec3 lit = col.rgb * u_ambient_tint.rgb * (1.0 - u_depth_dim) + vec3(1.0, 0.90, 0.65) * (rim + u_hover * 0.11);
		COLOR = vec4(lit, col.a) * COLOR;
	}
}
