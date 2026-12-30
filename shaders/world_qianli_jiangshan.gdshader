shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief_mask_tex : filter_linear_mipmap;
uniform float relief_height : hint_range(0.0, 8.0) = 3.2;
uniform float hex_grid_alpha : hint_range(0.0, 1.0) = 0.0;
uniform float grid_cols = 166.0;
uniform float grid_rows = 100.0;

varying float v_height;
varying float v_water;
varying vec3 v_wpos;

// 精确六角格边线 SDF（用于平时隐藏、选中时浮现鎏金战术网格）
float hex_edge_mask(vec2 uv) {
	vec2 p = vec2(uv.x * grid_cols, uv.y * grid_rows);
	vec2 r = vec2(1.0, 1.7320508);
	vec2 h = r * 0.5;
	vec2 a = mod(p, r) - h;
	vec2 b = mod(p - h, r) - h;
	vec2 gv = dot(a, a) < dot(b, b) ? a : b;
	float d = max(abs(gv.x), dot(abs(gv), normalize(r)));
	return smoothstep(0.455, 0.492, d);
}

void vertex() {
	vec3 rm = texture(relief_mask_tex, UV).rgb;
	float h_raw = rm.r;
	float w_mask = rm.g;
	float city_flat = rm.b;
	// 城池与水域保持平整，山脉与丘陵立体隆起
	float h_eff = max(0.0, h_raw - 0.14) * (1.0 - smoothstep(0.35, 0.65, w_mask)) * mix(0.18, 1.0, city_flat);
	VERTEX.y += h_eff * relief_height;
	v_height = h_eff;
	v_water = w_mask;
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 base = texture(albedo_tex, UV).rgb;

	// 1. 《千里江山图》青绿山水矿物质设色叠加（赭石山麓 → 石绿山腰 → 石青山脊 → 宣纸绢本暖韵）
	vec3 ochre = vec3(0.68, 0.56, 0.36);
	vec3 malachite = vec3(0.16, 0.46, 0.38);
	vec3 azurite = vec3(0.11, 0.28, 0.44);
	float land_mask = 1.0 - smoothstep(0.35, 0.65, v_water);

	vec3 silk_tint = mix(base, base * vec3(1.03, 0.99, 0.91), 0.35);
	vec3 mountain_tint = mix(ochre, malachite, smoothstep(0.10, 0.42, v_height));
	mountain_tint = mix(mountain_tint, azurite, smoothstep(0.45, 0.82, v_height));
	vec3 land_col = mix(silk_tint, mix(silk_tint, mountain_tint, 0.42), smoothstep(0.06, 0.55, v_height));

	// 细微宣纸肌理
	float paper = sin(v_wpos.x * 3.8) * cos(v_wpos.z * 3.8) * 0.018;
	land_col += vec3(paper, paper * 0.9, paper * 0.6);

	// 2. 流动江海与运河动态波光 + 岸边青白浪沫
	float t = TIME * 0.85;
	float wave1 = sin(v_wpos.x * 0.72 + t) * cos(v_wpos.z * 0.62 - t * 0.75);
	float wave2 = sin((v_wpos.x - v_wpos.z) * 1.35 + t * 1.15);
	float shimmer = smoothstep(0.58, 0.96, wave1 * 0.55 + wave2 * 0.45);
	float shore = smoothstep(0.30, 0.52, v_water) * (1.0 - smoothstep(0.52, 0.82, v_water));
	vec3 deep_water = mix(base * vec3(0.84, 0.96, 1.04), vec3(0.07, 0.24, 0.36), 0.32);
	vec3 water_col = deep_water + vec3(0.03, 0.06, 0.08) * wave1 + vec3(0.24, 0.30, 0.28) * shimmer + vec3(0.38, 0.44, 0.42) * shore * 0.45;

	vec3 final_col = mix(water_col, land_col, land_mask);

	// 3. 按需显隐鎏金战术六角格（平时 hex_grid_alpha=0.0 完全无网格；选中部队时淡入鎏金细线）
	if (hex_grid_alpha > 0.01) {
		float edge = hex_edge_mask(UV);
		vec3 gold_line = vec3(0.96, 0.80, 0.36);
		final_col = mix(final_col, gold_line, edge * hex_grid_alpha);
	}

	ALBEDO = clamp(final_col, vec3(0.02), vec3(0.96));
	ROUGHNESS = mix(0.18, 0.86, land_mask);
	METALLIC = mix(0.12, 0.02, land_mask);
	SPECULAR = mix(0.68, 0.28, land_mask);
}
