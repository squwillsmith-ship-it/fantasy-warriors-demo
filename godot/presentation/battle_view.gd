extends Node2D
# Renderer has no authority over combat; it reads the world and draws.
const FX = preload("res://presentation/pixel_fx.gd")
const ActorFields = preload("res://core/entities/actor_state.gd")
const FIELD = Rect2(12,80,888,592)
const SCALE = 592.0/19.5
const BattleWorld = preload("res://core/battle_world.gd")
const NativeArt = preload("res://scripts/native_art.gd")
var world: BattleWorld
var native_art: NativeArt
# Visual state is deliberately outside the deterministic simulation.
var animation_state = preload("res://presentation/animation_state.gd").new()
var poses: Dictionary:
	get:
		return animation_state.poses
var enemy_lookup: Dictionary = {}
var visual_serial: int = 0
var transient_fx: Array = []
var effects_enabled: bool = true
var floating_damage: bool = true
var pointer_world: Vector2 = Vector2(0,-5)
var deployment_sealed: bool = false
var last_visual_time: float = -1.0
var last_visual_mode: String = ""
var stage:
	get:
		return world.stage
var elapsed:
	get:
		return world.elapsed
var design_rules:
	get:
		return world.design_rules

func configure(source: BattleWorld,art: NativeArt) -> void:
	world = source
	native_art = art
	$Terrain.configure(art)
	$Overlays.configure(self)
	$ForegroundFX.configure(self)
	world.visual_events_enabled = true
	if not world.visual_event.is_connected(_visual_event):
		world.visual_event.connect(_visual_event)
	refresh_frame()

func refresh_frame() -> void:
	if world != null:
		visible = world.mode!="prep"
		$Terrain.sync(int(world.stage),not world.balance.is_empty())
	queue_redraw()
	$Overlays.queue_redraw()
	$ForegroundFX.queue_redraw()

func _screen(position_in_world: Vector2) -> Vector2:
	return world._screen(position_in_world)

func _visual_event(kind: String,p: Vector2,data: Dictionary):
	if kind not in ["lightning","impact","critical","heal","block","renown"] or world.mode!="battle":
		return
	if transient_fx.size()>=96:
		transient_fx.pop_front()
	var duration: float = 0.8 if kind=="renown" else (0.55 if kind=="critical" else 0.35)
	transient_fx.append({"kind":kind,"p":p,"data":data,"until":world.elapsed+duration,"duration":duration})
	$ForegroundFX.queue_redraw()

func _pose(actor, hero: bool) -> Dictionary:
	return animation_state.pose(actor,hero,world.elapsed,visual_serial)

func _draw_retired():
	for key in poses.keys():
		var rec: Dictionary = poses[key]
		if int(rec.serial)==visual_serial:
			continue
		if not rec.has("retired_at"):
			rec.retired_at = world.elapsed
		var age: float = world.elapsed-float(rec.retired_at)
		if age>=0.48 or not rec.has("sprite"):
			poses.erase(key)
			continue
		var tint = Color(1.0,1.0,1.0,clampf(1.0-age/0.48,0.0,1.0))
		var p = _screen(rec.p)
		if rec.hero:
			var special: bool = native_art.is_creature(str(rec.sprite))
			var frame: int = (5 if age<0.16 else 6) if special else (7 if age<0.16 else 8)
			native_art.draw_actor(self,str(rec.sprite),p,float(rec.scale),tint,frame,int(rec.rarity),int(rec.facing))
		else:
			native_art.draw_creature(self,int(rec.sprite),p,float(rec.scale),5 if age<0.16 else 6,int(rec.facing),tint)

func _draw():
	if world==null or world.balance.is_empty():
		return
	if world.elapsed<last_visual_time or (world.mode=="battle" and last_visual_mode!="battle"):
		poses.clear()
		transient_fx.clear()
	visual_serial += 1
	last_visual_time = world.elapsed
	last_visual_mode = world.mode
	$Terrain.sync(int(world.stage),true)
	enemy_lookup.clear()
	for e in world.enemies:
		enemy_lookup[e.uid] = e
	native_art.draw_tower(self)
	if effects_enabled:
		FX.atmosphere(self,FIELD,world.stage,world.elapsed)
	if world.mode=="battle" and not world.paused:
		var p = _screen(pointer_world)
		var r = 8.0
		var color = Color("#ffefbcaa")
		if world.actions.armed!="":
			r = float(world.actions.values(world,world.actions.armed).radius)*SCALE
			color = Color("#d8edff")
		draw_arc(p,r,0,TAU,32,color,1.5,true)
		if world.actions.armed=="":
			for d in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
				draw_line(p+d*(r-3),p+d*(r+5),color,1.5,true)
	for trap in world.traps:
		draw_circle(_screen(trap.p),float(trap.radius)*SCALE,Color("#cba95b"),false,2.0)
	for zone in world.hazards:
		draw_circle(_screen(zone.p),float(zone.radius)*SCALE,Color(0.85,0.7,0.2,0.20))
	for zone in world.actions.zones:
		FX.zone(self,str(zone.key),_screen(zone.p),float(zone.radius)*SCALE,world.elapsed,Color(world.actions.SPELLS[zone.key].color))
	for t in world.totems:
		if t.hp > 0:
			native_art.draw_actor(self,"totem",_screen(t.p),0.66)
	for egg in world.design_rules.eggs:
		var p = _screen(egg.p)
		native_art.draw_actor(self,"egg",p,0.65)
	for cloud in world.design_rules.clouds:
		draw_circle(_screen(cloud.p),1.5*SCALE,Color(.42,.55,.44,.25))
	for h in world.heroes:
		if deployment_sealed:
			continue
		var c: Dictionary = ActorFields.read_field(h,"capture",{})
		if h.hp > 0 or not c.is_empty():
			if h.base.id == "necromancer" and h.beam_target != -1:
				var e = enemy_lookup.get(h.beam_target,{})
				if not e.is_empty() and e.hp > 0:
					FX.beam(self,_screen(h.p),_screen(e.p),world.elapsed)
			if float(h.sanctuary_until) > world.elapsed:
				draw_circle(_screen(h.p),float(world.balance.abilities.nun.sanctuaryRadius)*SCALE,Color(0.6,0.85,0.65,0.2))
			if float(h.shield) > 0 and float(h.shield_until) > world.elapsed:
				draw_circle(_screen(h.p),15,Color("#9ddaff"),false,2)
			var p = _screen(h.p)
			var tint = Color.WHITE
			var pose = _pose(h,true)
			if h.summon=="spectral":
				tint = Color(0.65,0.9,1.0,0.5)
			elif h.invisible_until>world.elapsed:
				tint.a = 0.45
			if world.elapsed<float(pose.hurt_until):
				tint = tint.lerp(Color(1.0,0.46,0.42,tint.a),0.5)
			var actor_scale = 1.35 if h.bear_until>world.elapsed or h.werewolf or h.demon else (0.7 if h.summon!="" else 1.0)
			var sprite_id = str(h.summon) if h.summon in ["hound","undead","young_dragon"] else str(h.base.id)
			if h.bear_until>world.elapsed:
				sprite_id = "bear"
			elif h.werewolf:
				sprite_id = "wolf_form"
			elif h.demon:
				sprite_id = "demon_form"
			elif h.summon=="hound" and str(h.base.get("name",""))=="Alpha Hound":
				sprite_id = "alpha_hound"
			elif h.summon=="undead" and str(h.base.get("name",""))=="Death Knight":
				sprite_id = "death_knight"
			elif h.summon=="young_dragon":
				sprite_id = "dragon_form"
			var rarity: int = native_art.skin_rank(str(h.base.get("skin","")))
			var frame: int = int(pose.frame)
			if not c.is_empty():
				frame = 9+int(world.elapsed*6.0)%2
				var captor = enemy_lookup.get(int(c.get("captor",-1)),{})
				if not captor.is_empty():
					FX.capture(self,p,_screen(captor.p),captor.stage,world.elapsed)
			elif h.rescue_until>world.elapsed:
				frame = 11
			if native_art.is_creature(sprite_id):
				frame = 4 if frame==6 else (3 if frame>=4 else mini(frame,2))
			pose.sprite = sprite_id
			pose.scale = actor_scale
			pose.rarity = rarity
			var radius = h.radius*SCALE
			draw_circle(p+Vector2(0,3),radius+2.0,Color(0.03,0.08,0.10,0.5))
			var color = Color(str(h.base.get("color","#e3d5b2")))
			draw_arc(p,radius+2.0,0,TAU,24,Color(color,0.75),1.3,true)
			if h.windup>0.0:
				draw_arc(p,radius+5.0,0,TAU,24,Color("#fee8aeaa"),1.5,true)
			native_art.draw_actor(self,sprite_id,p,actor_scale,tint,frame,rarity,int(pose.facing))
			if world.elapsed<float(pose.cast_until):
				var t = clampf((float(pose.cast_until)-world.elapsed)/0.35,0.0,1.0)
				FX.ability(self,str(h.base.id),p,int(pose.facing),t)
			elif world.elapsed<float(pose.attack_until):
				var t = clampf((float(pose.attack_until)-world.elapsed)/0.18,0.0,1.0)
				FX.attack(self,str(h.base.id),p,int(pose.facing),t,float(h.base.get("range",1.0))>2.0)
			if h.frenzy_until>world.elapsed or h.blessing_until>world.elapsed or h.rescue_until>world.elapsed:
				draw_arc(p,16,0,TAU,20,Color("#e2bc72"),2.0)
	for zone in world.enemy_zones:
		draw_circle(_screen(zone.p),float(zone.radius)*SCALE,Color(0.85,0.3,0.15,0.25))
	for pulse in world.boss_rules.pulses:
		draw_circle(_screen(pulse.p),float(pulse.radius)*SCALE,Color("#e5a5d6"),false,2.0)
	for e in world.enemies:
		var sig: Dictionary = ActorFields.read_field(e,"signature",{})
		if not sig.is_empty():
			if sig.get("type","")=="cone":
				FX.cone(self,_screen(sig.p),Vector2(sig.direction),float(sig.radius)*SCALE,80.0,world.elapsed)
			else:
				FX.telegraph(self,_screen(sig.p),float(sig.radius)*SCALE,world.elapsed,Color("#e78b9c"))
		var pose = _pose(e,false)
		var tint = Color.WHITE
		if e.ethereal and e.vulnerable_until<=world.elapsed:
			tint.a = 0.45
		if world.elapsed<float(pose.hurt_until):
			tint = tint.lerp(Color(1.0,0.52,0.48,tint.a),0.5)
		pose.sprite = native_art.enemy_row(e)
		pose.scale = 40.0 if e.boss else (28.0 if e.elite else 21.0)
		native_art.draw_enemy(self,e,_screen(e.p),int(pose.frame),int(pose.facing),tint)
		if world.elapsed<float(pose.phase_until):
			FX.telegraph(self,_screen(e.p),28.0+20.0*(1.0-clampf((float(pose.phase_until)-world.elapsed)/0.45,0.0,1.0)),world.elapsed,Color("#e6a6f0"))
	_draw_retired()
