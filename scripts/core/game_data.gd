extends Node
## Autoload "GameData": loads every data file and applies server overrides.
const FILES := {"roster": "roster", "powers": "powers", "moves": "moves", "balance": "balance", "dialogue": "dialogue", "arenas": "arenas"}
const MAX_TEAM := 2 ## hard ceiling; balance.json can lower it but never raise it
const TITLES := ["BATTLE BAKAIT", "SIYASI DANGAL"]
const TITLES_HI := ["बैटल बकैत", "सियासी दंगल"]
var roster: Array = []
var powers := {}
var moves := {}
var balance := {}
var dialogue := {}
var arenas: Array = []
var _base := {}

func _init() -> void:
	reload()

func reload() -> void:
	for k in FILES:
		_base[k] = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % FILES[k]))
		set(k, _base[k].duplicate(true))
	moves.erase("_doc"); powers.erase("_doc")

## Merge a dictionary of {file: partial data}. Used by the server and by clients in online rooms.
func apply_overrides(o: Dictionary) -> void:
	reload()
	for k in o:
		if not k in FILES or typeof(o[k]) != TYPE_DICTIONARY: continue
		if k == "roster":
			for r in roster:
				if o[k].has(r.id): _merge(r, o[k][r.id])
		elif k == "powers":
			for id in o[k]:
				if powers.has(id):
					for pid in o[k][id]:
						for p in powers[id]:
							if p.id == pid: _merge(p, o[k][id][pid])
		elif get(k) is Dictionary: _merge(get(k), o[k])
	balance.max_team_size = clampi(int(balance.max_team_size), 1, MAX_TEAM)

func _merge(a: Dictionary, b: Dictionary) -> void:
	for k in b:
		if k == "id": continue
		if a.has(k) and a[k] is Dictionary and b[k] is Dictionary: _merge(a[k], b[k])
		else: a[k] = b[k]

func fighter(id: String) -> Dictionary:
	for r in roster:
		if r.id == id: return r
	return {}

func has_fighter(id: String) -> bool:
	return not fighter(id).is_empty()

func arena(id: String) -> Dictionary:
	for a in arenas:
		if a.id == id: return a
	return arenas[0]

## The one place that decides whether a team line-up is legal. Used by menus, local matches and the server.
func validate_teams(teams: Array) -> String:
	if teams.size() != 2: return "दो टीमें ज़रूरी हैं"
	var n: int = teams[0].size()
	if n < 1 or teams[1].size() < 1: return "हर टीम में खिलाड़ी चाहिए"
	if n > MAX_TEAM or teams[1].size() > MAX_TEAM: return "एक टीम में ज़्यादा से ज़्यादा 2 खिलाड़ी"
	if n != teams[1].size(): return "दोनों टीमें बराबर होनी चाहिए"
	for t in teams:
		for c in t:
			if not has_fighter(str(c)): return "अनजान खिलाड़ी: %s" % c
	return ""
