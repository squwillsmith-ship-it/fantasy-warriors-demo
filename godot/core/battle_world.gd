extends RefCounted
# Scene-independent authoritative session and battle state.
# Presentation receives signals; all rule modules operate on this world, not a Node.
signal changed
signal stock_changed
signal tree_changed
signal hud_changed
signal frame_changed
signal visual_event(kind: String,p: Vector2,data: Dictionary)
var visual_events_enabled: bool = false

const FIELD = Rect2(24, 108, 780, 520)
const SCALE = 26.0
const SAVE_PATH = "user://native_design_v121.json"
var save_path = SAVE_PATH
var save_io = preload("res://scripts/save_io.gd").new()
var save_failed = false
var catalog: Dictionary
var progression = preload("res://scripts/progression_rules.gd").new()
var early_upgrades = preload("res://combat/effect_helpers.gd").new()
var campaign = preload("res://scripts/campaign_rules.gd").new()
var design_rules = preload("res://scripts/design_hero_rules.gd").new()
var run_kills = 0
var bounty_earned = 0
var pending_bounty = 0
var prep_bonus = 0
var black_pending = false
var discovered_heroes: Array = []
var owned_skins: Array = []
var skin_streak = 0
var run_clears: Array = []
var endless_wave = 0
var endless_best = 0
var endless_seconds = 0.0
var endless_last: Dictionary = {}
var faction_spawned = 0
var faction_eligible = false
var pending_theft = 0
var attempt_start_renown = 0.0
var attempt_start_coins = 0
var scheduled_kills = 0
var renown_carry = 0.0
var saved_preparation: Dictionary = {}
var sandbox_preparation: Dictionary = {}
var commission = ""
var gateways: Array = []
var run_highest = 0
var shards = 0.0
var legacy_owned: Array = []
var knowledge_remainder = 0
var balance: Dictionary
var merchant: Dictionary
var merchant_rules = preload("res://scripts/merchant_rules.gd").new()
var pity_ledger: Array = [0,0,0,0,0]
var pack_opens: Array = [0,0,0,0,0]
var test_merchant = false
var black_market = preload("res://scripts/black_market_preview.gd").new()
var heroes_by_id: Dictionary = {}
var rng = RandomNumberGenerator.new()
var stage = 1
var renown = 0
var owned: Array = []
var class_kills: Dictionary = {}
var slots_left = 0
var campaign_complete = false
var verification_mode = false
var simulation_mode = false
var in_combat_tick = false
var save_dirty = false
var hud_clock = 0.0
var entity_registry = preload("res://core/entity_registry.gd").new()
var effect_registry = preload("res://core/effect_registry.gd").new()
var enemy_index = preload("res://scripts/combat_index.gd").new()
var hero_index = preload("res://scripts/combat_index.gd").new()
var enemy_index_active = false
var hero_index_active = false
var coins = 0
var tower_hp = 0.0
var mode = "prep"
var paused = false
var sandbox = false
var queue: Array = []
var heroes: Array = []
var enemies: Array = []
var shots: Array = []
var traps: Array = []
var hazards: Array = []
var hit_scheduler = preload("res://combat/hit_scheduler.gd").new()
var pending_hits: Array = []
var elapsed = 0.0
var totems: Array = []
var next_uid = 1
var necro_round_robin = 0
var boss_rules = preload("res://scripts/boss_rules.gd").new()
var actions = preload("res://scripts/battle_actions.gd").new()
var spell_loadout: Array = []
var test_spell_nodes: Array = []
var tower_cycles = 0
var boss_reward_pending = false
var prestige = 0
var attempted_stages: Array = []
var test_prestige = 0
var test_protected = false
var campaign_stage_before_test = 1
var wave_plan: Array = []
var enemy_zones: Array = []
var spawned = 0
var kills = 0
var boss_spawned = false
var boss_wait = 0.0
var spawn_clock = 0.0
var shot_clock = 0.0
var earned = 0
var aim = Vector2.RIGHT
var last_message = ""

const ProfileService = preload("res://services/profile_service.gd")
const MerchantService = preload("res://services/merchant_service.gd")
const CampaignSession = preload("res://core/campaign_session.gd")
const ProgressionService = preload("res://core/progression_service.gd")
const SpawnSystem = preload("res://combat/spawn_system.gd")
const TargetingSystem = preload("res://combat/targeting_system.gd")
const DamageSystem = preload("res://combat/damage_system.gd")
const DeathSystem = preload("res://combat/death_system.gd")
const HeroSystem = preload("res://combat/hero_system.gd")
const StatusSystem = preload("res://combat/status_system.gd")
const EnemySystem = preload("res://combat/enemy_system.gd")
const ProjectileSystem = preload("res://combat/projectile_system.gd")
const BattleSystem = preload("res://combat/battle_system.gd")

func _load_progress():
	ProfileService._load_progress(self)

func _save_progress():
	ProfileService._save_progress(self)

func _flush_progress(background: bool = false):
	ProfileService._flush_progress(self,background)

func _endless_active() -> bool:
	return CampaignSession._endless_active(self)

func _wave_slots() -> int:
	return CampaignSession._wave_slots(self)

func _prestige_payout() -> int:
	return CampaignSession._prestige_payout(self)

func _prestige_now():
	CampaignSession._prestige_now(self)

func _toggle_endless():
	CampaignSession._toggle_endless(self)

func _open_skin_box():
	CampaignSession._open_skin_box(self)

func _preparation_snapshot() -> Dictionary:
	return ProfileService._preparation_snapshot(self)

func _restore_preparation(snapshot: Dictionary) -> bool:
	return ProfileService._restore_preparation(self,snapshot)

func _prepare(persist: bool = true):
	CampaignSession._prepare(self,persist)

func _merchant_enabled() -> bool:
	return MerchantService._merchant_enabled(self)

func _black_preview_pressed():
	MerchantService._black_preview_pressed(self)

func _black_buy(index: int,tier: int):
	MerchantService._black_buy(self,index,tier)

func _roll_shop():
	MerchantService._roll_shop(self)

func _update_stock_after_progress(previous: Dictionary,id: String):
	MerchantService._update_stock_after_progress(self,previous,id)

func _toggle_merchant_test(on: bool):
	MerchantService._toggle_merchant_test(self,on)

func _buy_pack():
	MerchantService._buy_pack(self)

func _buy_offer(i: int):
	MerchantService._buy_offer(self,i)

func _reserve_offer(i: int):
	MerchantService._reserve_offer(self,i)

func _reroll_shop():
	MerchantService._reroll_shop(self)

func _skill_node(id: String) -> Dictionary:
	return ProgressionService._skill_node(self,id)

func _cost(node: Dictionary) -> int:
	return ProgressionService._cost(self,node)

func _active_upgrade_ids() -> Array:
	return ProgressionService._active_upgrade_ids(self)

func _sum(kind: String,key = null) -> float:
	return ProgressionService._sum(self,kind,key)

func _can_edit_progress() -> bool:
	return ProgressionService._can_edit_progress(self)

func _coin_cap() -> int:
	return ProgressionService._coin_cap(self)

func _slot_cap() -> int:
	return ProgressionService._slot_cap(self)

func _commission_changed(selected: String):
	MerchantService._commission_changed(self,selected)

func _purchase(id: String):
	ProgressionService._purchase(self,id)

func _open_gateway(tier: int):
	ProgressionService._open_gateway(self,tier)

func _toggle_test(on: bool):
	CampaignSession._toggle_test(self,on)

func _owns(id: String) -> bool:
	return ProgressionService._owns(self,id)

func _toggle_test_magic(on: bool):
	CampaignSession._toggle_test_magic(self,on)

func _spell_pressed(key: String):
	CampaignSession._spell_pressed(self,key)

func _tower_max() -> float:
	return ProgressionService._tower_max(self)

func _tower_tuning() -> Dictionary:
	return ProgressionService._tower_tuning(self)

func _test_stage_changed(index: int):
	CampaignSession._test_stage_changed(self,index)

func _queue_test(id: String):
	CampaignSession._queue_test(self,id)

func _draw_pack() -> String:
	return MerchantService._draw_pack(self)

func _start_or_continue():
	CampaignSession._start_or_continue(self)

func _new_actor(base: Dictionary, p: Vector2) -> RefCounted:
	return SpawnSystem._new_actor(self,base,p)

func _spawn_summon(owner, kind: String, p: Vector2, cap: int, temporary: bool = false) -> RefCounted:
	return SpawnSystem._spawn_summon(self,owner,kind,p,cap,temporary)

func _toggle_pause():
	CampaignSession._toggle_pause(self)

func _abandon():
	CampaignSession._abandon(self)

func _stage_data() -> Dictionary:
	return SpawnSystem._stage_data(self)

func _effective_prestige() -> int:
	return SpawnSystem._effective_prestige(self)

func _signature_scale() -> float:
	return SpawnSystem._signature_scale(self)

func _scaled(stats: Dictionary, mutated: bool = false) -> Dictionary:
	return SpawnSystem._scaled(self,stats,mutated)

func _spaced(pool: Array, count: int) -> Array:
	return SpawnSystem._spaced(self,pool,count)

func _plan_wave(family: int,total: int,p: int,protected: bool) -> Array:
	return SpawnSystem._plan_wave(self,family,total,p,protected)

func _spawn(boss: bool, kind: String = "basic") -> RefCounted:
	return SpawnSystem._spawn(self,boss,kind)

func _spawn_faction(index: int) -> RefCounted:
	return SpawnSystem._spawn_faction(self,index)

func _make_enemy(stats: Dictionary,p: Vector2,boss: bool,kind: String) -> RefCounted:
	return SpawnSystem._make_enemy(self,stats,p,boss,kind)

func _spawn_generated(owner,raw: Dictionary,kind: String,offset: Vector2) -> RefCounted:
	return SpawnSystem._spawn_generated(self,owner,raw,kind,offset)

func _scheduled_kind(index: int) -> String:
	return SpawnSystem._scheduled_kind(self,index)

func _interval() -> float:
	return SpawnSystem._interval(self)

func _endless_interval(value: float) -> float:
	return SpawnSystem._endless_interval(self,value)

func _nearest(origin: Vector2, group: Array, limit: float):
	return TargetingSystem._nearest(self,origin,group,limit)

func _damage(e, amount: float, hero_id: String, owner: int = -1, kind: String = "direct") -> float:
	return DamageSystem._damage(self,e,amount,hero_id,owner,kind)

func _nearby(origin: Vector2, radius: float) -> Array:
	return TargetingSystem._nearby(self,origin,radius)

func _timed_damage(h,amount: float) -> float:
	return DamageSystem._timed_damage(self,h,amount)

func _hero_special(h, delta: float):
	HeroSystem._hero_special(self,h,delta)

func _allies_near(origin: Vector2, radius: float) -> Array:
	return TargetingSystem._allies_near(self,origin,radius)

func _heal(h, amount: float) -> float:
	return DamageSystem._heal(self,h,amount)

func _hit_hero(h, amount: float, linked: bool = false, source = {}):
	DamageSystem._hit_hero(self,h,amount,linked,source)

func _enemy_target(origin: Vector2):
	return TargetingSystem._enemy_target(self,origin)

func _enemy_moved(e):
	TargetingSystem._enemy_moved(self,e)

func _totem_target(origin: Vector2) -> Dictionary:
	return TargetingSystem._totem_target(self,origin)

func _hero_target(h):
	return TargetingSystem._hero_target(self,h)

func _summon_target(h):
	return TargetingSystem._summon_target(self,h)

func _beam(h, target, delta: float):
	HeroSystem._beam(self,h,target,delta)

func _on_enemy_death(e):
	DeathSystem._on_enemy_death(self,e)

func _slow_at(p: Vector2) -> float:
	return TargetingSystem._slow_at(self,p)

func _bleed(target, h):
	StatusSystem._bleed(self,target,h)

func _basic_attack(h,target):
	HeroSystem._basic_attack(self,h,target)

func _schedule_hit(at: float,target,damage: float,hero_id: String,owner: int) -> void:
	pending_hits.append(preload("res://core/entities/delayed_hit.gd").new(at,target,damage,hero_id,owner))
	hit_scheduler.invalidate()

func _step_effects(delta: float):
	StatusSystem._step_effects(self,delta)

func _enemy_special(e,delta: float) -> bool:
	return EnemySystem._enemy_special(self,e,delta)

func _resolve_deaths():
	DeathSystem._resolve_deaths(self)

func _hero_by_uid(uid: int):
	if in_combat_tick:
		return entity_registry.hero(uid)
	for h in heroes:
		if h.uid == uid:
			return h
	return {}

func _enemy_by_uid(uid: int):
	if in_combat_tick:
		return entity_registry.enemy(uid)
	for e in enemies:
		if e.uid == uid:
			return e
	return {}

func _allocate_uid() -> int:
	var uid: int = next_uid
	next_uid += 1
	return uid

func _add_hero(actor) -> void:
	heroes.append(actor)
	entity_registry.add_hero(actor)

func _add_enemy(actor) -> void:
	enemies.append(actor)
	entity_registry.add_enemy(actor)
	effect_registry.refresh(actor)

func _remove_enemy(e):
	entity_registry.remove_enemy(e.uid)
	effect_registry.remove(e.uid)
	enemies.erase(e)

func _prune_summons() -> void:
	# Stable compaction: retain array identity and original update order.
	var write: int = 0
	for h in heroes:
		if h.summon != "" and h.hp <= 0:
			entity_registry.remove_hero(h.uid)
		else:
			heroes[write] = h
			write += 1
	heroes.resize(write)

func _reset_entities() -> void:
	heroes.clear()
	enemies.clear()
	entity_registry.clear()
	effect_registry.clear()
	next_uid = 1

func _move_hero(actor,position: Vector2) -> void:
	actor.p = position
	if hero_index_active:
		hero_index.moved(actor)

func _move_enemy(actor,position: Vector2) -> void:
	actor.p = position
	if enemy_index_active:
		enemy_index.moved(actor)

func _status_targets() -> Array:
	return effect_registry.ordered(effect_registry.status_targets) if in_combat_tick else enemies

func _bleed_targets() -> Array:
	return effect_registry.ordered(effect_registry.bleed_targets) if in_combat_tick else enemies

func _physics_process(delta: float):
	if not verification_mode:
		save_failed = not save_io.poll()
	if mode != "battle" or paused:
		return
	progression.begin_tick(self)
	# Reconcile developer/verification fixtures that intentionally edit arrays.
	if verification_mode or sandbox:
		entity_registry.reconcile(heroes,enemies)
		effect_registry.reconcile(enemies)
	in_combat_tick = true
	_simulate_tick(delta)
	in_combat_tick = false
	progression.end_tick()
	enemy_index_active = false
	hero_index_active = false
	if save_dirty:
		_flush_progress(true)
	if not simulation_mode:
		frame_changed.emit()
		if mode=="battle":
			hud_clock -= delta
			if hud_clock<=0.0:
				hud_clock = 0.1
				hud_changed.emit()

func _simulate_tick(delta):
	BattleSystem._simulate_tick(self,delta)

func _fire_tower():
	ProjectileSystem._fire_tower(self)

func _step_tower(delta: float):
	ProjectileSystem._step_tower(self,delta)

func _tower_hit(amount: float):
	DamageSystem._tower_hit(self,amount)

func _income_reward(amount: int):
	CampaignSession._income_reward(self,amount)

func _reward(amount: int):
	CampaignSession._reward(self,amount)

func _finish(won: bool,resolved: bool = true):
	CampaignSession._finish(self,won,resolved)

func _screen(world: Vector2) -> Vector2:
	return FIELD.get_center()+world*SCALE

func _rebuild_shop():
	slots_left = merchant_rules.stock.offers.filter(func(o): return not o.sold).size()
	if not simulation_mode:
		stock_changed.emit()

func _refresh():
	if not simulation_mode:
		changed.emit()

func _refresh_tree():
	if not simulation_mode:
		tree_changed.emit()

func initialize_catalogue() -> bool:
	rng.randomize()
	var raw = JSON.parse_string(FileAccess.get_file_as_string("res://data/design-v1.21.json"))
	if not raw is Dictionary:
		push_error("Missing or invalid migration catalogue.")
		return false
	catalog = raw
	balance = catalog.balance
	merchant = catalog.merchant
	merchant_rules.setup(merchant,rng)
	progression.setup(catalog)
	for h in balance.heroes:
		heroes_by_id[h.id] = h
	_load_progress()
	return true

func initialize_session():
	_prepare(false)
	_restore_preparation(saved_preparation)
	_save_progress()

func shutdown():
	if save_dirty:
		_flush_progress()
	if not save_io.flush():
		save_failed = true
		push_warning("Latest campaign checkpoint could not be committed.")
