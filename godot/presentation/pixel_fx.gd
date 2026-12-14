extends RefCounted
# Small presentation-only effects. All clocks and positions are supplied by the view.
# No RNG, timers, gameplay writes or new collision geometry.
const COLORS = {"knight":"#b9d1e5","archer":"#a8d7a2","mage":"#92caff","hunter":"#e6c27a","barbarian":"#e98d68","rogue":"#ad91d2","paladin":"#f5d686","nun":"#d6ecdf","priest":"#dfb3f1","shaman":"#83dfc8","druid":"#b6d685","warlock":"#c88ce9","beastmaster":"#dfa96f","necromancer":"#80dfcc","dragonkin":"#f5a46d"}

static func _alpha(color: Color, amount: float) -> Color:
	var c = color
	c.a = clampf(amount,0.0,1.0)
	return c

static func _pixel(g,p: Vector2,color: Color,size: float=3.0):
	g.draw_rect(Rect2(p.round()-Vector2.ONE*size*0.5,Vector2.ONE*size),color)

static func _cross(g,p: Vector2,color: Color,size: float=5.0):
	g.draw_rect(Rect2(p.round()-Vector2(size,1),Vector2(size*2,2)),color)
	g.draw_rect(Rect2(p.round()-Vector2(1,size),Vector2(2,size*2)),color)

static func _spark_ring(g,p: Vector2,radius: float,color: Color,clock: float,count: int=8):
	for i in range(count):
		var angle = TAU*float(i)/float(count)+clock
		_pixel(g,p+Vector2.from_angle(angle)*radius,color,2.0+float(i%2))

static func zone(g,key: String,p: Vector2,radius: float,clock: float,color: Color):
	g.draw_circle(p,radius,_alpha(color,0.13))
	g.draw_arc(p,radius,clock*0.2,clock*0.2+TAU,32,_alpha(color,0.75),2.0)
	for i in range(8):
		var a = float(i)*TAU/8.0+clock*0.7
		var q = p+Vector2.from_angle(a)*radius*(0.47+0.18*sin(clock*2.0+i))
		match key:
			"healing":
				_cross(g,q,_alpha(color,0.72),4)
			"frost":
				g.draw_line(q-Vector2(4,4),q+Vector2(4,4),color,2)
				g.draw_line(q-Vector2(4,-4),q+Vector2(4,-4),color,2)
			"ember":
				_pixel(g,q-Vector2(0,4*sin(clock*4.0+i)),color,4)
				_pixel(g,q+Vector2(2,-3),_alpha(Color("#f9e3a8"),0.8),2)
			_:
				_pixel(g,q,color,3)

static func lightning(g,p: Vector2,radius: float,life: float):
	var col = _alpha(Color("#b8e4ff"),life)
	var peak = p-Vector2(0,60)
	var bolt = PackedVector2Array([peak,peak+Vector2(-9,12),peak+Vector2(5,22),peak+Vector2(-5,38),p])
	g.draw_polyline(bolt,col,5)
	g.draw_polyline(bolt,_alpha(Color.WHITE,life),2)
	_spark_ring(g,p,radius*(1.0-life*0.4),col,life*2.0,10)

static func ability(g,id: String,p: Vector2,facing: int,life: float):
	var t = 1.0-life
	var color = _alpha(Color(COLORS.get(id,"#e4d6aa")),life)
	var dir = Vector2(float(facing),0)
	match id:
		"knight","paladin":
			var arc_center = p+dir*6
			var angle = 0.0 if facing>0 else PI
			g.draw_arc(arc_center,13+20*t,angle-1.0,angle+1.0,16,color,4)
			_spark_ring(g,p,14+15*t,color,t,6)
		"archer":
			for i in range(3):
				var v = dir.rotated(float(i-1)*0.3)
				var end = p+v*(12+26*t)
				g.draw_line(end-v*13,end,color,2)
				_pixel(g,end,color,3)
		"mage":
			for i in range(3):
				var start = p+Vector2.from_angle(float(i)*TAU/3.0+t)*8
				var end = p+Vector2.from_angle(float(i)*TAU/3.0+t)*(14+22*t)
				g.draw_polyline(PackedVector2Array([start,(start+end)*0.5+Vector2(5,-5),end]),color,2)
		"hunter":
			var q = p+dir*(14+6*t)
			g.draw_arc(q,10,0,TAU,16,color,2)
			_cross(g,q,color,3)
		"barbarian":
			g.draw_arc(p,16+18*t,t*2,t*2+PI*1.6,20,color,4)
		"rogue":
			for i in range(7):
				var q = p+Vector2.from_angle(float(i)*TAU/7.0)*(7+21*t)
				g.draw_rect(Rect2(q.round()-Vector2(5,3),Vector2(10,6)),_alpha(color,life*0.38))
		"nun","priest":
			for i in range(6):
				_cross(g,p+Vector2.from_angle(float(i)*TAU/6.0)*(10+20*t),color,4)
		"shaman":
			for i in range(4):
				var q = p+Vector2.from_angle(float(i)*PI/2.0+t*2)*(12+17*t)
				_pixel(g,q,color,5)
				_pixel(g,q+Vector2(0,-5),color,2)
		"druid":
			for i in range(6):
				var q = p+Vector2.from_angle(float(i)*TAU/6.0)*(12+20*t)
				g.draw_rect(Rect2(q.round(),Vector2(6,3)),color)
		"warlock","necromancer":
			g.draw_arc(p,12+18*t,0,TAU,18,color,2)
			for i in range(5):
				var q = p+Vector2.from_angle(float(i)*TAU/5.0-t)*(10+20*t)
				_pixel(g,q,color,4)
		"beastmaster":
			g.draw_arc(p,17+12*t,0,TAU,24,color,2)
			for i in range(3):
				_pixel(g,p+Vector2((i-1)*8,-14-14*t),color,5)
		"dragonkin":
			for i in range(5):
				var v = dir.rotated(float(i-2)*0.23)
				var q = p+v*(15+24*t)
				_pixel(g,q,color,5)
				_pixel(g,q-v*6,_alpha(Color("#fff0b0"),life),3)
		_:
			_spark_ring(g,p,12+16*t,color,t)

static func attack(g,id: String,p: Vector2,facing: int,life: float,ranged: bool):
	var color = _alpha(Color(COLORS.get(id,"#f1e0a6")),life)
	var dir = Vector2(float(facing),0)
	if ranged:
		_pixel(g,p+dir*(12+10*(1.0-life))-Vector2(0,11),color,4)
	else:
		var angle = 0.0 if facing>0 else PI
		g.draw_arc(p-Vector2(0,6),17+3*(1.0-life),angle-0.8,angle+0.8,12,color,3)

static func beam(g,a: Vector2,b: Vector2,clock: float):
	g.draw_line(a,b,Color(0.35,0.8,0.68,0.35),7)
	g.draw_line(a,b,Color("#9de9d7"),2)
	for i in range(4):
		_pixel(g,a.lerp(b,fposmod(clock*1.7+float(i)/4.0,1.0)),Color("#e6fff0"),3)

static func projectile(g,p: Vector2,v: Vector2,splash: float):
	var d = v.normalized()
	g.draw_line(p-d*15,p,Color("#956a3e"),4)
	g.draw_line(p-d*11,p,Color("#ebc777"),2)
	_pixel(g,p,Color("#fff0b5"),5 if splash>0.0 else 3)

static func telegraph(g,p: Vector2,radius: float,clock: float,color: Color):
	g.draw_circle(p,radius,_alpha(color,0.11))
	g.draw_arc(p,radius,0,TAU,32,_alpha(color,0.85),2)
	_spark_ring(g,p,radius-3,_alpha(color,0.65),clock*1.7,10)

static func capture(g,hero: Vector2,captor: Vector2,family: int,clock: float):
	var palette = ["#8dd0a1","#d7ac8e","#aac66c","#cfa27c","#efb176","#e5d7a4","#e69090","#adbae5","#c491d9","#b694ee"]
	var c = Color(palette[clampi(family-1,0,9)])
	for i in range(6):
		var q = hero.lerp(captor,float(i+1)/7.0)
		q.y += sin(clock*7.0+i)*2.0
		_pixel(g,q,Color("#241f2b"),5)
		_pixel(g,q,c,3)
