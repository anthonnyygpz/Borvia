class_name SanityPacing

const SANITY_MIN: float = 0.0
const SANITY_MAX: float = 100.0
const PASSIVE_REGEN_MIN_SANITY: float = 30.0
const PASSIVE_REGEN_PER_SEC: float = 0.05
const PASSIVE_REGEN_DELAY_SECONDS: float = 16.0
const DARKNESS_DRAIN_PER_SEC: float = 0.55

static var _last_drain_msec: int = -100000


static func get_current_sanity(tree: SceneTree) -> float:
	if tree == null:
		return SANITY_MAX
	var hud: HorrorHUD = tree.get_first_node_in_group("horror_hud") as HorrorHUD
	if hud != null:
		return hud.get_current_sanity()
	var pm: ParanormalManager = tree.get_first_node_in_group("paranormal_manager") as ParanormalManager
	if pm != null:
		return pm.sanity
	return SANITY_MAX


static func get_cooldown_speed(tree: SceneTree) -> float:
	var sanity: float = get_current_sanity(tree)
	if sanity >= 80.0:
		return 1.0
	if sanity >= 55.0:
		var t_mid: float = (80.0 - sanity) / 25.0
		return lerpf(1.0, 1.85, t_mid)
	if sanity >= 25.0:
		var t_low: float = (55.0 - sanity) / 30.0
		return lerpf(1.85, 3.25, t_low)
	var t_crit: float = clampf((25.0 - sanity) / 25.0, 0.0, 1.0)
	return lerpf(3.25, 4.75, t_crit)


static func get_escalated_chance(tree: SceneTree, base_chance: float, max_chance: float) -> float:
	var sanity: float = get_current_sanity(tree)
	var stress: float = clampf((85.0 - sanity) / 70.0, 0.0, 1.0)
	return clampf(lerpf(base_chance, max_chance, stress), 0.0, 1.0)


static func can_passively_recover(tree: SceneTree) -> bool:
	var sanity: float = get_current_sanity(tree)
	if sanity <= PASSIVE_REGEN_MIN_SANITY or sanity >= SANITY_MAX:
		return false
	var elapsed_since_drain: float = float(Time.get_ticks_msec() - _last_drain_msec) / 1000.0
	return elapsed_since_drain >= PASSIVE_REGEN_DELAY_SECONDS


static func change_sanity(tree: SceneTree, delta_amount: float, warning_reason: String = "", play_sting: bool = false) -> float:
	if tree == null or is_zero_approx(delta_amount):
		return get_current_sanity(tree)

	if delta_amount < 0.0:
		_last_drain_msec = Time.get_ticks_msec()

	var pm: ParanormalManager = tree.get_first_node_in_group("paranormal_manager") as ParanormalManager
	if pm != null:
		if delta_amount < 0.0:
			pm.reduce_sanity(-delta_amount, warning_reason, play_sting)
		else:
			pm.sanity = clampf(pm.sanity + delta_amount, SANITY_MIN, SANITY_MAX)
			var pm_hud: HorrorHUD = tree.get_first_node_in_group("horror_hud") as HorrorHUD
			if pm_hud != null:
				pm_hud.update_sanity(pm.sanity)
		return pm.sanity

	var hud: HorrorHUD = tree.get_first_node_in_group("horror_hud") as HorrorHUD
	if hud == null:
		return SANITY_MAX

	var next_sanity: float = clampf(hud.get_current_sanity() + delta_amount, SANITY_MIN, SANITY_MAX)
	hud.update_sanity(next_sanity)
	if delta_amount < 0.0 and not warning_reason.is_empty():
		hud.show_warning(warning_reason, true, 5.5)
	return next_sanity
