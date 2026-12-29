shader_type canvas_item;
// 《临安风云》宋代工笔全身像 2D 假 Live2D 分区骨骼微动着色器（严格单调 UV，绝无面部重影！）
// 关键保证：头部/面部区域 (UV.y < 0.30) 作为完整刚体平稳移动与微倾，所有渐变过渡区均位于颈部以下且斜率受限

uniform float u_time = 0.0;
uniform float u_phase = 0.0;
uniform float u_bow = 0.0;        // 0..1 拱手作揖/躬身行礼幅度
uniform float u_nod = 0.0;        // 0..1 点头奏对幅度
uniform float u_salute = 0.0;     // 0..1 抬笏/抱拳微举幅度
uniform float u_hover = 0.0;      // 0..1 鼠标悬停微亮
uniform float u_depth_dim = 0.0;  // 0..0.20 远处大臣柔和景深暗化
uniform vec4 u_ambient_tint : source_color = vec4(1.0, 0.96, 0.89, 1.0);

void fragment() {
	vec2 uv = UV;
	float t = u_time + u_phase;

	// 1. 脚踝以下严格锁地（绝不漂浮滑步）
	float ground_mask = 1.0 - smoothstep(0.84, 0.96, uv.y);

	// 2. 广袖与袍摆/披风微风拂动（仅作用于下半身外缘，完全避开面部与躯干中轴）
	float edge_mask = smoothstep(0.18, 0.38, abs(uv.x - 0.5));
	float skirt_mask = smoothstep(0.42, 0.62, uv.y) * ground_mask;
	float cloth_wave = sin(t * 2.0 + uv.y * 6.5 + uv.x * 2.5) * 0.0045
	                 + sin(t * 3.1 - uv.y * 9.5) * 0.0018;
	uv.x += cloth_wave * edge_mask * skirt_mask;

	// 3. 胸肩自然呼吸 + 拱手作揖（宽过渡带 0.34..0.82，严格保证 UV 单调不折叠！）
	float upper_smooth = 1.0 - smoothstep(0.36, 0.82, uv.y);
	float breath = sin(t * 1.65) * 0.0032;
	uv.y -= (breath + u_bow * 0.024 + u_nod * 0.008) * upper_smooth;
	// 呼吸时双肩极轻微外扩，作揖时极轻微内收
	float chest_band = smoothstep(0.30, 0.44, uv.y) * (1.0 - smoothstep(0.54, 0.70, uv.y));
	uv.x += (uv.x - 0.5) * (-breath * 1.8 + u_bow * 0.014) * chest_band;

	// 4. 抬笏/抱拳微举（仅平滑作用于胸前手部小幅抬升，斜率极缓绝无重影）
	float arm_band = smoothstep(0.34, 0.44, uv.y) * (1.0 - smoothstep(0.50, 0.62, uv.y)) * (1.0 - smoothstep(0.18, 0.34, abs(uv.x - 0.5)));
	uv.y += u_salute * 0.010 * arm_band;

	// 5. 上半身整体极轻柔微倾（围绕腰际枢轴 (0.5, 0.62) 刚性微旋，面部完全不畸变、无重影！）
	float sway_rot = sin(t * 0.82) * 0.010 + u_bow * 0.018;
	float upper_rot_mask = 1.0 - smoothstep(0.38, 0.74, uv.y);
	vec2 pivot = vec2(0.5, 0.62);
	vec2 rel = uv - pivot;
	float cs = cos(sway_rot * upper_rot_mask);
	float sn = sin(sway_rot * upper_rot_mask);
	uv = pivot + vec2(rel.x * cs - rel.y * sn, rel.x * sn + rel.y * cs);

	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		COLOR = vec4(0.0);
	} else {
		vec4 col = texture(TEXTURE, uv);
		float rim = smoothstep(0.56, 0.84, uv.x) * (1.0 - u_depth_dim * 2.0) * 0.06;
		vec3 lit = col.rgb * u_ambient_tint.rgb * (1.0 - u_depth_dim) + vec3(1.0, 0.90, 0.65) * (rim + u_hover * 0.10);
		COLOR = vec4(lit, col.a) * COLOR;
	}
}
