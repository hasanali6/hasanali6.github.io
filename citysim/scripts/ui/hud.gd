extends CanvasLayer
## City-builder HUD in the familiar mobile layout: resource pills top-left,
## clock and speed top-centre, money and settings top-right, quick buttons on
## the left edge, a big round build button bottom-right that opens the build
## category tray. Built in code; look comes from UiStyle.
## All touch targets are at least MIN_TOUCH (≈48 dp on a 1080p phone).

const MIN_TOUCH := 84.0
const FONT_SIZE := 24
const BADGE := 56.0
const BUILD_SIZE := 128.0
const TRAY_BUTTON := 88.0
const TOAST_SECONDS := 2.6
const TRAY_FADE := 0.15
const BACK_EXIT_WINDOW := 2.0

## Build tray categories: [label key, icon, colour].
const BUILD_TOOLS: Array = [
	["TOOL_ROADS", "route", UiStyle.SLATE],
	["TOOL_BUILDINGS", "building-2", UiStyle.ORANGE],
	["TOOL_ZONING", "grid-3x3", UiStyle.GREEN],
	["TOOL_SERVICES", "shield-plus", UiStyle.RED],
	["TOOL_UTILITIES", "zap", UiStyle.GOLD],
	["TOOL_TRANSIT", "bus", UiStyle.BLUE],
	["TOOL_DISTRICTS", "map", UiStyle.PURPLE],
	["TOOL_PRODUCTION", "factory", Color(0.8, 0.58, 0.12)],
	["TOOL_LEISURE", "flower-2", Color(0.2, 0.62, 0.4)],
	["TOOL_BULLDOZE", "trash-2", UiStyle.RED],
]
## Info overlay layers: [key, label key, colour].
const OVERLAYS: Array = [
	["power", "SVC_CAT_POWER", UiStyle.GOLD], ["water", "SVC_CAT_WATER", UiStyle.BLUE],
	["health", "SVC_CAT_HEALTH", UiStyle.RED], ["education", "SVC_CAT_EDUCATION", UiStyle.PURPLE],
	["police", "SVC_CAT_POLICE", UiStyle.BLUE], ["fire", "SVC_CAT_FIRE", UiStyle.ORANGE],
	["garbage", "SVC_CAT_GARBAGE", UiStyle.GREEN], ["deathcare", "SVC_CAT_DEATHCARE", UiStyle.SLATE],
	["pollution", "OVERLAY_POLLUTION", UiStyle.SLATE], ["happiness", "OVERLAY_HAPPINESS", UiStyle.GREEN],
	["land_value", "OVERLAY_LAND_VALUE", UiStyle.GOLD], ["crime", "OVERLAY_CRIME", UiStyle.RED],
	["traffic", "OVERLAY_TRAFFIC", UiStyle.ORANGE], ["transit", "OVERLAY_TRANSIT", UiStyle.BLUE],
	["resources", "OVERLAY_RESOURCES", UiStyle.GOLD],
]
## Speed buttons: [icon, badge text].
const SPEEDS: Array = [["pause", ""], ["play", ""], ["fast-forward", "2"], ["fast-forward", "3"]]

var _layer: Control
var _safe: MarginContainer
var _clock_label: Label
var _date_label: Label
var _weather_icon: TextureRect
var _season_label: Label
var _population_label: Label
var _happiness_label: Label
var _money_label: Label
var _perf_label: Label
var _updater: UpdateChecker
var _update_btn: Button
var _update_info: Dictionary = {}
var _update_manual: bool = false
var _city_label: Label
var _city_name_edit: LineEdit
var _perf_card: PanelContainer
var _perf_text: Label
var _perf_timer: float = 0.0
var _speed_buttons: Array[Button] = []
var _build_button: Button
var _tray: PanelContainer
var _tray_tween: Tween
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_timer: float = 0.0
var _settings_panel: PanelContainer
var _settings_scroll: ScrollContainer
var _info_panel: PanelContainer
var _info_label: Label
var _info_title: Label
var _time_slider: HSlider
var _time_dragging: bool = false
var _quality_buttons: Dictionary = {}
var _grid_check: CheckButton
var _road_panel: PanelContainer
var _road_type_buttons: Dictionary = {}
var _road_mode_buttons: Dictionary = {}
var _undo_button: Button
var _confirm_bar: PanelContainer
var _confirm_label: Label
var _confirm_yes: Button
var _proposal_node: String = "RoadTool"
var _road_type: String = ""
var _road_mode: String = "straight"
var _zone_panel: PanelContainer
var _zone_buttons: Dictionary = {}
var _zone_mode_buttons: Dictionary = {}
var _zone_key: String = ""
var _zone_mode: String = "brush"
var _building_shown_frame: int = -1
var _cost_pill: PanelContainer
var _economy: EconomyPanel
var _catalog: CatalogPanel
var _saves: SavesPanel
var _cheats: CheatsPanel
var _missions: MissionsPanel
var _info_demolish: Button
var _info_empty: Button
var _empty_ready: bool = false
var _photo_ui: Control
var _info_building: int = -1
var _log_card: PanelContainer
var _log_rows: VBoxContainer
var _log: Array = []                 # [{text, when, pos}], newest first
var _pending_pos: Variant = null     # place of the notification about to come
const LOG_SIZE := 60
var _tutorial: PanelContainer
var _tutorial_label: Label
var _transit_panel: TransitPanel
var _district_panel: DistrictPanel
var _rci: RciBars
var _money_delta: Label
var _cost_label: Label
var _cost_ok_badge: Control
var _cost_bad_badge: Control
var _last_back_press: float = -INF
var _overlay_panel: PanelContainer
var _overlay_buttons: Dictionary = {}
var _overlay_legend: Label
var _overlay_key: String = ""
var _tray_locks: Dictionary = {}       # tray button -> unlock id
var _mode_toggle: Control
var _mode_button: Button
var _mode_caption: Label
var _cell_size: float
var _playable_half: float


func _ready() -> void:
	_cell_size = GameData.num("map/cell_size_m")
	_playable_half = GameData.num("map/playable_size_m") * 0.5

	_safe = MarginContainer.new()
	_safe.set_anchors_preset(Control.PRESET_FULL_RECT)
	_safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe.theme = UiStyle.build_theme(FONT_SIZE)
	add_child(_safe)
	_photo_ui = _build_photo_ui()
	add_child(_photo_ui)
	_layer = Control.new()
	_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe.add_child(_layer)
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)

	_place(_build_resources(), Vector2(0, 0), Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_END)
	_place(_build_time_controls(), Vector2(0.5, 0), Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_END)
	_place(_build_top_right(), Vector2(1, 0), Control.GROW_DIRECTION_BEGIN, Control.GROW_DIRECTION_END)
	_place(_build_left_column(), Vector2(0, 0.5), Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BOTH)
	_place(_build_build_button(), Vector2(1, 1), Control.GROW_DIRECTION_BEGIN, Control.GROW_DIRECTION_BEGIN)
	_mode_toggle = _build_mode_toggle()
	_place(_mode_toggle, Vector2(1, 0.5), Control.GROW_DIRECTION_BEGIN, Control.GROW_DIRECTION_BOTH)
	_tray = _build_tray()
	_road_panel = _build_road_panel()
	_place(_road_panel, Vector2(0.5, 1), Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN)
	_zone_panel = _build_zone_panel()
	_place(_zone_panel, Vector2(0.5, 1), Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN)
	_catalog = CatalogPanel.new(FONT_SIZE, MIN_TOUCH, _close_catalog)
	_overlay_panel = _build_overlay_panel()
	# Beside the left buttons, so the city stays visible under the colours.
	_place(_overlay_panel, Vector2(0, 0.5), Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BOTH, Vector2(MIN_TOUCH + 26, 70))
	_place(_catalog.panel, Vector2(0.5, 1), Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN)
	_transit_panel = TransitPanel.new(get_parent().get_node("TransitSystem"), FONT_SIZE, MIN_TOUCH, _close_transit_panel)
	_place(_transit_panel.panel, Vector2(0.5, 1), Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN)
	_district_panel = DistrictPanel.new(get_parent().get_node("DistrictSystem"), FONT_SIZE, MIN_TOUCH, _close_district_panel)
	_place(_district_panel.panel, Vector2(0.5, 1), Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN)
	_rci = _build_rci()
	_place(_rci.get_parent(), Vector2(0, 0), Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_END, Vector2(0, 96))
	_cost_pill = _build_cost_pill()
	_layer.add_child(_cost_pill)
	_place(_tray, Vector2(1, 1), Control.GROW_DIRECTION_BEGIN, Control.GROW_DIRECTION_BEGIN, Vector2(-BUILD_SIZE - 16, 0))
	_perf_label = _build_perf_label()
	_place(_perf_label, Vector2(0, 1), Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BEGIN)
	_toast_panel = _build_toast()
	_place(_toast_panel, Vector2(0.5, 0), Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_END, Vector2(0, 150))
	_settings_panel = _build_settings_panel()
	_place(_settings_panel, Vector2(0.5, 0.5), Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BOTH)
	_fit_settings_scroll()
	_info_panel = _build_info_panel()
	_place(_info_panel, Vector2(0.5, 0.5), Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BOTH)
	_economy = EconomyPanel.new(FONT_SIZE, MIN_TOUCH)
	_place(_economy.card, Vector2(0.5, 0.5), Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BOTH)
	_saves = SavesPanel.new(get_parent().get_node("SaveSystem"), FONT_SIZE, MIN_TOUCH)
	_place(_saves.card, Vector2(0.5, 0.5), Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BOTH)
	_cheats = CheatsPanel.new(FONT_SIZE, MIN_TOUCH)
	_place(_cheats.card, Vector2(0.5, 0.5), Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BOTH)
	_missions = MissionsPanel.new(get_parent().get_node("CityLifeSystem"), FONT_SIZE, MIN_TOUCH)
	_place(_missions.card, Vector2(0.5, 0.5), Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BOTH)
	_log_card = _build_log_card()
	_place(_log_card, Vector2(0.5, 0.5), Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BOTH)
	_perf_card = _build_perf_card()
	_place(_perf_card, Vector2(0.5, 0.5), Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BOTH)
	_tutorial = _build_tutorial()
	_place(_tutorial, Vector2(0.5, 0), Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_END, Vector2(0, 230))
	EventBus.life_changed.connect(_refresh_tutorial)
	_refresh_tutorial.call_deferred()

	EventBus.speed_changed.connect(_on_speed_changed)
	EventBus.ground_long_pressed.connect(_on_ground_long_pressed)
	# Dragging a held building away: its card makes room for the preview.
	EventBus.building_drag.connect(func(phase: int, _p: Vector2, _id: int) -> void:
		if phase == GestureTracker.Pointer.DOWN:
			_info_panel.visible = false)
	EventBus.notification_posted.connect(func(c: String, text: String) -> void:
		show_toast(text)
		_log_note(c, text))
	EventBus.notification_located.connect(func(p: Vector2) -> void: _pending_pos = p)
	EventBus.graphics_preset_changed.connect(_on_preset_changed)
	EventBus.tapped.connect(func(_p: Vector2) -> void: _set_tray_open(false))
	EventBus.money_changed.connect(func(balance: int) -> void: _money_label.text = UiStyle.format_int(balance))
	EventBus.road_preview_changed.connect(_on_road_preview)
	_confirm_bar = _build_confirm_bar()
	_place(_confirm_bar, Vector2(0.5, 0.0), Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_END, Vector2(0, 190))
	_build_updater()
	EventBus.road_proposal_changed.connect(_on_road_proposal)
	EventBus.building_inspected.connect(_on_building_inspected)
	EventBus.city_stats_changed.connect(_on_city_stats)
	EventBus.demand_changed.connect(func(d: Dictionary) -> void: _rci.set_values(d))
	EventBus.budget_settled.connect(_on_budget)
	# While placing a service, show its coverage like city builders do.
	EventBus.build_tool_selected.connect(func(tool: String, options: Dictionary) -> void:
		var item: Dictionary = options.get("item", {})
		if tool == "place" and item.has("category"):
			_select_overlay(str(item["category"]))
		elif tool == "place" and item.has("extractor"):
			_select_overlay("resources")
		elif tool == "place" and not _overlay_panel.visible:
			_select_overlay(""))
	EventBus.road_inspected.connect(_on_road_inspected)
	EventBus.traffic_updated.connect(func() -> void:
		if _overlay_panel.visible:
			_refresh_overlay_legend())
	EventBus.services_changed.connect(func() -> void:
		if _overlay_panel.visible:
			_refresh_overlay_legend())
	EventBus.progression_changed.connect(_refresh_locks)
	EventBus.build_tool_selected.connect(func(tool: String, _o: Dictionary) -> void: _mode_toggle.visible = tool != "")
	EventBus.camera_mode_changed.connect(_on_camera_mode)
	EventBus.weather_changed.connect(_on_weather)
	_on_weather(WeatherSystem.info())
	_on_speed_changed(TimeSystem.get_speed_index())
	_on_preset_changed(GraphicsSettings.current_preset)
	_refresh_locks()


func _process(delta: float) -> void:
	PerfMeter.begin("hud")
	_frame_work(delta)
	PerfMeter.end("hud")


func _frame_work(delta: float) -> void:
	# Only touch label text when it changes; re-layout every frame is wasted work.
	_set_text(_clock_label, TimeSystem.get_clock_text())
	_set_text(_date_label, TimeSystem.get_date_text())
	_perf_timer -= delta
	if _perf_card.visible and _perf_timer <= 0.0:
		_fill_perf()
	if _perf_label.visible and _perf_timer <= 0.0:
		var hz := GraphicsSettings.get_refresh_hz()
		_set_text(_perf_label, tr("LABEL_PERF") % [
			Engine.get_frames_per_second(), GraphicsSettings.get_gpu_ms(), GraphicsSettings.get_cpu_ms(),
			("%d Hz" % roundi(hz)) if hz > 0.0 else "? Hz", roundi(GraphicsSettings.get_render_scale() * 100.0)])
	if _perf_timer <= 0.0:
		# Numbers that change every frame re-lay out the label: a few times a second is plenty.
		_perf_timer = 0.3
	if _tutorial_label != null and _tutorial_label.text != "":
		# The tutorial steps aside while a menu card is open.
		var card_open := _settings_panel.visible or _info_panel.visible or _economy.card.visible or _missions.card.visible or _perf_card.visible \
			or _saves.card.visible or _cheats.card.visible or _cost_pill.visible or _confirm_bar.visible or _log_card.visible
		_tutorial.visible = not card_open
	if _toast_timer > 0.0:
		_toast_timer -= delta
		_toast_panel.modulate.a = clampf(_toast_timer / 0.4, 0.0, 1.0)
		_toast_panel.visible = _toast_timer > 0.0
	if _settings_panel.visible and not _time_dragging:
		_time_slider.set_value_no_signal(TimeSystem.get_visual_hour())


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_back_requested()


## PC: Esc closes the open panel (never quits), B opens the build menu,
## L the layers, G the missions, H hides the interface (photo).
func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or key.ctrl_pressed:
		return
	match key.physical_keycode:
		KEY_ESCAPE:
			_on_back_requested(false)
		KEY_B:
			_set_tray_open(not _tray.visible)
		KEY_L:
			if _overlay_panel.visible:
				_close_overlay_panel()
			else:
				_open_overlay_panel()
		KEY_G:
			_missions.card.visible = not _missions.card.visible
			if _missions.card.visible:
				_missions.open()
		KEY_H:
			_set_photo_mode(not _photo_ui.visible)
		KEY_P:
			if _photo_ui.visible:
				_take_photo()
		KEY_N:
			if _log_card.visible:
				_log_card.visible = false
			else:
				_open_log()
		_:
			return
	get_viewport().set_input_as_handled()


func show_toast(text: String) -> void:
	_toast_label.text = text
	_toast_panel.visible = true
	_toast_panel.modulate.a = 1.0
	_toast_timer = TOAST_SECONDS


# --- Layout helpers ---------------------------------------------------------

## Anchors a control to a point of the safe area and lets it grow from there.
func _place(control: Control, anchor: Vector2, grow_h: Control.GrowDirection,
		grow_v: Control.GrowDirection, offset: Vector2 = Vector2.ZERO) -> void:
	_layer.add_child(control)
	control.anchor_left = anchor.x
	control.anchor_right = anchor.x
	control.anchor_top = anchor.y
	control.anchor_bottom = anchor.y
	control.offset_left = offset.x
	control.offset_right = offset.x
	control.offset_top = offset.y
	control.offset_bottom = offset.y
	control.grow_horizontal = grow_h
	control.grow_vertical = grow_v


func _set_text(label: Label, text: String) -> void:
	if label.text != text:
		label.text = text


func _label(text: String, size: int = FONT_SIZE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Resource pill: coloured icon badge + value.
func _pill(icon_name: String, color: Color, min_width: float) -> Array:
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	pill.add_child(row)
	row.add_child(UiStyle.badge(icon_name, color, BADGE))
	var value := _label("")
	value.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	value.custom_minimum_size.x = min_width
	row.add_child(value)
	return [pill, value]


# --- Sections ---------------------------------------------------------------

func _build_resources() -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	var pop := _pill("users", UiStyle.BLUE, 70)
	_population_label = pop[1]
	_population_label.text = UiStyle.format_int(0)
	row.add_child(pop[0])
	var happy := _pill("smile", UiStyle.GREEN, 50)
	_happiness_label = happy[1]
	# Happiness is computed from Phase 4 on; until then there is nothing to show.
	_happiness_label.text = "—"
	row.add_child(happy[0])
	return row


func _build_time_controls() -> Control:
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 8)
	var clock_pill := PanelContainer.new()
	clock_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var clock_box := UiStyle.pill_box()
	clock_box.content_margin_left = 22
	clock_pill.add_theme_stylebox_override("panel", clock_box)
	var clock_row := HBoxContainer.new()
	clock_row.add_theme_constant_override("separation", 12)
	clock_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_city_label = _label("", FONT_SIZE - 2)
	_city_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_city_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.45))
	_city_label.text = ProgressionSystem.city_name
	EventBus.city_renamed.connect(func(n: String) -> void:
		_city_label.text = n
		if _city_name_edit != null and not _city_name_edit.has_focus():
			_city_name_edit.text = n)
	clock_row.add_child(_city_label)
	_clock_label = _label("", FONT_SIZE + 6)
	_clock_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_date_label = _label("", FONT_SIZE - 4)
	_date_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	clock_row.add_child(_clock_label)
	clock_row.add_child(_date_label)
	_weather_icon = TextureRect.new()
	_weather_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_weather_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_weather_icon.custom_minimum_size = Vector2(34, 34)
	_weather_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clock_row.add_child(_weather_icon)
	_season_label = _label("", FONT_SIZE - 6)
	_season_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	clock_row.add_child(_season_label)
	clock_pill.add_child(clock_row)
	col.add_child(clock_pill)

	var speeds := HBoxContainer.new()
	speeds.alignment = BoxContainer.ALIGNMENT_CENTER
	speeds.add_theme_constant_override("separation", 8)
	var group := ButtonGroup.new()
	for i in SPEEDS.size():
		var b := UiStyle.round_button(SPEEDS[i][0], UiStyle.SLATE, MIN_TOUCH * 0.82, true, UiStyle.GREEN)
		b.custom_minimum_size = Vector2(MIN_TOUCH, MIN_TOUCH * 0.82)
		b.button_group = group
		b.pressed.connect(TimeSystem.set_speed_index.bind(i))
		if SPEEDS[i][1] != "":
			var tag := _label(SPEEDS[i][1], FONT_SIZE - 6)
			tag.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
			tag.position -= Vector2(10, 30)
			b.add_child(tag)
		_speed_buttons.append(b)
		speeds.add_child(b)
	col.add_child(speeds)
	return col


func _build_top_right() -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	var money := _pill("coins", UiStyle.GOLD, 120)
	_money_label = money[1]
	_money_label.text = UiStyle.format_int(EconomySystem.balance)
	# Monthly net under the balance, like the treasury line in city builders.
	var value_col := VBoxContainer.new()
	value_col.add_theme_constant_override("separation", -6)
	var parent := _money_label.get_parent()
	parent.remove_child(_money_label)
	value_col.add_child(_money_label)
	_money_delta = _label("", FONT_SIZE - 8)
	_money_delta.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	value_col.add_child(_money_delta)
	parent.add_child(value_col)
	money[0].size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(money[0])
	var settings := UiStyle.round_button("settings", UiStyle.SLATE, MIN_TOUCH)
	settings.pressed.connect(func() -> void:
		_info_panel.visible = false
		_set_tray_open(false)
		_settings_panel.visible = not _settings_panel.visible)
	row.add_child(settings)
	return row


func _build_left_column() -> Control:
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 14)
	var overlays := UiStyle.round_button("layers", UiStyle.TEAL, MIN_TOUCH)
	overlays.pressed.connect(func() -> void:
		if _overlay_panel.visible:
			_close_overlay_panel()
		else:
			_open_overlay_panel())
	col.add_child(overlays)
	# Camera helpers: turn 45° either way, tilt the view up or down.
	var cam_grid := GridContainer.new()
	cam_grid.columns = 2
	cam_grid.add_theme_constant_override("h_separation", 6)
	cam_grid.add_theme_constant_override("v_separation", 6)
	for entry: Array in [["rotate-ccw", "rotate", -PI / 4.0], ["rotate-cw", "rotate", PI / 4.0], ["chevron-up", "tilt", -50.0], ["chevron-down", "tilt", 50.0]]:
		var cb := UiStyle.round_button(entry[0], UiStyle.SLATE, MIN_TOUCH * 0.62)
		var kind: String = entry[1]
		var amount: float = entry[2]
		cb.pressed.connect(func() -> void:
			if kind == "rotate":
				EventBus.rotate_requested.emit(amount)
			else:
				EventBus.tilt_requested.emit(amount))
		cam_grid.add_child(cb)
	var economy := UiStyle.round_button("chart-no-axes-column", UiStyle.GREEN, MIN_TOUCH)
	economy.pressed.connect(func() -> void:
		_settings_panel.visible = false
		_info_panel.visible = false
		_set_tray_open(false)
		_economy.open())
	# Economy and missions side by side, so the column stays as tall as before.
	var money_row := HBoxContainer.new()
	money_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	money_row.add_theme_constant_override("separation", 10)
	money_row.add_child(economy)
	var goals := UiStyle.round_button("trophy", UiStyle.GOLD, MIN_TOUCH * 0.8)
	goals.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	goals.pressed.connect(func() -> void:
		_settings_panel.visible = false
		_info_panel.visible = false
		_set_tray_open(false)
		_missions.open())
	money_row.add_child(goals)
	var bell := UiStyle.round_button("bell", UiStyle.ORANGE, MIN_TOUCH * 0.8)
	bell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bell.pressed.connect(func() -> void:
		_settings_panel.visible = false
		_info_panel.visible = false
		_set_tray_open(false)
		_open_log())
	money_row.add_child(bell)
	col.add_child(money_row)
	col.add_child(cam_grid)
	# Keep the round buttons round although the camera grid is wider.
	for child: Control in [overlays, money_row]:
		child.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return col


## Big switch on the right while a tool is open: build with one finger, or
## move the camera with one finger without closing the tool.
func _build_mode_toggle() -> Control:
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 0)
	col.visible = false
	_mode_button = UiStyle.round_button("pencil", UiStyle.ORANGE, MIN_TOUCH * 1.15)
	_mode_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_mode_button.pressed.connect(func() -> void: InputController.set_camera_mode(not InputController.camera_mode))
	col.add_child(_mode_button)
	_mode_caption = _label("MODE_BUILDING", FONT_SIZE - 6)
	_mode_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_mode_caption)
	# Undo the last build or demolition, whichever tool is open.
	var gap := Control.new()
	gap.custom_minimum_size.y = 14
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)
	var undo := UiStyle.round_button("rotate-ccw", UiStyle.SLATE, MIN_TOUCH)
	undo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	undo.pressed.connect(func() -> void: get_tree().current_scene.get_node("RoadTool").undo_last())
	undo.modulate.a = 0.45
	col.add_child(undo)
	var undo_caption := _label("UNDO", FONT_SIZE - 6)
	undo_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(undo_caption)
	EventBus.undo_changed.connect(func(n: int) -> void: undo.modulate.a = 1.0 if n > 0 else 0.45)
	return col


func _on_camera_mode(on: bool) -> void:
	_mode_button.icon = UiStyle.icon("move" if on else "pencil")
	var color := UiStyle.BLUE if on else UiStyle.ORANGE
	var lip := maxi(int(_mode_button.custom_minimum_size.x * 0.07), 3)
	var box := UiStyle.circle_box(color, _mode_button.custom_minimum_size.x, lip, false)
	var pad := int(_mode_button.custom_minimum_size.x * 0.24)
	box.set_content_margin_all(pad)
	_mode_button.add_theme_stylebox_override("normal", box)
	_mode_button.add_theme_stylebox_override("hover", box)
	_mode_caption.text = "MODE_CAMERA" if on else "MODE_BUILDING"
	show_toast(tr("NOTIFY_CAMERA_MODE") if on else tr("NOTIFY_BUILD_MODE"))


func _build_build_button() -> Control:
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", -10)
	_build_button = UiStyle.round_button("hard-hat", UiStyle.ORANGE, BUILD_SIZE, true, UiStyle.ORANGE.darkened(0.1))
	_build_button.toggled.connect(_set_tray_open)
	col.add_child(_build_button)
	var caption := _label("LABEL_BUILD", FONT_SIZE - 2)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(caption)
	return col


func _build_tray() -> PanelContainer:
	var tray := PanelContainer.new()
	tray.visible = false
	var box := UiStyle.pill_box()
	box.set_corner_radius_all(28)
	box.set_content_margin_all(14)
	tray.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	tray.add_child(row)
	for entry: Array in BUILD_TOOLS:
		var key: String = entry[0]
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		var b := UiStyle.round_button(entry[1], entry[2], TRAY_BUTTON)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		if key == "TOOL_ROADS":
			b.pressed.connect(_open_road_panel)
		elif key == "TOOL_BUILDINGS":
			b.pressed.connect(_open_catalog.bind("buildings"))
		elif key == "TOOL_SERVICES":
			b.pressed.connect(_open_catalog.bind("services"))
		elif key == "TOOL_UTILITIES":
			b.pressed.connect(_open_catalog.bind("utilities"))
		elif key == "TOOL_ZONING":
			b.pressed.connect(_open_zone_panel)
		elif key == "TOOL_PRODUCTION":
			b.pressed.connect(_open_catalog.bind("production"))
		elif key == "TOOL_LEISURE":
			b.pressed.connect(_open_catalog.bind("leisure"))
		elif key == "TOOL_BULLDOZE":
			# Demolish roads and buildings: the road panel in its bulldoze mode.
			b.pressed.connect(func() -> void:
				_open_road_panel()
				_select_road(_road_type, "bulldoze"))
		elif key == "TOOL_TRANSIT":
			b.pressed.connect(func() -> void:
				if not ProgressionSystem.warn_if_locked("transit:bus", "TOOL_TRANSIT"):
					_open_transit_panel())
			_tray_locks[b] = "transit:bus"
		elif key == "TOOL_DISTRICTS":
			b.pressed.connect(func() -> void:
				if not ProgressionSystem.warn_if_locked("districts", "TOOL_DISTRICTS"):
					_open_district_panel())
			_tray_locks[b] = "districts"
		else:
			b.pressed.connect(func() -> void: show_toast(tr("TOOL_LOCKED") % tr(key)))
		col.add_child(b)
		var caption := _label(key, FONT_SIZE - 6)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(caption)
		row.add_child(col)
	return tray


## The game looks for a newer build itself; when there is one a button
## appears under the clock (PC: download and install, phone: download APK).
func _build_updater() -> void:
	_updater = UpdateChecker.new()
	_updater.name = "UpdateChecker"
	add_child(_updater)
	_update_btn = UiStyle.chip_button("", UiStyle.GREEN.darkened(0.1), UiStyle.GREEN.darkened(0.3), Vector2(360, MIN_TOUCH * 0.75))
	_update_btn.toggle_mode = false
	_update_btn.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_update_btn.add_theme_font_size_override("font_size", FONT_SIZE - 4)
	_update_btn.visible = false
	_update_btn.pressed.connect(func() -> void:
		if _update_info.is_empty():
			return
		if str(_update_info["platform"]) == "windows":
			_update_btn.text = tr("UPDATE_DOWNLOADING") % 0
			_update_btn.disabled = true
		_updater.install(_update_info))
	_place(_update_btn, Vector2(0.5, 0.0), Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_END, Vector2(0, 268))
	_updater.found.connect(func(info: Dictionary) -> void:
		_update_info = info
		_update_btn.text = tr("UPDATE_READY_PC" if str(info["platform"]) == "windows" else "UPDATE_READY_PHONE") % str(info["commit"])
		_update_btn.visible = true
		_log_note("update", tr("UPDATE_FOUND")))
	_updater.progress.connect(func(f: float) -> void:
		_update_btn.text = tr("UPDATE_DOWNLOADING") % roundi(f * 100.0))
	_updater.checked.connect(func(newer: bool, error: String) -> void:
		if error != "":
			_update_btn.disabled = false
			if _update_manual or not _update_info.is_empty():
				show_toast(tr("UPDATE_FAILED"))
		elif _update_manual and not newer:
			show_toast(tr("UPDATE_NONE") if _updater.local_commit != "dev" else tr("UPDATE_DEV"))
		_update_manual = false)


func _version_text() -> String:
	var commit := str(GameData.value("build/commit"))
	var built := int(GameData.value("build/built_unix"))
	if commit == "dev" or built <= 0:
		return tr("VERSION_DEV")
	var d := Time.get_date_dict_from_unix_time(built)
	return tr("VERSION_TEXT") % [commit, "%02d.%02d.%d" % [d["day"], d["month"], d["year"]]]


func _build_perf_label() -> Label:
	var l := _label("", FONT_SIZE - 8)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	# A tap on the numbers opens the breakdown of where the frame time goes.
	l.mouse_filter = Control.MOUSE_FILTER_STOP
	l.gui_input.connect(func(e: InputEvent) -> void:
		if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed):
			_open_perf())
	return l


func _build_perf_card() -> PanelContainer:
	var parts := _card("PERF_TITLE", 700)
	var content: VBoxContainer = parts[1]
	content.add_child(_label("PERF_HINT", FONT_SIZE - 6))
	_perf_text = _label("", FONT_SIZE - 6)
	_perf_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	content.add_child(_perf_text)
	var card: PanelContainer = parts[0]
	card.visibility_changed.connect(func() -> void:
		PerfMeter.detailed = card.visible)
	return card


func _open_perf() -> void:
	PerfMeter.reset()
	_perf_card.visible = true
	_perf_timer = 0.0


func _fill_perf() -> void:
	var lines := PackedStringArray()
	var prims := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	lines.append(tr("PERF_HEAD") % [Engine.get_frames_per_second(), GraphicsSettings.get_gpu_ms(),
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, roundi(GraphicsSettings.get_render_scale() * 100.0),
		draws, roundi(prims / 1000.0), GraphicsSettings.current_preset])
	var rows: Array = PerfMeter.report()
	for i in mini(rows.size(), 16):
		var r: Array = rows[i]
		lines.append("%6.1f ms/sn  %5.2f ms  (%5.1f)  %s" % [r[1], r[2], r[3], r[0]])
	_perf_text.text = "\n".join(lines)


func _build_toast() -> PanelContainer:
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.visible = false
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	pill.add_child(row)
	row.add_child(UiStyle.badge("bell", UiStyle.ORANGE, BADGE * 0.8))
	_toast_label = _label("", FONT_SIZE - 2)
	_toast_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	row.add_child(_toast_label)
	return pill


## The events log card: the latest notifications (fires, crime, floods,
## missions...) with the date, and a button to fly to the place.
func _build_log_card() -> PanelContainer:
	var parts := _card("LOG_TITLE", 760)
	var content: VBoxContainer = parts[1]
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 430)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_log_rows = VBoxContainer.new()
	_log_rows.add_theme_constant_override("separation", 8)
	_log_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_log_rows)
	content.add_child(scroll)
	return parts[0]


func _log_note(category: String, text: String) -> void:
	var pos: Variant = _pending_pos
	_pending_pos = null
	# Saving happens every month: not worth a line.
	if category == "save" and pos == null:
		return
	_log.push_front({"text": text, "when": "%s %s" % [TimeSystem.get_date_text(), TimeSystem.get_clock_text()], "pos": pos})
	if _log.size() > LOG_SIZE:
		_log.resize(LOG_SIZE)
	if _log_card.visible:
		_fill_log()


func _open_log() -> void:
	_fill_log()
	_log_card.visible = true


func _fill_log() -> void:
	for child in _log_rows.get_children():
		_log_rows.remove_child(child)
		child.queue_free()
	if _log.is_empty():
		_log_rows.add_child(_label("LOG_EMPTY", FONT_SIZE - 6))
	for entry: Dictionary in _log:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var label := _label("%s  ·  %s" % [entry["when"], entry["text"]], FONT_SIZE - 8)
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		if entry["pos"] != null:
			var go := Button.new()
			go.text = "LOG_GO"
			go.focus_mode = Control.FOCUS_NONE
			go.custom_minimum_size = Vector2(110, MIN_TOUCH * 0.6)
			var p: Vector2 = entry["pos"]
			go.pressed.connect(func() -> void:
				_log_card.visible = false
				EventBus.focus_requested.emit(p))
			row.add_child(go)
		_log_rows.add_child(row)


## Photo mode: the whole interface goes away except two small buttons (take
## a picture, leave). Pictures go to Pictures/SehirSim.
func _build_photo_ui() -> Control:
	var bar := HBoxContainer.new()
	bar.visible = false
	bar.add_theme_constant_override("separation", 16)
	bar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bar.offset_left = -MIN_TOUCH * 2.6
	bar.offset_top = -MIN_TOUCH * 1.4
	bar.offset_right = -24
	bar.offset_bottom = -24
	var shot := UiStyle.round_button("camera", UiStyle.BLUE, MIN_TOUCH)
	shot.pressed.connect(_take_photo)
	bar.add_child(shot)
	var leave := UiStyle.round_button("x", UiStyle.RED, MIN_TOUCH)
	leave.pressed.connect(func() -> void: _set_photo_mode(false))
	bar.add_child(leave)
	return bar


func _set_photo_mode(on: bool) -> void:
	_safe.visible = not on
	_photo_ui.visible = on
	if on:
		show_toast(tr("NOTIFY_PHOTO_MODE"))


func _take_photo() -> void:
	_photo_ui.visible = false
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	_photo_ui.visible = true
	var dir := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if dir == "":
		dir = OS.get_user_data_dir()
	dir = dir.path_join("SehirSim")
	DirAccess.make_dir_recursive_absolute(dir)
	var stamp := Time.get_datetime_string_from_system(false, true).replace(":", "-").replace(" ", "_")
	var path := dir.path_join("sehir_%s.png" % stamp)
	if img != null and img.save_png(path) == OK:
		EventBus.sfx_requested.emit("ui_click")
		show_toast(tr("NOTIFY_PHOTO_SAVED") % path)
	else:
		show_toast(tr("NOTIFY_PHOTO_FAILED"))


## Tutorial step banner under the toast: "Adım 2/9 · what to do" + Skip.
func _build_tutorial() -> PanelContainer:
	var pill := PanelContainer.new()
	pill.visible = false
	var box := UiStyle.pill_box()
	box.bg_color = Color(0.13, 0.32, 0.5, 0.92)
	box.content_margin_left = 18
	box.content_margin_right = 10
	pill.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	pill.add_child(row)
	row.add_child(UiStyle.badge("graduation-cap", UiStyle.GOLD, BADGE * 0.8))
	_tutorial_label = _label("", FONT_SIZE - 6)
	_tutorial_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_tutorial_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tutorial_label.custom_minimum_size.x = 560
	row.add_child(_tutorial_label)
	var skip := UiStyle.round_button("x", UiStyle.SLATE, MIN_TOUCH * 0.62)
	skip.pressed.connect(func() -> void:
		get_parent().get_node("CityLifeSystem").skip_tutorial()
		show_toast(tr("TUT_SKIPPED")))
	row.add_child(skip)
	return pill


func _refresh_tutorial() -> void:
	var life: Node = get_parent().get_node("CityLifeSystem")
	var text: String = life.tutorial_text()
	_tutorial.visible = text != ""
	if text == "":
		_tutorial_label.text = ""
	else:
		var p: Vector2i = life.tutorial_progress()
		_tutorial_label.text = tr("TUT_STEP") % [p.x, p.y] + "  " + text
		_tutorial.reset_size()


## Light menu card with a coloured header, a title and a round close button.
func _card(title_key: String, width: float) -> Array:
	return UiStyle.card(title_key, width, FONT_SIZE, MIN_TOUCH)


func _build_settings_panel() -> PanelContainer:
	var parts := _card("SETTINGS_TITLE", 560)
	var outer: VBoxContainer = parts[1]
	_settings_scroll = ScrollContainer.new()
	_settings_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_settings_scroll.scroll_deadzone = 14
	_settings_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_scroll.custom_minimum_size = Vector2(0, 480)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_scroll.add_child(content)
	outer.add_child(_settings_scroll)
	content.add_child(_label("SETTINGS_CITY_NAME", FONT_SIZE - 2))
	_city_name_edit = LineEdit.new()
	_city_name_edit.text = ProgressionSystem.city_name
	_city_name_edit.max_length = 24
	_city_name_edit.custom_minimum_size.y = MIN_TOUCH * 0.8
	_city_name_edit.add_theme_font_size_override("font_size", FONT_SIZE - 2)
	_city_name_edit.text_submitted.connect(func(t: String) -> void:
		ProgressionSystem.set_city_name(t)
		_city_name_edit.release_focus())
	_city_name_edit.focus_exited.connect(func() -> void: ProgressionSystem.set_city_name(_city_name_edit.text))
	content.add_child(_city_name_edit)
	content.add_child(_label("SETTINGS_QUALITY", FONT_SIZE - 2))
	var q_row := HBoxContainer.new()
	q_row.add_theme_constant_override("separation", 10)
	var group := ButtonGroup.new()
	for preset in GraphicsSettings.get_preset_names():
		var b := Button.new()
		b.text = "QUALITY_" + preset.to_upper()
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.button_group = group
		b.custom_minimum_size.y = MIN_TOUCH * 0.8
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			GraphicsSettings.apply_preset(preset)
			show_toast(tr("NOTIFY_QUALITY") % tr("QUALITY_" + preset.to_upper())))
		_quality_buttons[preset] = b
		q_row.add_child(b)
	content.add_child(q_row)
	# Interface size: small on a PC monitor, finger-sized on a phone.
	content.add_child(_label("SETTINGS_UI_SCALE", FONT_SIZE - 2))
	var s_row := HBoxContainer.new()
	s_row.add_theme_constant_override("separation", 10)
	var s_group := ButtonGroup.new()
	var names := ["UI_SCALE_S", "UI_SCALE_M", "UI_SCALE_L", "UI_SCALE_XL"]
	var choices: Array = GameData.value("graphics/ui_scale/choices")
	for i in choices.size():
		var value := float(choices[i])
		var sb := Button.new()
		sb.text = names[mini(i, names.size() - 1)]
		sb.toggle_mode = true
		sb.focus_mode = Control.FOCUS_NONE
		sb.button_group = s_group
		sb.custom_minimum_size.y = MIN_TOUCH * 0.7
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.button_pressed = absf(GraphicsSettings.ui_scale - value) < 0.01
		sb.pressed.connect(func() -> void: GraphicsSettings.set_ui_scale(value))
		EventBus.ui_scale_changed.connect(func(v: float) -> void: sb.set_pressed_no_signal(absf(v - value) < 0.01))
		s_row.add_child(sb)
	content.add_child(s_row)
	EventBus.ui_scale_changed.connect(func(_v: float) -> void: _fit_settings_scroll.call_deferred())

	if GraphicsSettings.is_desktop():
		var fs := CheckButton.new()
		fs.text = "SETTINGS_FULLSCREEN"
		fs.custom_minimum_size.y = MIN_TOUCH * 0.8
		fs.focus_mode = Control.FOCUS_NONE
		fs.button_pressed = GraphicsSettings.fullscreen
		fs.toggled.connect(GraphicsSettings.set_fullscreen)
		EventBus.fullscreen_changed.connect(func(on: bool) -> void: fs.set_pressed_no_signal(on))
		content.add_child(fs)

	var grid := CheckButton.new()
	grid.text = "SETTINGS_GRID"
	grid.custom_minimum_size.y = MIN_TOUCH * 0.8
	grid.focus_mode = Control.FOCUS_NONE
	grid.toggled.connect(EventBus.grid_overlay_toggled.emit)
	_grid_check = grid
	content.add_child(grid)

	var weather := CheckButton.new()
	weather.text = "SETTINGS_WEATHER"
	weather.custom_minimum_size.y = MIN_TOUCH * 0.8
	weather.focus_mode = Control.FOCUS_NONE
	weather.button_pressed = WeatherSystem.enabled
	weather.toggled.connect(WeatherSystem.set_enabled)
	content.add_child(weather)

	var disasters := CheckButton.new()
	disasters.text = "SETTINGS_DISASTERS"
	disasters.custom_minimum_size.y = MIN_TOUCH * 0.8
	disasters.focus_mode = Control.FOCUS_NONE
	var life: Node = get_parent().get_node("CityLifeSystem")
	disasters.button_pressed = life.disasters_enabled
	disasters.toggled.connect(life.set_disasters)
	EventBus.life_changed.connect(func() -> void: disasters.set_pressed_no_signal(life.disasters_enabled))
	content.add_child(disasters)

	var perf := CheckButton.new()
	perf.text = "SETTINGS_SHOW_FPS"
	perf.custom_minimum_size.y = MIN_TOUCH * 0.8
	perf.focus_mode = Control.FOCUS_NONE
	perf.button_pressed = true
	perf.toggled.connect(func(on: bool) -> void: _perf_label.visible = on)
	# Version and updates (the same build goes to the phone and the PC).
	var upd_row := HBoxContainer.new()
	upd_row.add_theme_constant_override("separation", 10)
	var ver := _label("", FONT_SIZE - 8)
	ver.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	ver.text = _version_text()
	ver.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upd_row.add_child(ver)
	var check := Button.new()
	check.text = "UPDATE_CHECK"
	check.focus_mode = Control.FOCUS_NONE
	check.custom_minimum_size.y = MIN_TOUCH * 0.7
	check.pressed.connect(func() -> void:
		_update_manual = true
		show_toast(tr("UPDATE_CHECKING"))
		_updater.check())
	upd_row.add_child(check)
	var auto := CheckButton.new()
	auto.text = "UPDATE_AUTO"
	auto.focus_mode = Control.FOCUS_NONE
	auto.custom_minimum_size.y = MIN_TOUCH * 0.8
	auto.button_pressed = UpdateChecker.auto_enabled()
	auto.toggled.connect(func(on: bool) -> void: UpdateChecker.set_auto(on))
	content.add_child(perf)
	content.add_child(upd_row)
	content.add_child(auto)

	var battery := CheckButton.new()
	battery.text = "SETTINGS_BATTERY"
	battery.custom_minimum_size.y = MIN_TOUCH * 0.8
	battery.focus_mode = Control.FOCUS_NONE
	battery.button_pressed = GraphicsSettings.battery_saver
	battery.toggled.connect(func(on: bool) -> void:
		GraphicsSettings.set_battery_saver(on)
		show_toast(tr("NOTIFY_BATTERY_ON") if on else tr("NOTIFY_BATTERY_OFF")))
	content.add_child(battery)

	var photo := Button.new()
	photo.text = "SETTINGS_PHOTO"
	photo.focus_mode = Control.FOCUS_NONE
	photo.custom_minimum_size.y = MIN_TOUCH * 0.8
	photo.pressed.connect(func() -> void:
		_settings_panel.visible = false
		_set_photo_mode(true))
	content.add_child(photo)

	var sound_row := HBoxContainer.new()
	sound_row.add_theme_constant_override("separation", 8)
	for entry: Array in [["Music", "SETTINGS_MUSIC"], ["SFX", "SETTINGS_SFX"], ["Ambient", "SETTINGS_AMBIENT"]]:
		var bus: String = entry[0]
		sound_row.add_child(_label(entry[1], FONT_SIZE - 6))
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = float(AudioSystem.volumes.get(bus, 0.7))
		slider.custom_minimum_size = Vector2(96, MIN_TOUCH * 0.55)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.focus_mode = Control.FOCUS_NONE
		slider.value_changed.connect(func(v: float) -> void: AudioSystem.set_volume(bus, v))
		sound_row.add_child(slider)
	content.add_child(sound_row)

	content.add_child(_label("SETTINGS_TIME", FONT_SIZE - 2))
	_time_slider = HSlider.new()
	_time_slider.min_value = 0.0
	_time_slider.max_value = 23.99
	_time_slider.step = 0.05
	_time_slider.custom_minimum_size.y = MIN_TOUCH * 0.7
	_time_slider.focus_mode = Control.FOCUS_NONE
	_time_slider.value_changed.connect(TimeSystem.set_hour)
	_time_slider.drag_started.connect(func() -> void: _time_dragging = true)
	_time_slider.drag_ended.connect(func(_changed: bool) -> void: _time_dragging = false)
	content.add_child(_time_slider)

	var save_row := HBoxContainer.new()
	save_row.add_theme_constant_override("separation", 10)
	var save := Button.new()
	save.text = "SETTINGS_SAVES"
	save.focus_mode = Control.FOCUS_NONE
	save.custom_minimum_size.y = MIN_TOUCH * 0.8
	save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save.pressed.connect(func() -> void:
		_settings_panel.visible = false
		_saves.open())
	save_row.add_child(save)
	var cheats := Button.new()
	cheats.text = "SETTINGS_CHEATS"
	cheats.focus_mode = Control.FOCUS_NONE
	cheats.custom_minimum_size.y = MIN_TOUCH * 0.8
	cheats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cheats.pressed.connect(func() -> void:
		_settings_panel.visible = false
		_cheats.open())
	save_row.add_child(cheats)
	var fresh := Button.new()
	fresh.text = "SETTINGS_NEW_CITY"
	fresh.focus_mode = Control.FOCUS_NONE
	fresh.custom_minimum_size.y = MIN_TOUCH * 0.8
	fresh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fresh.pressed.connect(_confirm_new_city)
	save_row.add_child(fresh)
	content.add_child(save_row)
	return parts[0]


func _build_info_panel() -> PanelContainer:
	var parts := _card("INFO_TITLE", 480)
	# Card -> column -> header -> header row -> title label.
	_info_title = (parts[0] as Control).get_child(0).get_child(0).get_child(0).get_child(0) as Label
	_info_label = _label("", FONT_SIZE - 4)
	_info_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	(parts[1] as VBoxContainer).add_child(_info_label)
	# Demolish straight from the card (asks to confirm, like the bulldozer).
	_info_demolish = Button.new()
	_info_demolish.text = "INFO_DEMOLISH"
	_info_demolish.focus_mode = Control.FOCUS_NONE
	_info_demolish.custom_minimum_size.y = MIN_TOUCH * 0.7
	_info_demolish.pressed.connect(func() -> void:
		_info_panel.visible = false
		get_parent().get_node("RoadTool").ask_demolish(_info_building))
	(parts[1] as VBoxContainer).add_child(_info_demolish)
	# Landfills and cemeteries: empty them for a price.
	_info_empty = Button.new()
	_info_empty.focus_mode = Control.FOCUS_NONE
	_info_empty.custom_minimum_size.y = MIN_TOUCH * 0.7
	_info_empty.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_info_empty.visible = false
	_info_empty.pressed.connect(func() -> void:
		if _service_system().empty_storage(_info_building):
			EventBus.sfx_requested.emit("build_place")
			_info_panel.visible = false
		else:
			EventBus.sfx_requested.emit("error")
			show_toast(tr("ROAD_ERR_MONEY")))
	(parts[1] as VBoxContainer).add_child(_info_empty)
	return parts[0]


func _build_road_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.visible = false
	var box := UiStyle.pill_box()
	box.set_corner_radius_all(28)
	box.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	var mode_group := ButtonGroup.new()
	for entry: Array in [["straight", "slash", "MODE_STRAIGHT"], ["curve", "spline", "MODE_CURVE"], ["upgrade", "refresh-cw", "MODE_UPGRADE"], ["bulldoze", "trash-2", "MODE_BULLDOZE"]]:
		var mode: String = entry[0]
		var b := UiStyle.round_button(entry[1], UiStyle.SLATE, MIN_TOUCH, true,
			UiStyle.RED if mode == "bulldoze" else UiStyle.GREEN)
		b.button_group = mode_group
		b.pressed.connect(func() -> void: _select_road(_road_type, mode))
		_road_mode_buttons[mode] = b
		top.add_child(b)
		var caption := _label(entry[2], FONT_SIZE - 4)
		top.add_child(caption)
		if mode == "bulldoze":
			# Undo the last demolition, right next to the bulldozer.
			var undo := UiStyle.round_button("rotate-ccw", UiStyle.ORANGE, MIN_TOUCH)
			undo.pressed.connect(func() -> void: get_tree().current_scene.get_node("RoadTool").undo_last())
			top.add_child(undo)
			var undo_caption := _label("UNDO", FONT_SIZE - 4)
			top.add_child(undo_caption)
			_undo_button = undo
			EventBus.undo_changed.connect(func(n: int) -> void: undo.modulate.a = 1.0 if n > 0 else 0.45)
			undo.modulate.a = 0.45
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(fill)
	var close := UiStyle.round_button("x", UiStyle.RED, MIN_TOUCH * 0.85)
	close.pressed.connect(_close_road_panel)
	top.add_child(close)
	col.add_child(top)

	var types_row := HBoxContainer.new()
	types_row.add_theme_constant_override("separation", 10)
	var type_group := ButtonGroup.new()
	for type: String in GameData.value("roads/order"):
		var cfg := GameData.section("roads/types/" + type)
		var b := UiStyle.chip_button("", UiStyle.SLATE, UiStyle.BLUE, Vector2(150, MIN_TOUCH))
		b.text = "%s\n%s" % [tr(cfg["name_key"]), tr("ROAD_TYPE_INFO") % [roundi(RoadTypes.total_width(cfg)), int(cfg["cost_per_m"])]]
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.add_theme_font_size_override("font_size", FONT_SIZE - 6)
		b.button_group = type_group
		b.pressed.connect(func() -> void:
			if ProgressionSystem.warn_if_locked("road:" + type, cfg["name_key"]):
				_select_road(_road_type, _road_mode)
				return
			_select_road(type, _road_mode))
		_road_type_buttons[type] = b
		types_row.add_child(b)
	col.add_child(types_row)
	return panel


func _build_zone_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.visible = false
	var box := UiStyle.pill_box()
	box.set_corner_radius_all(28)
	box.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	var mode_group := ButtonGroup.new()
	for entry: Array in [["brush", "paintbrush", "MODE_BRUSH"], ["fill", "paint-bucket", "MODE_FILL"], ["erase", "eraser", "MODE_ERASE"]]:
		var mode: String = entry[0]
		var b := UiStyle.round_button(entry[1], UiStyle.SLATE, MIN_TOUCH, true,
			UiStyle.RED if mode == "erase" else UiStyle.GREEN)
		b.button_group = mode_group
		b.pressed.connect(func() -> void: _select_zone(_zone_key, mode))
		_zone_mode_buttons[mode] = b
		top.add_child(b)
		top.add_child(_label(entry[2], FONT_SIZE - 4))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(fill)
	var close := UiStyle.round_button("x", UiStyle.RED, MIN_TOUCH * 0.85)
	close.pressed.connect(_close_zone_panel)
	top.add_child(close)
	col.add_child(top)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var group := ButtonGroup.new()
	for key: String in GameData.value("zones/order"):
		var cfg := GameData.section("zones/types/" + key)
		var color := DataLoader.to_color(cfg["color"])
		var b := UiStyle.chip_button(cfg["short_key"], color.darkened(0.25), color.lightened(0.15), Vector2(118, MIN_TOUCH))
		b.add_theme_font_size_override("font_size", FONT_SIZE - 6)
		b.button_group = group
		b.pressed.connect(func() -> void:
			if ProgressionSystem.warn_if_locked("zone:" + key, cfg["name_key"]):
				_select_zone(_zone_key, _zone_mode)
				return
			_select_zone(key, _zone_mode if _zone_mode != "erase" else "brush"))
		_zone_buttons[key] = b
		row.add_child(b)
	col.add_child(row)
	return panel


func _open_zone_panel() -> void:
	_close_overlay_panel()
	_transit_panel.panel.visible = false
	_district_panel.panel.visible = false
	_road_panel.visible = false
	_catalog.panel.visible = false
	_cost_pill.visible = false
	_set_tray_open(false)
	_settings_panel.visible = false
	_info_panel.visible = false
	_zone_panel.visible = true
	_build_button.get_parent().visible = false
	if _zone_key == "":
		_zone_key = str((GameData.value("zones/order") as Array)[0])
	_select_zone(_zone_key, _zone_mode)


func _close_zone_panel() -> void:
	_zone_panel.visible = false
	_build_button.get_parent().visible = true
	EventBus.build_tool_selected.emit("", {})


func _select_zone(key: String, mode: String) -> void:
	_zone_key = key
	_zone_mode = mode
	for k: String in _zone_buttons:
		(_zone_buttons[k] as Button).set_pressed_no_signal(k == key and mode != "erase")
	for k: String in _zone_mode_buttons:
		(_zone_mode_buttons[k] as Button).set_pressed_no_signal(k == mode)
	EventBus.build_tool_selected.emit("zone", {"zone": key, "mode": mode})


func _on_weather(info: Dictionary) -> void:
	_weather_icon.texture = UiStyle.icon(str(info["icon"]))
	_season_label.text = tr(str(info["season_key"]))


## Greys out the tools the current milestone has not unlocked.
func _refresh_locks() -> void:
	for type: String in _road_type_buttons:
		UiStyle.set_locked(_road_type_buttons[type], not ProgressionSystem.is_unlocked("road:" + type))
	for key: String in _zone_buttons:
		UiStyle.set_locked(_zone_buttons[key], not ProgressionSystem.is_unlocked("zone:" + key))
	for b: Control in _tray_locks:
		UiStyle.set_locked(b, not ProgressionSystem.is_unlocked(_tray_locks[b]))


func _on_building_inspected(info: Dictionary) -> void:
	_building_shown_frame = Engine.get_process_frames()
	_info_building = int(info.get("id", -1))
	var lines := PackedStringArray([tr(info["zone_key"])])
	if str(info.get("service", "")) != "":
		_service_info(info, lines)
		_show_info(lines)
		return
	if info.get("burned", false):
		lines.append(tr("BUILDING_BURNED"))
	elif info.get("abandoned", false):
		lines.append(tr("BUILDING_ABANDONED"))
	if info["zone_key"] != "BUILD_PARK" and str(info.get("extractor", "")) == "":
		lines.append(tr("BUILDING_LEVEL") % [info["level"], info["floors"]])
	if int(info.get("households_cap", 0)) > 0:
		lines.append(tr("BUILDING_HOMES") % [info["households"], info["households_cap"]])
		var who: Dictionary = get_parent().get_node("CitizenSystem").home_details(int(info["id"]))
		if not who.is_empty():
			lines.append(tr("BUILDING_WHO") % [int(who["adults"]), int(who["children"]), int(who["seniors"])])
			lines.append(tr("BUILDING_WORK") % [int(who["working"]), int(who["jobless"])])
			var edu: Array = who["edu"]
			lines.append(tr("BUILDING_EDU") % [int(edu[0]), int(edu[1]), int(edu[2])])
	if str(info.get("extractor", "")) != "":
		var res_key := str(GameData.value("resources/types/%s/name_key" % info["extractor"]))
		lines.append(tr("BUILDING_RESOURCE") % [tr(res_key), roundi(float(info["richness"]) * 100.0)])
		if float(info.get("deposit_max", -1.0)) > 0.0:
			lines.append(tr("BUILDING_DEPOSIT") % roundi(float(info["deposit"]) / float(info["deposit_max"]) * 100.0))
	if int(info.get("jobs", 0)) > 0:
		lines.append(tr("BUILDING_JOBS") % [info["employees"], info["jobs"]])
		lines.append(tr("BUILDING_PROFIT") % UiStyle.format_int(roundi(float(info["profit"]))))
	if info["zone_key"] != "BUILD_PARK" and not info.get("abandoned", false):
		if int(info.get("households_cap", 0)) > 0 and int(info.get("households", 0)) > 0:
			lines.append(tr("BUILDING_PEOPLE") % [int(info.get("residents", 0)), roundi(float(info.get("happiness", 0.0)))])
		lines.append(tr("BUILDING_UTILITIES") % [_yes_no(info.get("power", true)), _yes_no(info.get("water", true)),
			_yes_no(info.get("sewage", true))])
		if info.get("polluted_water", false):
			lines.append(tr("BUILDING_POLLUTED_WATER"))
		if int(info.get("no_utility_months", 0)) > 0:
			lines.append(tr("BUILDING_UTILITY_WARNING") % maxi(GameData.integer("services/effects/abandon_without_utility_months")
				- int(info["no_utility_months"]), 1))
		var cov: Dictionary = info.get("coverage", {})
		var pct := func(key: String) -> int: return roundi(ServiceRules.category_coverage(cov, key) * 100.0)
		lines.append(tr("BUILDING_COVERAGE") % [pct.call("health"), pct.call("education"), pct.call("police"),
			pct.call("fire"), pct.call("garbage"), pct.call("deathcare")])
		if float(info.get("pollution", 0.0)) > 0.02:
			lines.append(tr("BUILDING_POLLUTION") % roundi(float(info["pollution"]) * 100.0))
		if float(info.get("land_value", -1.0)) >= 0.0:
			lines.append(tr("BUILDING_LAND_CRIME") % [roundi(float(info["land_value"]) * 100.0), roundi(float(info.get("crime", 0.0)) * 100.0)])
		if int(info.get("flooded", 0)) > 0:
			lines.append(tr("BUILDING_FLOODED"))
		if info.get("on_fire", false):
			lines.append(tr("BUILDING_ON_FIRE"))
		if float(info.get("commute", -1.0)) >= 0.0 and int(info.get("households", 0)) > 0:
			lines.append(tr("BUILDING_COMMUTE") % roundi(float(info["commute"])))
	lines.append(tr("BUILDING_SIZE") % [roundi(info["width"]), roundi(info["depth"])])
	_show_info(lines)


func _on_road_inspected(info: Dictionary) -> void:
	_building_shown_frame = Engine.get_process_frames()
	var lines := PackedStringArray([tr(info["type_key"])])
	lines.append(tr("ROAD_INFO_LANES") % [int(info["lanes"]), roundi(float(info["limit_kmh"]))])
	lines.append(tr("ROAD_INFO_DAILY") % UiStyle.format_int(roundi(float(info["daily"]))))
	lines.append(tr("ROAD_INFO_LOAD") % [roundi(float(info["ratio"]) * 100.0), roundi(float(info["speed_kmh"]))])
	lines.append(tr("ROAD_INFO_LENGTH") % roundi(float(info["length"])))
	_show_info(lines, false)
	_info_title.text = "ROAD_INFO_TITLE"


func _show_info(lines: PackedStringArray, building: bool = true) -> void:
	_info_title.text = "BUILDING_INFO_TITLE"
	_info_demolish.visible = building and _info_building >= 0
	_info_empty.visible = building and _empty_ready
	_empty_ready = false
	_info_label.text = "\n".join(lines)
	_settings_panel.visible = false
	_set_tray_open(false)
	_info_panel.visible = true


func _yes_no(on: bool) -> String:
	return tr("WORD_YES") if on else tr("WORD_NO")


## Info card lines for a service or utility building.
func _service_info(info: Dictionary, lines: PackedStringArray) -> void:
	var d: Dictionary = _service_system().building_details(int(info.get("id", -1)))
	if d.is_empty():
		return
	lines.append(tr("SVC_INFO_UPKEEP") % [UiStyle.format_int(roundi(float(d["upkeep"]))),
		roundi(EconomySystem.service_budget(str(d["category"])) * 100.0)])
	if float(d["power"]) > 0.0:
		lines.append(tr("SVC_INFO_POWER") % float(d["power"]))
	if float(d["water"]) > 0.0:
		lines.append(tr("SVC_INFO_WATER") % UiStyle.format_int(roundi(float(d["water"]))))
	if float(d["sewage"]) > 0.0:
		lines.append(tr("SVC_INFO_SEWAGE") % UiStyle.format_int(roundi(float(d["sewage"]))))
	if float(d["capacity"]) > 0.0:
		lines.append(tr("SVC_INFO_CAPACITY") % [UiStyle.format_int(int(d["served"])), UiStyle.format_int(roundi(float(d["capacity"])))])
	if float(d["radius"]) > 0.0:
		lines.append(tr("SVC_INFO_RADIUS") % (float(d["radius"]) / 1000.0))
	if float(d["storage_max"]) > 0.0:
		lines.append(tr("SVC_INFO_STORAGE") % [UiStyle.format_int(roundi(float(d["storage"]))), UiStyle.format_int(roundi(float(d["storage_max"])))])
		var cost: int = _service_system().empty_cost(int(info.get("id", -1)))
		if cost > 0:
			_info_empty.text = tr("INFO_EMPTY") % UiStyle.format_int(cost)
			_empty_ready = true
	if float(d["load"]) < 0.99:
		lines.append(tr("SVC_INFO_OVERLOADED") % roundi(float(d["load"]) * 100.0))


func _build_rci() -> RciBars:
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := UiStyle.pill_box()
	box.set_corner_radius_all(18)
	box.set_content_margin_all(6)
	pill.add_theme_stylebox_override("panel", box)
	var bars := RciBars.new()
	for key: String in ["ZONE_RCI_R", "ZONE_RCI_C", "ZONE_RCI_O", "ZONE_RCI_I"]:
		bars.letters.append(tr(key))
	bars.colors = [UiStyle.GREEN, UiStyle.BLUE, UiStyle.PURPLE, UiStyle.GOLD]
	pill.add_child(bars)
	return bars


func _on_city_stats(stats: Dictionary) -> void:
	_population_label.text = UiStyle.format_int(int(stats.get("population", 0)))
	_happiness_label.text = "—" if int(stats.get("population", 0)) == 0 else "%d%%" % roundi(float(stats.get("happiness", 50.0)))


func _on_budget(ledger: Dictionary) -> void:
	var net := roundi(float(ledger.get("net", 0.0)))
	_money_delta.text = ("+" if net >= 0 else "") + UiStyle.format_int(net) + tr("ECON_PER_MONTH")
	_money_delta.add_theme_color_override("font_color", Color(0.65, 1.0, 0.65) if net >= 0 else Color(1.0, 0.6, 0.6))


func _open_catalog(group: String) -> void:
	_transit_panel.panel.visible = false
	_district_panel.panel.visible = false
	_road_panel.visible = false
	_zone_panel.visible = false
	_overlay_panel.visible = false
	_cost_pill.visible = false
	_set_tray_open(false)
	_settings_panel.visible = false
	_info_panel.visible = false
	_build_button.get_parent().visible = false
	if group == "buildings":
		_catalog.open("BUILD_CATALOG", GameData.value("catalog/items"))
	elif group == "production":
		_catalog.open("BUILD_PRODUCTION", GameData.value("catalog/production"))
	elif group == "leisure":
		_catalog.open("BUILD_LEISURE", GameData.value("catalog/leisure"))
	else:
		_catalog.open("SVC_CATALOG_" + group.to_upper(), _service_system().catalog_items(group))


func _service_system() -> Node:
	return get_tree().current_scene.get_node("ServiceSystem")


# --- Info overlays ---------------------------------------------------------------

func _build_overlay_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.visible = false
	var box := UiStyle.pill_box()
	box.set_corner_radius_all(24)
	box.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	var top := HBoxContainer.new()
	var title := _label("TOOL_OVERLAYS", FONT_SIZE - 3)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var close := UiStyle.round_button("x", UiStyle.RED, MIN_TOUCH * 0.7)
	close.pressed.connect(_close_overlay_panel)
	top.add_child(close)
	col.add_child(top)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	var group := ButtonGroup.new()
	group.allow_unpress = true
	for entry: Array in OVERLAYS:
		var key: String = entry[0]
		var color: Color = entry[2]
		var b := UiStyle.chip_button(entry[1], color.darkened(0.25), color.lightened(0.1), Vector2(132, MIN_TOUCH * 0.62))
		b.add_theme_font_size_override("font_size", FONT_SIZE - 7)
		b.button_group = group
		b.pressed.connect(func() -> void: _select_overlay(key if _overlay_key != key else ""))
		_overlay_buttons[key] = b
		grid.add_child(b)
	col.add_child(grid)
	_overlay_legend = _label("", FONT_SIZE - 8)
	_overlay_legend.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_overlay_legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay_legend.custom_minimum_size.x = 400
	col.add_child(_overlay_legend)
	return panel


func _open_overlay_panel() -> void:
	_set_tray_open(false)
	_settings_panel.visible = false
	_info_panel.visible = false
	_overlay_panel.visible = true
	_select_overlay(_overlay_key if _overlay_key != "" else "power")


func _close_overlay_panel() -> void:
	_overlay_panel.visible = false
	_select_overlay("")


func _select_overlay(key: String) -> void:
	_overlay_key = key
	for k: String in _overlay_buttons:
		(_overlay_buttons[k] as Button).set_pressed_no_signal(k == key)
	EventBus.overlay_selected.emit(key)
	_refresh_overlay_legend()


func _refresh_overlay_legend() -> void:
	var text := ""
	match _overlay_key:
		"":
			text = ""
		"power", "water":
			var totals: Dictionary = _service_system().utility_totals()
			var t: Array = totals[_overlay_key]
			if _overlay_key == "power":
				text = tr("OVERLAY_POWER_TOTAL") % [float(t[0]), float(t[1])]
			else:
				var sw: Array = totals["sewage"]
				text = tr("OVERLAY_WATER_TOTAL") % [UiStyle.format_int(roundi(float(t[0]))), UiStyle.format_int(roundi(float(t[1]))),
					UiStyle.format_int(roundi(float(sw[0]))), UiStyle.format_int(roundi(float(sw[1])))]
		"pollution":
			text = tr("OVERLAY_LEGEND_POLLUTION")
		"land_value", "crime":
			var ls: Dictionary = get_parent().get_node("CityLifeSystem").last_stats
			if _overlay_key == "crime":
				text = tr("OVERLAY_LEGEND_CRIME") % roundi(float(ls.get("crime", 0.0)) * 100.0)
			else:
				text = tr("OVERLAY_LEGEND_LAND_VALUE") % roundi(float(ls.get("land_value", 0.0)) * 100.0)
		"resources":
			text = tr("OVERLAY_LEGEND_RESOURCES")
		"traffic":
			var traffic := get_tree().current_scene.get_node("TrafficSystem")
			var vehicles := get_tree().current_scene.get_node("VehicleSystem")
			text = tr("OVERLAY_LEGEND_TRAFFIC") % [roundi(float(traffic.last_stats.get("avg_commute", 0.0))), int(vehicles.active)]
		"transit":
			var transit := get_parent().get_node("TransitSystem")
			var mobility: Dictionary = get_parent().get_node("TrafficSystem").last_mobility
			var rides: float = transit.total_riders()
			var share := rides / maxf(float(mobility.get("person_trips", 0.0)), 1.0)
			text = tr("OVERLAY_LEGEND_TRANSIT") % [transit.lines.size(), UiStyle.format_int(roundi(rides)), roundi(share * 100.0)]
		_:
			text = tr("OVERLAY_LEGEND")
	_overlay_legend.text = text


## Every bottom tool panel closed, the build button back (before opening another).
func _hide_tool_panels() -> void:
	_road_panel.visible = false
	_zone_panel.visible = false
	_catalog.panel.visible = false
	_transit_panel.panel.visible = false
	_district_panel.panel.visible = false
	_cost_pill.visible = false
	_set_tray_open(false)
	_settings_panel.visible = false
	_info_panel.visible = false


func _open_transit_panel() -> void:
	_close_overlay_panel()
	_hide_tool_panels()
	_build_button.get_parent().visible = false
	_transit_panel.open()
	_select_overlay("transit")


func _close_transit_panel() -> void:
	_transit_panel.panel.visible = false
	_build_button.get_parent().visible = true
	EventBus.build_tool_selected.emit("", {})
	if not _overlay_panel.visible:
		_select_overlay("")


func _open_district_panel() -> void:
	_close_overlay_panel()
	_hide_tool_panels()
	_build_button.get_parent().visible = false
	_district_panel.open()


func _close_district_panel() -> void:
	_district_panel.panel.visible = false
	_build_button.get_parent().visible = true
	EventBus.build_tool_selected.emit("", {})


func _close_catalog() -> void:
	_catalog.panel.visible = false
	_cost_pill.visible = false
	if not _overlay_panel.visible:
		_select_overlay("")
	_build_button.get_parent().visible = true
	EventBus.build_tool_selected.emit("", {})


func _save_system() -> Node:
	return get_tree().current_scene.get_node("SaveSystem")


var _new_city_armed: float = -INF


## Asks for a second tap within a few seconds before wiping the city.
func _confirm_new_city() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _new_city_armed < BACK_EXIT_WINDOW * 2.0:
		_save_system().new_city()
	else:
		_new_city_armed = now
		show_toast(tr("NOTIFY_NEW_CITY_CONFIRM"))


func _build_cost_pill() -> PanelContainer:
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.visible = false
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	pill.add_child(row)
	_cost_ok_badge = UiStyle.badge("coins", UiStyle.GOLD, BADGE * 0.8)
	_cost_bad_badge = UiStyle.badge("ban", UiStyle.RED, BADGE * 0.8)
	row.add_child(_cost_ok_badge)
	row.add_child(_cost_bad_badge)
	_cost_label = _label("", FONT_SIZE - 2)
	_cost_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	row.add_child(_cost_label)
	return pill


func _open_road_panel() -> void:
	_close_overlay_panel()
	_transit_panel.panel.visible = false
	_district_panel.panel.visible = false
	_zone_panel.visible = false
	_catalog.panel.visible = false
	_set_tray_open(false)
	_settings_panel.visible = false
	_info_panel.visible = false
	_road_panel.visible = true
	_build_button.get_parent().visible = false
	EventBus.grid_overlay_toggled.emit(true)
	if _road_type == "":
		_road_type = str((GameData.value("roads/order") as Array)[0])
	_select_road(_road_type, _road_mode)


func _close_road_panel() -> void:
	_road_panel.visible = false
	_cost_pill.visible = false
	_build_button.get_parent().visible = true
	EventBus.grid_overlay_toggled.emit(_grid_check.button_pressed)
	EventBus.build_tool_selected.emit("", {})


func _select_road(type: String, mode: String) -> void:
	_road_type = type
	_road_mode = mode
	for key: String in _road_type_buttons:
		(_road_type_buttons[key] as Button).set_pressed_no_signal(key == type)
	for key: String in _road_mode_buttons:
		(_road_mode_buttons[key] as Button).set_pressed_no_signal(key == mode)
	EventBus.build_tool_selected.emit("road", {"type": type, "mode": mode})


## ✓ / ✗ for a drawn road, with its price and the buildings it would take.
func _build_confirm_bar() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.visible = false
	var box := UiStyle.pill_box()
	box.set_corner_radius_all(26)
	box.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)
	_confirm_label = _label("", FONT_SIZE - 4)
	_confirm_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_confirm_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_confirm_label)
	_confirm_yes = UiStyle.chip_button("ROAD_CONFIRM", UiStyle.GREEN.darkened(0.1), UiStyle.GREEN.darkened(0.25), Vector2(170, MIN_TOUCH * 0.8))
	_confirm_yes.toggle_mode = false
	_confirm_yes.add_theme_font_size_override("font_size", FONT_SIZE - 4)
	_confirm_yes.pressed.connect(func() -> void: get_tree().current_scene.get_node(_proposal_node).confirm_pending())
	row.add_child(_confirm_yes)
	var no := UiStyle.chip_button("ROAD_CANCEL", UiStyle.RED.darkened(0.05), UiStyle.RED.darkened(0.2), Vector2(130, MIN_TOUCH * 0.8))
	no.toggle_mode = false
	no.add_theme_font_size_override("font_size", FONT_SIZE - 4)
	no.pressed.connect(func() -> void: get_tree().current_scene.get_node(_proposal_node).cancel_pending())
	row.add_child(no)
	return panel


func _on_road_proposal(info: Dictionary) -> void:
	if not info.get("active", false):
		_confirm_bar.visible = false
		return
	_proposal_node = str(info.get("node", "RoadTool"))
	var lost := int(info.get("lost", 0))
	var text: String
	if info.has("text"):
		text = str(info["text"])
	elif info.has("label"):
		# Buildings and upgrades: what it is and what it costs.
		text = "%s%s · %s" % [tr(str(info.get("prefix", ""))) + " " if info.has("prefix") else "", tr(str(info["label"])),
			UiStyle.format_int(int(info["cost"]))]
	else:
		text = tr("ROAD_COST") % [UiStyle.format_int(int(info["cost"])), roundi(float(info["length"]))]
	if info.get("demolish", false):
		_confirm_yes.text = tr("DEMOLISH_CONFIRM")
	elif lost > 0:
		text += "\n" + tr("ROAD_WARN_DEMOLISH") % lost
		_confirm_yes.text = tr("ROAD_CONFIRM_DEMOLISH")
	else:
		_confirm_yes.text = tr("ROAD_CONFIRM")
	_confirm_label.text = text
	_confirm_bar.visible = true
	_confirm_bar.reset_size()


func _on_road_preview(info: Dictionary) -> void:
	if not info.get("active", false):
		_cost_pill.visible = false
		return
	var valid: bool = info.get("valid", false)
	_cost_ok_badge.visible = valid
	_cost_bad_badge.visible = not valid
	var length := roundi(float(info.get("length", 0.0)))
	if info.has("refund"):
		_cost_label.text = tr("ROAD_REFUND") % UiStyle.format_int(info["refund"])
	elif not valid:
		_cost_label.text = tr(info.get("error", ""))
	elif info.has("hint"):
		_cost_label.text = tr(info["hint"]) if not info.has("cost") else "%s · %s" % [UiStyle.format_int(info["cost"]), tr(info["hint"])]
	else:
		_cost_label.text = tr("ROAD_COST") % [UiStyle.format_int(info["cost"]), length]
	_cost_pill.visible = true
	_cost_pill.reset_size()
	var local: Vector2 = info.get("screen_pos", Vector2.ZERO) - _layer.global_position
	_cost_pill.position = local + Vector2(-_cost_pill.size.x * 0.5, -130.0)


# --- Reactions --------------------------------------------------------------

func _set_tray_open(open: bool) -> void:
	_build_button.set_pressed_no_signal(open)
	if _tray_tween:
		_tray_tween.kill()
	if open:
		_settings_panel.visible = false
		_info_panel.visible = false
		_tray.visible = true
		EventBus.sfx_requested.emit("ui_open")
	_tray_tween = create_tween()
	_tray_tween.tween_property(_tray, "modulate:a", 1.0 if open else 0.0, TRAY_FADE)
	if not open:
		_tray_tween.tween_callback(func() -> void: _tray.visible = false)


func _apply_safe_area() -> void:
	var window := get_viewport().get_visible_rect().size
	var screen := Vector2(DisplayServer.screen_get_size())
	var safe := DisplayServer.get_display_safe_area()
	var margin := 14.0
	var left := margin
	var top := margin
	var right := margin
	var bottom := margin
	if screen.x > 0.0 and screen.y > 0.0 and safe.size.x > 0:
		var s := window / screen
		left += safe.position.x * s.x
		top += safe.position.y * s.y
		right += (screen.x - safe.end.x) * s.x
		bottom += (screen.y - safe.end.y) * s.y
	_safe.add_theme_constant_override("margin_left", int(left))
	_safe.add_theme_constant_override("margin_top", int(top))
	_safe.add_theme_constant_override("margin_right", int(right))
	_safe.add_theme_constant_override("margin_bottom", int(bottom))
	_fit_settings_scroll()


func _fit_settings_scroll() -> void:
	if _settings_scroll == null:
		return
	var h := get_viewport().get_visible_rect().size.y
	_settings_scroll.custom_minimum_size.y = clampf(h - 190.0, 260.0, 740.0)


func _on_speed_changed(index: int) -> void:
	for i in _speed_buttons.size():
		_speed_buttons[i].set_pressed_no_signal(i == index)


func _on_preset_changed(preset: String) -> void:
	for key: String in _quality_buttons:
		(_quality_buttons[key] as Button).set_pressed_no_signal(key == preset)


func _on_ground_long_pressed(world_pos: Vector3) -> void:
	_show_location.call_deferred(world_pos)


func _show_location(world_pos: Vector3) -> void:
	if _building_shown_frame == Engine.get_process_frames():
		return
	_info_title.text = "INFO_TITLE"
	_info_demolish.visible = false
	var cell := MapGrid.world_to_cell(world_pos, _cell_size)
	var inside := MapGrid.is_inside(world_pos, _playable_half)
	_info_label.text = "%s\n%s\n%s" % [
		tr("INFO_POSITION") % [world_pos.x, world_pos.z],
		tr("INFO_CELL") % [cell.x, cell.y],
		tr("INFO_INSIDE") if inside else tr("INFO_OUTSIDE"),
	]
	_settings_panel.visible = false
	_set_tray_open(false)
	_info_panel.visible = true


func _on_back_requested(can_quit: bool = true) -> void:
	if _photo_ui.visible:
		_set_photo_mode(false)
		return
	if _transit_panel.panel.visible:
		_close_transit_panel()
		return
	if _district_panel.panel.visible:
		_close_district_panel()
		return
	if _road_panel.visible:
		_close_road_panel()
		return
	if _zone_panel.visible:
		_close_zone_panel()
		return
	if _catalog.panel.visible:
		_close_catalog()
		return
	if _overlay_panel.visible:
		_close_overlay_panel()
		return
	if _economy.card.visible:
		_economy.card.visible = false
		return
	if _saves.card.visible:
		_saves.card.visible = false
		return
	if _cheats.card.visible:
		_cheats.card.visible = false
		return
	if _missions.card.visible:
		_missions.card.visible = false
		return
	if _log_card.visible:
		_log_card.visible = false
		return
	if _perf_card.visible:
		_perf_card.visible = false
		return
	if _settings_panel.visible or _info_panel.visible or _tray.visible:
		_settings_panel.visible = false
		_info_panel.visible = false
		_set_tray_open(false)
		return
	if not can_quit:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_back_press < BACK_EXIT_WINDOW:
		get_tree().quit()
	else:
		_last_back_press = now
		show_toast(tr("NOTIFY_PRESS_BACK_AGAIN"))
