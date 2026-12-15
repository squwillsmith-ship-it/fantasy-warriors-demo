extends Node2D
const FX = preload("res://presentation/pixel_fx.gd")
const SCALE = 26.0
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
	for shot in world.shots:
		FX.projectile(self,_screen(shot.p),shot.v,float(shot.splash))
	view.transient_fx = view.transient_fx.filter(func(effect): return float(effect.until)>world.elapsed)
	for effect in view.transient_fx:
		var life: float = clampf((float(effect.until)-world.elapsed)/float(effect.duration),0.0,1.0)
		if effect.kind=="lightning":
			FX.lightning(self,_screen(effect.p),float(effect.data.radius)*SCALE,life)
		elif effect.kind in ["impact","critical","heal","block"] and view.effects_enabled:
			var color = Color("#f3ce88") if effect.kind=="critical" else (Color("#a3e4ad") if effect.kind=="heal" else (Color("#9ad6ee") if effect.kind=="block" else Color(FX.COLORS.get(str(effect.data.get("hero","")),"#d4c2a8"))))
			FX.impact(self,_screen(effect.p)-Vector2(0,8),life,color,effect.kind=="critical")
			if view.floating_damage and effect.data.has("amount"):
				draw_string(ThemeDB.fallback_font,_screen(effect.p)+Vector2(-12,-25-18*(1.0-life)),str(snappedf(float(effect.data.amount),0.1)),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color(color,life))

