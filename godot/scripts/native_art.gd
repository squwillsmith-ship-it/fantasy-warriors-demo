extends RefCounted
const ActorFields = preload("res://core/entities/actor_state.gd")
# Original browser interim art. Runtime WebP decoding avoids binary asset duplication.
var textures: Dictionary = {}
const COLORS = ["#9ab0c9","#62885a","#a45e72","#6a8062","#a67049","#74638a","#c9aa61","#c6bdc3","#d7b8df","#5a9c93","#78965d","#835b9d","#ac825c","#6d80ac","#bf744d"]
const HAIR = ["#9c4e32","#c5a260","#3b263c","#442b25","#c07841","#252230","#674025","#342b30","#d3b07b","#2d3438","#b36b36","#252130","#75452d","#c7c0b8","#982e40"]
const IDS = ["knight","archer","mage","hunter","barbarian","rogue","paladin","nun","priest","shaman","druid","warlock","beastmaster","necromancer","dragonkin"]
func load_art():
	var raw = JSON.parse_string(FileAccess.get_file_as_string("res://data/interim_art.json"))
	if not raw is Dictionary:
		return
	for key in raw:
		var encoded = str(raw[key]).get_slice(",",1)
		var img = Image.new()
		if img.load_webp_from_buffer(Marshalls.base64_to_raw(encoded)) == OK:
			textures[key] = ImageTexture.create_from_image(img)
func sprite(id: String) -> Texture2D:
	if textures.has(id):
		return textures[id]
	var i = IDS.find(id)
	if i<0:
		i=0
	var img = Image.create(36,48,false,Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	var c = Color(COLORS[i])
	var dark = Color("#171923")
	var shade = c.darkened(0.35)
	var skin = Color("#d9ad8b")
	var hair = Color(HAIR[i])
	img.fill_rect(Rect2i(8,22,20,20),dark)
	img.fill_rect(Rect2i(10,24,16,15),shade)
	img.fill_rect(Rect2i(12,18,12,17),c)
	img.fill_rect(Rect2i(13,19,10,3),c.lightened(0.3))
	img.fill_rect(Rect2i(11,5,14,15),dark)
	img.fill_rect(Rect2i(12,6,12,6),hair)
	img.fill_rect(Rect2i(14,11,8,7),skin)
	img.fill_rect(Rect2i(10,9,4,10),hair)
	img.fill_rect(Rect2i(23,9,3,10),hair)
	img.fill_rect(Rect2i(15,13,2,2),dark)
	img.fill_rect(Rect2i(20,13,2,2),dark)
	img.fill_rect(Rect2i(8,20,5,12),c)
	img.fill_rect(Rect2i(24,20,5,12),shade)
	img.fill_rect(Rect2i(11,34,5,11),dark)
	img.fill_rect(Rect2i(20,34,5,11),dark)
	img.fill_rect(Rect2i(10,43,8,3),shade)
	img.fill_rect(Rect2i(19,43,8,3),shade)
	img.fill_rect(Rect2i(13,29,11,3),Color("#61483a"))
	img.fill_rect(Rect2i(17,29,3,3),Color("#cba466"))
	if i in [3,4,5,6,12,14]:
		img.fill_rect(Rect2i(30,9,2,29),Color("#9c8060"))
		img.fill_rect(Rect2i(27,8,7,5),Color("#c1cbd2"))
	else:
		img.fill_rect(Rect2i(30,7,2,32),Color("#795739"))
		img.fill_rect(Rect2i(27,4,8,7),c.lightened(0.4))
	if i in [7,8,9,10,11,13]:
		img.fill_rect(Rect2i(9,4,18,4),shade)
		img.fill_rect(Rect2i(9,8,4,12),c)
		img.fill_rect(Rect2i(24,8,4,12),c)
		img.fill_rect(Rect2i(9,35,18,7),c)
	if i==14:
		img.fill_rect(Rect2i(11,2,3,7),Color("#cba466"))
		img.fill_rect(Rect2i(23,2,3,7),Color("#cba466"))
	textures[id] = ImageTexture.create_from_image(img)
	return textures[id]
func portrait(id: String) -> Texture2D:
	return textures.get("portrait_"+id,sprite(id))
func draw_actor(g,id: String,p: Vector2,scale: float=1.0,tint: Color=Color.WHITE):
	var texture = sprite(id)
	var size = Vector2(30,40)*scale
	g.draw_texture_rect(texture,Rect2(p-Vector2(size.x/2,size.y*0.78),size),false,tint)
func draw_background(g):
	var field = g.FIELD
	if textures.has("field"):
		g.draw_texture_rect(textures.field,field,false)
	else:
		g.draw_rect(field,Color("#263b34"))
	var overlays = ["#00000000","#421c5d38","#866f2933","#56352955","#7b203d55","#8b321b65","#323c5655","#53365566","#1d215c77","#19132d88"]
	g.draw_rect(field,Color(overlays[clampi(g.stage-1,0,9)]))
	g.draw_rect(field,Color("#a89973"),false,2)
	if textures.has("tower"):
		g.draw_texture_rect(textures.tower,Rect2(field.get_center()-Vector2(36,53),Vector2(72,88)),false)
	else:
		g.draw_circle(field.get_center(),24,Color("#cab480"))
func draw_enemy(g,e,p: Vector2):
	var size = 44.0 if e.boss else (32.0 if ActorFields.read_field(e,"elite",false) else 24.0)
	if textures.has("slime") and int(ActorFields.read_field(e,"stage",0))==1:
		g.draw_texture_rect(textures.slime,Rect2(p-Vector2(size/2,size*0.65),Vector2(size,size)),false,Color("#f8b8b8") if ActorFields.read_field(e,"mutated",false) else Color.WHITE)
	else:
		# Distinct family silhouettes using pixel-block drawing, not final enemy art.
		var palette = ["#92b66c","#a574bb","#8caa60","#c3ad79","#bd7869","#df8b57","#a9b6ce","#b3a995","#b6779b","#9072c2"]
		var col = Color(palette[clampi(int(ActorFields.read_field(e,"stage",1))-1,0,9)])
		var q = p-Vector2(size/2,size*0.65)
		g.draw_rect(Rect2(q+Vector2(size*.2,0),Vector2(size*.6,size*.75)),Color("#151924"))
		g.draw_rect(Rect2(q+Vector2(0,size*.35),Vector2(size,size*.45)),Color("#151924"))
		g.draw_rect(Rect2(q+Vector2(size*.15,size*.27),Vector2(size*.7,size*.5)),col)
		g.draw_rect(Rect2(q+Vector2(size*.26,size*.1),Vector2(size*.48,size*.36)),col.lightened(.18))
		for x in [.32,.58]:
			g.draw_rect(Rect2(q+Vector2(size*x,size*.24),Vector2(size*.12,size*.12)),Color("#231d29"))
	if ActorFields.read_field(e,"mutated",false):
		g.draw_arc(p,size*.56,0,TAU,24,Color("#d58bde"),2)
	if not ActorFields.read_field(e,"bounty_marks",[]).is_empty() and g.design_rules.marked(g,e):
		g.draw_arc(p,size*.65,0,TAU,24,Color("#f8d271"),2)
