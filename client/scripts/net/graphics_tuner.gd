class_name GraphicsTuner
extends RefCounted
## Hardware auto-detection and 4-tier quality tuning (Low / Medium / High / Ultra).
## Persists detected tier in user://settings.cfg so first launch benchmarks once.

const TIER_NAMES: Array[String] = ["Low", "Medium", "High", "Ultra"]
const TIER_LOW := 0
const TIER_MEDIUM := 1
const TIER_HIGH := 2
const TIER_ULTRA := 3


static func detect_hardware() -> Dictionary:
	return {
		"os": OS.get_name(),
		"cpu": OS.get_processor_name(),
		"cores": OS.get_processor_count(),
		"gpu": RenderingServer.get_video_adapter_name(),
		"vendor": RenderingServer.get_video_adapter_vendor(),
		"renderer": RenderingServer.get_current_rendering_method(),
	}


static func classify_tier(hw: Dictionary, avg_frame_ms: float = -1.0) -> int:
	var os_name := str(hw.get("os", "")).to_lower()
	var gpu := str(hw.get("gpu", "")).to_lower()
	var renderer := str(hw.get("renderer", "")).to_lower()
	var cores := int(hw.get("cores", 4))

	if os_name == "web":
		return TIER_LOW if avg_frame_ms > 24.0 else TIER_MEDIUM

	var tier := TIER_MEDIUM
	if gpu.contains("rtx") or gpu.contains("rx 7") or gpu.contains("rx 68") or gpu.contains("rx 69") or gpu.contains("apple m3") or gpu.contains("apple m4"):
		tier = TIER_ULTRA
	elif gpu.contains("gtx") or gpu.contains("rx ") or gpu.contains("radeon pro") or gpu.contains("apple m1") or gpu.contains("apple m2") or gpu.contains("arc "):
		tier = TIER_HIGH
	elif os_name == "android" or os_name == "ios":
		tier = TIER_LOW if cores <= 4 else TIER_MEDIUM
	elif gpu.contains("intel") or gpu.contains("uhd") or gpu.contains("iris") or gpu.contains("vega") or gpu.contains("llvmpipe"):
		tier = TIER_MEDIUM

	if renderer != "forward_plus" and tier > TIER_HIGH:
		tier = TIER_HIGH

	# Adjust tier downward if measured frame-time probe is slow.
	if avg_frame_ms > 0.0:
		if avg_frame_ms > 33.0:
			tier = TIER_LOW
		elif avg_frame_ms > 22.0 and tier > TIER_MEDIUM:
			tier = TIER_MEDIUM
		elif avg_frame_ms > 16.5 and tier > TIER_HIGH:
			tier = TIER_HIGH

	return tier


static func profile_for_tier(tier: int) -> Dictionary:
	match clampi(tier, TIER_LOW, TIER_ULTRA):
		TIER_LOW:
			return {
				"msaa": Viewport.MSAA_DISABLED,
				"scale": 0.78,
				"shadows": false,
				"ssao": false,
				"ssil": false,
				"ssr": false,
				"fog": false,
				"glow": false,
				"dof": false,
				"dust_amount": 0,
				"fps_cap": 60,
			}
		TIER_MEDIUM:
			return {
				"msaa": Viewport.MSAA_2X,
				"scale": 0.90,
				"shadows": true,
				"ssao": false,
				"ssil": false,
				"ssr": false,
				"fog": false,
				"glow": false,
				"dof": false,
				"dust_amount": 24,
				"fps_cap": 60,
			}
		TIER_HIGH:
			return {
				"msaa": Viewport.MSAA_4X,
				"scale": 1.0,
				"shadows": true,
				"ssao": true,
				"ssil": false,
				"ssr": false,
				"fog": false,
				"glow": true,
				"dof": true,
				"dust_amount": 48,
				"fps_cap": 0,
			}
		_:
			return {
				"msaa": Viewport.MSAA_4X,
				"scale": 1.0,
				"shadows": true,
				"ssao": true,
				"ssil": true,
				"ssr": true,
				"fog": true,
				"glow": true,
				"dof": true,
				"dust_amount": 64,
				"fps_cap": 0,
			}


static func apply_to_scene(
	tier: int,
	viewport: Viewport,
	env: Environment,
	spot: SpotLight3D,
	camera: Camera3D,
	dust: GPUParticles3D
) -> Dictionary:
	var prof := profile_for_tier(tier)
	if viewport != null:
		viewport.msaa_3d = int(prof["msaa"])
		viewport.scaling_3d_scale = float(prof["scale"])
	if spot != null:
		spot.shadow_enabled = bool(prof["shadows"])
	if dust != null:
		var amount := int(prof["dust_amount"])
		dust.visible = amount > 0
		dust.emitting = amount > 0
		if amount > 0:
			dust.amount = amount
	if env != null and RenderingServer.get_current_rendering_method() == "forward_plus":
		env.ssao_enabled = bool(prof["ssao"])
		env.ssil_enabled = bool(prof["ssil"])
		env.ssr_enabled = bool(prof["ssr"])
		env.volumetric_fog_enabled = bool(prof["fog"])
		env.glow_enabled = bool(prof["glow"])
	if camera != null and camera.attributes is CameraAttributesPractical:
		var attrs := camera.attributes as CameraAttributesPractical
		attrs.dof_blur_far_enabled = bool(prof["dof"])
	Engine.max_fps = int(prof["fps_cap"])
	return prof
