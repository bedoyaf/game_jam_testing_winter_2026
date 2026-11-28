class_name NetHeadlineRound
extends HeadlineRound
## HeadlineRound for online play: the host decides when everyone moves on, so all
## clients see the same ballot and the same results at the same time.
## Game sets the timer from the shared network clock and calls advance_to_ranking()
## and advance_to_results(). When time is up this only submits the local entry.
##
## Overrides private methods of scenes/headline/headline_round.gd (Martin's), so
## renaming those there breaks this file.


## Time left on the shared clock; replaces the local countdown.
func set_seconds_left(seconds: float) -> void:
	_time_left = maxf(seconds, 0.0)


func advance_to_ranking() -> void:
	if phase == Phase.WRITING:
		_submit_local_headline(_skin.get_headline_text())
	if phase == Phase.WAITING_FOR_HEADLINES:
		_set_phase(Phase.RANKING)


## rankings: voter id -> Array[int], the host's final set (the same on every client).
func advance_to_results(rankings: Dictionary) -> void:
	if phase != Phase.RANKING and phase != Phase.WAITING_FOR_RANKINGS:
		return
	_rankings = rankings.duplicate()
	_set_phase(Phase.RESULTS)


func _on_time_up() -> void:
	match phase:
		Phase.WRITING:
			_submit_local_headline(_skin.get_headline_text())
		Phase.RANKING:
			_submit_local_ranking(_skin.get_ranking())


# The host moves everyone on, not the local counts.
func _check_all_headlines_in() -> void:
	pass


func _check_all_rankings_in() -> void:
	pass
