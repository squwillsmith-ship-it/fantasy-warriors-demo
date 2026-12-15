extends RefCounted
# Authoritative profile storage. BattleWorld retains forwarding properties during migration.
var renown = 0
var owned: Array = []
var legacy_owned: Array = []
var shards = 0.0
var class_kills: Dictionary = {}
var discovered_heroes: Array = []
var owned_skins: Array = []
var skin_streak = 0
var knowledge_remainder = 0
var gateways: Array = []
var pity_ledger: Array = [0,0,0,0,0]
var pack_opens: Array = [0,0,0,0,0]
var saved_preparation: Dictionary = {}
var save_path = "user://native_design_v121.json"
var save_failed = false
var save_dirty = false
