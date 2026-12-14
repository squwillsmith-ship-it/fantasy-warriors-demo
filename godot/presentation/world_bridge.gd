extends Node2D
# Transitional compatibility adapter for existing UI scripts and regression fixtures.
# Do not add gameplay rules here; new callers should use world directly.
var world = preload("res://core/battle_world.gd").new()
const FIELD = Rect2(24, 108, 780, 520)
const SCALE = 26.0
const SAVE_PATH = "user://native_design_v121.json"

var save_path:
	get:
		return world.save_path
	set(value):
		world.save_path = value

var save_io:
	get:
		return world.save_io
	set(value):
		world.save_io = value

var save_failed:
	get:
		return world.save_failed
	set(value):
		world.save_failed = value

var catalog:
	get:
		return world.catalog
	set(value):
		world.catalog = value

var progression:
	get:
		return world.progression
	set(value):
		world.progression = value

var early_upgrades:
	get:
		return world.early_upgrades
	set(value):
		world.early_upgrades = value

var mid_upgrades:
	get:
		return world.mid_upgrades
	set(value):
		world.mid_upgrades = value

var campaign:
	get:
		return world.campaign
	set(value):
		world.campaign = value

var design_rules:
	get:
		return world.design_rules
	set(value):
		world.design_rules = value

var run_kills:
	get:
		return world.run_kills
	set(value):
		world.run_kills = value

var bounty_earned:
	get:
		return world.bounty_earned
	set(value):
		world.bounty_earned = value

var pending_bounty:
	get:
		return world.pending_bounty
	set(value):
		world.pending_bounty = value

var prep_bonus:
	get:
		return world.prep_bonus
	set(value):
		world.prep_bonus = value

var black_pending:
	get:
		return world.black_pending
	set(value):
		world.black_pending = value

var discovered_heroes:
	get:
		return world.discovered_heroes
	set(value):
		world.discovered_heroes = value

var owned_skins:
	get:
		return world.owned_skins
	set(value):
		world.owned_skins = value

var skin_streak:
	get:
		return world.skin_streak
	set(value):
		world.skin_streak = value

var run_clears:
	get:
		return world.run_clears
	set(value):
		world.run_clears = value

var endless_wave:
	get:
		return world.endless_wave
	set(value):
		world.endless_wave = value

var endless_best:
	get:
		return world.endless_best
	set(value):
		world.endless_best = value

var endless_seconds:
	get:
		return world.endless_seconds
	set(value):
		world.endless_seconds = value

var endless_last:
	get:
		return world.endless_last
	set(value):
		world.endless_last = value

var faction_spawned:
	get:
		return world.faction_spawned
	set(value):
		world.faction_spawned = value

var faction_eligible:
	get:
		return world.faction_eligible
	set(value):
		world.faction_eligible = value

var pending_theft:
	get:
		return world.pending_theft
	set(value):
		world.pending_theft = value

var attempt_start_renown:
	get:
		return world.attempt_start_renown
	set(value):
		world.attempt_start_renown = value

var attempt_start_coins:
	get:
		return world.attempt_start_coins
	set(value):
		world.attempt_start_coins = value

var scheduled_kills:
	get:
		return world.scheduled_kills
	set(value):
		world.scheduled_kills = value

var renown_carry:
	get:
		return world.renown_carry
	set(value):
		world.renown_carry = value

var saved_preparation:
	get:
		return world.saved_preparation
	set(value):
		world.saved_preparation = value

var sandbox_preparation:
	get:
		return world.sandbox_preparation
	set(value):
		world.sandbox_preparation = value

var commission:
	get:
		return world.commission
	set(value):
		world.commission = value

var gateways:
	get:
		return world.gateways
	set(value):
		world.gateways = value

var run_highest:
	get:
		return world.run_highest
	set(value):
		world.run_highest = value

var shards:
	get:
		return world.shards
	set(value):
		world.shards = value

var legacy_owned:
	get:
		return world.legacy_owned
	set(value):
		world.legacy_owned = value

var knowledge_remainder:
	get:
		return world.knowledge_remainder
	set(value):
		world.knowledge_remainder = value

var balance:
	get:
		return world.balance
	set(value):
		world.balance = value

var merchant:
	get:
		return world.merchant
	set(value):
		world.merchant = value

var merchant_rules:
	get:
		return world.merchant_rules
	set(value):
		world.merchant_rules = value

var pity_ledger:
	get:
		return world.pity_ledger
	set(value):
		world.pity_ledger = value

var pack_opens:
	get:
		return world.pack_opens
	set(value):
		world.pack_opens = value

var test_merchant:
	get:
		return world.test_merchant
	set(value):
		world.test_merchant = value

var black_market:
	get:
		return world.black_market
	set(value):
		world.black_market = value

var heroes_by_id:
	get:
		return world.heroes_by_id
	set(value):
		world.heroes_by_id = value

var rng:
	get:
		return world.rng
	set(value):
		world.rng = value

var stage:
	get:
		return world.stage
	set(value):
		world.stage = value

var renown:
	get:
		return world.renown
	set(value):
		world.renown = value

var owned:
	get:
		return world.owned
	set(value):
		world.owned = value

var class_kills:
	get:
		return world.class_kills
	set(value):
		world.class_kills = value

var slots_left:
	get:
		return world.slots_left
	set(value):
		world.slots_left = value

var campaign_complete:
	get:
		return world.campaign_complete
	set(value):
		world.campaign_complete = value

var verification_mode:
	get:
		return world.verification_mode
	set(value):
		world.verification_mode = value

var simulation_mode:
	get:
		return world.simulation_mode
	set(value):
		world.simulation_mode = value

var in_combat_tick:
	get:
		return world.in_combat_tick
	set(value):
		world.in_combat_tick = value

var save_dirty:
	get:
		return world.save_dirty
	set(value):
		world.save_dirty = value

var hud_clock:
	get:
		return world.hud_clock
	set(value):
		world.hud_clock = value

var enemy_index:
	get:
		return world.enemy_index
	set(value):
		world.enemy_index = value

var hero_index:
	get:
		return world.hero_index
	set(value):
		world.hero_index = value

var enemy_index_active:
	get:
		return world.enemy_index_active
	set(value):
		world.enemy_index_active = value

var hero_index_active:
	get:
		return world.hero_index_active
	set(value):
		world.hero_index_active = value

var coins:
	get:
		return world.coins
	set(value):
		world.coins = value

var tower_hp:
	get:
		return world.tower_hp
	set(value):
		world.tower_hp = value

var mode:
	get:
		return world.mode
	set(value):
		world.mode = value

var paused:
	get:
		return world.paused
	set(value):
		world.paused = value

var sandbox:
	get:
		return world.sandbox
	set(value):
		world.sandbox = value

var queue:
	get:
		return world.queue
	set(value):
		world.queue = value

var heroes:
	get:
		return world.heroes
	set(value):
		world.heroes = value

var enemies:
	get:
		return world.enemies
	set(value):
		world.enemies = value

var shots:
	get:
		return world.shots
	set(value):
		world.shots = value

var traps:
	get:
		return world.traps
	set(value):
		world.traps = value

var hazards:
	get:
		return world.hazards
	set(value):
		world.hazards = value

var pending_hits:
	get:
		return world.pending_hits
	set(value):
		world.pending_hits = value

var elapsed:
	get:
		return world.elapsed
	set(value):
		world.elapsed = value

var totems:
	get:
		return world.totems
	set(value):
		world.totems = value

var next_uid:
	get:
		return world.next_uid
	set(value):
		world.next_uid = value

var necro_round_robin:
	get:
		return world.necro_round_robin
	set(value):
		world.necro_round_robin = value

var boss_rules:
	get:
		return world.boss_rules
	set(value):
		world.boss_rules = value

var actions:
	get:
		return world.actions
	set(value):
		world.actions = value

var spell_loadout:
	get:
		return world.spell_loadout
	set(value):
		world.spell_loadout = value

var test_spell_nodes:
	get:
		return world.test_spell_nodes
	set(value):
		world.test_spell_nodes = value

var tower_cycles:
	get:
		return world.tower_cycles
	set(value):
		world.tower_cycles = value

var boss_reward_pending:
	get:
		return world.boss_reward_pending
	set(value):
		world.boss_reward_pending = value

var prestige:
	get:
		return world.prestige
	set(value):
		world.prestige = value

var attempted_stages:
	get:
		return world.attempted_stages
	set(value):
		world.attempted_stages = value

var test_prestige:
	get:
		return world.test_prestige
	set(value):
		world.test_prestige = value

var test_protected:
	get:
		return world.test_protected
	set(value):
		world.test_protected = value

var campaign_stage_before_test:
	get:
		return world.campaign_stage_before_test
	set(value):
		world.campaign_stage_before_test = value

var wave_plan:
	get:
		return world.wave_plan
	set(value):
		world.wave_plan = value

var enemy_zones:
	get:
		return world.enemy_zones
	set(value):
		world.enemy_zones = value

var spawned:
	get:
		return world.spawned
	set(value):
		world.spawned = value

var kills:
	get:
		return world.kills
	set(value):
		world.kills = value

var boss_spawned:
	get:
		return world.boss_spawned
	set(value):
		world.boss_spawned = value

var boss_wait:
	get:
		return world.boss_wait
	set(value):
		world.boss_wait = value

var spawn_clock:
	get:
		return world.spawn_clock
	set(value):
		world.spawn_clock = value

var shot_clock:
	get:
		return world.shot_clock
	set(value):
		world.shot_clock = value

var earned:
	get:
		return world.earned
	set(value):
		world.earned = value

var aim:
	get:
		return world.aim
	set(value):
		world.aim = value

var last_message:
	get:
		return world.last_message
	set(value):
		world.last_message = value

func _load_progress():
	world._load_progress()

func _save_progress():
	world._save_progress()

func _flush_progress():
	world._flush_progress()

func _endless_active() -> bool:
	return world._endless_active()

func _wave_slots() -> int:
	return world._wave_slots()

func _prestige_payout() -> int:
	return world._prestige_payout()

func _prestige_now():
	world._prestige_now()

func _toggle_endless():
	world._toggle_endless()

func _open_skin_box():
	world._open_skin_box()

func _preparation_snapshot() -> Dictionary:
	return world._preparation_snapshot()

func _restore_preparation(snapshot: Dictionary) -> bool:
	return world._restore_preparation(snapshot)

func _prepare(persist: bool = true):
	world._prepare(persist)

func _merchant_enabled() -> bool:
	return world._merchant_enabled()

func _black_preview_pressed():
	world._black_preview_pressed()

func _roll_shop():
	world._roll_shop()

func _update_stock_after_progress(previous: Dictionary,id: String):
	world._update_stock_after_progress(previous,id)

func _toggle_merchant_test(on: bool):
	world._toggle_merchant_test(on)

func _buy_pack():
	world._buy_pack()

func _buy_offer(i: int):
	world._buy_offer(i)

func _reserve_offer(i: int):
	world._reserve_offer(i)

func _reroll_shop():
	world._reroll_shop()

func _skill_node(id: String) -> Dictionary:
	return world._skill_node(id)

func _cost(node: Dictionary) -> int:
	return world._cost(node)

func _active_upgrade_ids() -> Array:
	return world._active_upgrade_ids()

func _sum(kind: String,key = null) -> float:
	return world._sum(kind,key)

func _can_edit_progress() -> bool:
	return world._can_edit_progress()

func _coin_cap() -> int:
	return world._coin_cap()

func _slot_cap() -> int:
	return world._slot_cap()

func _purchase(id: String):
	world._purchase(id)

func _open_gateway(tier: int):
	world._open_gateway(tier)

func _owns(id: String) -> bool:
	return world._owns(id)

func _toggle_test_magic(on: bool):
	world._toggle_test_magic(on)

func _spell_pressed(key: String):
	world._spell_pressed(key)

func _tower_max() -> float:
	return world._tower_max()

func _tower_tuning() -> Dictionary:
	return world._tower_tuning()

func _test_stage_changed(index: int):
	world._test_stage_changed(index)

func _draw_pack() -> String:
	return world._draw_pack()

func _start_or_continue():
	world._start_or_continue()

func _new_actor(base: Dictionary, p: Vector2) -> Dictionary:
	return world._new_actor(base,p)

func _spawn_summon(owner: Dictionary, kind: String, p: Vector2, cap: int, temporary: bool = false) -> Dictionary:
	return world._spawn_summon(owner,kind,p,cap,temporary)

func _toggle_pause():
	world._toggle_pause()

func _abandon():
	world._abandon()

func _stage_data() -> Dictionary:
	return world._stage_data()

func _effective_prestige() -> int:
	return world._effective_prestige()

func _signature_scale() -> float:
	return world._signature_scale()

func _scaled(stats: Dictionary, mutated: bool = false) -> Dictionary:
	return world._scaled(stats,mutated)

func _spaced(pool: Array, count: int) -> Array:
	return world._spaced(pool,count)

func _plan_wave(family: int,total: int,p: int,protected: bool) -> Array:
	return world._plan_wave(family,total,p,protected)

func _spawn(boss: bool, kind: String = "basic") -> Dictionary:
	return world._spawn(boss,kind)

func _spawn_faction(index: int) -> Dictionary:
	return world._spawn_faction(index)

func _make_enemy(stats: Dictionary,p: Vector2,boss: bool,kind: String) -> Dictionary:
	return world._make_enemy(stats,p,boss,kind)

func _spawn_generated(owner: Dictionary,raw: Dictionary,kind: String,offset: Vector2) -> Dictionary:
	return world._spawn_generated(owner,raw,kind,offset)

func _scheduled_kind(index: int) -> String:
	return world._scheduled_kind(index)

func _interval() -> float:
	return world._interval()

func _endless_interval(value: float) -> float:
	return world._endless_interval(value)

func _nearest(origin: Vector2, group: Array, limit: float) -> Dictionary:
	return world._nearest(origin,group,limit)

func _damage(e: Dictionary, amount: float, hero_id: String, owner: int = -1, kind: String = "direct") -> float:
	return world._damage(e,amount,hero_id,owner,kind)

func _nearby(origin: Vector2, radius: float) -> Array:
	return world._nearby(origin,radius)

func _timed_damage(h: Dictionary,amount: float) -> float:
	return world._timed_damage(h,amount)

func _hero_special(h: Dictionary, delta: float):
	world._hero_special(h,delta)

func _allies_near(origin: Vector2, radius: float) -> Array:
	return world._allies_near(origin,radius)

func _heal(h: Dictionary, amount: float) -> float:
	return world._heal(h,amount)

func _hit_hero(h: Dictionary, amount: float, linked: bool = false, source: Dictionary = {}):
	world._hit_hero(h,amount,linked,source)

func _enemy_target(origin: Vector2) -> Dictionary:
	return world._enemy_target(origin)

func _enemy_moved(e: Dictionary):
	world._enemy_moved(e)

func _totem_target(origin: Vector2) -> Dictionary:
	return world._totem_target(origin)

func _hero_target(h: Dictionary) -> Dictionary:
	return world._hero_target(h)

func _summon_target(h: Dictionary) -> Dictionary:
	return world._summon_target(h)

func _beam(h: Dictionary, target: Dictionary, delta: float):
	world._beam(h,target,delta)

func _on_enemy_death(e: Dictionary):
	world._on_enemy_death(e)

func _slow_at(p: Vector2) -> float:
	return world._slow_at(p)

func _bleed(target: Dictionary, h: Dictionary):
	world._bleed(target,h)

func _basic_attack(h: Dictionary,target: Dictionary):
	world._basic_attack(h,target)

func _step_effects(delta: float):
	world._step_effects(delta)

func _enemy_special(e: Dictionary,delta: float) -> bool:
	return world._enemy_special(e,delta)

func _resolve_deaths():
	world._resolve_deaths()

func _physics_process(delta):
	world._physics_process(delta)

func _simulate_tick(delta):
	world._simulate_tick(delta)

func _fire_tower():
	world._fire_tower()

func _step_tower(delta: float):
	world._step_tower(delta)

func _tower_hit(amount: float):
	world._tower_hit(amount)

func _income_reward(amount: int):
	world._income_reward(amount)

func _reward(amount: int):
	world._reward(amount)

func _finish(won: bool,resolved: bool = true):
	world._finish(won,resolved)

func _screen(position_in_world: Vector2) -> Vector2:
	return world._screen(position_in_world)
