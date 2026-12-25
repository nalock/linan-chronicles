extends Node3D
## 《临安风云：山河与沧溟》1234年史诗 3D 世界大舆图（Godot 4 与 WebGL 100% 视觉对齐·纯净无云版）
## 特性：420×240 超巨型锐利山脊山川 + 自定义史诗 PBR 岩层/梯田/沙纹/浪花贴图着色器
##       + Catmull-Rom 样条渐宽流动大江与河谷绿洲 + 精雕多层次文明城邦建筑群 + 动态福船与驼队

const MAP_W := 420.0
const MAP_D := 240.0
const GRID_X := 200
const GRID_Z := 116

var factions: Dictionary = {}
var cities: Array = []
var routes: Array = []
var city_nodes: Dictionary = {}
var moving_agents: Array = []
var smooth_rivers: Array = []

var cam_pivot: Node3D
var camera: Camera3D
var sun_light: DirectionalLight3D
var yaw: float = 10.0
var pitch: float = -34.0
var cam_dist: float = 46.0
var dragging_pan: bool = false
var dragging_rot: bool = false
var last_mouse := Vector2.ZERO
var fog_enabled: bool = true

const POLY_EURASIA := [
	[0.015,0.385],[0.022,0.335],[0.055,0.325],[0.048,0.285],[0.082,0.245],[0.118,0.215],[0.158,0.180],
	[0.215,0.150],[0.325,0.132],[0.485,0.115],[0.655,0.122],[0.805,0.172],[0.855,0.245],[0.822,0.305],
	[0.835,0.348],[0.840,0.400],[0.812,0.402],[0.798,0.348],[0.772,0.340],[0.762,0.375],[0.786,0.392],
	[0.774,0.422],[0.788,0.468],[0.798,0.515],[0.780,0.570],[0.738,0.610],[0.710,0.622],[0.718,0.682],
	[0.715,0.732],[0.678,0.742],[0.668,0.792],[0.692,0.834],[0.662,0.825],[0.642,0.742],[0.622,0.678],
	[0.578,0.610],[0.538,0.628],[0.502,0.742],[0.472,0.712],[0.452,0.612],[0.412,0.542],[0.354,0.518],
	[0.306,0.482],[0.348,0.530],[0.368,0.574],[0.306,0.634],[0.274,0.622],[0.244,0.532],[0.216,0.472],
	[0.226,0.422],[0.238,0.402],[0.192,0.390],[0.184,0.352],[0.204,0.340],[0.164,0.382],[0.130,0.330],
	[0.142,0.374],[0.116,0.362],[0.094,0.322],[0.056,0.352],[0.038,0.394],[0.018,0.402]
]
const POLY_AFRICA := [
	[0.015,0.424],[0.088,0.414],[0.148,0.452],[0.208,0.474],[0.246,0.562],[0.296,0.644],[0.332,0.684],
	[0.310,0.764],[0.288,0.844],[0.242,0.912],[0.184,0.946],[0.128,0.872],[0.092,0.742],[0.015,0.600]
]
const POLY_ISLANDS := [
	[[0.848,0.454],[0.866,0.422],[0.908,0.386],[0.918,0.418],[0.874,0.460]],
	[[0.788,0.558],[0.798,0.564],[0.794,0.594],[0.786,0.584]],
	[[0.816,0.525],[0.828,0.528],[0.824,0.544],[0.814,0.540]],
	[[0.788,0.642],[0.808,0.652],[0.810,0.716],[0.790,0.704]],
	[[0.722,0.760],[0.772,0.750],[0.776,0.824],[0.724,0.822]],
	[[0.618,0.770],[0.672,0.834],[0.696,0.872],[0.668,0.882],[0.612,0.804]],
	[[0.698,0.882],[0.768,0.890],[0.770,0.914],[0.696,0.904]],
	[[0.506,0.752],[0.522,0.758],[0.518,0.784],[0.504,0.778]],
	[[0.312,0.842],[0.334,0.834],[0.326,0.912],[0.304,0.904]],
	[[0.114,0.382],[0.130,0.384],[0.126,0.402],[0.112,0.398]],
	[[0.026,0.222],[0.048,0.232],[0.050,0.274],[0.024,0.264]]
]
const POLY_INLAND_SEAS := [
	[[0.314,0.282],[0.338,0.292],[0.340,0.365],[0.316,0.365]],
	[[0.190,0.302],[0.242,0.302],[0.254,0.342],[0.198,0.342]]
]

const RAW_RIVERS := [
	{"w_min": 0.18, "w_max": 0.78, "fertile": true, "col": Color(0.14, 0.58, 0.84), "pts": [[0.595,0.478],[0.625,0.505],[0.655,0.512],[0.682,0.520],[0.708,0.498],[0.730,0.492],[0.754,0.464],[0.778,0.470],[0.796,0.475]]},
	{"w_min": 0.16, "w_max": 0.68, "fertile": true, "col": Color(0.62, 0.54, 0.28), "pts": [[0.595,0.436],[0.632,0.416],[0.650,0.372],[0.682,0.362],[0.692,0.420],[0.725,0.422],[0.758,0.402],[0.780,0.394]]},
	{"w_min": 0.14, "w_max": 0.38, "fertile": true, "col": Color(0.18, 0.64, 0.84), "pts": [[0.708,0.456],[0.735,0.448],[0.760,0.448],[0.784,0.444]]},
	{"w_min": 0.18, "w_max": 0.26, "fertile": false, "col": Color(0.22, 0.74, 0.82), "pts": [[0.772,0.495],[0.760,0.448],[0.742,0.412],[0.746,0.340]]},
	{"w_min": 0.16, "w_max": 0.70, "fertile": true, "col": Color(0.16, 0.60, 0.82), "pts": [[0.484,0.538],[0.518,0.568],[0.548,0.596],[0.568,0.626]]},
	{"w_min": 0.14, "w_max": 0.56, "fertile": true, "col": Color(0.16, 0.58, 0.80), "pts": [[0.472,0.428],[0.454,0.490],[0.436,0.545],[0.418,0.574]]},
	{"w_min": 0.16, "w_max": 0.58, "fertile": true, "col": Color(0.14, 0.60, 0.84), "pts": [[0.246,0.394],[0.268,0.424],[0.286,0.450],[0.304,0.476],[0.314,0.494]]},
	{"w_min": 0.18, "w_max": 0.66, "fertile": true, "col": Color(0.14, 0.64, 0.82), "pts": [[0.228,0.670],[0.216,0.604],[0.205,0.552],[0.196,0.512],[0.192,0.468]]},
	{"w_min": 0.16, "w_max": 0.58, "fertile": false, "col": Color(0.16, 0.56, 0.78), "pts": [[0.272,0.170],[0.290,0.214],[0.296,0.248],[0.314,0.272],[0.324,0.288]]},
	{"w_min": 0.14, "w_max": 0.48, "fertile": false, "col": Color(0.16, 0.58, 0.80), "pts": [[0.092,0.286],[0.130,0.295],[0.168,0.312],[0.196,0.320]]}
]

const TERRAIN_SHADER_CODE := """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
varying vec3 v_world_pos; varying vec3 v_world_norm;
float hash21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x), mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y); }
float fbm(vec2 p) { float v = 0.0; float a = 0.5; mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)); for (int i = 0; i < 4; i++) { v += a * vnoise(p); p = rot * p * 2.05; a *= 0.5; } return v; }
void vertex() { v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; v_world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec3 col = COLOR.rgb;
	float slope = 1.0 - clamp(v_world_norm.y, 0.0, 1.0);
	float macro_tex = fbm(v_world_pos.xz * 0.18); float micro_tex = fbm(v_world_pos.xz * 1.20);
	float strata = sin(v_world_pos.y * 4.5 + macro_tex * 4.5) * 0.5 + 0.5;
	if (v_world_pos.y > 0.08 && v_world_pos.y < 0.78) {
		float foam_wave = sin(v_world_pos.y * 14.0 - TIME * 2.2 + macro_tex * 6.0);
		col = mix(col, vec3(0.88, 0.94, 0.96), smoothstep(0.62, 0.16, v_world_pos.y) * smoothstep(0.25, 0.85, foam_wave * 0.5 + 0.5) * 0.58);
	}
	float rock_mask = smoothstep(0.18, 0.52, slope) * smoothstep(1.4, 4.8, v_world_pos.y);
	col = mix(col, mix(vec3(0.16, 0.30, 0.32), vec3(0.46, 0.45, 0.40), strata * 0.62 + micro_tex * 0.38), rock_mask * 0.72);
	float sand_mask = smoothstep(0.14, 0.32, col.r - col.b) * (1.0 - slope);
	float ripple = sin((v_world_pos.x * 2.4 + v_world_pos.z * 1.6) + macro_tex * 5.0) * 0.5 + 0.5;
	col *= (1.0 - sand_mask * 0.12 + sand_mask * ripple * 0.18);
	float field_mask = (1.0 - rock_mask) * (1.0 - sand_mask) * smoothstep(0.5, 1.6, v_world_pos.y) * smoothstep(5.5, 2.2, v_world_pos.y);
	col *= (0.90 + 0.20 * macro_tex) * (1.0 + field_mask * (hash21(floor(v_world_pos.xz * 0.42)) - 0.5) * 0.16);
	if (v_world_pos.y > 8.2) col = mix(col, vec3(0.96, 0.98, 1.0), smoothstep(8.2, 10.6, v_world_pos.y + (macro_tex - 0.5) * 1.6) * (1.0 - slope * 0.50));
	ALBEDO = col * clamp(0.72 + v_world_pos.y * 0.055, 0.72, 1.0);
	ROUGHNESS = mix(0.86, 0.55, rock_mask); METALLIC = 0.04;
}
"""

const OCEAN_SHADER_CODE := """
shader_type spatial;
render_mode cull_back, blend_mix, specular_schlick_ggx;
varying vec3 v_world_pos;
float hash21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x), mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y); }
float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * vnoise(p); p *= 2.03; a *= 0.5; } return v; }
void vertex() { v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float w1 = fbm(v_world_pos.xz * 0.22 + vec2(TIME * 0.35, -TIME * 0.22));
	float w2 = vnoise(v_world_pos.xz * 0.65 + vec2(-TIME * 0.42, TIME * 0.30));
	vec3 sea = mix(vec3(0.035, 0.13, 0.23), vec3(0.08, 0.28, 0.40), smoothstep(0.25, 0.80, w1));
	vec2 g = abs(fract(v_world_pos.xz * 0.038 + 0.5) - 0.5) / 0.038;
	sea = mix(sea, vec3(0.62, 0.50, 0.28), (1.0 - smoothstep(0.06, 0.22, min(g.x, g.y))) * 0.16);
	ALBEDO = sea + vec3(0.02, 0.05, 0.06) * w2; ROUGHNESS = 0.18; METALLIC = 0.22; ALPHA = 0.94;
}
"""

const RIVER_SHADER_CODE := """
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
varying vec3 v_wp;
void vertex() { v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float flow = sin(v_wp.x * 1.4 - TIME * 2.4) * cos(v_wp.z * 1.4 + TIME * 1.8) * 0.5 + 0.5;
	ALBEDO = COLOR.rgb * (0.82 + flow * 0.34); ROUGHNESS = 0.12; METALLIC = 0.28;
}
"""

func _ready() -> void:
	_load_world_data()
	_prepare_smooth_rivers()
	_setup_camera_and_environment()
	_build_3d_terrain_mesh()
	_build_3d_ocean()
	_build_3d_rivers()
	_build_3d_great_wall_and_wonders()
	_build_3d_forests_and_peaks()
	_build_3d_cities()
	_build_3d_routes()
	_build_3d_ships_and_caravans()

func _process(delta: float) -> void:
	for ag in moving_agents:
		ag["t"] = fmod(ag["t"] + delta * 0.045, 1.0)
		var p := norm_to_world(lerpf(ag["a"][0], ag["b"][0], ag["t"]), lerpf(ag["a"][1], ag["b"][1], ag["t"]))
		p.y = maxf(0.28, p.y + 0.20)
		ag["node"].position = p

func _smooth_catmull_rom(pts: Array, steps_per_seg: int = 5) -> Array:
	var out: Array = []
	for i in range(pts.size() - 1):
		var p0 = pts[maxi(0, i-1)]; var p1 = pts[i]; var p2 = pts[i+1]; var p3 = pts[mini(pts.size()-1, i+2)]
		for s in range(steps_per_seg):
			var t := float(s)/float(steps_per_seg); var t2 := t*t; var t3 := t2*t
			out.append([
				0.5*((2.0*p1[0])+(-p0[0]+p2[0])*t+(2.0*p0[0]-5.0*p1[0]+4.0*p2[0]-p3[0])*t2+(-p0[0]+3.0*p1[0]-3.0*p2[0]+p3[0])*t3),
				0.5*((2.0*p1[1])+(-p0[1]+p2[1])*t+(2.0*p0[1]-5.0*p1[1]+4.0*p2[1]-p3[1])*t2+(-p0[1]+3.0*p1[1]-3.0*p2[1]+p3[1])*t3)
			])
	out.append(pts[pts.size() - 1])
	return out

func _prepare_smooth_rivers() -> void:
	smooth_rivers.clear()
	for r in RAW_RIVERS:
		var item := r.duplicate(); item["spts"] = _smooth_catmull_rom(r["pts"], 5); smooth_rivers.append(item)

func _load_world_data() -> void:
	var path := "res://data/world_map_data.json"
	if FileAccess.file_exists(path):
		var parsed = JSON.parse_string(FileAccess.open(path, FileAccess.READ).get_as_text())
		if typeof(parsed) == TYPE_DICTIONARY:
			factions = parsed.get("factions", {}); cities = parsed.get("cities", []); routes = parsed.get("routes", [])

func _setup_camera_and_environment() -> void:
	var env := Environment.new(); var sky := Sky.new(); var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.10, 0.22, 0.36); sky_mat.sky_horizon_color = Color(0.46, 0.54, 0.60); sky_mat.ground_bottom_color = Color(0.05, 0.13, 0.20)
	sky.sky_material = sky_mat; env.background_mode = Environment.BG_SKY; env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_energy = 0.65
	env.fog_enabled = true; env.fog_light_color = Color(0.24, 0.36, 0.46); env.fog_density = 0.0015; env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)

	sun_light = DirectionalLight3D.new(); sun_light.rotation_degrees = Vector3(-42, 34, 0)
	sun_light.light_color = Color(1.0, 0.94, 0.80); sun_light.light_energy = 1.45; sun_light.shadow_enabled = true; add_child(sun_light)

	cam_pivot = Node3D.new(); cam_pivot.position = Vector3(108.0, 0.0, -2.0); add_child(cam_pivot)
	camera = Camera3D.new(); camera.fov = 42.0; camera.far = 1400.0; cam_pivot.add_child(camera); _update_camera_transform()

func _update_camera_transform() -> void:
	if camera == null: return
	var pr := deg_to_rad(pitch); var yr := deg_to_rad(yaw)
	camera.position = Vector3(sin(yr)*cos(pr)*cam_dist, -sin(pr)*cam_dist, cos(yr)*cos(pr)*cam_dist)
	camera.look_at(cam_pivot.position, Vector3.UP)

func norm_to_world(nx: float, ny: float) -> Vector3: return Vector3((nx - 0.5) * MAP_W, _sample_height(nx, ny), (ny - 0.5) * MAP_D)

func _point_in_poly(x: float, y: float, poly: Array) -> bool:
	var inside := false; var j := poly.size() - 1
	for i in range(poly.size()):
		var xi: float = poly[i][0]; var yi: float = poly[i][1]; var xj: float = poly[j][0]; var yj: float = poly[j][1]
		if ((yi > y) != (yj > y)) and (x < (xj - xi) * (y - yi) / (yj - yi + 0.000001) + xi): inside = not inside
		j = i
	return inside

func _dist_to_poly_edges(x: float, y: float, poly: Array) -> float:
	var min_d := 999.0; var j := poly.size() - 1
	for i in range(poly.size()):
		var ax: float = poly[j][0]; var ay: float = poly[j][1]; var bx: float = poly[i][0]; var by: float = poly[i][1]
		var dx := bx - ax; var dy := by - ay
		var t := clampf(((x-ax)*dx + (y-ay)*dy) / (dx*dx + dy*dy + 0.000001), 0.0, 1.0)
		min_d = minf(min_d, Vector2(x - (ax+t*dx), y - (ay+t*dy)).length()); j = i
	return min_d

func _dist_to_polyline(x: float, y: float, pts: Array) -> float:
	var min_d := 999.0
	for i in range(pts.size() - 1):
		var ax: float = pts[i][0]; var ay: float = pts[i][1]; var bx: float = pts[i+1][0]; var by: float = pts[i+1][1]
		var dx := bx - ax; var dy := by - ay
		var t := clampf(((x-ax)*dx + (y-ay)*dy) / (dx*dx + dy*dy + 0.000001), 0.0, 1.0)
		min_d = minf(min_d, Vector2(x - (ax+t*dx), y - (ay+t*dy)).length())
	return min_d

func _ridge_noise(u: float, v: float) -> float:
	var r1 := 1.0 - absf(sin(u * 48.0 + cos(v * 34.0) * 1.4))
	var r2 := 1.0 - absf(sin(u * 105.0 - v * 86.0 + r1 * 1.8))
	var r3 := 1.0 - absf(cos(u * 195.0 + v * 165.0))
	return pow(r1, 1.8) * 0.55 + pow(r2, 2.0) * 0.30 + r3 * 0.15

func _sample_height(u: float, v: float) -> float:
	var is_land := _point_in_poly(u, v, POLY_EURASIA) or _point_in_poly(u, v, POLY_AFRICA)
	var edge_d := 999.0
	if is_land:
		edge_d = minf(_dist_to_poly_edges(u, v, POLY_EURASIA), _dist_to_poly_edges(u, v, POLY_AFRICA))
		for sea in POLY_INLAND_SEAS:
			if _point_in_poly(u, v, sea): is_land = false; break
	else:
		for isl in POLY_ISLANDS:
			if _point_in_poly(u, v, isl): is_land = true; edge_d = _dist_to_poly_edges(u, v, isl); break
	if not is_land: return -1.4
	var h := 0.55 + minf(1.85, edge_d * 46.0); var ridge := _ridge_noise(u, v)
	var ranges := [[0.545,0.495,0.075,0.052,8.8,7.2],[0.465,0.352,0.062,0.026,4.6,5.2],[0.672,0.454,0.044,0.020,2.5,3.2],[0.720,0.365,0.020,0.042,2.2,2.8],[0.635,0.562,0.032,0.036,2.8,3.4],[0.315,0.395,0.046,0.028,3.6,3.8],[0.275,0.330,0.034,0.015,3.2,4.2],[0.108,0.302,0.038,0.018,3.5,4.6],[0.360,0.190,0.014,0.065,1.8,2.4]]
	for rg in ranges:
		var dx := (u - rg[0]) / rg[2]; var dy := (v - rg[1]) / rg[3]
		var env := exp(-(dx*dx + dy*dy))
		if env > 0.01: h += env * (rg[4] + ridge * rg[5])
	for r in smooth_rivers:
		var rd := _dist_to_polyline(u, v, r["spts"])
		if rd < 0.014: h -= pow(1.0 - rd / 0.014, 1.6) * minf(1.6, h * 0.42)
	h += sin(u * 85.0) * cos(v * 68.0) * 0.35 + (ridge - 0.5) * 0.45
	return maxf(0.28, h)

func _height_to_color(u: float, v: float, h: float) -> Color:
	if h < 0.0: return Color(0.06, 0.22, 0.32)
	var base := Color(0.22, 0.50, 0.33).lerp(Color(0.42, 0.58, 0.40), clampf(h / 4.8, 0.0, 1.0))
	if h > 9.4: return Color(0.96, 0.98, 1.0)
	elif h > 5.2: base = Color(0.19, 0.48, 0.46)
	elif (u > 0.17 and u < 0.37 and v > 0.43 and v < 0.66) or (u > 0.42 and u < 0.59 and v > 0.31 and v < 0.41) or (u < 0.20 and v > 0.44 and v < 0.64): base = Color(0.81, 0.68, 0.43)
	elif v < 0.30 and u > 0.24: base = Color(0.54, 0.63, 0.36)
	if h < 5.5:
		for r in smooth_rivers:
			if not r["fertile"]: continue
			var rd := _dist_to_polyline(u, v, r["spts"])
			if rd < 0.017: base = base.lerp(Color(0.20, 0.56, 0.30), (1.0 - rd / 0.017) * 0.68); break
	var d1 := 999.0; var d2 := 999.0; var f1 := ""; var f2 := ""
	for c in cities:
		var d := Vector2((u - c["x"]) * 1.15, v - c["y"]).length()
		if d < d1: d2 = d1; f2 = f1; d1 = d; f1 = c["faction"]
		elif d < d2: d2 = d; f2 = c["faction"]
	if d1 < 0.16 and factions.has(f1):
		var fc := Color.html(factions[f1].get("color", "#888888"))
		if f1 != f2 and (d2 - d1) < 0.006 and d1 < 0.14: return fc.lightened(0.45)
		return base.lerp(fc, 0.40)
	return base

func _build_3d_terrain_mesh() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in range(GRID_Z):
		for ix in range(GRID_X):
			var u0 := float(ix)/GRID_X; var u1 := float(ix+1)/GRID_X; var v0 := float(iz)/GRID_Z; var v1 := float(iz+1)/GRID_Z
			var p00 := norm_to_world(u0,v0); var p10 := norm_to_world(u1,v0); var p01 := norm_to_world(u0,v1); var p11 := norm_to_world(u1,v1)
			var c00 := _height_to_color(u0,v0,p00.y); var c10 := _height_to_color(u1,v0,p10.y); var c01 := _height_to_color(u0,v1,p01.y); var c11 := _height_to_color(u1,v1,p11.y)
			st.set_color(c00); st.add_vertex(p00); st.set_color(c10); st.add_vertex(p10); st.set_color(c11); st.add_vertex(p11)
			st.set_color(c00); st.add_vertex(p00); st.set_color(c11); st.add_vertex(p11); st.set_color(c01); st.add_vertex(p01)
	st.generate_normals()
	var mi := MeshInstance3D.new(); mi.mesh = st.commit()
	var sh := Shader.new(); sh.code = TERRAIN_SHADER_CODE; var smat := ShaderMaterial.new(); smat.shader = sh
	mi.material_override = smat; add_child(mi)

func _build_3d_ocean() -> void:
	var ocean := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(MAP_W * 2.4, MAP_D * 2.4)
	ocean.mesh = pm; ocean.position.y = 0.04
	var sh := Shader.new(); sh.code = OCEAN_SHADER_CODE; var smat := ShaderMaterial.new(); smat.shader = sh
	ocean.material_override = smat; add_child(ocean)

func _build_3d_rivers() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in smooth_rivers:
		var pts: Array = r["spts"]; var col: Color = r["col"]; var n := pts.size() - 1
		for i in range(n):
			var w0 := lerpf(r["w_min"], r["w_max"], float(i)/float(n)); var w1 := lerpf(r["w_min"], r["w_max"], float(i+1)/float(n))
			var p0 := norm_to_world(pts[i][0], pts[i][1]); var p1 := norm_to_world(pts[i+1][0], pts[i+1][1])
			p0.y = maxf(0.22, p0.y + 0.28); p1.y = maxf(0.22, p1.y + 0.28)
			var dir := Vector3(p1.x - p0.x, 0.0, p1.z - p0.z).normalized()
			var s0 := Vector3(-dir.z, 0.0, dir.x) * w0; var s1 := Vector3(-dir.z, 0.0, dir.x) * w1
			st.set_color(col); st.add_vertex(p0-s0); st.add_vertex(p1-s1); st.add_vertex(p1+s1)
			st.set_color(col); st.add_vertex(p0-s0); st.add_vertex(p1+s1); st.add_vertex(p0+s0)
	st.generate_normals()
	var mi := MeshInstance3D.new(); mi.mesh = st.commit()
	var sh := Shader.new(); sh.code = RIVER_SHADER_CODE; var smat := ShaderMaterial.new(); smat.shader = sh
	mi.material_override = smat; add_child(mi)

func _add_prop_box(parent: Node3D, pos: Vector3, sz: Vector3, col: Color) -> void:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz
	mi.mesh = bm; mi.position = pos + Vector3(0, sz.y * 0.5, 0)
	var mat := StandardMaterial3D.new(); mat.albedo_color = col; mat.roughness = 0.78
	mi.material_override = mat; parent.add_child(mi)

func _add_prop_cone(parent: Node3D, pos: Vector3, radius: float, height: float, col: Color, segs: int = 8) -> void:
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = 0.0; cm.bottom_radius = radius; cm.height = height; cm.radial_segments = segs
	mi.mesh = cm; mi.position = pos + Vector3(0, height * 0.5, 0)
	var mat := StandardMaterial3D.new(); mat.albedo_color = col; mat.roughness = 0.72
	mi.material_override = mat; parent.add_child(mi)

func _build_3d_great_wall_and_wonders() -> void:
	var wall := [[0.578,0.364],[0.610,0.368],[0.642,0.364],[0.676,0.352],[0.712,0.334],[0.746,0.332],[0.774,0.336]]
	for i in range(wall.size() - 1):
		for s in range(10):
			var t := (float(s)+0.5)/10.0; var p := norm_to_world(lerpf(wall[i][0],wall[i+1][0],t), lerpf(wall[i][1],wall[i+1][1],t))
			_add_prop_box(self, p, Vector3(1.20, 0.88, 0.46), Color(0.76, 0.72, 0.62))
			if s % 2 == 0: _add_prop_box(self, p + Vector3(0, 0.88, 0), Vector3(0.74, 0.68, 0.74), Color(0.86, 0.80, 0.68))
	var leifeng := norm_to_world(0.779, 0.503)
	_add_prop_box(self, leifeng, Vector3(1.15, 0.35, 1.15), Color(0.78, 0.72, 0.60)); _add_prop_box(self, leifeng + Vector3(0, 0.35, 0), Vector3(0.82, 0.85, 0.82), Color(0.74, 0.24, 0.18))
	_add_prop_cone(self, leifeng + Vector3(0, 1.20, 0), 0.85, 0.52, Color(0.20, 0.26, 0.34), 8); _add_prop_cone(self, leifeng + Vector3(0, 1.72, 0), 0.62, 0.75, Color(0.96, 0.82, 0.36), 8)
	var giza := norm_to_world(0.184, 0.520)
	_add_prop_cone(self, giza, 1.8, 2.2, Color(0.90, 0.78, 0.48), 4); _add_prop_cone(self, giza + Vector3(1.9, 0, 1.0), 1.3, 1.55, Color(0.86, 0.73, 0.44), 4)
	var fuji := norm_to_world(0.892, 0.415)
	_add_prop_cone(self, fuji, 2.3, 3.4, Color(0.34, 0.38, 0.46), 8); _add_prop_cone(self, fuji + Vector3(0, 2.0, 0), 1.0, 1.5, Color(0.97, 0.98, 1.0), 8)
	var angkor := norm_to_world(0.664, 0.720)
	_add_prop_box(self, angkor, Vector3(2.9, 0.62, 2.9), Color(0.58, 0.52, 0.42)); _add_prop_cone(self, angkor + Vector3(0, 0.62, 0), 0.65, 2.4, Color(0.74, 0.66, 0.48), 8)

func _build_3d_forests_and_peaks() -> void:
	for f in [[0.742,0.530],[0.718,0.545],[0.695,0.562],[0.675,0.675],[0.652,0.755],[0.740,0.790],[0.145,0.255],[0.195,0.205]]:
		var p := norm_to_world(f[0], f[1])
		if p.y > 0.30: _add_prop_cone(self, p, 0.72, 2.30, Color(0.15, 0.44, 0.24), 8); _add_prop_cone(self, p + Vector3(1.15, 0, 0.78), 0.58, 1.90, Color(0.19, 0.50, 0.28), 8)
	for sp in [[0.515,0.502,1.25],[0.542,0.508,1.48],[0.568,0.502,1.52],[0.592,0.512,1.28],[0.468,0.358,1.22],[0.106,0.302,1.12]]:
		var p := norm_to_world(sp[0], sp[1]); var sc: float = sp[2]
		_add_prop_cone(self, p - Vector3(0, 0.8, 0), 2.4*sc, 3.8*sc, Color(0.28, 0.42, 0.42), 8); _add_prop_cone(self, p + Vector3(0, 1.1*sc, 0), 1.25*sc, 2.0*sc, Color(0.96, 0.98, 1.0), 8)
		_add_prop_cone(self, p + Vector3(1.8*sc, -0.9, 0.9*sc), 1.6*sc, 2.4*sc, Color(0.24, 0.44, 0.42), 8); _add_prop_cone(self, p + Vector3(-1.7*sc, -0.9, -0.8*sc), 1.5*sc, 2.2*sc, Color(0.26, 0.46, 0.44), 8)

func _build_3d_cities() -> void:
	for c in cities:
		var pos := norm_to_world(c["x"], c["y"]); pos.y = maxf(0.28, pos.y)
		var fac: Dictionary = factions.get(c["faction"], {}); var col := Color.html(fac.get("color", "#e6b84c"))
		var style: String = fac.get("style", "song"); var s := 2.25 if c["tier"] == "T4" else (1.62 if c["tier"] == "T3" else 1.16)
		var root := Node3D.new(); root.position = pos
		_add_prop_box(root, Vector3.ZERO, Vector3(s*1.58, s*0.24, s*1.58), Color(0.68, 0.64, 0.56))
		_add_prop_box(root, Vector3(0, s*0.24, 0), Vector3(s*1.40, s*0.18, s*1.40), col)
		if c["tier"] == "T4" or c["tier"] == "T3":
			for ox in [-0.68, 0.68]:
				for oz in [-0.68, 0.68]:
					_add_prop_box(root, Vector3(ox*s, s*0.24, oz*s), Vector3(s*0.24, s*0.42, s*0.24), Color(0.76, 0.72, 0.64))
					_add_prop_cone(root, Vector3(ox*s, s*0.66, oz*s), s*0.22, s*0.20, Color(0.24, 0.28, 0.34), 4)
		if style == "steppe":
			_add_prop_cone(root, Vector3(0, s*0.42, 0), s*0.55, s*0.56, Color(0.94, 0.88, 0.74), 8); _add_prop_cone(root, Vector3(0, s*0.84, 0), s*0.36, s*0.34, Color(0.95, 0.76, 0.30), 8)
		elif style == "arab":
			_add_prop_box(root, Vector3(0, s*0.42, 0), Vector3(s*0.92, s*0.46, s*0.92), Color(0.88, 0.80, 0.64)); _add_prop_cone(root, Vector3(0, s*0.88, 0), s*0.52, s*0.64, Color(0.18, 0.68, 0.66), 8)
		elif style == "india":
			_add_prop_box(root, Vector3(0, s*0.42, 0), Vector3(s*0.94, s*0.40, s*0.94), Color(0.82, 0.60, 0.36)); _add_prop_cone(root, Vector3(0, s*0.82, 0), s*0.46, s*0.92, Color(0.92, 0.70, 0.30), 8)
		elif style == "euro":
			_add_prop_box(root, Vector3(0, s*0.42, 0), Vector3(s*0.78, s*0.82, s*0.78), Color(0.76, 0.76, 0.80)); _add_prop_cone(root, Vector3(0, s*1.24, 0), s*0.62, s*0.72, Color(0.68, 0.24, 0.24), 4)
		else:
			_add_prop_box(root, Vector3(0, s*0.42, 0), Vector3(s*0.88, s*0.48, s*0.76), Color(0.76, 0.22, 0.18)); _add_prop_cone(root, Vector3(0, s*0.90, 0), s*0.98, s*0.44, Color(0.20, 0.26, 0.34), 4)
			if c["tier"] == "T4": _add_prop_cone(root, Vector3(0, s*1.56, 0), s*0.68, s*0.46, Color(0.96, 0.80, 0.34), 4)
		var lbl := Label3D.new(); lbl.text = c["name"]; lbl.position = Vector3(0, s * 2.35, 0)
		lbl.font_size = 54 if c["tier"] == "T4" else 38; lbl.modulate = Color(1.0, 0.92, 0.68) if c["tier"] == "T4" else Color(0.92, 0.90, 0.84)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; root.add_child(lbl); add_child(root); city_nodes[c["id"]] = root

func _build_3d_routes() -> void:
	var by_id := {}; for c in cities: by_id[c["id"]] = c
	var st_land := SurfaceTool.new(); st_land.begin(Mesh.PRIMITIVE_LINES); var st_sea := SurfaceTool.new(); st_sea.begin(Mesh.PRIMITIVE_LINES)
	for r in routes:
		if not by_id.has(r[0]) or not by_id.has(r[1]): continue
		var a = by_id[r[0]]; var b = by_id[r[1]]
		var pa := norm_to_world(a["x"], a["y"]); pa.y = maxf(0.32, pa.y + 0.34); var pb := norm_to_world(b["x"], b["y"]); pb.y = maxf(0.32, pb.y + 0.34)
		if r[2] == "land": st_land.add_vertex(pa); st_land.add_vertex(pb)
		else: st_sea.add_vertex(pa); st_sea.add_vertex(pb)
	var ml := MeshInstance3D.new(); ml.mesh = st_land.commit(); var mat_l := StandardMaterial3D.new(); mat_l.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mat_l.albedo_color = Color(0.96, 0.80, 0.42, 0.85); ml.material_override = mat_l; add_child(ml)
	var ms := MeshInstance3D.new(); ms.mesh = st_sea.commit(); var mat_s := StandardMaterial3D.new(); mat_s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mat_s.albedo_color = Color(0.45, 0.92, 0.88, 0.85); ms.material_override = mat_s; add_child(ms)

func _build_3d_ships_and_caravans() -> void:
	var pairs := [{"a":[0.772,0.495],"b":[0.862,0.442],"sea":true},{"a":[0.762,0.568],"b":[0.662,0.840],"sea":true},{"a":[0.662,0.840],"b":[0.474,0.715],"sea":true},{"a":[0.672,0.436],"b":[0.572,0.366],"sea":false},{"a":[0.462,0.370],"b":[0.286,0.450],"sea":false}]
	for i in range(pairs.size()):
		var p = pairs[i]; var n := Node3D.new()
		if p["sea"]: _add_prop_box(n, Vector3.ZERO, Vector3(1.45, 0.48, 0.65), Color(0.55, 0.32, 0.16)); _add_prop_cone(n, Vector3(0, 0.48, 0), 0.72, 1.60, Color(0.98, 0.94, 0.82), 4)
		else: _add_prop_box(n, Vector3.ZERO, Vector3(0.85, 0.60, 0.50), Color(0.76, 0.56, 0.30)); _add_prop_box(n, Vector3(0, 0.60, 0), Vector3(0.56, 0.34, 0.42), Color(0.88, 0.28, 0.22))
		add_child(n); moving_agents.append({"node": n, "a": p["a"], "b": p["b"], "t": float(i) * 0.21})

func toggle_fog() -> void: fog_enabled = not fog_enabled
func explore_all_nearby() -> void: EventBus.toast_message.emit("澄澈史诗 3D 欧亚非大舆图已展开！右键旋转，滚轮贴地细赏山河城邦！")

func _unhandled_input(event: InputEvent) -> void:
	if not visible: return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP: cam_dist = clampf(cam_dist * 0.86, 12.0, 340.0); _update_camera_transform()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN: cam_dist = clampf(cam_dist * 1.16, 12.0, 340.0); _update_camera_transform()
		elif event.button_index == MOUSE_BUTTON_RIGHT: dragging_rot = event.pressed; last_mouse = event.position
		elif event.button_index == MOUSE_BUTTON_LEFT: dragging_pan = event.pressed; last_mouse = event.position
	elif event is InputEventMouseMotion:
		var d: Vector2 = event.position - last_mouse; last_mouse = event.position
		if dragging_rot: yaw -= d.x * 0.35; pitch = clampf(pitch - d.y * 0.28, -80.0, -16.0); _update_camera_transform()
		elif dragging_pan:
			var speed := cam_dist * 0.0024; cam_pivot.position.x -= d.x * speed; cam_pivot.position.z -= d.y * speed; _update_camera_transform()
