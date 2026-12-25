extends Node3D
## 《临安风云：山河与沧溟》真实地球 4K DEM + 多生态 PBR 材质混合 3D 史诗大舆图（Godot 4 方案 A 终极版）
## 资产管线：
##   - 4K 真实地球宏观底图：eurasia_heightmap.png / eurasia_normalmap.png / eurasia_albedo.jpg / eurasia_landmask.png
##   - 无缝 PBR 生态贴图对（Albedo + Normal）：pbr_grass / pbr_rock / pbr_desert（随距离自动混合，放大 10 倍依然如航拍实景！）
##   - 宋代青砖城墙 PBR 贴图 + 五大文明鎏金丝绸纹章旌旗

const MAP_W := 260.0
const MAP_D := 156.6
const SEA_LEVEL := 64.0 / 255.0
const ELEV_SCALE := 12.5

var factions: Dictionary = {}
var cities: Array = []
var routes: Array = []
var city_nodes: Dictionary = {}

var height_img: Image
var cam_pivot: Node3D
var camera: Camera3D
var sun_light: DirectionalLight3D
const TOPDOWN_PITCH := -86.0
var cam_dist: float = 52.0
var dragging_pan: bool = false
var last_mouse := Vector2.ZERO
var fog_enabled: bool = true

## 地形网格着色器（仅渲染陆地 + 湿润海滩 + 缓坡浅海海底，海面由独立半透明水深平面网格渲染）
const REAL_EARTH_PBR_SHADER := """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D height_tex : filter_linear, repeat_disable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D watermask_tex : filter_linear_mipmap, repeat_disable;
uniform sampler2D pbr_grass_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pbr_grass_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pbr_rock_alb  : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pbr_rock_nrm  : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pbr_sand_alb  : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pbr_sand_nrm  : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform float sea_level = 0.25098;
uniform float elev_scale = 12.5;

varying float v_height;
varying vec2 v_uv;
varying vec3 v_world_pos;

void vertex() {
	v_uv = UV;
	float h = texture(height_tex, UV).r;
	v_height = h;
	VERTEX.y += (h - sea_level) * elev_scale;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 macro_alb = texture(albedo_tex, v_uv).rgb;
	vec3 macro_nrm = texture(normal_tex, v_uv).rgb;
	vec2 wmask = texture(watermask_tex, v_uv).rg;
	float is_river = clamp(wmask.r, 0.0, 1.0);
	float is_lake  = clamp(wmask.g, 0.0, 1.0);
	float is_inland_water = max(is_river, is_lake);

	float cam_d = length(CAMERA_POSITION_WORLD - v_world_pos);
	float close_w = clamp(1.0 - smoothstep(14.0, 125.0, cam_d), 0.0, 1.0);

	float h_above = max(0.0, (v_height - sea_level) / max(0.001, 1.0 - sea_level));
	float slope = clamp(length(macro_nrm.xy - vec2(0.5)) * 2.8, 0.0, 1.0);
	float is_sand = smoothstep(0.11, 0.26, macro_alb.r - macro_alb.b) * (1.0 - smoothstep(0.42, 0.70, h_above));
	float is_rock = clamp(smoothstep(0.24, 0.62, slope) + smoothstep(0.38, 0.74, h_above) * 0.65, 0.0, 1.0);
	float is_snow = smoothstep(0.68, 0.86, h_above);

	// 海岸沙滩过渡带（海平面附近自动混入细腻海岸细沙 + 水线湿润压暗，彻底消除断崖与蓝边）
	float beach_w = smoothstep(0.42, 0.02, v_world_pos.y);
	float wet_w   = smoothstep(0.20, -0.06, v_world_pos.y);
	float sub_w   = smoothstep(0.02, -1.20, v_world_pos.y);

	vec2 tile_uv = v_uv * vec2(44.0, 26.5);
	vec3 g_alb = texture(pbr_grass_alb, tile_uv).rgb;
	vec3 g_nrm = texture(pbr_grass_nrm, tile_uv).rgb;
	vec3 s_alb = texture(pbr_sand_alb,  tile_uv * 1.35).rgb;
	vec3 s_nrm = texture(pbr_sand_nrm,  tile_uv * 1.35).rgb;
	vec3 r_alb = texture(pbr_rock_alb,  tile_uv * 1.15).rgb;
	vec3 r_nrm = texture(pbr_rock_nrm,  tile_uv * 1.15).rgb;

	vec3 splat_alb = mix(g_alb, s_alb, clamp(is_sand + beach_w * 0.85, 0.0, 1.0));
	splat_alb = mix(splat_alb, r_alb, is_rock * (1.0 - is_snow * 0.7) * (1.0 - beach_w));
	splat_alb = mix(splat_alb, vec3(0.95, 0.97, 1.0), is_snow);

	vec3 splat_nrm = mix(g_nrm, s_nrm, clamp(is_sand + beach_w * 0.85, 0.0, 1.0));
	splat_nrm = mix(splat_nrm, r_nrm, is_rock * (1.0 - beach_w));

	float detail_blend = (0.28 + close_w * 0.56) * (1.0 - is_inland_water * 0.90);
	vec3 final_alb = mix(macro_alb, macro_alb * (0.55 + splat_alb * 0.92), detail_blend);
	final_alb = mix(final_alb, splat_alb, close_w * 0.32 * (1.0 - is_inland_water));

	// 海岸水线湿沙微暗 + 浅海海底暖沙底色
	final_alb = mix(final_alb, final_alb * vec3(0.74, 0.72, 0.68), wet_w * 0.45);
	final_alb = mix(final_alb, vec3(0.32, 0.44, 0.42), sub_w * 0.65);

	// 仅对湖泊保留微澜波光（河流改由独立 3D 沿河道丝带网格 + 顺流 UV 着色器渲染！）
	if (is_lake > 0.06) {
		float lake_rip = sin(v_world_pos.x * 2.8 + TIME * 1.4) * sin(v_world_pos.z * 2.8 - TIME * 1.1) * 0.5 + 0.5;
		vec3 lake_col = mix(vec3(0.12, 0.38, 0.50), vec3(0.28, 0.62, 0.74), lake_rip * 0.55);
		final_alb = mix(final_alb, lake_col, smoothstep(0.08, 0.55, is_lake));
	}

	NORMAL_MAP = mix(normalize(mix(macro_nrm, splat_nrm, 0.22 + close_w * 0.48)), vec3(0.5, 0.5, 1.0), is_lake * 0.75);
	NORMAL_MAP_DEPTH = mix(1.55 + close_w * 0.75, 0.55, beach_w);
	ALBEDO = final_alb;
	float base_rough = mix(0.84, 0.54, is_rock + is_snow * 0.4);
	base_rough = mix(base_rough, 0.34, wet_w * 0.75);
	ROUGHNESS = mix(base_rough, 0.14, is_lake);
	METALLIC = is_lake * 0.26;
}
"""

## 专属 3D 河道丝带顺流着色器（UV.x 沿河道由上游向下游递增，UV.y 为左岸 0.0 -> 河心 0.5 -> 右岸 1.0）
const RIVER_FLOW_SHADER := """
shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never, diffuse_burley, specular_schlick_ggx;

varying vec2 v_uv;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
	           mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	v_uv = UV;
}

void fragment() {
	// 河心距离权重：河岸 0.0 -> 河心 1.0
	float center = clamp(1.0 - abs(v_uv.y - 0.5) * 2.0, 0.0, 1.0);
	// 流体力学流速剖面：河心流速快、河岸略缓，水纹严格沿河道 UV.x 由上游向下游推进
	float flow_u1 = v_uv.x * 1.15 - TIME * (1.10 + center * 0.35);
	float flow_u2 = v_uv.x * 2.60 - TIME * (1.85 + center * 0.45);

	float n1 = vnoise(vec2(flow_u1, v_uv.y * 4.5));
	float n2 = vnoise(vec2(flow_u2, v_uv.y * 8.5 + 3.1));
	// 顺河道细长流动亮丝（波纹顺着每一处河湾奔流）
	float filament = smoothstep(0.44, 0.90, n1 * 0.58 + n2 * 0.42);
	float crest = sin(flow_u1 * 5.2 + n2 * 2.8) * 0.5 + 0.5;

	vec3 col_deep = vec3(0.08, 0.34, 0.49);
	vec3 col_mid  = vec3(0.16, 0.52, 0.66);
	vec3 col_foam = vec3(0.68, 0.92, 0.98);

	vec3 water = mix(col_mid, col_deep, center * 0.65);
	water = mix(water, col_foam, filament * (0.45 + crest * 0.35) * (0.35 + center * 0.65));

	// 河岸柔化细白浪边
	float bank_foam = smoothstep(0.08, 0.26, center) * (1.0 - smoothstep(0.26, 0.52, center)) * n1;
	water = mix(water, vec3(0.84, 0.95, 0.98), bank_foam * 0.55);

	ALBEDO = water;
	ROUGHNESS = 0.14;
	METALLIC = 0.24;
	ALPHA = smoothstep(0.0, 0.30, center) * 0.92;
}
"""

## 独立半透明水深大洋平面（y = 0.0）：柔和流动海流 + 浅海透底 + 轻柔拍岸白浪
const OCEAN_WATER_SHADER := """
shader_type spatial;
render_mode cull_back, blend_mix, depth_draw_never, diffuse_burley, specular_schlick_ggx;

uniform sampler2D height_tex : filter_linear, repeat_disable;
uniform sampler2D detail_normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float sea_level = 0.25098;

varying vec2 v_uv;
varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
	           mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	v_uv = UV;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float h = texture(height_tex, v_uv).r;
	float depth = sea_level - h;
	if (depth <= 0.0005) {
		discard;
	}

	float cam_d = length(CAMERA_POSITION_WORLD - v_world_pos);
	float close_w = clamp(1.0 - smoothstep(14.0, 125.0, cam_d), 0.0, 1.0);

	// 按真实水深分级着色：浅滩翡翠蓝 -> 大陆架青蓝 -> 沧溟深海普鲁士蓝
	vec3 col_shallow = vec3(0.11, 0.46, 0.49);
	vec3 col_mid     = vec3(0.05, 0.25, 0.38);
	vec3 col_deep    = vec3(0.025, 0.11, 0.22);

	float t_mid  = smoothstep(0.004, 0.065, depth);
	float t_deep = smoothstep(0.055, 0.20, depth);
	vec3 water = mix(col_shallow, col_mid, t_mid);
	water = mix(water, col_deep, t_deep);

	// 柔和流动海流纹理
	float w1 = vnoise(v_world_pos.xz * 0.48 + vec2(TIME * 0.22, -TIME * 0.14));
	float w2 = vnoise(v_world_pos.xz * 1.15 + vec2(-TIME * 0.18, TIME * 0.12));
	water *= (0.91 + (w1 * 0.65 + w2 * 0.35) * 0.16);

	// 宋代古海图鎏金经纬暗线（仅深水区可见，不干扰近岸沙滩）
	vec2 g = abs(fract(v_uv * vec2(16.6, 10.0) + 0.5) - 0.5) / vec2(16.6, 10.0);
	float grid = (1.0 - smoothstep(0.0003, 0.0012, min(g.x, g.y))) * smoothstep(0.03, 0.09, depth);
	water = mix(water, vec3(0.68, 0.56, 0.32), grid * 0.14);

	// 轻柔拍岸流动白沫浪线（精确贴合 0.001 ~ 0.022 极浅水带）
	float surf_phase = sin(depth * 240.0 - TIME * 1.5 + w1 * 4.5) * 0.5 + 0.5;
	float shore_foam = (1.0 - smoothstep(0.001, 0.022, depth)) * smoothstep(0.28, 0.82, surf_phase);
	float edge_line  = 1.0 - smoothstep(0.0005, 0.0055, depth);
	float foam = clamp(shore_foam * 0.72 + edge_line * 0.55, 0.0, 1.0);
	water = mix(water, vec3(0.90, 0.96, 0.98), foam);

	// 双层柔和流动海面法线
	vec3 wn1 = texture(detail_normal_tex, v_uv * 48.0 + vec2(TIME * 0.008, -TIME * 0.005)).rgb;
	vec3 wn2 = texture(detail_normal_tex, v_uv * 115.0 + vec2(-TIME * 0.010, TIME * 0.007)).rgb;
	NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), mix(wn1, wn2, 0.5), 0.36 + close_w * 0.44);
	NORMAL_MAP_DEPTH = mix(0.25, 0.90, t_mid);

	ALBEDO = water;
	ROUGHNESS = mix(0.22, 0.13, t_mid) + foam * 0.45;
	METALLIC = mix(0.08, 0.24, t_mid) * (1.0 - foam);

	// 水线羽化透明 -> 浅海半透明透出海底沙滩 -> 深海不透明
	float feather = smoothstep(0.0005, 0.008, depth);
	float depth_alpha = mix(0.40, 0.97, smoothstep(0.003, 0.090, depth));
	ALPHA = clamp(feather * max(depth_alpha, foam * 0.85), 0.0, 0.98);
}
"""

func _ready() -> void:
	_load_world_data()
	_load_height_image()
	_setup_camera_and_environment()
	_build_real_earth_terrain()
	_build_translucent_ocean()
	_build_flowing_rivers()
	_build_3d_forests()
	_build_refined_cities()
	_build_3d_routes()
	_build_geo_feature_labels()

func _load_world_data() -> void:
	var path := "res://data/world_map_data.json"
	if FileAccess.file_exists(path):
		var parsed = JSON.parse_string(FileAccess.open(path, FileAccess.READ).get_as_text())
		if typeof(parsed) == TYPE_DICTIONARY:
			factions = parsed.get("factions", {}); cities = parsed.get("cities", []); routes = parsed.get("routes", [])

func _load_height_image() -> void:
	var tex := load("res://assets/maps/eurasia_heightmap.png") as Texture2D
	if tex: height_img = tex.get_image()

func _sample_real_height(u: float, v: float) -> float:
	if height_img == null: return 0.2
	var ix := clampi(int(u * float(height_img.get_width() - 1)), 0, height_img.get_width() - 1)
	var iy := clampi(int(v * float(height_img.get_height() - 1)), 0, height_img.get_height() - 1)
	return (height_img.get_pixel(ix, iy).r - SEA_LEVEL) * ELEV_SCALE

func norm_to_world(nx: float, ny: float) -> Vector3:
	return Vector3((nx - 0.5) * MAP_W, _sample_real_height(nx, ny), (ny - 0.5) * MAP_D)

func _setup_camera_and_environment() -> void:
	var env := Environment.new(); var sky := Sky.new(); var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.11, 0.22, 0.34)
	sky_mat.sky_horizon_color = Color(0.58, 0.54, 0.48)
	sky_mat.ground_bottom_color = Color(0.05, 0.13, 0.22)
	sky.sky_material = sky_mat; env.background_mode = Environment.BG_SKY; env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_energy = 0.62
	env.fog_enabled = true; env.fog_light_color = Color(0.32, 0.38, 0.44); env.fog_density = 0.0017
	env.glow_enabled = true; env.glow_intensity = 0.45; env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)

	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-36, 38, 0)
	sun_light.light_color = Color(1.0, 0.92, 0.78); sun_light.light_energy = 1.55; sun_light.shadow_enabled = true
	add_child(sun_light)

	cam_pivot = Node3D.new()
	var linan_p := norm_to_world(0.785, 0.330)
	cam_pivot.position = Vector3(linan_p.x, 0.0, linan_p.z)
	add_child(cam_pivot)

	camera = Camera3D.new(); camera.fov = 38.0; camera.far = 900.0
	cam_pivot.add_child(camera); _update_camera_transform()

func _update_camera_transform() -> void:
	if camera == null: return
	var pr := deg_to_rad(TOPDOWN_PITCH)
	camera.position = Vector3(0.0, -sin(pr) * cam_dist, cos(pr) * cam_dist)
	camera.look_at(cam_pivot.position, Vector3.UP)

func _build_real_earth_terrain() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(MAP_W, MAP_D)
	pm.subdivide_width = 360
	pm.subdivide_depth = 216
	mi.mesh = pm

	var sh := Shader.new(); sh.code = REAL_EARTH_PBR_SHADER
	var smat := ShaderMaterial.new(); smat.shader = sh
	smat.set_shader_parameter("height_tex", load("res://assets/maps/eurasia_heightmap.png"))
	smat.set_shader_parameter("normal_tex", load("res://assets/maps/eurasia_normalmap.png"))
	smat.set_shader_parameter("albedo_tex", load("res://assets/maps/eurasia_albedo.jpg"))
	smat.set_shader_parameter("watermask_tex", load("res://assets/maps/eurasia_watermask.png"))
	smat.set_shader_parameter("pbr_grass_alb", load("res://assets/maps/pbr_grass_albedo.jpg"))
	smat.set_shader_parameter("pbr_grass_nrm", load("res://assets/maps/pbr_grass_normal.png"))
	smat.set_shader_parameter("pbr_rock_alb",  load("res://assets/maps/pbr_rock_albedo.jpg"))
	smat.set_shader_parameter("pbr_rock_nrm",  load("res://assets/maps/pbr_rock_normal.png"))
	smat.set_shader_parameter("pbr_sand_alb",  load("res://assets/maps/pbr_desert_albedo.jpg"))
	smat.set_shader_parameter("pbr_sand_nrm",  load("res://assets/maps/pbr_desert_normal.png"))
	smat.set_shader_parameter("sea_level", SEA_LEVEL)
	smat.set_shader_parameter("elev_scale", ELEV_SCALE)
	mi.material_override = smat
	add_child(mi)

func _build_translucent_ocean() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(MAP_W, MAP_D)
	pm.subdivide_width = 64
	pm.subdivide_depth = 38
	mi.mesh = pm
	mi.position.y = 0.0

	var sh := Shader.new(); sh.code = OCEAN_WATER_SHADER
	var smat := ShaderMaterial.new(); smat.shader = sh
	smat.set_shader_parameter("height_tex", load("res://assets/maps/eurasia_heightmap.png"))
	smat.set_shader_parameter("detail_normal_tex", load("res://assets/maps/detail_normal.png"))
	smat.set_shader_parameter("sea_level", SEA_LEVEL)
	mi.material_override = smat
	add_child(mi)

func _build_flowing_rivers() -> void:
	var path := "res://data/rivers_polylines.json"
	if not FileAccess.file_exists(path): return
	var parsed = JSON.parse_string(FileAccess.open(path, FileAccess.READ).get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY: return
	var rlist: Array = parsed.get("rivers", [])
	if rlist.is_empty(): return

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for rv in rlist:
		var pts: Array = rv.get("pts", [])
		var base_w: float = float(rv.get("w", 0.36))
		if pts.size() < 2: continue

		var wpts: Array[Vector3] = []
		for p in pts:
			var wp := norm_to_world(float(p[0]), float(p[1]))
			wp.y = maxf(0.04, wp.y + 0.09)
			wpts.append(wp)

		var lefts: Array[Vector3] = []
		var rights: Array[Vector3] = []
		var u_arcs: Array[float] = []
		var arc_len := 0.0
		var n := wpts.size()
		for i in range(n):
			if i > 0:
				arc_len += Vector2(wpts[i].x - wpts[i - 1].x, wpts[i].z - wpts[i - 1].z).length()
			var p_prev := wpts[maxi(0, i - 1)]
			var p_next := wpts[mini(n - 1, i + 1)]
			var tangent := Vector2(p_next.x - p_prev.x, p_next.z - p_prev.z)
			if tangent.length() < 0.0001: tangent = Vector2(1.0, 0.0)
			else: tangent = tangent.normalized()
			var perp := Vector3(-tangent.y, 0.0, tangent.x)
			var t_prog := float(i) / float(n - 1)
			var half_w := base_w * (0.35 + t_prog * 0.80)
			lefts.append(wpts[i] - perp * half_w)
			rights.append(wpts[i] + perp * half_w)
			u_arcs.append(arc_len)

		for i in range(n - 1):
			var l0 := lefts[i]; var r0 := rights[i]
			var l1 := lefts[i + 1]; var r1 := rights[i + 1]
			var u0 := u_arcs[i]; var u1 := u_arcs[i + 1]
			st.set_normal(Vector3.UP); st.set_uv(Vector2(u0, 0.0)); st.add_vertex(l0)
			st.set_normal(Vector3.UP); st.set_uv(Vector2(u1, 0.0)); st.add_vertex(l1)
			st.set_normal(Vector3.UP); st.set_uv(Vector2(u1, 1.0)); st.add_vertex(r1)
			st.set_normal(Vector3.UP); st.set_uv(Vector2(u0, 0.0)); st.add_vertex(l0)
			st.set_normal(Vector3.UP); st.set_uv(Vector2(u1, 1.0)); st.add_vertex(r1)
			st.set_normal(Vector3.UP); st.set_uv(Vector2(u0, 1.0)); st.add_vertex(r0)

	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var sh := Shader.new(); sh.code = RIVER_FLOW_SHADER
	var smat := ShaderMaterial.new(); smat.shader = sh
	mi.material_override = smat
	add_child(mi)

func _make_mat(col: Color, rough: float = 0.72, metal: float = 0.08, emit: Color = Color.BLACK) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col; m.roughness = rough; m.metallic = metal
	if emit != Color.BLACK: m.emission_enabled = true; m.emission = emit; m.emission_energy_multiplier = 1.6
	return m

func _build_refined_cities() -> void:
	# 宋代青砖石城墙 PBR 材质（带真实砖缝法线贴图！）
	var mat_wall := StandardMaterial3D.new()
	mat_wall.albedo_texture = load("res://assets/maps/pbr_wall_albedo.jpg")
	mat_wall.normal_enabled = true
	mat_wall.normal_texture = load("res://assets/maps/pbr_wall_normal.png")
	mat_wall.uv1_scale = Vector3(4.0, 1.5, 1.0)
	mat_wall.roughness = 0.78

	var mat_roof_dark := _make_mat(Color(0.18, 0.22, 0.26), 0.65, 0.12)
	var mat_gold := _make_mat(Color(0.94, 0.78, 0.34), 0.28, 0.75)
	var mat_glow := _make_mat(Color(1.0, 0.85, 0.45), 0.4, 0.0, Color(1.0, 0.76, 0.32))

	var banner_mats := {}
	for bkey in ["song", "mongol", "arab", "euro", "india"]:
		var bm := StandardMaterial3D.new()
		bm.albedo_texture = load("res://assets/maps/banner_%s.png" % bkey)
		bm.roughness = 0.55; bm.metallic = 0.12
		banner_mats[bkey] = bm

	for c in cities:
		var pos := norm_to_world(c["x"], c["y"]); pos.y = maxf(0.18, pos.y)
		var fac: Dictionary = factions.get(c["faction"], {})
		var style: String = fac.get("style", "song")
		var s := 1.15 if c["tier"] == "T4" else (0.82 if c["tier"] == "T3" else 0.58)

		var root := Node3D.new(); root.position = pos

		# 1. 青砖贴图城郭台座
		var ring := MeshInstance3D.new()
		var cm := CylinderMesh.new(); cm.top_radius = 0.94*s; cm.bottom_radius = 1.10*s; cm.height = 0.28*s; cm.radial_segments = 16
		ring.mesh = cm; ring.position.y = 0.14*s; ring.material_override = mat_wall
		root.add_child(ring)

		# 2. 暖金城郭灯火内圈
		var inner := MeshInstance3D.new()
		var im := CylinderMesh.new(); im.top_radius = 0.66*s; im.bottom_radius = 0.72*s; im.height = 0.30*s; im.radial_segments = 16
		inner.mesh = im; inner.position.y = 0.19*s; inner.material_override = mat_glow
		root.add_child(inner)

		# 3. 文明特色微缩主建筑
		var top := MeshInstance3D.new()
		if style == "arab":
			var sp := SphereMesh.new(); sp.radius = 0.48*s; sp.height = 0.72*s
			top.mesh = sp; top.position.y = 0.54*s; top.material_override = _make_mat(Color(0.20, 0.62, 0.58), 0.35, 0.25)
		elif style == "steppe":
			var sp := SphereMesh.new(); sp.radius = 0.52*s; sp.height = 0.55*s
			top.mesh = sp; top.position.y = 0.44*s; top.material_override = _make_mat(Color(0.92, 0.86, 0.72), 0.75, 0.05)
		elif style == "euro":
			var cy := CylinderMesh.new(); cy.top_radius = 0.0; cy.bottom_radius = 0.42*s; cy.height = 1.15*s; cy.radial_segments = 8
			top.mesh = cy; top.position.y = 0.84*s; top.material_override = mat_roof_dark
		else:
			var cy := CylinderMesh.new(); cy.top_radius = 0.12*s; cy.bottom_radius = 0.82*s; cy.height = 0.46*s; cy.radial_segments = 8
			top.mesh = cy; top.position.y = 0.54*s; top.material_override = mat_roof_dark
			if c["tier"] == "T4":
				var fin := MeshInstance3D.new()
				var fm := CylinderMesh.new(); fm.top_radius = 0.0; fm.bottom_radius = 0.46*s; fm.height = 0.52*s; fm.radial_segments = 8
				fin.mesh = fm; fin.position.y = 0.98*s; fin.material_override = mat_gold
				root.add_child(fin)
		root.add_child(top)

		# 4. 鎏金旗杆 + 势力纹章丝绸旌旗贴图
		var pole := MeshInstance3D.new()
		var pm := CylinderMesh.new(); pm.top_radius = 0.03*s; pm.bottom_radius = 0.04*s; pm.height = 1.70*s
		pole.mesh = pm; pole.position = Vector3(0.62*s, 0.95*s, 0); pole.material_override = mat_gold
		root.add_child(pole)

		var flag := MeshInstance3D.new()
		var flm := BoxMesh.new(); flm.size = Vector3(0.84*s, 0.48*s, 0.04*s)
		flag.mesh = flm; flag.position = Vector3(1.02*s, 1.50*s, 0)
		var bkey := "mongol" if style == "steppe" else (style if banner_mats.has(style) else "song")
		flag.material_override = banner_mats[bkey]
		root.add_child(flag)

		var lbl := Label3D.new(); lbl.text = c["name"]; lbl.position = Vector3(0, 2.10*s, 0)
		lbl.font_size = 38 if c["tier"] == "T4" else 26; lbl.outline_size = 8
		lbl.modulate = Color(1.0, 0.93, 0.72) if c["tier"] == "T4" else Color(0.94, 0.91, 0.85)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; root.add_child(lbl)

		add_child(root); city_nodes[c["id"]] = root

func _build_3d_routes() -> void:
	var by_id := {}; for c in cities: by_id[c["id"]] = c
	var st_l := SurfaceTool.new(); st_l.begin(Mesh.PRIMITIVE_LINES)
	var st_s := SurfaceTool.new(); st_s.begin(Mesh.PRIMITIVE_LINES)
	for r in routes:
		if not by_id.has(r[0]) or not by_id.has(r[1]): continue
		var a = by_id[r[0]]; var b = by_id[r[1]]
		for i in range(10):
			var t0 := float(i)/10.0; var t1 := float(i+1)/10.0
			var p0 := norm_to_world(lerpf(a["x"],b["x"],t0), lerpf(a["y"],b["y"],t0))
			var p1 := norm_to_world(lerpf(a["x"],b["x"],t1), lerpf(a["y"],b["y"],t1))
			p0.y = maxf(0.18, p0.y + 0.16); p1.y = maxf(0.18, p1.y + 0.16)
			if r[2] == "land": st_l.add_vertex(p0); st_l.add_vertex(p1)
			else: st_s.add_vertex(p0); st_s.add_vertex(p1)
	var ml := MeshInstance3D.new(); ml.mesh = st_l.commit()
	var mat_l := StandardMaterial3D.new(); mat_l.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_l.albedo_color = Color(0.95, 0.78, 0.36, 0.72); ml.material_override = mat_l; add_child(ml)
	var ms := MeshInstance3D.new(); ms.mesh = st_s.commit()
	var mat_s := StandardMaterial3D.new(); mat_s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_s.albedo_color = Color(0.42, 0.88, 0.86, 0.72); ms.material_override = mat_s; add_child(ms)

func _build_3d_forests() -> void:
	var ftex := load("res://assets/maps/eurasia_forestmask.png") as Texture2D
	if ftex == null: return
	var fimg := ftex.get_image()
	var fw := fimg.get_width(); var fh := fimg.get_height()
	var rng := RandomNumberGenerator.new(); rng.seed = 1234
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []

	for y in range(3, fh - 3, 3):
		for x in range(3, fw - 3, 3):
			var fv := fimg.get_pixel(x, y).r
			if fv > 0.16:
				var cluster := 2 if fv > 0.58 else 1
				for _k in range(cluster):
					var u := (float(x) + rng.randf_range(-1.6, 1.6)) / float(fw)
					var v := (float(y) + rng.randf_range(-1.6, 1.6)) / float(fh)
					var wp := norm_to_world(u, v)
					if wp.y < 0.12 or wp.y > 6.4: continue
					var sc := 0.34 + fv * 0.52 + rng.randf_range(-0.08, 0.12)
					var xf := Transform3D(Basis().scaled(Vector3(sc, sc * 1.25, sc)), Vector3(wp.x, wp.y + 0.22 * sc, wp.z))
					transforms.append(xf)
					# 南方亚热带/热带雨林偏翠绿，北方针叶林偏深松绿
					if v > 0.42:
						colors.append(Color(0.09 + rng.randf_range(-0.02, 0.02), 0.34 + rng.randf_range(-0.05, 0.06), 0.15 + rng.randf_range(-0.02, 0.02)))
					else:
						colors.append(Color(0.09 + rng.randf_range(-0.02, 0.02), 0.24 + rng.randf_range(-0.04, 0.05), 0.14 + rng.randf_range(-0.02, 0.02)))

	if transforms.is_empty(): return
	var mm := MultiMesh.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0; cone.bottom_radius = 0.44; cone.height = 0.78; cone.radial_segments = 5
	mm.mesh = cone
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
		mm.set_instance_color(i, colors[i])

	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.88
	mmi.material_override = mat
	add_child(mmi)

func _build_geo_feature_labels() -> void:
	var path := "res://data/geo_features.json"
	if not FileAccess.file_exists(path): return
	var parsed = JSON.parse_string(FileAccess.open(path, FileAccess.READ).get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY: return
	var feats: Array = parsed.get("features", [])
	var color_map := {
		"mountain": Color(0.95, 0.97, 1.0),
		"lake": Color(0.56, 0.91, 0.96),
		"river": Color(0.49, 0.86, 0.94),
		"plain": Color(0.85, 0.94, 0.62),
		"forest": Color(0.54, 0.90, 0.66),
		"desert": Color(0.96, 0.82, 0.55)
	}
	var icon_map := {
		"mountain": "▲ ", "lake": "💧 ", "river": "〰 ", "plain": "🌾 ", "forest": "🌲 ", "desert": "🏜 "
	}
	for g in feats:
		var pos := norm_to_world(g["x"], g["y"])
		pos.y = maxf(0.16, pos.y) + 0.45
		var lbl := Label3D.new()
		var t: String = g.get("type", "mountain")
		lbl.text = icon_map.get(t, "") + g["name"]
		lbl.position = pos
		lbl.font_size = 24
		lbl.outline_size = 6
		lbl.modulate = color_map.get(t, Color.WHITE)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(lbl)

func toggle_fog() -> void: fog_enabled = not fog_enabled
func explore_all_nearby() -> void: EventBus.toast_message.emit("4K 真实地球俯视大舆图已就绪！")

func _unhandled_input(event: InputEvent) -> void:
	if not visible: return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP: cam_dist = clampf(cam_dist * 0.86, 10.0, 210.0); _update_camera_transform()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN: cam_dist = clampf(cam_dist * 1.16, 10.0, 210.0); _update_camera_transform()
		elif event.button_index == MOUSE_BUTTON_LEFT: dragging_pan = event.pressed; last_mouse = event.position
	elif event is InputEventMouseMotion:
		var d: Vector2 = event.position - last_mouse; last_mouse = event.position
		if dragging_pan:
			var speed := cam_dist * 0.0018
			cam_pivot.position.x = clampf(cam_pivot.position.x - d.x * speed, -MAP_W * 0.5, MAP_W * 0.5)
			cam_pivot.position.z = clampf(cam_pivot.position.z - d.y * speed, -MAP_D * 0.5, MAP_D * 0.5)
			_update_camera_transform()
