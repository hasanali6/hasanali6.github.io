extends Node
## Central signal hub. Systems never hold references to each other; they emit
## and listen here so any module can be removed or run headless on its own.

# --- Simulation time ---
signal sim_tick(tick_index: int)
signal month_changed(month_index: int)
signal speed_changed(speed_index: int)
signal time_jumped(hour: float)

# --- Camera gestures (screen space, produced by InputController) ---
signal pan_requested(screen_delta: Vector2)
signal pan_released(screen_velocity: Vector2)
signal zoom_requested(factor: float, screen_center: Vector2)
signal rotate_requested(angle_rad: float)
signal tilt_requested(screen_delta_y: float)
signal tapped(screen_pos: Vector2)
signal long_pressed(screen_pos: Vector2)

# --- Build tools ---
## Single-finger stroke while a tool captures input (GestureTracker.Pointer phase).
signal tool_pointer(phase: int, screen_pos: Vector2)
## While a build tool is open: true = one finger moves the camera, false = it builds.
signal camera_mode_changed(on: bool)
## Tool or tool option chosen in the UI. tool == "" means no tool.
signal build_tool_selected(tool: String, options: Dictionary)
## Live info about the stroke in progress: {active, valid, cost, length, error, screen_pos}.
signal road_preview_changed(info: Dictionary)
signal roads_changed()

# --- Zoning and buildings ---
## Zoning cells were regenerated after a road edit (indices changed).
signal zone_cells_rebuilt()
signal zones_changed()
signal buildings_changed()
## Info about a building the player long-pressed: {zone_key, level, floors, width, depth}.
signal building_inspected(info: Dictionary)

# --- Economy ---
signal money_changed(balance: int)
signal company_closed(building_id: int)
signal company_bankrupt(building_id: int)
signal workers_laid_off(building_id: int, level: int, count: int)
signal shops_changed()
signal citizens_reported(report: Dictionary)
signal companies_reported(report: Dictionary)
## Monthly books closed: {income: {...}, expenses: {...}, net}.
signal budget_settled(ledger: Dictionary)
signal road_upkeep_changed(per_month: float)
## RCI demand per zone group in -1..1.
signal demand_changed(demand: Dictionary)
## Periodic city statistics for the UI (population, happiness, jobs...).
signal city_stats_changed(stats: Dictionary)
signal taxes_changed()
signal loan_changed()

# --- Services and utilities ---
## Service budget or utility fee slider moved.
signal service_budgets_changed()
## Coverage, utilities and pollution were recomputed (building fields updated).
signal services_changed()
## Land value, crime, missions, tutorial or disaster settings changed (CityLifeSystem).
signal life_changed()
## Shake the camera (earthquake): strength in metres, for seconds.
signal camera_shake_requested(strength: float, seconds: float)
## Monthly service books: {upkeep: {category: amount}, fees: {power, water}, ...}.
signal services_reported(report: Dictionary)
## Info overlay chosen in the UI ("" = off).
signal overlay_selected(key: String)

# --- Traffic ---
## Driving lanes were rebuilt after a road edit (vehicles remap their pieces).
signal lanes_rebuilt()
## A traffic assignment finished: congestion, routes and commute times changed.
signal traffic_updated()
## A road was long-pressed: {type_key, lanes, daily, ratio, speed_kmh}.
signal road_inspected(info: Dictionary)
## Mode choice of the latest demand round: {parking, riders, raw} (per day).
signal mobility_reported(report: Dictionary)

# --- Transit and districts ---
signal transit_changed()
## Line being drawn: {type, stops, cost, error}.
signal transit_draft_changed(info: Dictionary)
## Monthly transit books: {tickets, upkeep}.
signal transit_reported(report: Dictionary)
## Parks and sea front: {"upkeep": monthly cost, "tourism": monthly visitor income}.
signal leisure_reported(report: Dictionary)
## Bulldozer actions that can be undone (count).
signal undo_changed(count: int)
## A drawn road waiting for ✓ / ✗: {active, cost, length, lost (buildings it would take)}.
signal road_proposal_changed(info: Dictionary)
signal districts_changed()
## District being drawn: {points, error}.
signal district_draft_changed(info: Dictionary)
## Monthly district books: {recycling}.
signal district_reported(report: Dictionary)

# --- Progression, weather, saves ---
## A population milestone was reached: {name_key, reward, unlocks}.
signal milestone_reached(level: int, info: Dictionary)
## The milestone level changed (also after loading): locks and area follow.
signal progression_changed()
## Weather or season changed: {state, season, rain, snow, clouds, autumn}.
signal weather_changed(info: Dictionary)
signal saves_changed()
## A short sound effect by name (assets/audio/<name>.ogg), played by AudioSystem.
signal sfx_requested(sfx_name: String)

# --- World queries resolved by the camera ---
signal ground_long_pressed(world_pos: Vector3)
## A long press landed on a building: holding on and dragging moves it.
signal building_held(id: int)
## The player renamed the city.
signal city_renamed(name: String)
## A vehicle broke down or crashed at pos on road segment seg (started), or
## the lane opened again (started = false, seg -1).
signal traffic_accident(pos: Vector2, seg: int, started: bool)
## Dragging a held building (GestureTracker.Pointer phase, finger position).
signal building_drag(phase: int, screen_pos: Vector2, id: int)

# --- Settings / UI ---
signal graphics_preset_changed(preset: String)
## The player changed the interface size (GraphicsSettings.ui_scale).
signal ui_scale_changed(scale: float)
## PC fullscreen mode changed.
signal fullscreen_changed(enabled: bool)
signal grid_overlay_toggled(enabled: bool)
signal notification_posted(category: String, text: String)
## Emitted right before a notification_posted that is about a place, so the
## notification log can jump there.
signal notification_located(world_pos: Vector2)
## Move the camera to a point of the map.
signal focus_requested(world_pos: Vector2)
