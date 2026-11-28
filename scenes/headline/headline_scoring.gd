class_name HeadlineScoring
extends RefCounted
## Turns everyone's rankings into final standings.
##
## Points by position: each voter ranks the other players best→worst.
## With N ranked entries, 1st gets N-1 points, 2nd N-2, ..., last gets 0.
## Ties on points are broken by number of 1st places; still-tied players share a place.


## player_ids: everyone in the round.
## rankings: voter_id -> Array[int] of player ids, best first.
## Returns Array of { "player_id", "points", "first_places", "place" }, best first.
static func compute_standings(player_ids: Array[int], rankings: Dictionary) -> Array[Dictionary]:
	var points: Dictionary = {}
	var firsts: Dictionary = {}
	for id: int in player_ids:
		points[id] = 0
		firsts[id] = 0

	for voter_id: int in rankings:
		var order: Array = rankings[voter_id]
		for i: int in order.size():
			var id: int = order[i]
			if not points.has(id) or id == voter_id:
				continue  # unknown player or self-vote: ignore
			points[id] += order.size() - 1 - i
			if i == 0:
				firsts[id] += 1

	var standings: Array[Dictionary] = []
	for id: int in player_ids:
		standings.append({"player_id": id, "points": points[id], "first_places": firsts[id], "place": 0})
	standings.sort_custom(_is_better)

	for i: int in standings.size():
		var tied_with_prev: bool = i > 0 \
			and standings[i].points == standings[i - 1].points \
			and standings[i].first_places == standings[i - 1].first_places
		standings[i].place = standings[i - 1].place if tied_with_prev else i + 1
	return standings


static func _is_better(a: Dictionary, b: Dictionary) -> bool:
	if a.points != b.points:
		return a.points > b.points
	if a.first_places != b.first_places:
		return a.first_places > b.first_places
	return a.player_id < b.player_id
