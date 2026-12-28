class_name BoardTextures
extends RefCounted
## Hybrid PBR material loader: uses bundled 1K CC0 Poly Haven scanned wood maps
## (logged in docs/ASSETS.md) with clean procedural fallbacks for felt, lacquer, and brass.


static func _load_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


static func make_pbr_wood_material(
	prefix: String,
	tint: Color = Color.WHITE,
	uv_scale: Vector3 = Vector3(0.32, 0.32, 0.32),
	clearcoat_amount: float = 0.38,
	normal_strength: float = 0.55
) -> StandardMaterial3D:
	var diff := _load_tex("res://assets/textures/%s_diff.jpg" % prefix)
	var rough := _load_tex("res://assets/textures/%s_rough.jpg" % prefix)
	var nor := _load_tex("res://assets/textures/%s_nor.jpg" % prefix)
	if diff == null:
		return make_wood_material(
			tint.darkened(0.35), tint, 0.40, 101, 128, 0.024, 0.22, clearcoat_amount
		)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.albedo_texture = diff
	if rough != null:
		mat.roughness = 1.0
		mat.roughness_texture = rough
	else:
		mat.roughness = 0.42
	if nor != null:
		mat.normal_enabled = true
		mat.normal_scale = normal_strength
		mat.normal_texture = nor
	mat.metallic = 0.02
	mat.clearcoat_enabled = clearcoat_amount > 0.0
	mat.clearcoat = clearcoat_amount
	mat.clearcoat_roughness = 0.22
	mat.uv1_triplanar = true
	mat.uv1_scale = uv_scale
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat


static func make_wood_material(
	base_color: Color,
	grain_color: Color,
	roughness_base: float,
	seed_value: int,
	size: int = 128,
	stretch_x: float = 0.028,
	stretch_y: float = 0.24,
	clearcoat_amount: float = 0.32
) -> StandardMaterial3D:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 1.0
	noise.fractal_octaves = 4

	var fine := FastNoiseLite.new()
	fine.seed = seed_value + 37
	fine.noise_type = FastNoiseLite.TYPE_VALUE
	fine.frequency = 0.32

	var albedo := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rough := Image.create(size, size, false, Image.FORMAT_L8)
	var bump := Image.create(size, size, false, Image.FORMAT_L8)

	for y in range(size):
		for x in range(size):
			var warp := noise.get_noise_2d(x * stretch_x, y * stretch_y * 0.35) * 4.5
			var ring := sin((float(y) * 0.24 + warp) * 1.45) * 0.5 + 0.5
			var micro := fine.get_noise_2d(x * 0.12, y * 1.6) * 0.5 + 0.5
			var t := clampf(ring * 0.72 + micro * 0.28, 0.0, 1.0)
			var c := base_color.lerp(grain_color, t)
			albedo.set_pixel(x, y, c)
			var r := clampf(roughness_base + (t - 0.5) * 0.16, 0.08, 0.96)
			rough.set_pixel(x, y, Color(r, r, r, 1.0))
			var b := clampf(0.4 + ring * 0.4 + micro * 0.2, 0.0, 1.0)
			bump.set_pixel(x, y, Color(b, b, b, 1.0))

	albedo.generate_mipmaps()
	rough.generate_mipmaps()
	bump.bump_map_to_normal_map(1.4)
	bump.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(albedo)
	mat.roughness_texture = ImageTexture.create_from_image(rough)
	mat.normal_enabled = true
	mat.normal_scale = 0.22
	mat.normal_texture = ImageTexture.create_from_image(bump)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.roughness = 1.0
	mat.metallic = 0.02
	mat.clearcoat_enabled = clearcoat_amount > 0.0
	mat.clearcoat = clearcoat_amount
	mat.clearcoat_roughness = 0.26
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.5, 0.5, 0.5)
	return mat


static func make_felt_material(base_color: Color, seed_value: int, size: int = 128) -> StandardMaterial3D:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_VALUE
	noise.frequency = 0.48
	noise.fractal_octaves = 3

	var albedo := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var bump := Image.create(size, size, false, Image.FORMAT_L8)
	for y in range(size):
		for x in range(size):
			var n := noise.get_noise_2d(float(x), float(y)) * 0.5 + 0.5
			var shade := lerpf(0.86, 1.08, n)
			albedo.set_pixel(x, y, Color(base_color.r * shade, base_color.g * shade, base_color.b * shade, 1.0))
			bump.set_pixel(x, y, Color(n, n, n, 1.0))
	albedo.generate_mipmaps()
	bump.bump_map_to_normal_map(1.8)
	bump.generate_mipmaps()

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(albedo)
	mat.normal_enabled = true
	mat.normal_scale = 0.55
	mat.normal_texture = ImageTexture.create_from_image(bump)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.roughness = 0.94
	mat.metallic = 0.0
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(1.8, 1.8, 1.8)
	return mat


static func make_brass_material() -> StandardMaterial3D:
	var size := 128
	var noise := FastNoiseLite.new()
	noise.seed = 909
	noise.noise_type = FastNoiseLite.TYPE_VALUE
	noise.frequency = 0.35

	var rough := Image.create(size, size, false, Image.FORMAT_L8)
	for y in range(size):
		for x in range(size):
			var streak := noise.get_noise_2d(x * 0.14, y * 1.9) * 0.5 + 0.5
			var r := clampf(0.18 + streak * 0.28, 0.14, 0.50)
			rough.set_pixel(x, y, Color(r, r, r, 1.0))
	rough.generate_mipmaps()

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("b58c3e")
	mat.metallic = 0.94
	mat.roughness = 1.0
	mat.roughness_texture = ImageTexture.create_from_image(rough)
	mat.uv1_triplanar = true
	return mat


static func make_tarnished_bronze_material() -> StandardMaterial3D:
	var mat := make_brass_material()
	mat.albedo_color = Color("6b5438")
	mat.metallic = 0.86
	return mat


static func make_crystal_crown_material(base_color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = base_color.darkened(0.28)
	mat.roughness = 0.08
	mat.metallic = 0.18
	mat.clearcoat_enabled = true
	mat.clearcoat = 1.0
	mat.clearcoat_roughness = 0.04
	mat.emission_enabled = true
	mat.emission = base_color
	mat.emission_energy_multiplier = 0.18
	return mat


static func make_lacquer_material(base_color: Color, _seed_value: int, roughness_value: float = 0.18) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = base_color
	mat.roughness = roughness_value
	mat.metallic = 0.03
	mat.clearcoat_enabled = true
	mat.clearcoat = 0.80
	mat.clearcoat_roughness = 0.11
	return mat


static func make_leather_material(base_color: Color) -> StandardMaterial3D:
	var mat := make_felt_material(base_color, 811, 128)
	mat.roughness = 0.62
	mat.normal_scale = 0.40
	mat.clearcoat_enabled = true
	mat.clearcoat = 0.22
	mat.clearcoat_roughness = 0.38
	return mat
