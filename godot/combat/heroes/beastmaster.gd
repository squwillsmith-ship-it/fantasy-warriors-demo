extends RefCounted
const ActorFields = preload("res://core/entities/actor_state.gd")
# beastmaster behavior. Shared status and progression rules stay in the engine.

static func basic(rules,g,h,target,damage: float):
	var id = str(h.base.id)
	var actual = g._damage(target,damage*(1.5 if ActorFields.read_field(h,"werewolf",false) else 1.0),id,h.uid)
	target.beast_focus = g.elapsed+3.0
	if ActorFields.read_field(h,"werewolf",false):
		g._heal(h,actual*0.2)
	if rules.has(g,id,11) and h.basic_count%3 == 0:
		for dog in rules.dogs(g,h):
			dog.whip_boost = true

static func special(rules,g,h,target,spec: Dictionary,third: bool) -> bool:
	var id = str(h.base.id)
	for i in range(2 if rules.has(g,id,23) else 1):
		g._spawn_summon(h,"hound",Vector2(h.p)+Vector2(0.65,0.4+i*0.15),int(spec.maximumActiveHounds))
	if rules.has(g,id,24) and int(ActorFields.read_field(h,"hounds_summoned",0))>=6:
		h.werewolf = true
		h.base.range = 1.3
	return true
