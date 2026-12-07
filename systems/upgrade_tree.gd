## A world's upgrade tree: its nodes, what the next level costs, why a node is locked, buying
## and the modifiers it gives an attempt (fire_chapter_prototype.md §4). Pure logic: the
## progress is the world's Dictionary from GameData.progress().
class_name UpgradeTree
extends RefCounted

var nodes: Dictionary = {}  # StringName -> TreeNodeData


static func load_dir(path: String) -> UpgradeTree:
	var t := UpgradeTree.new()
	for file in DirAccess.get_files_at(path):
		file = file.trim_suffix(".remap")
		if file.ends_with(".tres"):
			var n := load(path.path_join(file)) as TreeNodeData
			if n:
				t.nodes[n.id] = n
	return t


static func level(progress: Dictionary, id: StringName) -> int:
	return int(progress.get("nodes", {}).get(String(id), 0))


func cost(progress: Dictionary, id: StringName) -> float:
	return (nodes[id] as TreeNodeData).cost_at(level(progress, id))


## Why the node cannot get its next level, ignoring Valor ("" = it can).
func why_locked(progress: Dictionary, id: StringName) -> String:
	var n: TreeNodeData = nodes[id]
	if not n.built:
		return "Coming later"
	if level(progress, id) >= n.max_level:
		return "Max level"
	for r in n.requires:
		if level(progress, r) <= 0:
			return "Needs %s" % (nodes[r] as TreeNodeData).display_name if nodes.has(r) else String(r)
	if int(progress.get("best_wave", 0)) < n.needs_wave:
		return "Reach wave %d" % n.needs_wave
	if n.goal != &"" and not String(id) in progress.get("challenges", []):
		return "Goal: %s" % n.text
	return ""


func can_buy(progress: Dictionary, id: StringName) -> bool:
	return why_locked(progress, id) == "" and float(progress.get("valor", 0.0)) >= cost(progress, id)


## Spends the Valor and adds a level. False (and nothing changes) when it can't.
func buy(progress: Dictionary, id: StringName) -> bool:
	if not can_buy(progress, id):
		return false
	progress.valor = float(progress.valor) - cost(progress, id)
	progress.nodes[String(id)] = level(progress, id) + 1
	return true


## The attempt's modifiers: each owned node's effects x its level, summed per key.
func modifiers(progress: Dictionary) -> Dictionary:
	var out := {}
	for id: StringName in nodes:
		var lv := level(progress, id)
		if lv <= 0:
			continue
		var fx: Dictionary = (nodes[id] as TreeNodeData).effects
		for k in fx:
			out[StringName(k)] = float(out.get(StringName(k), 0.0)) + float(fx[k]) * lv
	return out


## Challenge nodes whose goal is not met yet.
func open_goals(progress: Dictionary) -> Array[TreeNodeData]:
	var out: Array[TreeNodeData] = []
	for id: StringName in nodes:
		var n: TreeNodeData = nodes[id]
		if n.goal != &"" and n.built and not String(id) in progress.get("challenges", []):
			out.append(n)
	return out
