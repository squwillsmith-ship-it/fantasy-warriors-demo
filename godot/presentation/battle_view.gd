extends Node2D
# Renderer has no authority over combat; it reads the world and draws.
const ActorFields = preload("res://core/entities/actor_state.gd")
const FIELD = Rect2(24,108,780,520)
const SCALE = 26.0
var world
var native_art
# Visual state is deliberately outside the deterministic simulation.
var poses: Dictionary = {}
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

func configure(source,art):
	world = source
	native_art = art
	queue_redraw()

func _screen(position_in_world: Vector2) -> Vector2:
	return world._screen(position_in_world)

func _pose(actor, hero: bool) -> Dictionary:
	var now: float = world.elapsed
	var key = ("h:" if hero else "e:")+str(actor.uid)
	var prev: Dictionary = poses.get(key,{})
	var moved = not prev.is_empty() and actor.p.distance_squared_to(prev.get("p",actor.p))>0.00001
	var facing: int = int(prev.get("facing",1))
	if moved and absf(actor.p.x-float(prev.p.x))>0.001:
		facing = 1 if actor.p.x>prev.p.x else -1
	var attacks: int = actor.basic_count if hero else 0
	var casts: int = actor.casts if hero else 0
	var attack_until: float = float(prev.get("attack_until",-1.0))
	var cast_until: float = float(prev.get("cast_until",-1.0))
	var hurt_until: float = float(prev.get("hurt_until",-1.0))
	if not prev.is_empty():
		if attacks>int(prev.get("attacks",0)) or actor.cd>float(prev.get("cd",actor.cd))+0.08:
			attack_until = now+0.18
		if casts>int(prev.get("casts",0)):
			cast_until = now+0.35
		if actor.hp<float(prev.get("hp",actor.hp))-0.001:
			hurt_until = now+0.12
	var moving_until: float = now+0.13 if moved else float(prev.get("moving_until",-1.0))
	var frame: int = int(now*3.0+actor.uid)%2
	if now<moving_until:
		frame = 2+int(now*8.0+actor.uid)%2 if hero else 2
	if now<attack_until:
		frame = 4 if hero else 3
	if hero and now<cast_until:
		frame = 5
	var record = {"p":actor.p,"facing":facing,"attacks":attacks,"casts":casts,"cd":actor.cd,"hp":actor.hp,"attack_until":attack_until,"cast_until":cast_until,"hurt_until":hurt_until,"moving_until":moving_until,"frame":frame,"seen":now}
	poses[key] = record
	return record

func _draw():

	draw_rect(Rect2(0,0,1152,768),Color("#10141c"))
	if world==null or world.balance.is_empty():
		return
	if world.elapsed<last_visual_time or (world.mode=="battle" and last_visual_mode!="battle"):
		poses.clear()
	last_visual_time = world.elapsed
	last_visual_mode = world.mode
	if poses.size()>world.heroes.size()+world.enemies.size()+32:
		for key in poses.keys():
			if world.elapsed-float(poses[key].seen)>0.6:
				poses.erase(key)
	native_art.draw_background(self)
	draw_line(FIELD.get_center(),FIELD.get_center()+world.aim*35,Color.WHITE,2)
	for trap in world.traps:
		draw_circle(_screen(trap.p),float(trap.radius)*SCALE,Color("#cba95b"),false,2.0)
	for zone in world.hazards:
		draw_circle(_screen(zone.p),float(zone.radius)*SCALE,Color(0.85,0.7,0.2,0.20))
	for zone in world.actions.zones:
		var color = Color(world.actions.SPELLS[zone.key].color)
		color.a = 0.25
		draw_circle(_screen(zone.p),float(zone.radius)*SCALE,color)
	for t in world.totems:
		if t.hp > 0:
			native_art.draw_actor(self,"totem",_screen(t.p),0.66)
			_draw_health(_screen(t.p),float(t.hp)/float(t.max_hp),9)
	for egg in world.design_rules.eggs:
		var p = _screen(egg.p)
		native_art.draw_actor(self,"egg",p,0.65)
		_draw_health(p,1.0-clampf((float(egg.hatch)-world.elapsed)/30.0,0,1),10)
	for cloud in world.design_rules.clouds:
		draw_circle(_screen(cloud.p),1.5*SCALE,Color(.42,.55,.44,.25))
	for h in world.heroes:
		var c: Dictionary = ActorFields.read_field(h,"capture",{})
		if not c.is_empty():
			draw_circle(_screen(h.p),18,Color("#d49c62"),false,3)
			draw_arc(_screen(h.p),22,-PI/2,-PI/2+TAU*clampf((float(c.expires)-world.elapsed)/5.0,0,1),24,Color("#f4e3b2"),2)
			draw_string(ThemeDB.fallback_font,_screen(h.p)+Vector2(-20,-25),"%d/%d"%[int(c.progress),int(c.required)],HORIZONTAL_ALIGNMENT_LEFT,-1,12)
		if h.hp > 0:
			if h.base.id == "necromancer" and h.beam_target != -1:
				for e in world.enemies:
					if e.uid == h.beam_target and e.hp > 0:
						draw_line(_screen(h.p),_screen(e.p),Color("#83d6c3"),3)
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
				sprite_id = "werewolf"
			elif h.demon:
				sprite_id = "demon"
			var rarity: int = native_art.skin_rank(str(h.base.get("skin","")))
			var frame: int = int(pose.frame)
			if sprite_id in native_art.SPECIAL:
				frame = 3 if frame>=4 else mini(frame,2)
			native_art.draw_actor(self,sprite_id,p,actor_scale,tint,frame,rarity,int(pose.facing))
			if world.elapsed<float(pose.cast_until):
				var t = clampf((float(pose.cast_until)-world.elapsed)/0.35,0.0,1.0)
				var color = Color(h.base.get("color","#e9d39f"))
				color.a = t*0.8
				draw_arc(p,16.0+(1.0-t)*14.0,0,TAU,24,color,2.0)
			if h.frenzy_until>world.elapsed or h.blessing_until>world.elapsed or h.rescue_until>world.elapsed:
				draw_arc(p,16,0,TAU,20,Color("#e2bc72"),2.0)
			_draw_health(p+Vector2(0,-12*actor_scale),float(h.hp)/float(h.base.hp),12)
	for zone in world.enemy_zones:
		draw_circle(_screen(zone.p),float(zone.radius)*SCALE,Color(0.85,0.3,0.15,0.25))
	for pulse in world.boss_rules.pulses:
		draw_circle(_screen(pulse.p),float(pulse.radius)*SCALE,Color("#e5a5d6"),false,2.0)
	for e in world.enemies:
		var sig: Dictionary = ActorFields.read_field(e,"signature",{})
		if not sig.is_empty():
			draw_circle(_screen(sig.p),float(sig.radius)*SCALE,Color("#e78b9c"),false,2.0)
		var pose = _pose(e,false)
		var tint = Color.WHITE
		if e.ethereal:
			tint.a = 0.58
		if world.elapsed<float(pose.hurt_until):
			tint = tint.lerp(Color(1.0,0.52,0.48,tint.a),0.5)
		native_art.draw_enemy(self,e,_screen(e.p),int(pose.frame),int(pose.facing),tint)
		_draw_health(_screen(e.p)+Vector2(0,-10 if e.boss else -3),float(e.hp)/float(e.max_hp),14)
	for shot in world.shots:
		draw_line(_screen(shot.p)-Vector2(shot.v).normalized()*12,_screen(shot.p),Color("#edc879"),3)
		draw_circle(_screen(shot.p),3,Color("#fff0b5"))

func _draw_health(p: Vector2, fraction: float, width: float):
	draw_rect(Rect2(p+Vector2(-width,-19),Vector2(width*2,4)),Color("#111820"))
	draw_rect(Rect2(p+Vector2(-width,-19),Vector2(width*2*clampf(fraction,0,1),4)),Color("#9be5a0"))
