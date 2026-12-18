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
var profile_state = preload("res://core/state/profile_state.gd").new()
var campaign_state = preload("res://core/state/campaign_state.gd").new()
var merchant_state = preload("res://core/state/merchant_state.gd").new()
const CombatState = preload("res://core/state/combat_state.gd")
var combat_state: CombatState = CombatState.new()

const FIELD = Rect2(12, 80, 888, 592)
const SCALE = 592.0/19.5
const SAVE_PATH = "user://native_design_v121.json"
var save_path:
	get:
		return profile_state.save_path
	set(value):
		profile_state.save_path = value
var save_io = preload("res://scripts/save_io.gd").new()
var save_failed:
	get:
		return profile_state.save_failed
	set(value):
		profile_state.save_failed = value
var catalog: Dictionary
var progression = preload("res://scripts/progression_rules.gd").new()
var early_upgrades = preload("res://combat/effect_helpers.gd").new()
var campaign = preload("res://scripts/campaign_rules.gd").new()
var design_rules = preload("res://scripts/design_hero_rules.gd").new()
var run_kills:
	get:
		return campaign_state.run_kills
	set(value):
		campaign_state.run_kills = value
var bounty_earned:
	get:
		return campaign_state.bounty_earned
	set(value):
		campaign_state.bounty_earned = value
var pending_bounty:
	get:
		return campaign_state.pending_bounty
	set(value):
		campaign_state.pending_bounty = value
var prep_bonus:
	get:
		return merchant_state.prep_bonus
	set(value):
		merchant_state.prep_bonus = value
var black_pending:
	get:
		return campaign_state.black_pending
	set(value):
		campaign_state.black_pending = value
var discovered_heroes: Array:
	get:
		return profile_state.discovered_heroes
	set(value):
		profile_state.discovered_heroes = value
var owned_skins: Array:
	get:
		return profile_state.owned_skins
	set(value):
		profile_state.owned_skins = value
var skin_streak:
	get:
		return profile_state.skin_streak
	set(value):
		profile_state.skin_streak = value
var run_clears: Array:
	get:
		return campaign_state.run_clears
	set(value):
		campaign_state.run_clears = value
var endless_wave:
	get:
		return campaign_state.endless_wave
	set(value):
		campaign_state.endless_wave = value
var endless_best:
	get:
		return campaign_state.endless_best
	set(value):
		campaign_state.endless_best = value
var endless_seconds:
	get:
		return campaign_state.endless_seconds
	set(value):
		campaign_state.endless_seconds = value
var endless_last: Dictionary:
	get:
		return campaign_state.endless_last
	set(value):
		campaign_state.endless_last = value
var faction_spawned:
	get:
		return combat_state.faction_spawned
	set(value):
		combat_state.faction_spawned = value
var faction_eligible:
	get:
		return combat_state.faction_eligible
	set(value):
		combat_state.faction_eligible = value
var pending_theft:
	get:
		return campaign_state.pending_theft
	set(value):
		campaign_state.pending_theft = value
var attempt_start_renown:
	get:
		return campaign_state.attempt_start_renown
	set(value):
		campaign_state.attempt_start_renown = value
var attempt_start_coins:
	get:
		return campaign_state.attempt_start_coins
	set(value):
		campaign_state.attempt_start_coins = value
var scheduled_kills:
	get:
		return campaign_state.scheduled_kills
	set(value):
		campaign_state.scheduled_kills = value
var renown_carry:
	get:
		return campaign_state.renown_carry
	set(value):
		campaign_state.renown_carry = value
var saved_preparation: Dictionary:
	get:
		return profile_state.saved_preparation
	set(value):
		profile_state.saved_preparation = value
var sandbox_preparation: Dictionary:
	get:
		return merchant_state.sandbox_preparation
	set(value):
		merchant_state.sandbox_preparation = value
var commission:
	get:
		return merchant_state.commission
	set(value):
		merchant_state.commission = value
var gateways: Array:
	get:
		return profile_state.gateways
	set(value):
		profile_state.gateways = value
var run_highest:
	get:
		return campaign_state.run_highest
	set(value):
		campaign_state.run_highest = value
var shards:
	get:
		return profile_state.shards
	set(value):
		profile_state.shards = value
var legacy_owned: Array:
	get:
		return profile_state.legacy_owned
	set(value):
		profile_state.legacy_owned = value
var knowledge_remainder:
	get:
		return profile_state.knowledge_remainder
	set(value):
		profile_state.knowledge_remainder = value
var balance: Dictionary
var merchant: Dictionary:
	get:
		return merchant_state.merchant
	set(value):
		merchant_state.merchant = value
var merchant_rules:
	get:
		return merchant_state.merchant_rules
	set(value):
		merchant_state.merchant_rules = value
var pity_ledger: Array:
	get:
		return profile_state.pity_ledger
	set(value):
		profile_state.pity_ledger = value
var pack_opens: Array:
	get:
		return profile_state.pack_opens
	set(value):
		profile_state.pack_opens = value
var test_merchant:
	get:
		return merchant_state.test_merchant
	set(value):
		merchant_state.test_merchant = value
var black_market:
	get:
		return merchant_state.black_market
	set(value):
		merchant_state.black_market = value
var heroes_by_id: Dictionary = {}
var rng = RandomNumberGenerator.new()
var stage:
	get:
		return campaign_state.stage
	set(value):
		campaign_state.stage = value
var renown:
	get:
		return profile_state.renown
	set(value):
		profile_state.renown = value
var owned: Array:
	get:
		return profile_state.owned
	set(value):
		profile_state.owned = value
var class_kills: Dictionary:
	get:
		return profile_state.class_kills
	set(value):
		profile_state.class_kills = value
var slots_left:
	get:
		return merchant_state.slots_left
	set(value):
		merchant_state.slots_left = value
var campaign_complete:
	get:
		return campaign_state.campaign_complete
	set(value):
		campaign_state.campaign_complete = value
var verification_mode = false
# External test fixtures can intentionally mutate the ordered arrays directly.
var reconcile_test_arrays: bool = true
var simulation_mode = false
var in_combat_tick = false
var save_dirty:
	get:
		return profile_state.save_dirty
	set(value):
		profile_state.save_dirty = value
var hud_clock = 0.0
var entity_registry:
	get:
		return combat_state.entity_registry
	set(value):
		combat_state.entity_registry = value
var effect_registry:
	get:
		return combat_state.effect_registry
	set(value):
		combat_state.effect_registry = value
var enemy_index:
	get:
		return combat_state.enemy_index
	set(value):
		combat_state.enemy_index = value
var hero_index:
	get:
		return combat_state.hero_index
	set(value):
		combat_state.hero_index = value
var enemy_index_active:
	get:
		return combat_state.enemy_index_active
	set(value):
		combat_state.enemy_index_active = value
var hero_index_active:
	get:
		return combat_state.hero_index_active
	set(value):
		combat_state.hero_index_active = value
var coins:
	get:
		return merchant_state.coins
	set(value):
		merchant_state.coins = value
var tower_hp:
	get:
		return combat_state.tower_hp
	set(value):
		combat_state.tower_hp = value
var mode = "prep"
var paused = false
var sandbox = false
var queue: Array:
	get:
		return merchant_state.queue
	set(value):
		merchant_state.queue = value
var heroes: Array:
	get:
		return combat_state.heroes
	set(value):
		combat_state.heroes = value
var enemies: Array:
	get:
		return combat_state.enemies
	set(value):
		combat_state.enemies = value
var shots: Array:
	get:
		return combat_state.shots
	set(value):
		combat_state.shots = value
var traps: Array:
	get:
		return combat_state.traps
	set(value):
		combat_state.traps = value
var hazards: Array:
	get:
		return combat_state.hazards
	set(value):
		combat_state.hazards = value
var hit_scheduler:
	get:
		return combat_state.hit_scheduler
	set(value):
		combat_state.hit_scheduler = value
var pending_hits: Array:
	get:
		return combat_state.pending_hits
	set(value):
		combat_state.pending_hits = value
var elapsed:
	get:
		return combat_state.elapsed
	set(value):
		combat_state.elapsed = value
var totems: Array:
	get:
		return combat_state.totems
	set(value):
		combat_state.totems = value
var next_uid:
	get:
		return combat_state.next_uid
	set(value):
		combat_state.next_uid = value
var necro_round_robin:
	get:
		return combat_state.necro_round_robin
	set(value):
		combat_state.necro_round_robin = value
var boss_rules = preload("res://scripts/boss_rules.gd").new()
var actions = preload("res://scripts/battle_actions.gd").new()
var spell_loadout: Array = []
var test_spell_nodes: Array = []
var tower_cycles:
	get:
		return combat_state.tower_cycles
	set(value):
		combat_state.tower_cycles = value
var boss_reward_pending:
	get:
		return combat_state.boss_reward_pending
	set(value):
		combat_state.boss_reward_pending = value
var prestige:
	get:
		return campaign_state.prestige
	set(value):
		campaign_state.prestige = value
var attempted_stages: Array:
	get:
		return campaign_state.attempted_stages
	set(value):
		campaign_state.attempted_stages = value
var test_prestige = 0
var test_protected = false
var campaign_stage_before_test:
	get:
		return campaign_state.campaign_stage_before_test
	set(value):
		campaign_state.campaign_stage_before_test = value
var wave_plan: Array:
	get:
		return combat_state.wave_plan
	set(value):
		combat_state.wave_plan = value
var enemy_zones: Array:
	get:
		return combat_state.enemy_zones
	set(value):
		combat_state.enemy_zones = value
var spawned:
	get:
		return combat_state.spawned
	set(value):
		combat_state.spawned = value
var kills:
	get:
		return combat_state.kills
	set(value):
		combat_state.kills = value
var boss_spawned:
	get:
		return combat_state.boss_spawned
	set(value):
		combat_state.boss_spawned = value
var boss_wait:
	get:
		return combat_state.boss_wait
	set(value):
		combat_state.boss_wait = value
var spawn_clock:
	get:
		return combat_state.spawn_clock
	set(value):
		combat_state.spawn_clock = value
var shot_clock:
	get:
		return combat_state.shot_clock
	set(value):
		combat_state.shot_clock = value
var earned:
	get:
		return combat_state.earned
	set(value):
		combat_state.earned = value
var aim:
	get:
		return combat_state.aim
	set(value):
		combat_state.aim = value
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

func _hero_attack_cycle(h) -> float:
	return HeroSystem._attack_cycle(self,h)

func _basic_attack(h,target):
	HeroSystem._basic_attack(self,h,target)

func _schedule_hit(at: float,target,damage: float,hero_id: String,owner: int) -> void:
	combat_state.pending_hits.append(preload("res://core/entities/delayed_hit.gd").new(at,target,damage,hero_id,owner))
	combat_state.hit_scheduler.invalidate()

func _step_effects(delta: float):
	StatusSystem._step_effects(self,delta)

func _enemy_special(e,delta: float) -> bool:
	return EnemySystem._enemy_special(self,e,delta)

func _resolve_deaths():
	DeathSystem._resolve_deaths(self)

func _hero_by_uid(uid: int):
	if in_combat_tick:
		return combat_state.entity_registry.hero(uid)
	for h in combat_state.heroes:
		if h.uid == uid:
			return h
	return {}

func _enemy_by_uid(uid: int):
	if in_combat_tick:
		return combat_state.entity_registry.enemy(uid)
	for e in combat_state.enemies:
		if e.uid == uid:
			return e
	return {}

func _allocate_uid() -> int:
	var uid: int = combat_state.next_uid
	combat_state.next_uid += 1
	return uid

func _add_hero(actor) -> void:
	combat_state.heroes.append(actor)
	combat_state.entity_registry.add_hero(actor)

func _add_enemy(actor) -> void:
	combat_state.enemies.append(actor)
	combat_state.entity_registry.add_enemy(actor)
	combat_state.effect_registry.refresh(actor)

func _remove_enemy(e):
	combat_state.entity_registry.remove_enemy(e.uid)
	combat_state.effect_registry.remove(e.uid)
	combat_state.enemies.erase(e)

func _prune_summons() -> void:
	# Stable compaction: retain array identity and original update order.
	var write: int = 0
	for h in combat_state.heroes:
		if h.summon != "" and h.hp <= 0:
			combat_state.entity_registry.remove_hero(h.uid)
		else:
			if combat_state.heroes[write] != h:
				combat_state.heroes[write] = h
			write += 1
	if write != combat_state.heroes.size():
		combat_state.heroes.resize(write)

func _reset_entities() -> void:
	combat_state.heroes.clear()
	combat_state.enemies.clear()
	combat_state.entity_registry.clear()
	combat_state.effect_registry.clear()
	combat_state.next_uid = 1

func _move_hero(actor,position: Vector2) -> void:
	actor.p = position
	if combat_state.hero_index_active:
		combat_state.hero_index.moved(actor)

func _move_enemy(actor,position: Vector2) -> void:
	actor.p = position
	if combat_state.enemy_index_active:
		combat_state.enemy_index.moved(actor)

func _status_targets() -> Array:
	return combat_state.effect_registry.active_statuses() if in_combat_tick else combat_state.enemies

func _bleed_targets() -> Array:
	return combat_state.effect_registry.active_bleeds() if in_combat_tick else combat_state.enemies

func _physics_process(delta: float):
	if not verification_mode:
		save_failed = not save_io.poll()
	if mode != "battle" or paused:
		return
	progression.begin_tick(self)
	# Reconcile developer/verification fixtures that intentionally edit arrays.
	if verification_mode and reconcile_test_arrays:
		combat_state.entity_registry.reconcile(combat_state.heroes,combat_state.enemies)
		combat_state.effect_registry.reconcile(combat_state.enemies)
	in_combat_tick = true
	_simulate_tick(delta)
	in_combat_tick = false
	progression.end_tick()
	combat_state.enemy_index_active = false
	combat_state.hero_index_active = false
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
