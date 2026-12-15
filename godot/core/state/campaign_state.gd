extends RefCounted
# Authoritative campaign storage. BattleWorld retains forwarding properties during migration.
var stage = 1
var prestige = 0
var run_kills = 0
var run_clears: Array = []
var run_highest = 0
var campaign_complete = false
var attempted_stages: Array = []
var endless_wave = 0
var endless_best = 0
var endless_seconds = 0.0
var endless_last: Dictionary = {}
var renown_carry = 0.0
var pending_bounty = 0
var pending_theft = 0
var black_pending = false
var attempt_start_renown = 0.0
var attempt_start_coins = 0
var scheduled_kills = 0
var campaign_stage_before_test = 1
var bounty_earned = 0
