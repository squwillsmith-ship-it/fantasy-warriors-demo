extends Node2D
const FX = preload("res://presentation/pixel_fx.gd")
const SCALE = 592.0/19.5
var view
var world:
	get:
		return view.world

func configure(source) -> void:
	view = source

func _screen(p: Vector2) -> Vector2:
	return world._screen(p)

func _draw() -> void:
	if view == null or world == null or world.balance.is_empty():
		return
	for t in world.totems:
		if t.hp > 0:
			_draw_health(_screen(t.p),float(t.hp)/float(t.max_hp),9)
	for egg in world.design_rules.eggs:
		_draw_health(_screen(egg.p),1.0-clampf((float(egg.hatch)-world.elapsed)/30.0,0,1),10)
	for h in world.heroes:
		if view.deployment_sealed:
			continue
		var c: Dictionary = h.capture
		if not c.is_empty():
			draw_circle(_screen(h.p),18,Color("#d49c62"),false,3)
			draw_arc(_screen(h.p),22,-PI/2,-PI/2+TAU*clampf((float(c.expires)-world.elapsed)/5.0,0,1),24,Color("#f4e3b2"),2)
			draw_string(ThemeDB.fallback_font,_screen(h.p)+Vector2(-20,-25),"%d/%d"%[int(c.progress),int(c.required)],HORIZONTAL_ALIGNMENT_LEFT,-1,12)
		if h.hp > 0 or not c.is_empty():
			var p = _screen(h.p)
			var actor_scale = 1.35 if h.bear_until>world.elapsed or h.werewolf or h.demon else (0.7 if h.summon!="" else 1.0)
			_draw_health(p+Vector2(0,-22*actor_scale),float(h.hp)/float(h.base.hp),12,Color("#76cd99"))
			var spec = world.balance.abilities.get(h.base.id,{})
			if h.summon=="" and spec.get("trigger","")=="autoCharge":
				var charge_limit: float = float(world.progression.special(world,h.base.id).get("chargeSeconds",10.0))
				_draw_health(p+Vector2(0,-28*actor_scale),h.charge/maxf(charge_limit,0.01),11,Color("#e8b867") if h.charge<charge_limit else Color("#afffcb"))
			var status_keys: Array[String] = []
			if h.shield>0 and h.shield_until>world.elapsed: status_keys.append("shield")
			if h.blessing_until>world.elapsed or h.enlightened_until>world.elapsed: status_keys.append("blessing")
			if h.root_until>world.elapsed or h.control_until>world.elapsed: status_keys.append("root")
			if h.rescue_until>world.elapsed: status_keys.append("heal")
			_draw_statuses(p-Vector2(0,39*actor_scale),status_keys)
	for e in world.enemies:
		var height: float = (40.0 if e.boss else (28.0 if e.elite else 21.0))*0.75
		_draw_health(_screen(e.p)-Vector2(0,height),float(e.hp)/float(e.max_hp),14 if e.boss else 10,Color("#f6d2ad") if e.boss else Color("#ec9282"))
		var status_keys: Array[String] = []
		for status in e.statuses:
			var kind = str(status.kind)
			if kind in ["burn","poison","bleed"] and float(status.left)>0.0 and not kind in status_keys:
				status_keys.append(kind)
		if not e.bleeds.is_empty() and not "bleed" in status_keys: status_keys.append("bleed")
		if not e.doom_marks.is_empty(): status_keys.append("doom")
		if e.stun>0: status_keys.append("stun")
		if e.first_shield: status_keys.append("shield")
		if e.weak_until>world.elapsed: status_keys.append("weak")
		if not e.bounty_marks.is_empty(): status_keys.append("mark")
		_draw_statuses(_screen(e.p)-Vector2(0,height+10.0),status_keys)

func _draw_statuses(p: Vector2,keys: Array[String]):
	var count: int = mini(keys.size(),5)
	for i in range(count):
		FX.status_badge(self,keys[i],p+Vector2((float(i)-float(count-1)*0.5)*10.0,0),world.elapsed)

func _draw_health(p: Vector2, fraction: float, width: float,color: Color=Color("#9be5a0")):
	draw_rect(Rect2(p+Vector2(-width,0),Vector2(width*2,4)),Color("#111820"))
	draw_rect(Rect2(p+Vector2(-width,0),Vector2(width*2*clampf(fraction,0,1),4)),color)
