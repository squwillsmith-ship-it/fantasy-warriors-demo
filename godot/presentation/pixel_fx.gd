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
	# Each family uses a different restraint motif, not merely a color swap.
	var d = captor-hero
	var normal = d.normalized().orthogonal()
	var t = clock*5.0
	match family:
		1: # elastic slime tendrils and bubbles
			for i in range(3):
				var points = PackedVector2Array()
				for j in range(7):
					var u = float(j)/6.0
					points.append(hero.lerp(captor,u)+normal*sin(u*TAU+t+i)*4.0)
				g.draw_polyline(points,Color("#4f9973"),4)
				g.draw_polyline(points,Color("#9bd6a7"),1)
			for i in range(4):
				var q = hero.lerp(captor,fposmod(t*0.1+float(i)/4.0,1.0))
				_pixel(g,q+normal*4,Color("#c1edb9"),3)
		2: # mycelium and mushroom growth
			for i in range(5):
				var q = hero.lerp(captor,float(i+1)/6.0)+normal*sin(t+i)*4
				g.draw_line(q-Vector2(0,6),q+Vector2(0,4),Color("#c8b494"),2)
				g.draw_rect(Rect2(q-Vector2(4,7),Vector2(8,3)),Color("#c4809b"))
				_pixel(g,q-Vector2(1,6),Color("#eed1ba"),2)
		3: # goblin iron chain
			for i in range(7):
				var q = hero.lerp(captor,float(i+1)/8.0)+normal*sin(t+i)*2
				g.draw_rect(Rect2(q.round()-Vector2(4,3),Vector2(8,6)),Color("#302d2b"),false,3)
				g.draw_rect(Rect2(q.round()-Vector2(3,2),Vector2(6,4)),Color("#adb2a5"),false,1)
		4: # bandit knotted rope
			g.draw_line(hero,captor,Color("#493b30"),5)
			for i in range(9):
				var q = hero.lerp(captor,float(i+1)/10.0)
				g.draw_line(q-normal*3,q+normal*3,Color("#d0a474"),2)
			_spark_ring(g,hero,12,Color("#c19a71"),t*0.2,6)
		5: # kobold scaled fire tether
			for i in range(8):
				var q = hero.lerp(captor,float(i+1)/9.0)
				var offset = normal*sin(t*2+i)*5
				_pixel(g,q+offset,Color("#b96c45"),5)
				_pixel(g,q+offset-Vector2(0,2),Color("#ffd28d"),2)
		6: # zealot holy chains and seals
			g.draw_line(hero,captor,Color("#b59a68"),2)
			for i in range(4):
				var q = hero.lerp(captor,float(i+1)/5.0)
				_cross(g,q+normal*sin(t+i)*2,Color("#f4e3b2"),4)
			g.draw_arc(hero,14,t,t+TAU,24,Color("#e4d4a0"),2)
		7: # imp hooked infernal shackles
			for i in range(5):
				var q = hero.lerp(captor,float(i+1)/6.0)
				g.draw_arc(q,5,t+i,t+i+PI*1.6,12,Color("#e98079"),3)
				_pixel(g,q+normal*4,Color("#ae4458"),3)
		8: # wraith ethereal ribbon
			for i in range(2):
				var points = PackedVector2Array()
				for j in range(10):
					var u = float(j)/9.0
					points.append(hero.lerp(captor,u)+normal*sin(u*TAU*1.5+t+i*PI)*7)
				g.draw_polyline(points,Color(0.52,0.65,0.92,0.6),3)
			_spark_ring(g,hero,16,Color("#b3c6ee"),t,6)
		9: # cultist rune tether
			for i in range(5):
				var q = hero.lerp(captor,float(i+1)/6.0)
				g.draw_arc(q,5,t,t+TAU,8,Color("#c592dd"),1)
				_cross(g,q,Color("#e5b7ec"),2)
			g.draw_line(hero,captor,Color(0.64,0.36,0.72,0.45),2)
		_: # voidling orbiting fragments
			for i in range(7):
				var q = hero.lerp(captor,float(i+1)/8.0)+normal*sin(t+i*1.6)*6
				_pixel(g,q,Color("#2b244a"),6)
				_pixel(g,q,Color("#ae7fe6"),3)
			g.draw_arc(hero,16,-t,-t+PI*1.6,18,Color("#d0a7f1"),2)

static func atmosphere(g,field: Rect2,stage: int,clock: float):
	# Edge-only particles never obscure the combat area or alter collisions.
	var colors = ["#88c399","#d8a4c4","#b5bd77","#c0a184","#eb9965","#e9dcb0","#e48179","#9baee6","#c49bd8","#b697e8"]
	var color = Color(colors[clampi(stage-1,0,9)])
	for i in range(20):
		var side = i%4
		var u = fposmod(float(i)*0.193+clock*(0.012+float(stage)*0.001),1.0)
		var inset = 5.0+4.0*sin(clock*0.8+i)
		var q = field.position+Vector2(field.size.x*u,inset)
		match side:
			1: q = field.position+Vector2(field.size.x-inset,field.size.y*u)
			2: q = field.position+Vector2(field.size.x*u,field.size.y-inset)
			3: q = field.position+Vector2(inset,field.size.y*u)
		var alpha = 0.3+0.2*sin(clock*2.0+i)
		if stage in [5,7]:
			_pixel(g,q,_alpha(color,alpha),3)
			_pixel(g,q+Vector2(0,-3),_alpha(Color("#f4cf90"),alpha*0.7),2)
		elif stage in [6,8,9,10]:
			_cross(g,q,_alpha(color,alpha),2)
		else:
			_pixel(g,q,_alpha(color,alpha),2)

static func status_badge(g,key: String,p: Vector2,clock: float):
	match key:
		"burn":
			_pixel(g,p+Vector2(0,-2),Color("#e88a4e"),5)
			_pixel(g,p+Vector2(0,-4),Color("#ffe09a"),2)
		"poison":
			_pixel(g,p,Color("#79bd75"),5)
			_pixel(g,p+Vector2(0,-3),Color("#d6ed9c"),2)
		"bleed":
			_pixel(g,p,Color("#d36a76"),4)
			_pixel(g,p+Vector2(0,-3),Color("#d36a76"),2)
		"doom":
			g.draw_arc(p,4,0,TAU,8,Color("#c18bdb"),2)
			_pixel(g,p,Color("#e7afe9"),2)
		"stun":
			_cross(g,p+Vector2(0,sin(clock*8.0)),Color("#efcf85"),3)
		"shield":
			g.draw_rect(Rect2(p-Vector2(4,4),Vector2(8,8)),Color("#a8d7f0"),false,2)
		"heal":
			_cross(g,p,Color("#a5e8a7"),3)
		"blessing":
			_cross(g,p,Color("#e8cb80"),3)
		"weak":
			g.draw_line(p-Vector2(3,-2),p+Vector2(0,2),Color("#b4b1bf"),2)
			g.draw_line(p+Vector2(0,2),p+Vector2(3,-2),Color("#b4b1bf"),2)
		"root":
			g.draw_line(p-Vector2(3,3),p+Vector2(3,3),Color("#90c17b"),2)
			g.draw_line(p+Vector2(3,-3),p+Vector2(-3,3),Color("#90c17b"),2)
		"mark":
			g.draw_arc(p,4,0,TAU,8,Color("#edc36e"),1)
			_cross(g,p,Color("#edc36e"),2)
		_:
			_pixel(g,p,Color("#b4c1cd"),4)

static func impact(g,p: Vector2,life: float,color: Color,critical: bool=false):
	var c = _alpha(color,life)
	var radius = (8.0 if critical else 5.0)+(1.0-life)*(13.0 if critical else 8.0)
	_spark_ring(g,p,radius,c,life,8 if critical else 4)
	_cross(g,p,_alpha(Color.WHITE,life),4 if critical else 2)

static func cone(g,p: Vector2,direction: Vector2,radius: float,angle: float,clock: float):
	var a = direction.angle()
	var half = deg_to_rad(angle)*0.5
	var pts = PackedVector2Array([p])
	for i in range(17):
		pts.append(p+Vector2.from_angle(lerpf(a-half,a+half,float(i)/16.0))*radius)
	g.draw_colored_polygon(pts,Color(0.95,0.43,0.32,0.15))
	g.draw_line(p,pts[1],Color("#e78b9c"),2)
	g.draw_line(p,pts[pts.size()-1],Color("#e78b9c"),2)
	g.draw_arc(p,radius,a-half,a+half,16,Color("#e78b9c"),2)
