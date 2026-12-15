extends SceneTree
# Actual GL compatibility renderer, using isolated fixtures (no campaign save).
var game
var failures: Array[String] = []
const OUT = "res://../visual-review"
func _initialize():
	call_deferred("_run")

func check(ok: bool, message: String):
	if not ok:
		failures.append(message)
		push_error(message)

func snapshot(name: String):
	game.get_node("Battlefield").refresh_frame()
	await process_frame
	await RenderingServer.frame_post_draw
	var img = root.get_texture().get_image()
	check(img!=null and not img.is_empty(),"rendered frame "+name)
	if img!=null and not img.is_empty():
		check(img.save_png(OUT+"/"+name+".png")==OK,"write capture "+name)
		print("RENDER_CAPTURE "+name+" "+str(img.get_size()))

func _run():
	root.size = Vector2i(1152,768)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	game = load("res://main.tscn").instantiate()
	game.world.verification_mode = true
	root.add_child(game)
	game.set_physics_process(false)
	var ui = game.native_ui
	var w = game.world
	await snapshot("01-home")
	for page in ["Campaign","Merchant","Skill tree","Collection","Developer"]:
		ui.show_page(page)
		await snapshot("page-"+page.to_lower().replace(" ","-"))
	ui.show_page("Skill tree")
	ui.tree_change(1)
	await snapshot("tree-hero")
	ui.tree_change(3)
	await snapshot("tree-legacy")
	ui.show_page("Home")
	ui.show_settings()
	await snapshot("settings")
	ui.settings_dialog.hide()
	ui.show_page("Developer")
	game._toggle_test(true)
	w.test_spell_nodes = w.progression.nodes.keys()
	for i in range(15):
		game.hero_picker.select(i)
		game._queue_test()
	w._start_or_continue()
	check(w.heroes.size()==15,"all hero render fixture")
	var initial_heroes = w.heroes.duplicate()
	for i in range(initial_heroes.size()):
		var h = initial_heroes[i]
		h.p = Vector2(-7.0+float(i%5)*3.2,-4.8+floori(i/5.0)*3.0)
		h.base.skin = str(h.base.id)+(["",":epic",":legendary"][i%3])
		h.hp = maxf(1.0,float(h.base.hp)*(0.2+0.4*float(i%3)))
	for stage in range(1,11):
		w.stage = stage
		w.enemies.clear()
		w.elapsed = float(stage)*2.0
		for i in range(8):
			var e = w._spawn(false,"mutated" if i%3==0 else ("elite" if i%3==1 else "basic"))
			e.p = Vector2(-10.0+float(i%4)*6.0,3.8+floori(i/4.0)*3.0)
			e.hp = float(e.max_hp)*0.7
		var boss = w._spawn(true)
		boss.p = Vector2(10.0,-3.0)
		w.tower_hp = w._tower_max()*(1.0-float(stage-1)*0.085)
		for h in initial_heroes:
			h.capture = {}
			h.hp = maxf(1.0,float(h.base.hp)*0.7)
		var captured = initial_heroes[0]
		captured.hp = 0.0
		# Use an actual basic minion as captor.
		w.actions.down(w,captured,w.enemies[2])
		w.enemies[2].p = captured.p+Vector2(1.5,0.0)
		w.visual_event.emit("lightning",Vector2(6,-2),{"radius":1.25})
		ui.refresh_battle_hud()
		await snapshot("battle-%02d"%stage)
		check(ui.portrait_rows.has(captured.uid),"captured portrait stage "+str(stage))
		check(ui.portrait_rows[captured.uid].rescue.visible,"rescue control stage "+str(stage))
		w.actions.release(w,captured)
		captured.capture = {}
		captured.hp = 1.0
	w._abandon()
	w._start_or_continue()
	# Exercise menu feedback without performing an actual reward transaction.
	w.verification_mode = false
	ui._menu_visual_event("skin_box",Vector2.ZERO,{"skin":"knight:legendary","duplicate":false})
	await create_timer(0.7).timeout
	await snapshot("loot-reveal")
	ui._menu_visual_event("prestige",Vector2.ZERO,{"prestige":4})
	await create_timer(0.3).timeout
	await snapshot("prestige")
	w.verification_mode = true
	game.queue_free()
	await process_frame
	if failures.is_empty():
		print("Rendered visual review passed")
		quit(0)
	else:
		print("Rendered review failures: ",failures)
		quit(1)
