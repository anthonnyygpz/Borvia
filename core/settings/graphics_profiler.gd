class_name GraphicsProfiler

enum QualityTier { LOW = 0, MEDIUM = 1, HIGH = 2, ULTRA = 3 }

const TIER_NAMES: Array[String] = ["Bajo", "Medio", "Alto", "Ultra"]

const ULTRA_GPU_PATTERNS: Array[String] = [
	"rtx 50", "rtx 4090", "rtx 4080", "rtx 4070", "rtx 3090", "rtx 3080",
	"rx 9070", "rx 7900", "rx 7800", "rx 7700", "rx 6950", "rx 6900", "rx 6800",
	"arc b580", "arc a770", "apple m3 max", "apple m3 pro", "apple m4 max", "apple m4 pro"
]

const HIGH_GPU_PATTERNS: Array[String] = [
	"rtx 4060", "rtx 4050", "rtx 3070", "rtx 3060", "rtx 3050", "rtx 2080", "rtx 2070", "rtx 2060",
	"gtx 1080", "gtx 1070", "gtx 1660",
	"rx 7600", "rx 6750", "rx 6700", "rx 6650", "rx 6600", "rx 5700", "rx 5600",
	"arc a750", "arc a580", "apple m2", "apple m3", "apple m4"
]

const MEDIUM_GPU_PATTERNS: Array[String] = [
	"gtx 1650", "gtx 1060", "gtx 1050", "gtx 970", "gtx 980",
	"rx 6500", "rx 6400", "rx 590", "rx 580", "rx 570", "rx 5500",
	"radeon 890m", "radeon 880m", "radeon 780m", "radeon 680m",
	"arc a380", "iris xe", "apple m1"
]

const SOFTWARE_GPU_PATTERNS: Array[String] = [
	"llvmpipe", "swiftshader", "softpipe", "microsoft basic render"
]


static func detect_hardware_profile() -> Dictionary:
	var gpu_name: String = RenderingServer.get_video_adapter_name()
	if gpu_name.is_empty():
		gpu_name = "GPU desconocida"
	var gpu_lower: String = gpu_name.to_lower()
	var adapter_type: RenderingDevice.DeviceType = RenderingServer.get_video_adapter_type()
	var cpu_threads: int = OS.get_processor_count()
	var ram_gb: float = _get_physical_ram_gb()
	var renderer: String = String(ProjectSettings.get_setting("rendering/renderer/rendering_method", "forward_plus"))

	var tier: int = _classify_tier(gpu_lower, adapter_type, cpu_threads, ram_gb, renderer)
	var tier_label: String = TIER_NAMES[clampi(tier, 0, TIER_NAMES.size() - 1)]
	var summary: String = "%s · %d hilos · %.0f GB RAM · Recomendado: %s" % [
		gpu_name, cpu_threads, ram_gb, tier_label
	]

	return {
		"tier": tier,
		"tier_name": tier_label,
		"gpu_name": gpu_name,
		"cpu_threads": cpu_threads,
		"ram_gb": ram_gb,
		"renderer": renderer,
		"summary": summary
	}


static func _classify_tier(
	gpu_lower: String,
	adapter_type: RenderingDevice.DeviceType,
	cpu_threads: int,
	ram_gb: float,
	renderer: String
) -> int:
	if _matches_any(gpu_lower, SOFTWARE_GPU_PATTERNS):
		return QualityTier.LOW
	if adapter_type == RenderingDevice.DEVICE_TYPE_CPU or adapter_type == RenderingDevice.DEVICE_TYPE_VIRTUAL_GPU:
		return QualityTier.LOW
	if ram_gb > 0.0 and ram_gb < 6.0:
		return QualityTier.LOW
	if cpu_threads < 4:
		return QualityTier.LOW

	var tier: int = QualityTier.LOW
	if _matches_any(gpu_lower, ULTRA_GPU_PATTERNS):
		tier = QualityTier.ULTRA
	elif _matches_any(gpu_lower, HIGH_GPU_PATTERNS):
		tier = QualityTier.HIGH
	elif _matches_any(gpu_lower, MEDIUM_GPU_PATTERNS):
		tier = QualityTier.MEDIUM
	elif adapter_type == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU:
		tier = QualityTier.HIGH
	elif adapter_type == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU:
		tier = QualityTier.MEDIUM if (ram_gb >= 12.0 and cpu_threads >= 8) else QualityTier.LOW

	if tier == QualityTier.ULTRA and ((ram_gb > 0.0 and ram_gb < 14.0) or cpu_threads < 8):
		tier = QualityTier.HIGH
	if tier == QualityTier.HIGH and ((ram_gb > 0.0 and ram_gb < 8.0) or cpu_threads < 6):
		tier = QualityTier.MEDIUM
	if renderer == "gl_compatibility" and tier == QualityTier.ULTRA:
		tier = QualityTier.HIGH

	return tier


static func _matches_any(text: String, patterns: Array[String]) -> bool:
	for pattern: String in patterns:
		if text.contains(pattern):
			return true
	return false


static func _get_physical_ram_gb() -> float:
	var mem: Dictionary = OS.get_memory_info()
	if mem.has("physical"):
		var bytes: int = int(mem["physical"])
		if bytes > 0:
			return float(bytes) / 1073741824.0
	return 8.0
