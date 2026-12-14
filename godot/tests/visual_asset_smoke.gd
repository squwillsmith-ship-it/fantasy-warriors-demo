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
	for id in art.IDS:
		for rarity in range(3):
			for frame in range(6):
				var t = art.sprite(id,frame,rarity)
				check(t is AtlasTexture and t.get_size()==Vector2(40,48),"hero frame "+id)
		check(art.portrait(id)!=null,"portrait "+id)
	for id in art.SPECIAL:
		for frame in range(4):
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
	if failures.is_empty():
		print("Visual asset coverage passed: 270 hero cells, 164 creature cells, 10 terrains")
		quit(0)
	else:
		quit(1)
