class_name HorrorEventLock
extends RefCounted

static var _active_event: String = ""


static func is_busy() -> bool:
	return not _active_event.is_empty()


static func get_active_event() -> String:
	return _active_event


static func try_acquire(event_id: String) -> bool:
	if _active_event.is_empty() or _active_event == event_id:
		_active_event = event_id
		return true
	return false


static func force_acquire(event_id: String) -> void:
	_active_event = event_id


static func release(event_id: String) -> void:
	if _active_event == event_id:
		_active_event = ""
