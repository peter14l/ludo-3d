extends RefCounted
## Verifies a scripted LocalSession game reaches ended and emits expected signals.


func run() -> Array[String]:
	var failures: Array[String] = []
	var session := LocalSession.new([0, 2], false)
	var events := {"state": 0, "rolled": 0, "moved": 0, "ended": false, "order": [], "failed": 0}

	session.state_changed.connect(func(_s: Dictionary) -> void:
		events["state"] = int(events["state"]) + 1
	)
	session.rolled.connect(func(_seat: int, _val: int, _legal: Array[int]) -> void:
		events["rolled"] = int(events["rolled"]) + 1
	)
	session.moved.connect(func(_seat: int, _tok: int, _path: Array[int], _cap: Array[Dictionary]) -> void:
		events["moved"] = int(events["moved"]) + 1
	)
	session.ended.connect(func(order: Array[int]) -> void:
		events["ended"] = true
		events["order"] = order
	)
	session.failed.connect(func(_code: String) -> void:
		events["failed"] = int(events["failed"]) + 1
	)

	# Reject roll before start.
	session.roll()
	if int(events["failed"]) != 1:
		failures.append("expected failed signal when rolling before start")

	# Play a full 2-player game deterministically with a simple roll script + bot choices.
	var rolls: Array[int] = []
	var pattern: Array[int] = [6, 6, 5, 6, 4, 6, 3, 2, 6, 1, 5, 4, 6, 6, 2, 3]
	for i in range(400):
		rolls.append(pattern[i % pattern.size()])
	session.set_scripted_rolls(rolls)
	session.start()

	var steps := 0
	while session.get_phase() != "ended" and steps < 400:
		steps += 1
		if session.get_phase() == "await_roll":
			session.roll()
		if session.get_phase() == "await_move":
			var choice := LudoBot.choose_move(
				session.get_state(),
				session.get_last_roll(),
				session.get_legal_moves(),
			)
			session.move(choice)

	if not bool(events["ended"]):
		failures.append("scripted game did not reach ended in %d steps" % steps)
	var order: Array = events["order"]
	if order.size() != 2:
		failures.append("expected 2 seats in final order, got %s" % str(order))
	if int(events["moved"]) == 0 or int(events["rolled"]) == 0:
		failures.append("expected rolled and moved signals during game")
	if int(events["state"]) < 2:
		failures.append("expected multiple state_changed signals")

	session.leave()
	if session.get_phase() != "lobby":
		failures.append("expected lobby phase after leave")

	return failures
