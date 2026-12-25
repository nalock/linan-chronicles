extends Node3D
## 《临安风云：山河与沧溟》真实地球 4K DEM + 多生态 PBR 材质混合 3D 史诗大舆图（Godot 4 方案 A 终极版）
## 资产管线：
##   - 4K 真实地球宏观底图：eurasia_heightmap.png / eurasia_normalmap.png / eurasia_albedo.jpg / eurasia_landmask.png
##   - 无缝 PBR 生态贴图对（Albedo + Normal）：pbr_grass / pbr_rock / pbr_desert（随距离自动混合，放大 10 倍依然如航拍实景！）
##   - 宋代青砖城墙 PBR 贴图 + 五大文明鎏金丝绸纹章旌旗

const MAP_W := 260.0
const MAP_D := 156.6
const ELEV_SCALE := 10.5

var factions: Dictionary = {}
var cities: Array = []
var routes: Array = []
var city_nodes: Dictionary = {}
var flag_nodes: Array = []
var moving_agents: Array = []

var height_img: Image
var cam_pivot: Node3D
var camera: Camera3D
var sun_light: DirectionalLight3D
var yaw: float = 6.0
var pitch: float = -42.0
var cam_dist: float = 48.0
var dragging_pan: bool = false
var dragging_rot: bool = false
var last_mouse := Vector2.ZERO
var fog_enabled: bool = true
var anim_time: float = 0.0

const REAL_EARTH_PBR_SHADER := """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D height_tex : filter_linear, repeat_disable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D landmask_tex : filter_linear_mipmap, repeat_disable;
uniform sampler2D detail_normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

// 真实无缝平铺 3 大生态 PBR 材质贴图（绿地梯田林地 / 高山崖壁岩石 / 大漠风蚀沙纹）
uniform sampler2D pbr_grass_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pbr_grass_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pbr_rock_alb  : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pbr_rock_nrm  : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pbr_sand_alb  : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pbr_sand_nrm  : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform float elev_scale = 10.5;

varying float v_height;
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
	float h = texture(height_tex, UV).r;
	v_height = h;
	VERTEX.y += h * elev_scale;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 macro_alb = texture(albedo_tex, v_uv).rgb;
	float land = texture(landmask_tex, v_uv).r;
	float cam_d = length(CAMERA_POSITION_WORLD - v_world_pos);
	float close_w = clamp(1.0 - smoothstep(14.0, 125.0, cam_d), 0.0, 1.0);

	if (land < 0.45) {
		// 沧溟真实大洋：双层动态海浪法线 + 宋代古海图鎏金经纬线 + 50m 海岸白沫浪花
		float w1 = vnoise(v_world_pos.xz * 0.55 + vec2(TIME * 0.35, -TIME * 0.22));
		vec3 sea = macro_alb * (0.90 + w1 * 0.16);
		vec2 g = abs(fract(v_uv * vec2(16.6, 10.0) + 0.5) - 0.5) / vec2(16.6, 10.0);
		float grid = 1.0 - smoothstep(0.0003, 0.0012, min(g.x, g.y));
		sea = mix(sea, vec3(0.68, 0.56, 0.32), grid * 0.16);
		float foam_wave = sin(TIME * 2.2 - land * 22.0 + w1 * 6.0) * 0.5 + 0.5;
		float foam = smoothstep(0.18, 0.44, land) * smoothstep(0.35, 0.85, foam_wave);
		sea = mix(sea, vec3(0.88, 0.95, 0.98), foam * 0.60);

		vec3 wn1 = texture(detail_normal_tex, v_uv * 48.0 + vec2(TIME * 0.012, -TIME * 0.008)).rgb;
		vec3 wn2 = texture(detail_normal_tex, v_uv * 115.0 + vec2(-TIME * 0.015, TIME * 0.010)).rgb;
		NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), mix(wn1, wn2, 0.5), 0.40 + close_w * 0.45);
		ALBEDO = sea;
		ROUGHNESS = 0.16;
		METALLIC = 0.24;
	} else {
		// 按真实宏观地貌与海拔自动计算 3 大生态权重（绿地梯田 / 沙漠沙丘 / 高山峭壁岩石）
		vec3 macro_nrm = texture(normal_tex, v_uv).rgb;
		float slope = clamp(length(macro_nrm.xy - vec2(0.5)) * 2.8, 0.0, 1.0);
		float is_sand = smoothstep(0.11, 0.26, macro_alb.r - macro_alb.b) * (1.0 - smoothstep(0.45, 0.72, v_height));
		float is_rock = clamp(smoothstep(0.24, 0.62, slope) + smoothstep(0.42, 0.76, v_height) * 0.65, 0.0, 1.0);
		float is_snow = smoothstep(0.72, 0.88, v_height);
		float is_river = smoothstep(0.14, 0.28, macro_alb.b - macro_alb.r);

		// 采样高密平铺 PBR 贴图（tile UV = 38×23 遍布欧亚非，拉近看像真实航拍！）
		vec2 tile_uv = v_uv * vec2(44.0, 26.5);
		vec3 g_alb = texture(pbr_grass_alb, tile_uv).rgb;
		vec3 g_nrm = texture(pbr_grass_nrm, tile_uv).rgb;
		vec3 s_alb = texture(pbr_sand_alb,  tile_uv * 1.35).rgb;
		vec3 s_nrm = texture(pbr_sand_nrm,  tile_uv * 1.35).rgb;
		vec3 r_alb = texture(pbr_rock_alb,  tile_uv * 1.15).rgb;
		vec3 r_nrm = texture(pbr_rock_nrm,  tile_uv * 1.15).rgb;

		// 融合三大生态 Albedo 与 Normal
		vec3 splat_alb = mix(g_alb, s_alb, is_sand);
		splat_alb = mix(splat_alb, r_alb, is_rock * (1.0 - is_snow * 0.7));
		splat_alb = mix(splat_alb, vec3(0.95, 0.97, 1.0), is_snow);

		vec3 splat_nrm = mix(g_nrm, s_nrm, is_sand);
		splat_nrm = mix(splat_nrm, r_nrm, is_rock);

		// 色彩保真混合：保留 4K 真实地球大色调，同时把 PBR 真实质感清晰注入近景！
		float detail_blend = (0.28 + close_w * 0.56) * (1.0 - is_river * 0.85);
		vec3 final_alb = mix(macro_alb, macro_alb * (0.55 + splat_alb * 0.92), detail_blend);
		final_alb = mix(final_alb, splat_alb, close_w * 0.34 * (1.0 - is_river));

		NORMAL_MAP = normalize(mix(macro_nrm, splat_nrm, 0.22 + close_w * 0.48));
		NORMAL_MAP_DEPTH = 1.55 + close_w * 0.75;
		ALBEDO = final_alb;
		ROUGHNESS = mix(0.84, 0.54, is_rock + is_snow * 0.4);
		METALLIC = is_river * 0.22;
	}
}
"""

func _ready() -> void:
	_load_world_data()
	_load_height_image()
	_setup_camera_and_environment()
	_build_real_earth_terrain()
	_build_refined_cities()
	_build_3d_routes()
	_build_sailing_ships()

func _process(delta: float) -> void:
	anim_time += delta
	for f in flag_nodes:
		f.rotation.y = sin(anim_time * 2.8 + f.position.x) * 0.18
	for ag in moving_agents:
		ag["t"] = fmod(ag["t"] + delta * 0.035, 1.0)
		var u := lerpf(ag["a"][0], ag["b"][0], ag["t"])
		var v := lerpf(ag["a"][1], ag["b"][1], ag["t"])
		var p := norm_to_world(u, v)
		p.y = maxf(0.18, p.y + 0.14) + sin(anim_time * 2.4 + ag["idx"]) * 0.04
		ag["node"].position = p
		var target := norm_to_world(ag["b"][0], ag["b"][1])
		target.y = p.y
		if p.distance_to(target) > 0.2:
			ag["node"].look_at(target, Vector3.UP)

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
	if height_img == null: return 0.5
	var ix := clampi(int(u * float(height_img.get_width() - 1)), 0, height_img.get_width() - 1)
	var iy := clampi(int(v * float(height_img.get_height() - 1)), 0, height_img.get_height() - 1)
	return height_img.get_pixel(ix, iy).r * ELEV_SCALE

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
	var pr := deg_to_rad(pitch); var yr := deg_to_rad(yaw)
	camera.position = Vector3(sin(yr)*cos(pr)*cam_dist, -sin(pr)*cam_dist, cos(yr)*cos(pr)*cam_dist)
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
	smat.set_shader_parameter("landmask_tex", load("res://assets/maps/eurasia_landmask.png"))
	smat.set_shader_parameter("detail_normal_tex", load("res://assets/maps/detail_normal.png"))
	smat.set_shader_parameter("pbr_grass_alb", load("res://assets/maps/pbr_grass_albedo.jpg"))
	smat.set_shader_parameter("pbr_grass_nrm", load("res://assets/maps/pbr_grass_normal.png"))
	smat.set_shader_parameter("pbr_rock_alb",  load("res://assets/maps/pbr_rock_albedo.jpg"))
	smat.set_shader_parameter("pbr_rock_nrm",  load("res://assets/maps/pbr_rock_normal.png"))
	smat.set_shader_parameter("pbr_sand_alb",  load("res://assets/maps/pbr_desert_albedo.jpg"))
	smat.set_shader_parameter("pbr_sand_nrm",  load("res://assets/maps/pbr_desert_normal.png"))
	smat.set_shader_parameter("elev_scale", ELEV_SCALE)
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
		flag_nodes.append(flag)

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

func _build_sailing_ships() -> void:
	var by_id := {}; for c in cities: by_id[c["id"]] = c
	var sea_pairs := [["linan","hakata"], ["quanzhou","ryukyu"], ["quanzhou","malacca"], ["malacca","ceylon"], ["ceylon","calicut"], ["calicut","hormuz"], ["aden","cairo"]]
	var mat_wood := _make_mat(Color(0.46, 0.28, 0.15), 0.78, 0.05)
	var mat_sail := _make_mat(Color(0.97, 0.93, 0.82), 0.85, 0.0)
	for idx in range(sea_pairs.size()):
		var pair = sea_pairs[idx]
		if not by_id.has(pair[0]) or not by_id.has(pair[1]): continue
		var a = by_id[pair[0]]; var b = by_id[pair[1]]
		var ship := Node3D.new()
		var hull := MeshInstance3D.new()
		var hm := CapsuleMesh.new(); hm.radius = 0.24; hm.height = 1.25
		hull.mesh = hm; hull.rotation_degrees = Vector3(90, 0, 0); hull.scale = Vector3(1.0, 0.65, 1.0)
		hull.material_override = mat_wood; ship.add_child(hull)
		for oz in [-0.22, 0.22]:
			var sail := MeshInstance3D.new(); var sm := BoxMesh.new(); sm.size = Vector3(0.65, 0.75, 0.06)
			sail.mesh = sm; sail.position = Vector3(0, 0.48, oz); sail.material_override = mat_sail; ship.add_child(sail)
		add_child(ship)
		moving_agents.append({"node": ship, "a": [a["x"], a["y"]], "b": [b["x"], b["y"]], "t": float(idx) * 0.17, "idx": idx})

func toggle_fog() -> void: fog_enabled = not fog_enabled
func explore_all_nearby() -> void: EventBus.toast_message.emit("4K 真实地球 + 多生态 PBR 贴图大舆图已就绪！")

func _unhandled_input(event: InputEvent) -> void:
	if not visible: return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP: cam_dist = clampf(cam_dist * 0.86, 10.0, 210.0); _update_camera_transform()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN: cam_dist = clampf(cam_dist * 1.16, 10.0, 210.0); _update_camera_transform()
		elif event.button_index == MOUSE_BUTTON_RIGHT: dragging_rot = event.pressed; last_mouse = event.position
		elif event.button_index == MOUSE_BUTTON_LEFT: dragging_pan = event.pressed; last_mouse = event.position
	elif event is InputEventMouseMotion:
		var d: Vector2 = event.position - last_mouse; last_mouse = event.position
		if dragging_rot: yaw -= d.x * 0.35; pitch = clampf(pitch - d.y * 0.28, -82.0, -16.0); _update_camera_transform()
		elif dragging_pan:
			var speed := cam_dist * 0.0022; cam_pivot.position.x -= d.x * speed; cam_pivot.position.z -= d.y * speed; _update_camera_transform()
