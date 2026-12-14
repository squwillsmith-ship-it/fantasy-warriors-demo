extends SceneTree
# Asset coverage test. No physical render or device performance claim.
var failures: Array[String] = []
func check(ok: bool, message: String):
	if not ok:
		failures.append(message)
		push_error(message)

func _initialize():
	var art = preload("res://scripts/native_art.gd").new()
	art.load_art()
	check(art.HERO_ATLAS.get_size()==Vector2(240,2160),"hero atlas dimensions")
	check(art.CREATURE_ATLAS.get_size()==Vector2(160,1968),"creature atlas dimensions")
	check(art.TERRAIN_ATLAS.get_size()==Vector2(156,1040),"terrain atlas dimensions")
	check(art.hero_frames.size()==45,"hero skin row count")
	check(art.creature_frames.size()==41,"creature row count")
	check(art.terrain_frames.size()==10,"terrain count")
	check(art.HERO_ACTION_ATLAS.get_size()==Vector2(240,2160),"hero action atlas dimensions")
	check(art.CREATURE_ACTION_ATLAS.get_size()==Vector2(160,1968),"creature action atlas dimensions")
	check(art.INTERFACE_ATLAS.get_size()==Vector2(256,160),"interface atlas dimensions")
	check(art.icons.size()==40,"interface icon count")
	for id in art.IDS:
		for rarity in range(3):
			for frame in range(12):
				var t = art.sprite(id,frame,rarity)
				check(t is AtlasTexture and t.get_size()==Vector2(40,48),"hero frame "+id)
		check(art.portrait(id)!=null,"portrait "+id)
	for id in art.SPECIAL:
		for frame in range(8):
			var t = art.sprite(id,frame)
			check(t is AtlasTexture and t.get_size()==Vector2(40,48),"special frame "+id)
	var hero_image: Image = art.HERO_ATLAS.get_image()
	var creature_image: Image = art.CREATURE_ATLAS.get_image()
	for row in range(45):
		for frame in range(6):
			check(hero_image.get_region(Rect2i(frame*40,row*48,40,48)).get_used_rect().has_area(),"nonempty hero cell")
	for row in range(41):
		for frame in range(4):
			check(creature_image.get_region(Rect2i(frame*40,row*48,40,48)).get_used_rect().has_area(),"nonempty creature cell")
	var hero_actions: Image = art.HERO_ACTION_ATLAS.get_image()
	var creature_actions: Image = art.CREATURE_ACTION_ATLAS.get_image()
	var ui_image: Image = art.INTERFACE_ATLAS.get_image()
	for row in range(45):
		for frame in range(6):
			check(hero_actions.get_region(Rect2i(frame*40,row*48,40,48)).get_used_rect().has_area(),"nonempty hero action cell")
	for row in range(41):
		for frame in range(4):
			check(creature_actions.get_region(Rect2i(frame*40,row*48,40,48)).get_used_rect().has_area(),"nonempty creature action cell")
	for i in range(art.UI_IDS.size()):
		check(art.icon(art.UI_IDS[i]) is AtlasTexture,"UI icon "+str(art.UI_IDS[i]))
		check(ui_image.get_region(Rect2i((i%8)*32,floori(i/8.0)*32,32,32)).get_used_rect().has_area(),"nonempty UI icon")
	check(art.BOSS_ATLAS.get_size()==Vector2(512,832),"boss atlas dimensions")
	check(art.PORTRAIT_ATLAS.get_size()==Vector2(320,240),"portrait atlas dimensions")
	check(art.boss_frames.size()==13,"boss row count")
	var boss_image: Image = art.BOSS_ATLAS.get_image()
	var portrait_image: Image = art.PORTRAIT_ATLAS.get_image()
	for row in range(13):
		for frame in range(8):
			check(boss_image.get_region(Rect2i(frame*64,row*64,64,64)).get_used_rect().has_area(),"nonempty boss cell")
			check(art.boss_frames[row][frame].get_size()==Vector2(64,64),"boss frame size")
	for i in range(15):
		check(art.portrait(art.IDS[i]).get_size()==Vector2(64,80),"portrait frame size")
		check(portrait_image.get_region(Rect2i((i%5)*64,floori(i/5.0)*80,64,80)).get_used_rect().has_area(),"nonempty portrait")
	check(art.VARIANT_ATLAS.get_size()==Vector2(320,768),"variant atlas dimensions")
	check(art.MENU_ATLAS.get_size()==Vector2(390,780),"menu atlas dimensions")
	check(art.TOWER_ATLAS.get_size()==Vector2(144,256),"tower atlas dimensions")
	check(art.UPGRADE_ATLAS.get_size()==Vector2(640,704),"upgrade atlas dimensions")
	check(art.variant_frames.size()==16 and art.tower_frames.size()==4,"variant and tower rows")
	check(art.upgrade_icons.size()==435,"upgrade icon coverage")
	var variant_image: Image = art.VARIANT_ATLAS.get_image()
	var tower_image: Image = art.TOWER_ATLAS.get_image()
	var upgrade_image: Image = art.UPGRADE_ATLAS.get_image()
	for row in range(16):
		for frame in range(8):
			check(variant_image.get_region(Rect2i(frame*40,row*48,40,48)).get_used_rect().has_area(),"variant frame")
	for row in range(4):
		for frame in range(3):
			check(tower_image.get_region(Rect2i(frame*48,row*64,48,64)).get_used_rect().has_area(),"tower frame")
	for i in range(435):
		check(upgrade_image.get_region(Rect2i((i%20)*32,floori(i/20.0)*32,32,32)).get_used_rect().has_area(),"upgrade frame")
	var design = JSON.parse_string(FileAccess.get_file_as_string("res://data/design-v1.21.json"))
	for node in design.skills.ordinary+design.skills.legacy:
		check(art.upgrade_icons.has(node.id),"upgrade id "+str(node.id))
	if failures.is_empty():
		print("Visual asset coverage passed: 540 hero cells, 328 creature cells, 104 dedicated boss cells, 15 portraits, 40 icons, 10 terrains, 128 variant frames, 12 tower frames, 435 upgrade tiles, 3 menu backgrounds")
		quit(0)
	else:
		quit(1)
