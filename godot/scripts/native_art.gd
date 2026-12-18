extends RefCounted
# Presentation-only pixel assets. Atlas cells are integer-aligned and cached.
const ActorFields = preload("res://core/entities/actor_state.gd")
const UPGRADE_ATLAS = preload("res://art/upgrade_atlas.svg")
const VARIANT_ATLAS = preload("res://art/variant_atlas.svg")
const MENU_ATLAS = preload("res://art/menu_atlas.svg")
const TOWER_ATLAS = preload("res://art/tower_atlas.svg")
const HERO_ATLAS = preload("res://art/hero_atlas.svg")
const CREATURE_ATLAS = preload("res://art/creature_atlas.svg")
const TERRAIN_ATLAS = preload("res://art/terrain_atlas.svg")
const HERO_ACTION_ATLAS = preload("res://art/hero_action_atlas.svg")
const CREATURE_ACTION_ATLAS = preload("res://art/creature_action_atlas.svg")
const BOSS_ATLAS = preload("res://art/boss_atlas.svg")
const PORTRAIT_ATLAS = preload("res://art/portrait_atlas.svg")
const INTERFACE_ATLAS = preload("res://art/interface_atlas.svg")
const UI_IDS = ["recruit","outlaw","devotion","occult","mythic","golden","mixed","box","coin","renown","shard","lightning","healing","frost","ember","tower","quest","upgrade","hero","prestige","settings","victory","defeat","lock","heart","capture","rescue","reroll","shop","map","skin","shiny","mercenary","phoenix","cursed","royal_guard","blood_moon","lucky_dice","royal_loot","shard_pouch"]
const BLACK_ICONS = {"Golden Pack":"golden","Mercenary Company":"mercenary","Phoenix Feather":"phoenix","Cursed Idol":"cursed","Royal Guard":"royal_guard","Blood Moon":"blood_moon","Lucky Dice":"lucky_dice","Royal Loot Box":"royal_loot","Shard Pouch":"shard_pouch"}
const IDS = ["knight","archer","mage","hunter","barbarian","rogue","paladin","nun","priest","shaman","druid","warlock","beastmaster","necromancer","dragonkin"]
const SPECIAL = {"hound":33,"undead":34,"young_dragon":35,"bear":36,"werewolf":37,"demon":38,"totem":39,"egg":40}
const VARIANTS = {"alpha_hound":10,"death_knight":11,"wolf_form":12,"demon_form":13,"dragon_form":14,"primal_hound":15}
const CELL = Vector2i(40,48)
var textures: Dictionary = {}
var browser_textures: Dictionary = {}
var browser_art: bool = true
const STAGE_TINTS = ["#00000000","#421c5d38","#866f2933","#56352955","#7b203d55","#8b321b65","#323c5655","#53365566","#1d215c77","#19132d88"]

func load_browser_art():
	browser_textures.clear()
	var source = JSON.parse_string(FileAccess.get_file_as_string("res://data/interim_art.json"))
	if source is Dictionary:
		for key in source:
			var buffer = Marshalls.base64_to_raw(str(source[key]).get_slice(",",1))
			var img = Image.new()
			if img.load_webp_from_buffer(buffer)==OK:
				browser_textures[key] = ImageTexture.create_from_image(img)

func menu_texture(key: String) -> Texture2D:
	return browser_textures.get(key,textures.get(key)) if browser_art else textures.get(key)

func inspection_texture(id: String) -> Texture2D:
	return browser_textures.get("portrait_"+id,portrait(id)) if browser_art else portrait(id)

func deal_texture() -> Texture2D:
	return browser_textures.get("pack",icon("box")) if browser_art else icon("box")
var hero_frames: Array = []
var creature_frames: Array = []
var terrain_frames: Array = []
var boss_frames: Array = []
var icons: Dictionary = {}
var upgrade_icons: Dictionary = {}
var variant_frames: Array = []
var tower_frames: Array = []

func _cell(atlas: Texture2D, x: int, y: int, size: Vector2i) -> AtlasTexture:
	var texture = AtlasTexture.new()
	texture.atlas = atlas
	texture.region = Rect2(Vector2(x*size.x,y*size.y),Vector2(size))
	texture.filter_clip = true
	return texture

func load_art():
	# Restore the original browser assets alongside the newer editable sprite atlases.
	load_browser_art()
	textures.clear()
	textures["title"] = _cell(MENU_ATLAS,0,0,Vector2i(390,260))
	var map = AtlasTexture.new()
	map.atlas = MENU_ATLAS
	map.region = Rect2(0,260,390,190)
	map.filter_clip = true
	textures["map"] = map
	textures["merchant"] = _cell(MENU_ATLAS,0,2,Vector2i(390,260))
	variant_frames.clear()
	tower_frames.clear()
	for i in range(16):
		var frames: Array = []
		for f in range(8):
			frames.append(_cell(VARIANT_ATLAS,f,i,CELL))
		variant_frames.append(frames)
	for i in range(4):
		var frames: Array = []
		for f in range(3):
			frames.append(_cell(TOWER_ATLAS,f,i,Vector2i(48,64)))
		tower_frames.append(frames)
	textures["tower"] = tower_frames[0][0]
	hero_frames.clear()
	creature_frames.clear()
	terrain_frames.clear()
	boss_frames.clear()
	icons.clear()
	upgrade_icons.clear()
	var index = JSON.parse_string(FileAccess.get_file_as_string("res://art/upgrade_index.json"))
	if index is Dictionary:
		for id in index:
			var i = int(index[id])
			upgrade_icons[id] = _cell(UPGRADE_ATLAS,i%20,floori(i/20.0),Vector2i(32,32))
	for i in range(UI_IDS.size()):
		icons[UI_IDS[i]] = _cell(INTERFACE_ATLAS,i%8,floori(i/8.0),Vector2i(32,32))
	for i in range(45):
		var frames: Array = []
		for f in range(6):
			frames.append(_cell(HERO_ATLAS,f,i,CELL))
		for f in range(6):
			frames.append(_cell(HERO_ACTION_ATLAS,f,i,CELL))
		hero_frames.append(frames)
	for i in range(41):
		var frames: Array = []
		for f in range(4):
			frames.append(_cell(CREATURE_ATLAS,f,i,CELL))
		for f in range(4):
			frames.append(_cell(CREATURE_ACTION_ATLAS,f,i,CELL))
		creature_frames.append(frames)
	for i in range(13):
		var frames: Array = []
		for f in range(8):
			frames.append(_cell(BOSS_ATLAS,f,i,Vector2i(64,64)))
		boss_frames.append(frames)
	for i in range(10):
		terrain_frames.append(_cell(TERRAIN_ATLAS,0,i,Vector2i(156,104)))
	textures["field"] = terrain_frames[0]
	textures["pack"] = icons["recruit"]
	for i in range(IDS.size()):
		textures[IDS[i]] = hero_frames[i*3][0]
		var key = "portrait_"+IDS[i]
		textures[key] = _cell(PORTRAIT_ATLAS,i%5,floori(i/5.0),Vector2i(64,80))

func icon(id: String) -> Texture2D:
	return icons.get(id,icons.get("upgrade"))

func upgrade_art(id: String) -> Texture2D:
	return upgrade_icons.get(id,icon("upgrade"))

func offer_art(o: Dictionary) -> Texture2D:
	var kind = str(o.get("type","standard"))
	if kind in ["individual","double","triple"]:
		return sprite(str(o.get("hero","knight")))
	if kind in ["box","golden","mixed"]:
		return icon(kind)
	return icon(UI_IDS[clampi(int(o.get("pack",0)),0,4)])

func black_art(product: String) -> Texture2D:
	return icon(str(BLACK_ICONS.get(product,"shop")))

func stage_icon(stage: int) -> Texture2D:
	return creature_frames[clampi(stage-1,0,9)*3][0]

func skin_rank(skin: String) -> int:
	if skin.to_lower().contains("legendary"):
		return 2
	if skin.to_lower().contains("epic"):
		return 1
	return 0

func sprite(id: String, frame: int = 0, rarity: int = 0) -> Texture2D:
	var i = IDS.find(id)
	if i >= 0 and not hero_frames.is_empty():
		return hero_frames[i*3+clampi(rarity,0,2)][clampi(frame,0,11)]
	if VARIANTS.has(id) and not variant_frames.is_empty():
		return variant_frames[int(VARIANTS[id])][clampi(frame,0,7)]
	if SPECIAL.has(id) and not creature_frames.is_empty():
		return creature_frames[int(SPECIAL[id])][clampi(frame,0,7)]
	return textures.get(id,textures.get("knight"))

func is_creature(id: String) -> bool:
	return id in SPECIAL or id in VARIANTS

func portrait(id: String) -> Texture2D:
	return textures.get("portrait_"+id,sprite(id))

func draw_actor(g,id: String,p: Vector2,scale: float=1.0,tint: Color=Color.WHITE,frame: int=0,rarity: int=0,facing: int=1):
	var texture = sprite(id,frame,rarity)
	if browser_art and browser_textures.has(id):
		texture = browser_textures[id]
		if rarity>0:
			tint = tint.lerp(Color("#c5a0fa") if rarity==1 else Color("#f4d478"),0.23)
		var size = Vector2(18.0,24.0)*(g.SCALE/25.0)*scale
		var bob = 1.0 if frame in [2,4,5] else 0.0
		var rect = Rect2(p-size/2.0-Vector2(0,bob),size)
		if facing<0:
			rect.position.x += size.x
			rect.size.x = -size.x
		g.draw_texture_rect(texture,rect,false,tint)
		return
	if texture == null:
		return
	var size = Vector2(25,30)*scale*(g.SCALE/26.0)
	var rect = Rect2(p-Vector2(size.x/2,size.y*0.66),size)
	if facing < 0:
		rect.position.x += size.x
		rect.size.x = -size.x
	g.draw_texture_rect(texture,rect,false,tint)

func draw_terrain(g):
	var field = g.FIELD
	if browser_art and browser_textures.has("field"):
		g.draw_texture_rect(browser_textures["field"],field,false)
		g.draw_rect(field,Color(STAGE_TINTS[clampi(g.stage-1,0,9)]))
	elif not terrain_frames.is_empty():
		g.draw_texture_rect(terrain_frames[clampi(g.stage-1,0,9)],field,false)
	else:
		g.draw_rect(field,Color("#263b34"))
	g.draw_rect(field,Color("#a89973"),false,2)

func draw_tower(g):
	var field = g.FIELD
	if browser_art and browser_textures.has("tower"):
		var size = Vector2(1.8,2.1)*g.SCALE
		g.draw_texture_rect(browser_textures["tower"],Rect2(field.get_center()-size/2.0,size),false)
		if g.world.tower_hp<35.0:
			g.draw_arc(field.get_center(),26.0,0,TAU,32,Color("#ff716c99"),2.0)
	elif not tower_frames.is_empty():
		var ratio: float = clampf(float(g.world.tower_hp)/maxf(1.0,float(g.world._tower_max())),0.0,1.0)
		var damage_row: int = mini(3,int((1.0-ratio)*4.0))
		g.draw_texture_rect(tower_frames[damage_row][int(g.elapsed*4.0)%3],Rect2(field.get_center()-Vector2(28,34),Vector2(56,64)),false)
	else:
		g.draw_circle(field.get_center(),24,Color("#cab480"))

func draw_background(g):
	# Compatibility helper for isolated render tools.
	draw_terrain(g)
	draw_tower(g)

func enemy_row(e) -> int:
	if e.faction:
		return 51+clampi(e.faction_index,0,2)
	if e.boss:
		return 41+clampi(e.stage-1,0,9)
	if str(e.kind).contains("skeleton"):
		return int(SPECIAL.undead)
	if e.kind=="decoy":
		return 1
	if e.kind=="king-split":
		return 0
	if e.mutated:
		return 54+clampi(e.stage-1,0,9)
	return clampi(e.stage-1,0,9)*3+(2 if e.boss else (1 if e.elite else 0))

func draw_creature(g,row: int,p: Vector2,size: float,frame: int=0,facing: int=1,tint: Color=Color.WHITE):
	var is_boss = row>=41 and row<54
	var texture: Texture2D = variant_frames[clampi(row-54,0,9)][clampi(frame,0,7)] if row>=54 else (boss_frames[clampi(row-41,0,12)][clampi(frame,0,7)] if is_boss else creature_frames[clampi(row,0,40)][clampi(frame,0,7)])
	var dimensions = Vector2(size,size if is_boss else size*1.2)
	var rect = Rect2(p-Vector2(dimensions.x/2,dimensions.y*0.65),dimensions)
	if facing < 0:
		rect.position.x += dimensions.x
		rect.size.x = -dimensions.x
	g.draw_texture_rect(texture,rect,false,tint)

func draw_enemy(g,e,p: Vector2,frame: int=0,facing: int=1,tint: Color=Color.WHITE):
	var size = 40.0 if e.boss else (28.0 if e.elite else 21.0)
	if browser_art and e.stage==1 and not e.boss and not e.elite and not e.mutated and not e.faction and browser_textures.has("slime"):
		var body_size = Vector2(0.37*2.15,0.37*1.85)*g.SCALE
		g.draw_texture_rect(browser_textures["slime"],Rect2(p-body_size/2.0-Vector2(0,1.0 if frame==2 else 0.0),body_size),false,tint)
		return
	draw_creature(g,enemy_row(e),p,size,frame,facing,tint)
	if e.mutated:
		g.draw_arc(p,size*.56,0,TAU,24,Color("#d58bde"),2)
	if not e.bounty_marks.is_empty() and g.design_rules.marked(g,e):
		g.draw_arc(p,size*.65,0,TAU,24,Color("#f8d271"),2)
