extends RefCounted
## Verifies GraphicsTuner hardware tier classification across platforms.


func run() -> Array[String]:
	var failures: Array[String] = []

	var rtx_hw := {"os": "Linux", "gpu": "NVIDIA GeForce RTX 3050 6GB Laptop GPU", "cores": 12, "renderer": "forward_plus"}
	if GraphicsTuner.classify_tier(rtx_hw, 8.0) != GraphicsTuner.TIER_ULTRA:
		failures.append("RTX 3050 with fast frame time should be Ultra")

	var rtx_compat := {"os": "Linux", "gpu": "NVIDIA GeForce RTX 3050", "cores": 12, "renderer": "gl_compatibility"}
	if GraphicsTuner.classify_tier(rtx_compat, 10.0) != GraphicsTuner.TIER_HIGH:
		failures.append("RTX on compatibility renderer should cap at High")

	var slow_phone := {"os": "Android", "gpu": "Adreno 610", "cores": 4, "renderer": "gl_compatibility"}
	if GraphicsTuner.classify_tier(slow_phone, 38.0) != GraphicsTuner.TIER_LOW:
		failures.append("Slow Android device should tune to Low")

	var intel_igpu := {"os": "Windows", "gpu": "Intel UHD Graphics", "cores": 8, "renderer": "forward_plus"}
	if GraphicsTuner.classify_tier(intel_igpu, 15.0) != GraphicsTuner.TIER_MEDIUM:
		failures.append("Intel UHD should tune to Medium")

	var web_fast := {"os": "Web", "gpu": "WebGL2", "cores": 8, "renderer": "gl_compatibility"}
	if GraphicsTuner.classify_tier(web_fast, 14.0) != GraphicsTuner.TIER_LOW:
		failures.append("WebGL2 should default to Low for flicker-free smoothness")

	var web_slow := {"os": "Web", "gpu": "WebGL2", "cores": 2, "renderer": "gl_compatibility"}
	if GraphicsTuner.classify_tier(web_slow, 28.0) != GraphicsTuner.TIER_LOW:
		failures.append("Slow WebGL2 should tune to Low")

	return failures
