extends SceneTree
## Headless unit tests for the render-independent systems.
## Run: godot --headless --path citysim -s res://tests/run_tests.gd
## Exits with the number of failed checks (0 = all passed).

var _failures: int = 0
var _checks: int = 0


func _initialize() -> void:
	_test_data_files()
	_test_clock_ticks()
	_test_clock_speeds_and_pause()
	_test_clock_month_rollover()
	_test_clock_backlog_cap()
	_test_gesture_tap_and_long_press()
	_test_gesture_pan_and_fling()
	_test_gesture_pinch_rotate()
	_test_gesture_tilt()
	_test_map_grid()
	_test_gesture_capture()
	_test_gesture_hold_drag()
	_test_junction_conflicts()
	_test_update_rules()
	_test_road_types()
	_test_road_straight()
	_test_road_crossing()
	_test_road_t_junction_and_snap()
	_test_road_rejections()
	_test_road_curve_and_remove()
	_test_road_mesh()
	_test_zone_cells()
	_test_zone_restore_and_lots()
	_test_households()
	_test_economy_rules()
	_test_water()
	_test_service_rules()
	_test_traffic_rules()
	_test_traffic_assignment()
	_test_lane_geometry()
	_test_transit_rules()
	_test_products()
	_test_overpass()
	_test_incremental_zoning()
	_test_t_junction_sides()
	_test_dry_run_copies()
	_test_split_keeps_cells()
	_test_closest_t()
	_test_water_sdf()
	_test_progression()
	_test_weather_traffic()
	_test_highway_bridge()
	_test_resources()
	_test_city_life()
	_test_save_files()
	print("Tests: %d checks, %d failed" % [_checks, _failures])
	quit(_failures)


func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures += 1
		printerr("FAIL: " + label)


func _time_config() -> Dictionary:
	return DataLoader.load_json("res://data/time.json")


func _input_config() -> Dictionary:
	return DataLoader.load_json("res://data/input.json")


func _test_data_files() -> void:
	for f in ["game", "time", "input", "camera", "map", "environment", "graphics", "reference_scene", "roads", "economy", "zones", "services", "vegetation", "catalog", "traffic", "transit", "districts", "progression", "weather", "audio", "life"]:
		_check(not DataLoader.load_json("res://data/%s.json" % f).is_empty(), "data file %s loads" % f)
	var db := DataLoader.load_files(PackedStringArray(["graphics"]))
	var order: Array = DataLoader.lookup(db, "graphics/preset_order")
	for preset: String in order:
		_check(DataLoader.has_path(db, "graphics/presets/" + preset + "/render_scale"), "preset %s complete" % preset)
		_check(DataLoader.has_path(db, "graphics/presets/" + preset + "/pedestrian_cap"), "preset %s has pedestrian_cap" % preset)
	_check("ultra" in order, "ultra preset in preset_order")
	_check(is_equal_approx(float(DataLoader.lookup(db, "graphics/presets/ultra/render_scale")), 1.0), "ultra preset uses full render_scale")
	_check(int(DataLoader.lookup(db, "graphics/presets/ultra/shadow_splits")) == 4, "ultra preset uses 4 shadow splits")
	_check(str(DataLoader.lookup(db, "graphics/desktop_default_preset")) == "ultra", "desktop defaults to ultra preset")
	_check(str(DataLoader.lookup(db, "graphics/default_preset")) == "medium", "mobile defaults to medium preset")
	for tex: String in ["flatroof_detail.png", "flatroof_normal.png", "facade_services.png"]:
		var tp := "res://assets/textures/" + tex
		_check(FileAccess.file_exists(tp), "texture %s exists" % tex)
		var imp := FileAccess.get_file_as_string(tp + ".import")
		_check(imp.contains("compress/mode=2") and imp.contains("mipmaps/generate=true"), "texture %s VRAM compressed with mipmaps" % tex)
	_check(DataLoader.to_color("#ff0000").is_equal_approx(Color.RED), "hex colour parse")


func _test_clock_ticks() -> void:
	var cfg := _time_config()
	var clock := SimClock.new(cfg)
	clock.set_speed_index(1)
	var ticks := 0
	for i in 100:
		ticks += clock.pending_ticks(0.1)
	# 10 real seconds at 1x and 10 Hz -> 100 ticks.
	_check(ticks == int(cfg["tick_rate_hz"]) * 10, "1x yields tick_rate ticks per second (%d)" % ticks)
	var start_minute := clock.minute_of_day
	for i in ticks:
		clock.step()
	var expected := 1440.0 * 10.0 / float(cfg["real_seconds_per_day_at_1x"])
	_check(is_equal_approx(clock.minute_of_day - start_minute, expected), "game minutes advance per day length")


func _test_clock_speeds_and_pause() -> void:
	var clock := SimClock.new(_time_config())
	clock.set_speed_index(3)
	var fast := 0
	for i in 10:
		fast += clock.pending_ticks(0.1)
	clock.set_speed_index(1)
	var normal := 0
	for i in 10:
		normal += clock.pending_ticks(0.1)
	_check(fast == normal * 3, "3x runs three times the ticks (%d vs %d)" % [fast, normal])
	clock.set_speed_index(0)
	_check(clock.is_paused(), "speed 0 is paused")
	_check(clock.pending_ticks(5.0) == 0, "paused clock yields no ticks")


func _test_clock_month_rollover() -> void:
	var cfg := _time_config()
	var clock := SimClock.new(cfg)
	var ticks_per_day := int(round(float(cfg["real_seconds_per_day_at_1x"]) * float(cfg["tick_rate_hz"])))
	var rolled := 0
	for i in ticks_per_day + 1:
		if clock.step():
			rolled += 1
	_check(rolled == 1 and clock.month_index == 1, "one game day equals one month")
	_check(clock.calendar_month() == (int(cfg["start_month"])) % 12, "calendar month advanced")
	clock.month_index = 12 - (int(cfg["start_month"]) - 1)
	_check(clock.year() == int(cfg["start_year"]) + 1 and clock.calendar_month() == 0, "year rolls over into January")


func _test_clock_backlog_cap() -> void:
	var cfg := _time_config()
	var clock := SimClock.new(cfg)
	clock.set_speed_index(3)
	_check(clock.pending_ticks(10.0) == int(cfg["max_ticks_per_frame"]), "long frame is capped")


func _test_gesture_tap_and_long_press() -> void:
	var g := GestureTracker.new(_input_config())
	var taps := []
	var holds := []
	g.tap.connect(func(p: Vector2) -> void: taps.append(p))
	g.long_press.connect(func(p: Vector2) -> void: holds.append(p))
	g.touch_pressed(0, Vector2(100, 100))
	g.update(0.05)
	g.touch_released(0, Vector2(100, 100))
	_check(taps.size() == 1 and holds.is_empty(), "short touch is a tap")
	g.touch_pressed(0, Vector2(200, 200))
	for i in 20:
		g.update(0.05)
	g.touch_released(0, Vector2(200, 200))
	_check(holds.size() == 1 and taps.size() == 1, "held touch is a long press, not a tap")


func _test_gesture_pan_and_fling() -> void:
	var g := GestureTracker.new(_input_config())
	var pans := []
	var flings := []
	g.pan.connect(func(d: Vector2) -> void: pans.append(d))
	g.pan_released.connect(func(v: Vector2) -> void: flings.append(v))
	g.touch_pressed(0, Vector2(100, 100))
	for i in 10:
		g.touch_moved(0, Vector2(100 + (i + 1) * 20, 100))
		g.update(1.0 / 60.0)
	g.touch_released(0, Vector2(300, 100))
	var total := Vector2.ZERO
	for d: Vector2 in pans:
		total += d
	_check(total.x > 150.0, "drag pans (%s)" % str(total))
	_check(flings.size() == 1 and (flings[0] as Vector2).x > 0.0, "release after drag flings")


func _test_gesture_pinch_rotate() -> void:
	var g := GestureTracker.new(_input_config())
	var factor := [1.0]
	var angle := [0.0]
	g.zoom.connect(func(f: float, _c: Vector2) -> void: factor[0] *= f)
	g.rotate.connect(func(a: float) -> void: angle[0] += a)
	g.touch_pressed(0, Vector2(400, 300))
	g.touch_pressed(1, Vector2(600, 300))
	for i in 10:
		g.touch_moved(0, Vector2(400 - (i + 1) * 10, 300))
		g.touch_moved(1, Vector2(600 + (i + 1) * 10, 300))
	_check(factor[0] < 0.8, "spreading fingers zooms in (factor %.2f)" % factor[0])
	var twist_start: float = angle[0]
	g.touch_moved(1, Vector2(700, 380))
	_check(angle[0] - twist_start > 0.1, "twisting fingers rotates")


func _test_gesture_tilt() -> void:
	var g := GestureTracker.new(_input_config())
	var panned := [Vector2.ZERO]
	var zooms := [0]
	var turns := [0]
	g.pan.connect(func(d: Vector2) -> void: panned[0] += d)
	g.zoom.connect(func(_f: float, _c: Vector2) -> void: zooms[0] += 1)
	g.rotate.connect(func(_a: float) -> void: turns[0] += 1)
	g.touch_pressed(0, Vector2(400, 400))
	g.touch_pressed(1, Vector2(600, 400))
	for i in 10:
		g.touch_moved(0, Vector2(400 + (i + 1) * 3, 400 - (i + 1) * 8))
		g.touch_moved(1, Vector2(600 + (i + 1) * 3, 400 - (i + 1) * 8))
	_check(panned[0].y < -50.0 and zooms[0] == 0 and turns[0] == 0, "two fingers moving together pan only (%s)" % str(panned[0]))


func _test_map_grid() -> void:
	_check(MapGrid.world_to_cell(Vector3(-0.1, 0, 15.9), 8.0) == Vector2i(-1, 1), "world to cell floors negatives")
	_check(MapGrid.is_inside(Vector3(1999, 0, -1999), 2000.0), "inside playable")
	_check(not MapGrid.is_inside(Vector3(2001, 0, 0), 2000.0), "outside playable")


func _test_gesture_capture() -> void:
	var g := GestureTracker.new(_input_config())
	var events := []
	var pans := [0]
	g.pointer.connect(func(phase: int, p: Vector2) -> void: events.append([phase, p]))
	g.pan.connect(func(_d: Vector2) -> void: pans[0] += 1)
	g.capture_single = true
	g.touch_pressed(0, Vector2(10, 10))
	g.touch_moved(0, Vector2(60, 10))
	g.touch_released(0, Vector2(60, 10))
	var phases := events.map(func(e: Array) -> int: return e[0])
	_check(phases == [GestureTracker.Pointer.DOWN, GestureTracker.Pointer.MOVE, GestureTracker.Pointer.UP],
		"captured single finger becomes tool pointer events (%s)" % str(phases))
	_check(pans[0] == 0, "captured single finger does not pan the camera")
	events.clear()
	g.touch_pressed(0, Vector2(10, 10))
	g.touch_pressed(1, Vector2(200, 10))
	_check(events.size() == 2 and events[1][0] == GestureTracker.Pointer.CANCEL, "second finger cancels the tool stroke")


func _test_gesture_hold_drag() -> void:
	var g := GestureTracker.new(_input_config())
	var events := []
	var pans := [0]
	g.hold_pointer.connect(func(phase: int, _p: Vector2) -> void: events.append(phase))
	g.pan.connect(func(_d: Vector2) -> void: pans[0] += 1)
	# A building under the finger: the long-press listener arms the drag.
	g.long_press.connect(func(_p: Vector2) -> void: g.hold_drag = true)
	g.touch_pressed(0, Vector2(100, 100))
	for i in 20:
		g.update(0.05)
	g.touch_moved(0, Vector2(103, 100))
	_check(events.is_empty(), "a small wobble after the hold does not start a drag")
	g.touch_moved(0, Vector2(160, 100))
	g.touch_moved(0, Vector2(220, 120))
	g.touch_released(0, Vector2(220, 120))
	_check(events == [GestureTracker.Pointer.DOWN, GestureTracker.Pointer.MOVE, GestureTracker.Pointer.MOVE, GestureTracker.Pointer.UP],
		"hold then drag gives held-pointer events (%s)" % str(events))
	_check(pans[0] == 0, "dragging a held building does not pan the camera")
	# Not armed (no building there): the same moves pan as before.
	var g2 := GestureTracker.new(_input_config())
	var pans2 := [0]
	var held2 := [0]
	g2.pan.connect(func(_d: Vector2) -> void: pans2[0] += 1)
	g2.hold_pointer.connect(func(_ph: int, _p: Vector2) -> void: held2[0] += 1)
	g2.touch_pressed(0, Vector2(100, 100))
	for i in 20:
		g2.update(0.05)
	g2.touch_moved(0, Vector2(160, 100))
	g2.touch_released(0, Vector2(160, 100))
	_check(pans2[0] > 0 and held2[0] == 0, "an unarmed hold then drag still pans")
	# A second finger cancels the drag.
	events.clear()
	g.touch_pressed(0, Vector2(100, 100))
	for i in 20:
		g.update(0.05)
	g.touch_moved(0, Vector2(160, 100))
	g.touch_pressed(1, Vector2(300, 100))
	_check(events.back() == GestureTracker.Pointer.CANCEL, "second finger cancels the building drag")


func _roads() -> Dictionary:
	return DataLoader.load_json("res://data/roads.json")


func _graph() -> RoadGraph:
	return RoadGraph.new(_roads()["graph"])


func _test_road_types() -> void:
	var types: Dictionary = _roads()["types"]
	_check(is_equal_approx(RoadTypes.total_width(types["street"]), 8.0), "street is 8 m wide")
	_check(is_equal_approx(RoadTypes.total_width(types["avenue"]), 16.0), "avenue is 16 m wide")
	_check(is_equal_approx(RoadTypes.total_width(types["boulevard"]), 24.0), "boulevard is 24 m wide")
	var lanes := RoadTypes.lanes(types["avenue"])
	var fwd := lanes.filter(func(l: Dictionary) -> bool: return l["forward"])
	_check(lanes.size() == 4 and fwd.size() == 2, "avenue has 2 lanes each way")
	_check(fwd.all(func(l: Dictionary) -> bool: return l["offset"] < 0.0), "forward lanes drive on the right")
	var one := RoadTypes.lanes(types["street_oneway"])
	_check(one.size() == 2 and one.all(func(l: Dictionary) -> bool: return l["forward"]), "one-way lanes all forward")


func _test_road_straight() -> void:
	var g := _graph()
	var plan := g.plan_road(Vector2(0, 0), Vector2(100, 0), null)
	_check(plan["ok"], "straight road plans")
	var made := g.commit_road(plan, "street")
	_check(made.size() == 1 and g.nodes.size() == 2 and g.segments.size() == 1, "straight road: 2 nodes, 1 segment")
	_check(is_equal_approx(snappedf((g.segments[made[0]] as RoadGraph.RoadSegment).length, 0.01), 100.0), "segment length is 100 m")


func _test_road_crossing() -> void:
	var g := _graph()
	g.commit_road(g.plan_road(Vector2(-50, 0), Vector2(50, 0), null), "street")
	var plan := g.plan_road(Vector2(0, -50), Vector2(0, 50), null)
	_check(plan["ok"] and (plan["hits"] as Array).size() == 1, "crossing road finds one intersection")
	g.commit_road(plan, "avenue")
	var centre := g.find_node_near(Vector2.ZERO, 0.5)
	_check(centre >= 0 and (g.nodes[centre] as RoadGraph.RoadNode).segments.size() == 4, "crossing becomes a 4-way junction")
	_check(g.segments.size() == 4 and g.nodes.size() == 5, "crossing: 5 nodes, 4 segments")


func _test_road_t_junction_and_snap() -> void:
	var g := _graph()
	g.commit_road(g.plan_road(Vector2(-50, 0), Vector2(50, 0), null), "street")
	# End exactly on the existing road -> T junction, existing road split in two.
	g.commit_road(g.plan_road(Vector2(10, 40), Vector2(10, 0.5), null), "street")
	var t := g.find_node_near(Vector2(10, 0), 1.0)
	_check(t >= 0 and (g.nodes[t] as RoadGraph.RoadNode).segments.size() == 3, "ending on a road makes a T junction")
	# Start on an existing end node -> reuses it.
	var before := g.nodes.size()
	g.commit_road(g.plan_road(Vector2(50.8, 0.4), Vector2(50, 60), null), "street")
	_check(g.nodes.size() == before + 1, "starting at an existing end node reuses it")


func _test_road_rejections() -> void:
	var g := _graph()
	g.commit_road(g.plan_road(Vector2(0, 0), Vector2(100, 0), null), "street")
	_check(g.plan_road(Vector2(0, 0), Vector2(3, 0), null)["error"] == "ROAD_ERR_SHORT", "too short is rejected")
	_check(g.plan_road(Vector2(0, 0), Vector2(100, 0), null)["error"] == "ROAD_ERR_EXISTS", "duplicate road is rejected")
	_check(g.plan_road(Vector2(0, 0), Vector2(100, 8), null)["error"] == "ROAD_ERR_ANGLE", "road on top of another is rejected")
	_check(g.plan_road(Vector2(-10, -40), Vector2(-10, 40), null)["ok"], "unrelated road is fine")


func _test_road_curve_and_remove() -> void:
	var g := _graph()
	var plan := g.plan_road(Vector2(0, 0), Vector2(100, 0), Vector2(50, 50))
	_check(plan["ok"] and float(plan["length"]) > 105.0, "curved road is longer than its chord")
	var made := g.commit_road(plan, "street")
	var mid := g.point_on(made[0], 0.5)
	_check(mid.distance_to(Vector2(50, 25)) < 0.01, "quadratic curve passes through the expected midpoint")
	g.commit_road(g.plan_road(Vector2(50, -20), Vector2(50, 60), null), "street")
	_check(g.segments.size() == 4, "straight road splits the curve where it crosses")
	for sid in g.segments.keys():
		g.remove_segment(sid)
	_check(g.segments.is_empty() and g.nodes.is_empty(), "removing every segment leaves no orphan nodes")


func _test_road_mesh() -> void:
	var cfg := _roads()
	var g := _graph()
	g.commit_road(g.plan_road(Vector2(-60, 0), Vector2(60, 0), null), "avenue")
	g.commit_road(g.plan_road(Vector2(0, -60), Vector2(0, 60), null), "street")
	var centre := g.find_node_near(Vector2.ZERO, 0.5)
	_check(RoadMeshBuilder.is_junction(g, centre, cfg["mesh"]), "4-way node is a junction")
	var radius := RoadMeshBuilder.junction_radius(g, centre, cfg["types"], cfg["mesh"])
	_check(radius > 8.0 and radius < 30.0, "junction radius is sensible (%.1f m)" % radius)
	var junction := RoadMeshBuilder.build_junction(g, centre, cfg["types"], cfg["mesh"])
	_check(junction.data.has("asphalt") and junction.data.has("sidewalk") and junction.data.has("curb"), "junction has asphalt, sidewalk and curbs")
	var seg := g.find_segment_near(Vector2(30, 0), 1.0)["segment"] as int
	var parts := RoadMeshBuilder.build_segment(g, seg, cfg["types"], cfg["mesh"])
	_check(not parts.data.has("median"), "avenue has no median")
	# Every top face must be front-facing from above (Godot: clockwise from the viewer).
	var all_up := true
	for key in ["asphalt", "sidewalk"]:
		var v: PackedVector3Array = parts.data[key]["v"]
		var idx: PackedInt32Array = parts.data[key]["i"]
		for i in range(0, idx.size(), 3):
			var gnorm := (v[idx[i + 1]] - v[idx[i]]).cross(v[idx[i + 2]] - v[idx[i]])
			if gnorm.dot(Vector3.UP) >= 0.0:
				all_up = false
	_check(all_up, "road top faces wind front-facing upwards")
	var v_count := (parts.data["asphalt"]["v"] as PackedVector3Array).size()
	_check((parts.data["asphalt"]["custom"] as PackedFloat32Array).size() == v_count * 4, "asphalt carries lane data per vertex")
	var boulevard := _graph()
	boulevard.commit_road(boulevard.plan_road(Vector2(0, 0), Vector2(80, 0), null), "boulevard")
	var bparts := RoadMeshBuilder.build_segment(boulevard, boulevard.segments.keys()[0], cfg["types"], cfg["mesh"])
	_check(bparts.data.has("median"), "boulevard has a median")


func _zones() -> Dictionary:
	return DataLoader.load_json("res://data/zones.json")


func _zone_grid(g: RoadGraph) -> ZoneGrid:
	var cfg := _roads()
	var grid := ZoneGrid.new(_zones()["cells"])
	grid.rebuild(g, cfg["types"], cfg["mesh"], 2000.0)
	return grid


func _test_zone_cells() -> void:
	var g := _graph()
	g.commit_road(g.plan_road(Vector2(0, 0), Vector2(96, 0), null), "street")
	var grid := _zone_grid(g)
	var deep := int(_zones()["cells"]["depth"])
	_check(grid.size() == 2 * 12 * deep, "straight 96 m street gets 12 x depth cells per side (%d)" % grid.size())
	var i := grid.index_of(g.segments.keys()[0], 1, 0, 0)
	_check(i >= 0 and absf(absf(grid.centers[i].y) - 8.0) < 0.01, "first row sits right behind the 8 m street")
	_check(grid.fronts[i].dot(-grid.centers[i].normalized()) > 0.5, "cell front points back to the road")
	# A crossing road must not end up with cells on top of it.
	g.commit_road(g.plan_road(Vector2(48, -80), Vector2(48, 80), null), "avenue")
	grid = _zone_grid(g)
	var clear := true
	for c in grid.size():
		var hit := g.find_segment_near(grid.centers[c], 80.0)
		var hw := RoadTypes.half_width(_roads()["types"][(g.segments[hit["segment"]] as RoadGraph.RoadSegment).type])
		if float(hit["distance"]) - hw < 3.4:
			clear = false
	_check(clear, "no zoning cell overlaps a road")
	var overlap_free := true
	for a in grid.size():
		for b in grid.cells_near(grid.centers[a], 6.0):
			if b != a:
				overlap_free = false
	_check(overlap_free, "zoning cells never overlap each other")


func _test_zone_restore_and_lots() -> void:
	var g := _graph()
	g.commit_road(g.plan_road(Vector2(0, 0), Vector2(160, 0), null), "street")
	var grid := _zone_grid(g)
	for c in grid.size():
		if grid.side[c] == 1:
			grid.zone[c] = 1
	var row := grid.row_cells(grid.index_of(g.segments.keys()[0], 1, 3, 0))
	_check(row.size() == 20 * int(_zones()["cells"]["depth"]), "row_cells returns the whole block side")
	var lot := grid.find_lot(grid.index_of(g.segments.keys()[0], 1, 2, 0), 2, 3, 1)
	_check(lot.size() == 6, "a 2 x 3 lot fits on zoned free cells")
	_check(grid.find_lot(grid.index_of(g.segments.keys()[0], -1, 2, 0), 2, 3, 1).is_empty(), "no lot on unzoned side")
	var zoned_before := 0
	for c in grid.size():
		zoned_before += 1 if grid.zone[c] == 1 else 0
	# Drawing a road across splits the segment; zoning away from it must survive.
	var cfg := _roads()
	g.commit_road(g.plan_road(Vector2(80, -60), Vector2(80, 60), null), "street")
	grid.rebuild(g, cfg["types"], cfg["mesh"], 2000.0)
	var zoned_after := 0
	for c in grid.size():
		zoned_after += 1 if grid.zone[c] == 1 else 0
	_check(zoned_after > zoned_before * 0.6, "zoning survives a road being split (%d -> %d)" % [zoned_before, zoned_after])


func _economy() -> Dictionary:
	return DataLoader.load_json("res://data/economy.json")


func _test_households() -> void:
	var h := HouseholdData.new()
	var a := h.add(7, 2, 1, 0, [1, 2], 3000.0)
	var b := h.add(8, 1, 0, 1, [0], 1000.0)
	_check(h.count == 2 and h.members(a) == 3 and h.members(b) == 2, "households store members")
	h.job[a * HouseholdData.MAX_ADULTS + 1] = HouseholdData.job_code(42, 2)
	_check(h.employed(a) == 1, "employment counted per adult")
	var freed := h.remove_adult(a, 0)
	_check(freed == HouseholdData.NO_JOB and h.adults[a] == 1 and h.job[a * HouseholdData.MAX_ADULTS] == HouseholdData.job_code(42, 2),
		"removing an adult shifts the remaining ones")
	_check(HouseholdData.job_company(HouseholdData.job_code(42, 2)) == 42 and HouseholdData.job_level(HouseholdData.job_code(42, 2)) == 2, "job code round-trips")
	h.remove(b)
	var c := h.add(9, 1, 0, 0, [0], 0.0)
	_check(c == b and h.count == 2, "dead slots are reused")


func _test_economy_rules() -> void:
	var e := _economy()
	_check(EconomyRules.households_capacity("res_mid", 4, 4, e["households"]) == 16, "residential capacity = floors x cells x density")
	_check(EconomyRules.households_capacity("mixed", 3, 4, e["households"]) == roundi(0.8 * 2 * 4), "mixed keeps the ground floor for shops")
	var slots := EconomyRules.job_slots("office", "office", 5, 6, e["companies"])
	_check(slots[0] + slots[1] + slots[2] == 60 and slots[2] > slots[0], "office jobs favour educated workers")
	_check(EconomyRules.rent("res_low", 2, e["money"]) > EconomyRules.rent("res_low", 1, e["money"]), "higher level means higher rent")
	var pay := EconomyRules.loan_payment(24000.0, 0.06, 24)
	_check(pay > 1000.0 and pay < 1100.0, "loan instalment is an annuity (%.1f)" % pay)
	_check(EconomyRules.loan_payment(0.0, 0.06, 24) == 0.0, "no loan, no payment")
	_check(EconomyRules.subsidy(0, e["budget"]) > EconomyRules.subsidy(3000, e["budget"]), "state subsidy shrinks as the city grows")
	var h_good := EconomyRules.happiness(1.0, true, false, true, 10.0, false, e["happiness"], 10.0)
	var h_bad := EconomyRules.happiness(0.0, true, true, false, 25.0, false, e["happiness"], 10.0)
	_check(h_good > 70.0 and h_bad < 20.0, "happiness reacts to jobs, money, shops and taxes")
	var taxes := {"residential": 10.0, "commercial": 10.0, "office": 10.0, "industrial": 10.0}
	var empty_city := {"population": 0, "workers": 0, "unemployed": 0, "unemployed_by_edu": [0, 0, 0], "vacant_jobs": 0,
		"homes": 0, "empty_homes": 0, "happiness": 50.0, "goods_unmet_ratio": 0.0, "import_ratio": 0.0,
		"commercial_jobs": 0, "industrial_jobs": 0, "office_jobs": 0}
	var d0 := EconomyRules.demand(empty_city, taxes, e["demand"], 10.0)
	_check(d0["residential"] > 0.5 and d0["commercial"] < 0.0, "a new city wants homes first")
	var first_house := empty_city.duplicate()
	first_house.merge({"homes": 1, "empty_homes": 1}, true)
	_check(EconomyRules.demand(first_house, taxes, e["demand"], 10.0)["migration"] > 0.5, "an empty first house still attracts newcomers")
	var town := empty_city.duplicate()
	town.merge({"population": 1500, "workers": 700, "unemployed": 250, "unemployed_by_edu": [150, 80, 20],
		"homes": 520, "empty_homes": 10, "goods_unmet_ratio": 0.6, "commercial_jobs": 20, "industrial_jobs": 10}, true)
	var d1 := EconomyRules.demand(town, taxes, e["demand"], 10.0)
	_check(d1["commercial"] > 0.3 and d1["industrial"] > 0.3, "unemployment and missing shops raise C and I demand")
	_check(d1["residential"] < d0["residential"], "unemployment lowers residential demand")
	var taxed := taxes.duplicate()
	taxed["residential"] = 30.0
	_check(EconomyRules.demand(town, taxed, e["demand"], 10.0)["residential"] < d1["residential"], "high taxes lower demand")


func _test_water() -> void:
	var cfg := {"river_points": [[-1000, 0], [0, 0], [1000, 0]], "river_width_m": 80.0, "river_subdivisions": 4,
		"lakes": [[0, 500, 100, 50]], "bank_width_m": 10.0}
	var w := MapWater.new(cfg)
	_check(w.distance(Vector2(0, 0)) < -39.0, "river centre is deep water")
	_check(absf(w.distance(Vector2(300, 140)) - 100.0) < 1.0, "distance to the river bank")
	_check(w.is_water(Vector2(0, 520)) and not w.is_water(Vector2(0, 620)), "lakes are ellipses")
	_check(w.curve_hits_water(Vector2(0, -200), Vector2(0, 0), Vector2(0, 200), 4.0, 4.0), "a road across the river hits water")
	_check(not w.curve_hits_water(Vector2(-300, 200), Vector2(0, 200), Vector2(300, 200), 4.0, 4.0), "a road beside the river is fine")
	_check(not w.has_coast() and w.coast_distance(Vector2(0, 5000)) == INF, "no sea unless the map has a coast")
	var sea_cfg := cfg.duplicate()
	sea_cfg["coast"] = {"z": 1000.0, "waves": [[50.0, 400.0, 0.0]], "beach_width_m": 40.0}
	var sw := MapWater.new(sea_cfg)
	var shore := sw.coast_at(100.0)
	_check(is_equal_approx(shore, 1000.0 + 50.0 * sin(100.0 * TAU / 400.0)) and sw.is_water(Vector2(100, shore + 5.0))
		and not sw.is_water(Vector2(100, shore - 5.0)) and sw.distance(Vector2(100, shore - 30.0)) > 20.0,
		"the sea lies beyond a wavy shoreline (%.0f m)" % shore)
	var g := _graph()
	g.commit_road(g.plan_road(Vector2(-200, -100), Vector2(200, -100), null), "street")
	var grid := ZoneGrid.new(_zones()["cells"])
	grid.rebuild(g, _roads()["types"], _roads()["mesh"], 2000.0, w)
	var dry := true
	for c in grid.size():
		if w.distance(grid.centers[c]) < 4.0:
			dry = false
	_check(dry, "zoning cells stay out of the water")


func _test_service_rules() -> void:
	var g := _graph()
	g.commit_road(g.plan_road(Vector2(0, 0), Vector2(400, 0), null), "street")
	g.commit_road(g.plan_road(Vector2(400, 0), Vector2(400, 400), null), "street")
	g.commit_road(g.plan_road(Vector2(1000, 1000), Vector2(1200, 1000), null), "street")
	var first := g.find_segment_near(Vector2(100, 0), 1.0)["segment"] as int
	var dist := ServiceRules.node_distances(g, first, 0.0, 10000.0)
	var corner := g.find_node_near(Vector2(400, 0), 0.5)
	var far_end := g.find_node_near(Vector2(400, 400), 0.5)
	_check(is_equal_approx(snappedf(float(dist[corner]), 0.1), 400.0) and is_equal_approx(snappedf(float(dist[far_end]), 0.1), 800.0),
		"road distance follows the network (%.1f, %.1f)" % [float(dist.get(corner, -1)), float(dist.get(far_end, -1))])
	var cov := ServiceRules.segment_coverage(g, first, 0.0, 700.0)
	var second := g.find_segment_near(Vector2(400, 200), 1.0)["segment"] as int
	var island := g.find_segment_near(Vector2(1100, 1000), 1.0)["segment"] as int
	_check(cov.has(first) and cov.has(second) and float(cov[first]) > float(cov[second]), "coverage fades along the roads")
	_check(not cov.has(island), "a separate road network gets no coverage")
	var comps := ServiceRules.components(g)
	_check(comps[corner] == comps[far_end] and comps[corner] != comps[g.find_node_near(Vector2(1000, 1000), 0.5)], "road networks are found")
	var served := ServiceRules.distribute(10.0, [[1, 4.0], [2, 4.0], [3, 4.0]])
	_check(served.has(1) and served.has(2) and not served.has(3), "supply serves demands in order")
	_check(ServiceRules.efficiency(1.5, 0.7) > 1.0 and ServiceRules.efficiency(0.5, 0.7) < 1.0, "budget changes efficiency")
	var grid := ServiceRules.PollutionGrid.new(64.0, 2000.0)
	grid.stamp(Vector2(0, 0), 300.0, 0.8)
	_check(grid.sample(Vector2(10, 10)) > 0.6 and grid.sample(Vector2(500, 0)) == 0.0, "pollution falls off with distance")
	var svc := DataLoader.load_json("res://data/services.json")
	var cats: Dictionary = svc["categories"]
	var fx: Dictionary = svc["effects"]
	var full := {"health": 1.0, "education0": 1.0, "police": 1.0, "fire": 1.0, "garbage": 1.0, "deathcare": 1.0}
	var ok_util := {"power": true, "water": true, "sewage": true}
	var served_h := ServiceRules.happiness_delta(full, ok_util, 0.0, cats, fx, 1.0)
	var bare_h := ServiceRules.happiness_delta({}, ok_util, 0.0, cats, fx, 1.0)
	_check(served_h > 0.0 and bare_h < 0.0, "services raise happiness, missing ones lower it (%.1f / %.1f)" % [served_h, bare_h])
	_check(is_equal_approx(ServiceRules.happiness_delta({}, ok_util, 0.0, cats, fx, 0.0), 0.0), "a small town expects no services yet")
	var dark := ServiceRules.happiness_delta(full, {"power": false, "water": true, "sewage": true}, 0.0, cats, fx, 1.0)
	_check(dark < served_h - 10.0, "no electricity makes people unhappy")
	_check(ServiceRules.happiness_delta(full, ok_util, 1.0, cats, fx, 1.0) < served_h, "pollution makes people unhappy")
	_check(ServiceRules.death_multiplier(1.0, fx) < 1.0 and ServiceRules.death_multiplier(0.0, fx) > 1.0, "health care lowers deaths")
	var chances := ServiceRules.education_chances({"education1": 1.0}, fx)
	_check(chances.x > 0.5 and chances.y == 0.0, "high school without university educates to level 1 only")
	_check(ServiceRules.category_coverage({"education0": 0.2, "education2": 0.7}, "education") == 0.7, "education coverage is the best school level")


func _traffic_cfg() -> Dictionary:
	return DataLoader.load_json("res://data/traffic.json")


func _test_traffic_rules() -> void:
	_check(is_equal_approx(TrafficRules.speed_factor(0.0, 600.0, 0.15, 4.0, 0.15), 1.0), "an empty road runs at full speed")
	_check(TrafficRules.speed_factor(1200.0, 600.0, 0.15, 4.0, 0.15) < 0.4, "a road at twice its capacity crawls")
	var free := TrafficRules.position_at(10.0, 0.0, 0.0, 10.0, 1e6, 0.0, 1.4, 2.5)
	_check(is_equal_approx(snappedf(free, 0.01), 100.0), "free vehicle moves at its speed (%.2f)" % free)
	var stopped := TrafficRules.position_at(100.0, 0.0, 0.0, 10.0, 50.0, 0.0, 1.4, 2.5)
	var before := TrafficRules.position_at(4.0, 0.0, 0.0, 10.0, 50.0, 0.0, 1.4, 2.5)
	_check(absf(stopped - 50.0) < 0.05 and before < 40.0, "vehicle eases to its stop line (%.2f, %.2f)" % [stopped, before])
	var peak := -INF
	for i in 200:
		peak = maxf(peak, TrafficRules.position_at(i * 0.1, 0.0, 0.0, 14.0, 30.0, 0.0, 1.4, 2.5))
	_check(peak <= 30.0 + 1e-3, "no overshoot past the stop line (%.3f)" % peak)
	var starting := TrafficRules.position_at(0.5, 0.0, 0.0, 10.0, 1e6, 1.0, 1.4, 2.5)
	_check(starting < 2.0 and starting > 0.0, "a vehicle starting from rest accelerates (%.2f)" % starting)
	var arrive := TrafficRules.time_to_reach(80.0, 0.0, 0.0, 10.0, 1.0, 1.4)
	var at := TrafficRules.position_at(arrive, 0.0, 0.0, 10.0, 1e6, 1.0, 1.4, 2.5)
	_check(absf(at - 80.0) < 0.3, "arrival time matches the motion model (%.2f m)" % at)
	var cross := TrafficRules.signal_groups([Vector2.RIGHT, Vector2.UP, Vector2.LEFT, Vector2.DOWN])
	_check(cross == PackedInt32Array([0, 1, 0, 1]), "a crossing gets two opposite signal groups")
	var tee := TrafficRules.signal_groups([Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN])
	_check(tee == PackedInt32Array([0, 0, 1]), "a T junction lets the through road share a phase")
	_check(TrafficRules.turn_of(Vector2.RIGHT, Vector2.DOWN) == 1 and TrafficRules.turn_of(Vector2.RIGHT, Vector2.UP) == -1
		and TrafficRules.turn_of(Vector2.RIGHT, Vector2.RIGHT) == 0, "turns are classified (map z points down)")
	_check(TrafficRules.lane_for_turn(1, 0, 3) == 2 and TrafficRules.lane_for_turn(-1, 2, 3) == 0
		and TrafficRules.lane_for_turn(0, 5, 2) == 1, "lanes are picked for the next turn")
	var cfg: Dictionary = _traffic_cfg()["commute"]
	_check(TrafficRules.commute_happiness(10.0, cfg) == 0.0 and TrafficRules.commute_happiness(45.0, cfg) < -10.0,
		"long commutes make people unhappy")
	_check(is_equal_approx(TrafficRules.hourly([0.0, 1.0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], 0.5), 0.5),
		"hourly profiles interpolate")
	var g := _graph()
	for r: Array in [[Vector2(0, 0), Vector2(400, 0)], [Vector2(400, 0), Vector2(400, 400)], [Vector2(0, 0), Vector2(0, 400)], [Vector2(0, 400), Vector2(400, 400)]]:
		g.commit_road(g.plan_road(r[0], r[1], null), "street")
	g.commit_road(g.plan_road(Vector2(1000, 0), Vector2(1400, 0), null), "street_oneway")
	var tg := TrafficGraph.build(g, _roads()["types"], _traffic_cfg())
	_check(tg.node_count() == 6 and tg.edge_count() == 10, "traffic graph mirrors the roads (%d nodes, %d edges)" % [tg.node_count(), tg.edge_count()])
	var costs := TrafficRules.edge_costs(tg, TrafficRules.factors_for(tg, PackedFloat32Array(), _traffic_cfg()), _traffic_cfg())
	var origin: int = tg.node_index[g.find_node_near(Vector2(0, 0), 0.5)]
	var corner: int = tg.node_index[g.find_node_near(Vector2(400, 400), 0.5)]
	var res := TrafficRules.dijkstra(tg, PackedInt32Array([origin]), PackedFloat32Array([0.0]), costs, true)
	var t_corner: float = res["dist"][corner]
	_check(absf(t_corner - 800.0 / (40.0 / 3.6)) < 0.5, "shortest time follows the streets (%.1f s)" % t_corner)
	_check(TrafficRules.path_to(tg, res["via"], corner).size() == 2, "the route to the far corner has two roads")
	var ow_a: int = tg.node_index[g.find_node_near(Vector2(1000, 0), 0.5)]
	var ow_b: int = tg.node_index[g.find_node_near(Vector2(1400, 0), 0.5)]
	var ow := TrafficRules.dijkstra(tg, PackedInt32Array([ow_b]), PackedFloat32Array([0.0]), costs, true)
	var ow_back := TrafficRules.dijkstra(tg, PackedInt32Array([ow_a]), PackedFloat32Array([0.0]), costs, true)
	_check(ow["dist"][ow_a] >= TrafficRules.FAR and ow_back["dist"][ow_b] < TrafficRules.FAR, "one-way roads only run one way")


func _test_traffic_assignment() -> void:
	var cfg := _traffic_cfg()
	var g := _graph()
	for x in [0, 400, 800]:
		g.commit_road(g.plan_road(Vector2(x, 2000), Vector2(x + 400, 2000), null), "street")
	var tg := TrafficGraph.build(g, _roads()["types"], cfg)
	var s_first: int = tg.seg_index[g.find_segment_near(Vector2(200, 2000), 1.0)["segment"]]
	var s_mid: int = tg.seg_index[g.find_segment_near(Vector2(600, 2000), 1.0)["segment"]]
	var s_last: int = tg.seg_index[g.find_segment_near(Vector2(1000, 2000), 1.0)["segment"]]
	var job := TrafficAssignment.new()
	job.graph = tg
	job.cfg = cfg
	job.trip_origin = PackedInt32Array([s_first, s_last])
	job.trip_dest = PackedInt32Array([s_last, s_first])
	job.trip_count = PackedFloat32Array([100.0, 40.0])
	job.trip_forward = PackedByteArray([0, 1])
	job.run()
	var east := s_mid * 2 if tg.node_pos[tg.seg_a[s_mid]].x < tg.node_pos[tg.seg_b[s_mid]].x else s_mid * 2 + 1
	var west := east ^ 1
	_check(job.done and is_equal_approx(job.volumes[east], 100.0) and is_equal_approx(job.volumes[west], 40.0),
		"trips load the roads they use (%.0f / %.0f)" % [job.volumes[east], job.volumes[west]])
	_check(absf(job.trip_time[0] - 800.0 / (40.0 / 3.6)) < 1.0, "trip time from the tree (%.1f s)" % job.trip_time[0])
	var via: PackedInt32Array = job.rev_trees[s_last * 2]
	_check(TrafficRules.path_from(tg, via, job.trip_node[0]).size() == 1, "vehicle routes come from the kept trees")
	var jam := TrafficAssignment.new()
	jam.graph = tg
	jam.cfg = cfg
	jam.trip_origin = PackedInt32Array([s_first])
	jam.trip_dest = PackedInt32Array([s_last])
	jam.trip_count = PackedFloat32Array([20000.0])
	jam.trip_forward = PackedByteArray([0])
	jam.run()
	var again := TrafficAssignment.new()
	again.graph = tg
	again.cfg = cfg
	again.trip_origin = jam.trip_origin
	again.trip_dest = jam.trip_dest
	again.trip_count = jam.trip_count
	again.trip_forward = jam.trip_forward
	again.previous = jam.volumes
	again.run()
	_check(jam.factors[east] < 0.5 and again.trip_time[0] > jam.trip_time[0] * 1.5,
		"congestion slows trips down (%.2f, %.0f s -> %.0f s)" % [jam.factors[east], jam.trip_time[0], again.trip_time[0]])


func _test_lane_geometry() -> void:
	var roads := _roads()
	var g := _graph()
	g.commit_road(g.plan_road(Vector2(0, 3000), Vector2(200, 3000), null), "street")
	g.commit_road(g.plan_road(Vector2(100, 3000), Vector2(100, 3200), null), "avenue")
	var lg := LaneGeometry.new()
	lg.rebuild(g, roads["types"], roads["mesh"])
	var west_seg: int = g.find_segment_near(Vector2(50, 3000), 1.0)["segment"]
	var seg: RoadGraph.RoadSegment = g.segments[west_seg]
	var eastward := 0 if g.nodes[seg.a].pos.x < g.nodes[seg.b].pos.x else 1
	var pid: int = lg.lane_pieces[LaneGeometry.lane_key(west_seg, eastward, 0)]
	var pts := lg.points(pid)
	_check(pts[0].x < pts[pts.size() - 1].x and absf(pts[0].y - 3001.5) < 0.05,
		"eastbound lane runs east on the right-hand side (z %.2f)" % pts[0].y)
	_check(lg.piece_length[pid] < 100.0 - 1.0, "lanes stop at the junction mouth (%.1f m)" % lg.piece_length[pid])
	var connectors := 0
	var joined := true
	for key: Vector3i in lg.conn_pieces:
		connectors += 1
		var c := lg.points(lg.conn_pieces[key])
		var from_pts := lg.points(lg.lane_pieces[key.y])
		var to_pts := lg.points(lg.lane_pieces[key.z])
		if c[0].distance_to(from_pts[from_pts.size() - 1]) > 0.01 or c[c.size() - 1].distance_to(to_pts[0]) > 0.01:
			joined = false
	# T junction: street legs 1 lane, avenue leg 2 lanes per direction.
	# street->street 1x1 twice, street->avenue 1x2 twice, avenue->street 2x1 twice.
	_check(connectors == 10 and joined, "junction connectors link lane ends to lane starts (%d)" % connectors)
	var img := lg.image()
	_check(img.get_width() == LaneGeometry.TEX_WIDTH and img.get_format() == Image.FORMAT_RGF, "lane texture is packed for the shader")
	var before := lg.piece_total()
	lg.rebuild(g, roads["types"], roads["mesh"])
	_check(lg.piece_total() == before, "rebuilding reuses unchanged pieces")


func _test_water_sdf() -> void:
	# The baked water distance must match MapWater (rerun tools/gen_water_sdf.py
	# after changing data/map.json "water").
	var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/textures/water_sdf.png"))
	var cfg: Dictionary = DataLoader.load_json("res://data/map.json")["water"]
	var w := MapWater.new(cfg)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var worst := 0.0
	var size := img.get_width()
	for k in 400:
		var p := Vector2(rng.randf_range(-2200, 2200), rng.randf_range(-2200, 2200))
		# Sample near the water too, where accuracy matters.
		var rp: Vector2 = w.river[k % w.river.size()]
		if k % 2 == 0 and absf(rp.x) < 3500.0 and absf(rp.y) < 3500.0:
			p = rp + Vector2(rng.randf_range(-80, 80), rng.randf_range(-80, 80))
		var uv := p / MapWater.SDF_EXTENT + Vector2(0.5, 0.5)
		var px := Vector2i(clampi(int(uv.x * size), 0, size - 1), clampi(int(uv.y * size), 0, size - 1))
		var baked := (img.get_pixel(px.x, px.y).r - 0.5) * 2.0 * MapWater.SDF_RANGE
		var real := clampf(w.distance(p), -MapWater.SDF_RANGE, MapWater.SDF_RANGE)
		worst = maxf(worst, absf(baked - real))
	_check(worst < 4.5, "baked water distance matches the map (worst %.2f m)" % worst)


func _test_closest_t() -> void:
	var g := _graph()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var worst := 0.0
	for k in 200:
		var a := Vector2(rng.randf_range(-300, 300), rng.randf_range(-300, 300))
		var b := Vector2(rng.randf_range(-300, 300), rng.randf_range(-300, 300))
		var c := (a + b) * 0.5 if k % 2 == 0 else Vector2(rng.randf_range(-300, 300), rng.randf_range(-300, 300))
		var p := Vector2(rng.randf_range(-350, 350), rng.randf_range(-350, 350))
		var fast := RoadGraph.bezier(a, c, b, g.closest_t(a, c, b, p)).distance_to(p)
		var brute := INF
		for i in 4001:
			brute = minf(brute, RoadGraph.bezier(a, c, b, float(i) / 4000.0).distance_to(p))
		worst = maxf(worst, fast - brute)
	_check(worst < 0.05, "closest point on straight and curved roads matches brute force (worst %.3f m)" % worst)


func _test_split_keeps_cells() -> void:
	var g := _graph()
	g.commit_road(g.plan_road(Vector2(-200, 17000), Vector2(200, 17000), null), "street")
	var grid := ZoneGrid.new(_zones()["cells"])
	grid.rebuild(g, _roads()["types"], _roads()["mesh"], 20000.0)
	var north := func(gr: ZoneGrid) -> Array:
		var out := []
		for i in gr.size():
			if gr.centers[i].y < 17000.0:
				out.append(Vector2(snappedf(gr.centers[i].x, 0.01), snappedf(gr.centers[i].y, 0.01)))
		out.sort()
		return out
	var before: Array = north.call(grid)
	# A street joins from the south at an odd spot (13 m, not on the 8 m grid).
	g.commit_road(g.plan_road(Vector2(13, 17000), Vector2(13, 17150), null), "street")
	grid.rebuild(g, _roads()["types"], _roads()["mesh"], 20000.0)
	var after: Array = north.call(grid)
	_check(before == after, "splitting a road at any point keeps the cells across it in place (%d / %d)" % [before.size(), after.size()])


func _test_dry_run_copies() -> void:
	var g := _graph()
	g.commit_road(g.plan_road(Vector2(-200, 16000), Vector2(200, 16000), null), "street")
	var grid := ZoneGrid.new(_zones()["cells"])
	grid.rebuild(g, _roads()["types"], _roads()["mesh"], 20000.0)
	var cells := grid.size()
	var segs := g.segments.size()
	var g2 := g.clone()
	g2.commit_road(g2.plan_road(Vector2(0, 16000), Vector2(0, 16200), null), "street")
	var z2 := grid.clone()
	z2.rebuild(g2, _roads()["types"], _roads()["mesh"], 20000.0)
	_check(g.segments.size() == segs and grid.size() == cells and g2.segments.size() > segs and z2.size() != cells,
		"a dry run on copies leaves the real roads and zoning untouched")
	# An end landing a few metres from a road's end node joins that node.
	var near := g.plan_road(Vector2(194, 16100), Vector2(194, 16000), null)
	_check(near["ok"] and (near["b"] as Vector2).distance_to(Vector2(200, 16000)) < 0.01, "a road ending next to a junction joins it")


func _test_t_junction_sides() -> void:
	var g := _graph()
	g.commit_road(g.plan_road(Vector2(-200, 15000), Vector2(200, 15000), null), "street")
	var grid := ZoneGrid.new(_zones()["cells"])
	grid.rebuild(g, _roads()["types"], _roads()["mesh"], 20000.0)
	var count_side := func(gr: ZoneGrid, north: bool) -> int:
		var n := 0
		for i in gr.size():
			var q := gr.centers[i]
			if absf(q.x - 40.0) < 14.0 and absf(q.y - 15000.0) < 10.0 and gr.depth[i] == 0 and ((q.y < 15000.0) == north):
				n += 1
		return n
	var north0: int = count_side.call(grid, true)
	# A street joins from the south at x = 40: only the south corners give way.
	g.commit_road(g.plan_road(Vector2(40, 15000), Vector2(40, 15200), null), "street")
	grid.rebuild(g, _roads()["types"], _roads()["mesh"], 20000.0)
	var north1: int = count_side.call(grid, true)
	var south1: int = count_side.call(grid, false)
	_check(north1 == north0 and south1 < north1, "a T-junction trims only the lots on its own side (north %d -> %d, south %d)" % [north0, north1, south1])


func _test_incremental_zoning() -> void:
	var g := _graph()
	for k in 6:
		g.commit_road(g.plan_road(Vector2(-600 + k * 240, 12000), Vector2(-600 + k * 240, 12400), null), "street")
	for k in 3:
		g.commit_road(g.plan_road(Vector2(-700 + k * 480, 12200), Vector2(-220 + k * 480, 12200), null), "street")
	var grid := ZoneGrid.new(_zones()["cells"])
	grid.rebuild(g, _roads()["types"], _roads()["mesh"], 20000.0)
	var total := g.segments.size()
	for i in grid.size():
		grid.zone[i] = 2
	# A new road at the far end: only the roads near it are laid out again.
	g.commit_road(g.plan_road(Vector2(860, 12000), Vector2(860, 12400), null), "street")
	grid.rebuild(g, _roads()["types"], _roads()["mesh"], 20000.0)
	var fresh := ZoneGrid.new(_zones()["cells"])
	fresh.rebuild(g, _roads()["types"], _roads()["mesh"], 20000.0)
	var same := grid.size() == fresh.size()
	if same:
		for i in grid.size():
			if grid.centers[i].distance_to(fresh.centers[i]) > 0.01 or grid.segment[i] != fresh.segment[i]:
				same = false
				break
	var kept := true
	for i in grid.size():
		if grid.segment[i] <= total and grid.zone[i] != 2:
			kept = false
	_check(kept, "zoning survives a rebuild on reused and redone roads")
	_check(same and grid.last_rebuilt_segments < total, "re-zoning after an edit only redoes nearby roads and matches a full rebuild (%d of %d)" % [grid.last_rebuilt_segments, g.segments.size()])


func _test_overpass() -> void:
	var g := _graph()
	g.elevated_types = {"overpass": true}
	g.overpass_height = 7.0
	g.overpass_ramp = 55.0
	g.commit_road(g.plan_road(Vector2(-200, 9000), Vector2(200, 9000), null), "street")
	var over := g.plan_road(Vector2(0, 8800), Vector2(0, 9200), null, true)
	_check(over["ok"] and (over["hits"] as Array).is_empty(), "an overpass crosses a road without a junction")
	var ramp := g.plan_road(Vector2(150, 8990), Vector2(150, 9300), null, true)
	_check(not ramp["ok"] and ramp["error"] == "ROAD_ERR_OVERPASS_RAMP", "no crossing on an overpass ramp")
	_check(str(g.plan_road(Vector2(0, 8950), Vector2(0, 9050), null, true).get("error", "")) == "ROAD_ERR_OVERPASS_SHORT", "overpasses need room for their ramps")
	var ids := g.commit_road(over, "overpass")
	var seg_id: int = ids[0]
	_check(ids.size() == 1 and g.is_elevated(seg_id) and is_equal_approx(g.lift_at(seg_id, 0.0), 0.0)
		and is_equal_approx(g.lift_at(seg_id, 0.5), 7.0), "the deck rises from the ground to 7 m (%.1f)" % g.lift_at(seg_id, 0.5))
	var join := g.plan_road(Vector2(-150, 9100), Vector2(0, 9100), null)
	_check(not join["ok"] and join["error"] == "ROAD_ERR_OVERPASS_JOIN", "no road joins an overpass in the middle")
	var under := g.plan_road(Vector2(-150, 9060), Vector2(150, 9060), null)
	_check(under["ok"] and (under["hits"] as Array).is_empty(), "a new road passes under an overpass")


func _test_products() -> void:
	var products: Dictionary = DataLoader.load_json("res://data/resources.json")["products"]
	# A farming town: factories pick food first, then the next best raw material.
	var raw := {"farm": 1000.0, "ore": 300.0}
	var units := {1: 600.0, 2: 600.0, 3: 200.0}
	var a := ProductRules.assign(units, {}, raw, products, 1.0)
	_check(a[1] == "food" and a[2] == "food" and a[3] == "metal", "new factories make what the city's raw material allows %s" % [a])
	var kept := ProductRules.assign(units, {1: "fuel"}, raw, products, 1.0)
	_check(kept[1] == "fuel", "a factory keeps its product")
	var bal := ProductRules.balance({"food": 800.0, "metal": 600.0}, raw, products, 1.0)
	var food: Dictionary = bal["products"]["food"]
	var metal: Dictionary = bal["products"]["metal"]
	_check(is_equal_approx(float(food["share"]), 1.0) and is_equal_approx(float(metal["share"]), 0.5)
		and is_equal_approx(float(bal["raw_share"]["farm"]), 0.8) and is_equal_approx(float(bal["raw_share"]["ore"]), 1.0),
		"each product uses its own raw material first (food %.2f, metal %.2f)" % [food["share"], metal["share"]])


func _test_transit_rules() -> void:
	var cfg := _traffic_cfg()
	var g := _graph()
	for r: Array in [[Vector2(0, 5000), Vector2(400, 5000)], [Vector2(400, 5000), Vector2(400, 5400)], [Vector2(0, 5000), Vector2(0, 5400)], [Vector2(0, 5400), Vector2(400, 5400)]]:
		g.commit_road(g.plan_road(r[0], r[1], null), "street")
	var tg := TrafficGraph.build(g, _roads()["types"], cfg)
	var costs := TrafficRules.edge_costs(tg, TrafficRules.factors_for(tg, PackedFloat32Array(), cfg), cfg)
	var bottom: int = tg.seg_index[g.find_segment_near(Vector2(200, 5000), 1.0)["segment"]]
	var top: int = tg.seg_index[g.find_segment_near(Vector2(200, 5400), 1.0)["segment"]]
	var stops := [[bottom, 0.5], [top, 0.5]]
	var loop := TransitRules.loop_route(tg, stops, costs)
	var closed: bool = loop["ok"]
	if closed:
		var route: PackedInt32Array = loop["route"]
		for k in route.size():
			if tg.edge_to(route[k]) != tg.edge_from(route[(k + 1) % route.size()]):
				closed = false
	_check(closed and absf(float(loop.get("length", 0.0)) - 1600.0) < 1.0, "a line loops through its stops and back (%.0f m)" % float(loop.get("length", 0.0)))
	# A dead-end street cannot carry a line: vehicles never turn round on the road.
	var g2 := _graph()
	g2.commit_road(g2.plan_road(Vector2(1000, 5000), Vector2(1400, 5000), null), "street")
	var tg2 := TrafficGraph.build(g2, _roads()["types"], cfg)
	var costs2 := TrafficRules.edge_costs(tg2, TrafficRules.factors_for(tg2, PackedFloat32Array(), cfg), cfg)
	var dead_end := TransitRules.loop_route(tg2, [[0, 0.25], [0, 0.75]], costs2)
	var dead_ok: bool = dead_end["ok"]
	_check(not dead_ok, "no line along a dead-end street (no U-turns)")
	var dist := TransitRules.stop_distances(tg, loop["route"], loop["stop_edge"], stops)
	var ride := TransitRules.along(dist[0], dist[1], float(loop["length"]))
	_check(absf(ride - 800.0) < 1.0, "riding half way round the loop (%.0f m)" % ride)
	# Metro: a smooth tunnel through the stations, ridden there and back.
	var tunnel := TransitRules.tunnel_path([Vector2(0, 0), Vector2(600, 0), Vector2(600, 800)], 12.0)
	var tpts: Array = tunnel["pts"]
	var tdist: PackedFloat32Array = tunnel["stop_dist"]
	var max_step := 0.0
	for k in range(1, tpts.size()):
		max_step = maxf(max_step, (tpts[k] as Vector2).distance_to(tpts[k - 1]))
	_check(tdist.size() == 3 and is_zero_approx(tdist[0]) and tdist[1] > 595.0 and tdist[2] > 1395.0 and tdist[2] < 1500.0
		and is_equal_approx(float(tunnel["length"]), tdist[2]) and max_step <= 12.5 and (tpts.back() as Vector2) == Vector2(600, 800),
		"a metro tunnel passes through every station (%.0f m)" % float(tunnel["length"]))
	_check(is_equal_approx(TransitRules.shuttle(tdist[2], tdist[1]), TransitRules.shuttle(tdist[1], tdist[2])),
		"metro rides are the same length both ways")
	var mc: Dictionary = DataLoader.load_json("res://data/transit.json")["mode_choice"]
	var fast := TransitRules.transit_share(20.0, 10.0, mc)
	var slow := TransitRules.transit_share(20.0, 40.0, mc)
	_check(fast > slow and slow > 0.0 and TransitRules.transit_share(20.0, -1.0, mc) == 0.0 and fast <= float(mc["max_share"]),
		"faster transit wins more riders (%.2f vs %.2f)" % [fast, slow])
	var square := PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(10, 10), Vector2(0, 10)])
	var bow := PackedVector2Array([Vector2(0, 0), Vector2(10, 10), Vector2(10, 0), Vector2(0, 10)])
	_check(TransitRules.polygon_simple(square) and not TransitRules.polygon_simple(bow) and is_equal_approx(TransitRules.polygon_area(square), 100.0),
		"district outlines must not cross themselves")
	# Trucks avoid a road with a heavy-traffic ban when there is another way.
	var job := TrafficAssignment.new()
	job.graph = tg
	job.cfg = cfg
	var left: int = tg.seg_index[g.find_segment_near(Vector2(0, 5200), 1.0)["segment"]]
	var right: int = tg.seg_index[g.find_segment_near(Vector2(400, 5200), 1.0)["segment"]]
	job.trip_origin = PackedInt32Array([bottom, bottom])
	job.trip_dest = PackedInt32Array([top, top])
	job.trip_count = PackedFloat32Array([10.0, 10.0])
	job.trip_forward = PackedByteArray([0, 0])
	job.trip_heavy = PackedByteArray([0, 1])
	var penalty := PackedFloat32Array()
	penalty.resize(tg.edge_count())
	penalty.fill(1.0)
	var light_route := TrafficRules.path_from(tg, TrafficRules.dijkstra(tg, PackedInt32Array([tg.seg_a[top], tg.seg_b[top]]), PackedFloat32Array([0.0, 0.0]), costs, false)["via"], tg.seg_b[bottom])
	var used_right := false
	for e in light_route:
		if e >> 1 == right:
			used_right = true
	var banned := right if used_right else left
	penalty[banned * 2] = 6.0
	penalty[banned * 2 + 1] = 6.0
	job.heavy_penalty = penalty
	job.run()
	var heavy_path := TrafficRules.path_from(tg, job.rev_trees[top * 2 + 1], job.trip_node[1])
	var truck_on_banned := false
	for e in heavy_path:
		if e >> 1 == banned:
			truck_on_banned = true
	_check(not truck_on_banned and job.rev_trees.has(top * 2) and job.rev_trees.has(top * 2 + 1), "trucks route around a heavy-traffic ban")


func _test_progression() -> void:
	var ms: Array = DataLoader.load_json("res://data/progression.json")["milestones"]
	_check(ProgressionRules.level_for(0, ms) == 0 and ProgressionRules.level_for(299, ms) == 0 and ProgressionRules.level_for(300, ms) == 1
		and ProgressionRules.level_for(1000000, ms) == ms.size() - 1, "milestones follow the population")
	var increasing := true
	for i in range(1, ms.size()):
		var a: Dictionary = ms[i - 1]
		var b: Dictionary = ms[i]
		if int(b["population"]) <= int(a["population"]) or int(b["loan_limit"]) < int(a["loan_limit"]):
			increasing = false
	_check(increasing, "each milestone needs more people and allows a larger loan")
	_check(ProgressionRules.is_unlocked("road:street", 0, ms) and not ProgressionRules.is_unlocked("road:boulevard", 0, ms)
		and ProgressionRules.is_unlocked("road:boulevard", ProgressionRules.unlock_level("road:boulevard", ms), ms),
		"a new town builds streets; boulevards come later")
	_check(ProgressionRules.is_unlocked("bulldoze", 0, ms), "ids no milestone lists are always open")
	_check(ProgressionRules.area_half(0, ms, 2000.0) < ProgressionRules.area_half(ms.size() - 1, ms, 2000.0)
		and is_equal_approx(ProgressionRules.area_half(ms.size() - 1, ms, 2000.0), 2000.0), "the buildable area grows to the whole map")
	_check(is_equal_approx(ProgressionRules.progress(650, 1, ms), (650.0 - 300.0) / 700.0) and ProgressionRules.progress(10, ms.size() - 1, ms) == 1.0,
		"progress to the next milestone")
	# Every unlock id names something that exists.
	var roads: Dictionary = DataLoader.load_json("res://data/roads.json")["types"]
	var zones: Dictionary = DataLoader.load_json("res://data/zones.json")["types"]
	var items := {}
	var catalog: Dictionary = DataLoader.load_json("res://data/catalog.json")
	for it: Dictionary in catalog["items"] + catalog.get("production", []) + catalog.get("leisure", []):
		items["item:" + str(it["id"])] = true
	for it: Dictionary in DataLoader.load_json("res://data/services.json")["types"]:
		items["svc:" + str(it["id"])] = true
	var transit: Dictionary = DataLoader.load_json("res://data/transit.json")["types"]
	var bad := []
	for m: Dictionary in ms:
		for id: String in m["unlocks"]:
			var parts := id.split(":")
			var ok := id == "districts" or items.has(id) or (parts[0] == "road" and roads.has(parts[1])) \
				or (parts[0] == "zone" and zones.has(parts[1])) or (parts[0] == "transit" and transit.has(parts[1]))
			if not ok:
				bad.append(id)
	_check(bad.is_empty(), "every unlock names a real road, zone, item or service %s" % [bad])


func _test_weather_traffic() -> void:
	var cfg := _traffic_cfg()
	var g := _graph()
	g.commit_road(g.plan_road(Vector2(0, 7000), Vector2(400, 7000), null), "street")
	var tg := TrafficGraph.build(g, _roads()["types"], cfg)
	var ones := TrafficRules.factors_for(tg, PackedFloat32Array(), cfg)
	var dry := TrafficRules.edge_costs(tg, ones, cfg)
	var wet_cfg := cfg.duplicate(true)
	wet_cfg["weather_speed"] = 0.8
	var wet := TrafficRules.edge_costs(tg, ones, wet_cfg)
	_check(wet[0] > dry[0] * 1.2, "rain slows the drive (%.1f s vs %.1f s)" % [wet[0], dry[0]])
	var volumes := PackedFloat32Array([600.0 * 8.0, 0.0])
	var cap_cfg := cfg.duplicate(true)
	cap_cfg["weather_capacity"] = 0.8
	_check(TrafficRules.factors_for(tg, volumes, cap_cfg)[0] < TrafficRules.factors_for(tg, volumes, cfg)[0],
		"a busy road jams sooner in bad weather")
	var w: Dictionary = DataLoader.load_json("res://data/weather.json")
	var months: Array = w["season_of_month"]
	var weights: Dictionary = w["season_weights"]
	_check(months.size() == 12 and months.all(func(s): return weights.has(s)) and (w["autumn_by_month"] as Array).size() == 12
		and not (weights["summer"] as Dictionary).has("snow") and (weights["winter"] as Dictionary).has("snow"),
		"every month has a season; snow only in winter")


func _test_highway_bridge() -> void:
	var g := _graph()
	g.commit_road(g.plan_road(Vector2(0, 0), Vector2(160, 0), null), "highway")
	_check(_zone_grid(g).size() == 0, "nothing is zoned along a highway")
	# A road across the river near the map centre runs partly over water.
	var wet := MapWater.shared().curve_water_length(Vector2(100, -880), Vector2(100, -1080), Vector2(100, -1280))
	var dry := MapWater.shared().curve_water_length(Vector2(100, 0), Vector2(100, 100), Vector2(100, 200))
	_check(wet > 60.0 and wet < 160.0 and dry == 0.0, "the bridge part of a river crossing is measured (%.0f m)" % wet)
	var roads: Dictionary = DataLoader.load_json("res://data/roads.json")
	var mesh: Dictionary = roads["mesh"]
	var bg := _graph()
	bg.commit_road(bg.plan_road(Vector2(100, -880), Vector2(100, -1280), null), "street")
	var parts := RoadMeshBuilder.build_segment(bg, bg.segments.keys()[0], roads["types"], mesh)
	var top := -INF
	var verts: PackedVector3Array = parts._get_arrays(RoadMeshBuilder.ASPHALT)["v"]
	for v in verts:
		top = maxf(top, v.y)
	_check(top > float(mesh["asphalt_height_m"]) + 0.1, "the deck rises above the water on a bridge")


func _test_resources() -> void:
	var data: Dictionary = DataLoader.load_json("res://data/resources.json")
	var rm := ResourceMap.new(data["fields"])
	var again := ResourceMap.new(data["fields"])
	var found := {}
	var in_range := true
	for key: String in data["types"]:
		var field := str(data["types"][key]["field"])
		for i in 400:
			var p := Vector2(-1900.0 + (i % 20) * 200.0, -1900.0 + (i / 20) * 200.0)
			var r := rm.richness(field, p)
			if r < 0.0 or r > 1.0 or r != again.richness(field, p):
				in_range = false
			if r > 0.3:
				found[key] = true
	_check(in_range, "resource richness is 0..1 and the same map every time")
	_check(found.size() == (data["types"] as Dictionary).size(), "every resource can be found somewhere on the map %s" % [found.keys()])
	var catalog: Dictionary = DataLoader.load_json("res://data/catalog.json")
	var linked := true
	for it: Dictionary in catalog["production"]:
		if not (data["types"] as Dictionary).has(str(it["extractor"])):
			linked = false
	_check(linked, "every production site extracts a known resource")


func _test_city_life() -> void:
	var cfg := DataLoader.load_json("res://data/life.json")
	var lv: Dictionary = cfg["land_value"]
	var plain := CityLifeRules.land_value({}, lv)
	_check(is_equal_approx(plain, float(lv["base"])), "land value: bare land is the base value")
	var nice := CityLifeRules.land_value({"park": 1.0, "water": 1.0, "transit": 1.0, "services": 1.0}, lv)
	var bad := CityLifeRules.land_value({"pollution": 1.0, "noise": 1.0, "crime": 1.0}, lv)
	_check(nice > plain + 0.4 and nice <= 1.0, "land value: park, shore, metro and services raise it")
	_check(bad < plain and bad >= 0.0, "land value: pollution, noise and crime lower it")
	_check(is_equal_approx(CityLifeRules.closeness(0.0, 100.0), 1.0) and CityLifeRules.closeness(150.0, 100.0) == 0.0, "land value: closeness fades to 0 at the radius")
	_check(CityLifeRules.level_requirement(5, lv) > CityLifeRules.level_requirement(4, lv) and CityLifeRules.level_requirement(3, lv) == 0.0, "land value: top levels need valuable land")
	var cr: Dictionary = cfg["crime"]
	var slum := CityLifeRules.crime({"floors": 30, "happiness": 10.0, "unemployment": 0.3, "abandoned": 0.5, "police": 0.0}, cr)
	var policed := CityLifeRules.crime({"floors": 30, "happiness": 10.0, "unemployment": 0.3, "abandoned": 0.5, "police": 1.0}, cr)
	var calm := CityLifeRules.crime({"floors": 1, "happiness": 90.0, "unemployment": 0.0, "police": 0.0}, cr)
	_check(slum > 0.6, "crime: dense, unhappy, jobless, run-down place is high (%.2f)" % slum)
	_check(policed < slum * 0.3, "crime: police coverage cuts it")
	_check(calm < 0.2, "crime: a happy house is calm")
	_check(is_equal_approx(CityLifeRules.smooth(0.0, 1.0, 0.5), 0.5), "crime: moves half way per month")
	var fc: Dictionary = cfg["fire"]
	_check(CityLifeRules.fire_state(1.0, 1.0, fc) == "burning", "fire: still burning at first")
	_check(CityLifeRules.fire_state(float(fc["put_out_seconds"]) + 0.1, 1.0, fc) == "out", "fire: full coverage puts it out quickly")
	_check(CityLifeRules.fire_state(float(fc["burn_down_seconds"]), 0.0, fc) == "down", "fire: no fire station, it burns down")
	_check(CityLifeRules.fire_state(float(fc["burn_down_seconds"]) - 1.0, 0.05, fc) == "burning", "fire: weak coverage arrives too late")
	var mc: Dictionary = cfg["missions"]
	var s := {"population": 1000, "happiness": 60.0, "crime": 0.3, "land_value": 0.4, "parks": 2, "transit_lines": 1, "net": 5000.0, "coverage": 0.5}
	for kind: String in ["population", "happiness", "crime", "land_value", "parks", "transit", "budget", "services"]:
		var m := CityLifeRules.make_mission(kind, s, mc)
		_check(not m.is_empty() and CityLifeRules.mission_progress(m, s) < 1.0, "mission %s: offered and not done yet" % kind)
	var pm := CityLifeRules.make_mission("population", s, mc)
	_check(CityLifeRules.mission_progress(pm, {"population": int(pm["target"])}) >= 1.0, "mission: done when the target is reached")
	_check(CityLifeRules.make_mission("crime", {"population": 100, "crime": 0.5}, mc).is_empty(), "mission: crime goals wait for a bigger town")
	_check(CityLifeRules.mission_reward(100000, mc) == int(mc["reward_max"]), "mission: reward is capped")
	_check(not CityLifeRules.tutorial_done("road", {"roads_built": 0}) and CityLifeRules.tutorial_done("road", {"roads_built": 1}), "tutorial: road step")
	_check(CityLifeRules.tutorial_done("jobs", {"com_cells": 4, "ind_cells": 4}) and not CityLifeRules.tutorial_done("jobs", {"com_cells": 4}), "tutorial: jobs step needs both")


func _test_save_files() -> void:
	var dir := "user://test_saves"
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir + "/city.save"
	var state := {"version": 1, "time": {"minute": 600.0}, "roads": {"nodes": []}, "economy": {"balance": 1234}}
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_var(state)
	f.close()
	var back := SaveFormat.read_state(path, 1)
	_check(not back.is_empty() and int((back["economy"] as Dictionary)["balance"]) == 1234, "save: a city file reads back")
	var older := SaveFormat.read_state(path, 3)
	_check(int(older.get("version", 0)) == 3, "save: an older save is brought up to the current version")
	_check(SaveFormat.read_state(path, 0).is_empty(), "save: a save from a newer game is refused, not changed")
	var junk := FileAccess.open(dir + "/junk.save", FileAccess.WRITE)
	junk.store_var({"hello": 1})
	junk.close()
	_check(SaveFormat.read_state(dir + "/junk.save", 1).is_empty(), "save: a file that is not a city is refused")
	var empty := FileAccess.open(dir + "/empty.save", FileAccess.WRITE)
	empty.close()
	_check(SaveFormat.read_state(dir + "/empty.save", 1).is_empty(), "save: an empty file is refused")
	_check(SaveFormat.read_state(dir + "/missing.save", 1).is_empty(), "save: a missing file is refused")
	for name in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + "/" + name)


func _test_junction_conflicts() -> void:
	var straight_ns := PackedVector2Array([Vector2(0, -6), Vector2(0, 0), Vector2(0, 6)])
	var straight_we := PackedVector2Array([Vector2(-6, 1), Vector2(0, 1), Vector2(6, 1)])
	var right_turn := PackedVector2Array([Vector2(-6, 3), Vector2(-4, 4), Vector2(-3, 6)])
	_check(TrafficRules.paths_conflict(straight_ns, straight_we, false), "crossing paths through a junction conflict")
	_check(not TrafficRules.paths_conflict(straight_ns, right_turn, false), "a tight right turn clear of a straight path does not")
	_check(TrafficRules.paths_conflict(right_turn, PackedVector2Array([Vector2(5, 3), Vector2(-3, 6)]), true), "paths merging into the same lane conflict")
	var same_lane := PackedVector2Array([Vector2(0, -6), Vector2(2, 0), Vector2(6, 2)])
	_check(not TrafficRules.paths_conflict(straight_ns, same_lane, false), "paths leaving the same lane are a queue, not a conflict")


func _test_update_rules() -> void:
	var release := {
		"body": "Otomatik derleme: ccr-36f23ef9-qlqpvv @ 4d009fc. Debug imzalı APK (arm64-v8a).",
		"assets": [
			{"name": "SehirSim.apk", "label": "", "browser_download_url": "https://example/apk"},
			{"name": "CityLand-Kurulum.exe", "label": "CityLand-Kurulum 4d009fc", "browser_download_url": "https://example/exe"},
		],
	}
	_check(UpdateRules.remote_commit(release, "android") == "4d009fc", "phone build commit read from the release notes")
	_check(UpdateRules.remote_commit(release, "windows") == "4d009fc", "PC build commit read from the installer label")
	_check(UpdateRules.asset_url(release, "CityLand-Kurulum.exe") == "https://example/exe", "installer link found")
	_check(UpdateRules.is_newer("080afcc", "4d009fc"), "a different build on the release is an update")
	_check(not UpdateRules.is_newer("4d009fc", "4d009fc"), "the same build is not")
	_check(not UpdateRules.is_newer("dev", "4d009fc"), "an editor run never asks to update")
	_check(not UpdateRules.is_newer("4d009fc", ""), "no installer on the release yet: no update")
	_check(UpdateRules.remote_commit({"assets": [{"name": "CityLand-Kurulum.exe", "label": ""}]}, "windows") == "", "an installer without a label is ignored")
