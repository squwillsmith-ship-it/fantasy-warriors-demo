extends RefCounted
# Authoritative merchant storage. BattleWorld retains forwarding properties during migration.
var merchant: Dictionary
var merchant_rules = preload("res://scripts/merchant_rules.gd").new()
var black_market = preload("res://scripts/black_market_preview.gd").new()
var coins = 0
var slots_left = 0
var prep_bonus = 0
var commission = ""
var queue: Array = []
var test_merchant = false
var sandbox_preparation: Dictionary = {}
