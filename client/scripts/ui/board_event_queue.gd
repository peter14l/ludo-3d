class_name BoardEventQueue
extends RefCounted
## Orders online events by server seq and drains one at a time between animations.

var _events: Array[Dictionary] = []
var _seq_seen: int = -1
var _highest_seq: int = -1
var _animating: bool = false
var _paused: bool = false


func set_animating(value: bool) -> void:
	_animating = value


func set_paused(value: bool) -> void:
	_paused = value


func clear() -> void:
	_events.clear()
	_seq_seen = -1
	_highest_seq = -1
	_animating = false
	_paused = false


func push(kind: String, data: Dictionary) -> void:
	var seq := int(data.get("seq", -1))
	if seq >= 0:
		if seq < _highest_seq:
			return
		_highest_seq = seq
	_events.append({"kind": kind, "data": data, "seq": seq})


func size() -> int:
	return _events.size()


func pop() -> Dictionary:
	if _events.is_empty() or _animating or _paused:
		return {}
	var ev: Dictionary = _events.pop_front()
	_seq_seen = maxi(_seq_seen, int(ev["seq"]))
	return ev


func last_seq_seen() -> int:
	return _seq_seen
