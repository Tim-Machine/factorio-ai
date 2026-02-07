---@meta

--- Factorio Runtime API: defines (generated from runtime-api.json).


---@class defines_table
--- (Factorio defines; fields populated below)
defines = {}

defines.alert_type = {}
---@class alert_type_def
---@field collector_path_blocked integer 
---@field custom integer 
---@field entity_destroyed integer 
---@field entity_under_attack integer 
---@field no_material_for_construction integer 
---@field no_platform_storage integer 
---@field no_roboport_storage integer 
---@field no_storage integer 
---@field not_enough_construction_robots integer 
---@field not_enough_repair_packs integer 
---@field pipeline_overextended integer 
---@field platform_tile_building_blocked integer 
---@field train_no_path integer 
---@field train_out_of_fuel integer 
---@field turret_fire integer 
---@field turret_out_of_ammo integer 
---@field unclaimed_cargo integer 
defines.alert_type.collector_path_blocked = 0
defines.alert_type.custom = 0
defines.alert_type.entity_destroyed = 0
defines.alert_type.entity_under_attack = 0
defines.alert_type.no_material_for_construction = 0
defines.alert_type.no_platform_storage = 0
defines.alert_type.no_roboport_storage = 0
defines.alert_type.no_storage = 0
defines.alert_type.not_enough_construction_robots = 0
defines.alert_type.not_enough_repair_packs = 0
defines.alert_type.pipeline_overextended = 0
defines.alert_type.platform_tile_building_blocked = 0
defines.alert_type.train_no_path = 0
defines.alert_type.train_out_of_fuel = 0
defines.alert_type.turret_fire = 0
defines.alert_type.turret_out_of_ammo = 0
defines.alert_type.unclaimed_cargo = 0


defines.behavior_result = {}
---@class behavior_result_def
---@field in_progress integer 
---@field fail integer 
---@field success integer 
---@field deleted integer 
defines.behavior_result.in_progress = 0
defines.behavior_result.fail = 0
defines.behavior_result.success = 0
defines.behavior_result.deleted = 0


defines.build_check_type = {}
---@class build_check_type_def
---@field script integer 
---@field manual integer 
---@field manual_ghost integer 
---@field script_ghost integer 
---@field blueprint_ghost integer 
---@field ghost_revive integer 
defines.build_check_type.script = 0
defines.build_check_type.manual = 0
defines.build_check_type.manual_ghost = 0
defines.build_check_type.script_ghost = 0
defines.build_check_type.blueprint_ghost = 0
defines.build_check_type.ghost_revive = 0


defines.build_mode = {}
---@class build_mode_def
---@field normal integer 
---@field forced integer 
---@field superforced integer 
defines.build_mode.normal = 0
defines.build_mode.forced = 0
defines.build_mode.superforced = 0


defines.cargo_destination = {}
---@class cargo_destination_def
---@field invalid integer The default destination type of a cargo pod when created runtime. Setting its destination to any other type will instantly launch it.
---@field orbit integer Cargo pods with orbit destination are destroyed when ascent is completed.
---@field station integer Any cargo landing pad or space platform hub.
---@field surface integer Cargo pods will switch destination type from surface to station before starting descent if there is a station available and [CargoDestination::position](runtime:CargoDestination::position) has not bee...
---@field space_platform integer Only used for sending a space platform starter pack to a platform that is waiting for one. Regular deliveries to space platform hubs use [station](runtime:defines.cargo_destination.station) destinatio...
defines.cargo_destination.invalid = 0
defines.cargo_destination.orbit = 0
defines.cargo_destination.station = 0
defines.cargo_destination.surface = 0
defines.cargo_destination.space_platform = 0


defines.chain_signal_state = {}
---@class chain_signal_state_def
---@field none integer 
---@field all_open integer 
---@field partially_open integer 
---@field none_open integer 
defines.chain_signal_state.none = 0
defines.chain_signal_state.all_open = 0
defines.chain_signal_state.partially_open = 0
defines.chain_signal_state.none_open = 0


defines.chunk_generated_status = {}
---@class chunk_generated_status_def
---@field nothing integer 
---@field custom_tiles integer 
---@field basic_tiles integer 
---@field corrected_tiles integer 
---@field tiles integer 
---@field entities integer 
defines.chunk_generated_status.nothing = 0
defines.chunk_generated_status.custom_tiles = 0
defines.chunk_generated_status.basic_tiles = 0
defines.chunk_generated_status.corrected_tiles = 0
defines.chunk_generated_status.tiles = 0
defines.chunk_generated_status.entities = 0


defines.command = {}
---@class command_def
---@field attack integer Attack another entity.
---@field go_to_location integer Go to a specific position.
---@field compound integer Chain commands together, see [defines.compound_command](runtime:defines.compound_command).
---@field group integer Do what your group wants you to do.
---@field attack_area integer Go to a place and attack what you see.
---@field wander integer Chill.
---@field flee integer Flee from another entity.
---@field stop integer Stop moving and stay where you are.
---@field build_base integer Go to a position and build a base there.
defines.command.attack = 0
defines.command.go_to_location = 0
defines.command.compound = 0
defines.command.group = 0
defines.command.attack_area = 0
defines.command.wander = 0
defines.command.flee = 0
defines.command.stop = 0
defines.command.build_base = 0


defines.compound_command = {}
---@class compound_command_def
---@field logical_and integer Fail on first failure. Only succeeds if all commands (executed one after another) succeed.
---@field logical_or integer Succeed on first success. Only fails if all commands (executed one after another) fail.
---@field return_last integer Execute all commands in sequence and fail or succeed depending on the return status of the last command.
defines.compound_command.logical_and = 0
defines.compound_command.logical_or = 0
defines.compound_command.return_last = 0


defines.control_behavior = {}
defines.control_behavior.cargo_landing_pad = {}
defines.control_behavior.cargo_landing_pad.exclusive_mode = {}
---@class exclusive_mode_def
---@field none integer 
---@field send_contents integer 
---@field set_requests integer 
defines.control_behavior.cargo_landing_pad.exclusive_mode.none = 0
defines.control_behavior.cargo_landing_pad.exclusive_mode.send_contents = 0
defines.control_behavior.cargo_landing_pad.exclusive_mode.set_requests = 0



defines.control_behavior.inserter = {}
defines.control_behavior.inserter.hand_read_mode = {}
---@class hand_read_mode_def
---@field hold integer 
---@field pulse integer 
defines.control_behavior.inserter.hand_read_mode.hold = 0
defines.control_behavior.inserter.hand_read_mode.pulse = 0



defines.control_behavior.lamp = {}
defines.control_behavior.lamp.color_mode = {}
---@class color_mode_def
---@field color_mapping integer 
---@field components integer 
---@field packed_rgb integer 
defines.control_behavior.lamp.color_mode.color_mapping = 0
defines.control_behavior.lamp.color_mode.components = 0
defines.control_behavior.lamp.color_mode.packed_rgb = 0



defines.control_behavior.logistic_container = {}
defines.control_behavior.logistic_container.exclusive_mode = {}
---@class exclusive_mode_def
---@field send_contents integer 
---@field set_requests integer 
---@field none integer 
defines.control_behavior.logistic_container.exclusive_mode.send_contents = 0
defines.control_behavior.logistic_container.exclusive_mode.set_requests = 0
defines.control_behavior.logistic_container.exclusive_mode.none = 0



defines.control_behavior.mining_drill = {}
defines.control_behavior.mining_drill.resource_read_mode = {}
---@class resource_read_mode_def
---@field this_miner integer 
---@field entire_patch integer 
defines.control_behavior.mining_drill.resource_read_mode.this_miner = 0
defines.control_behavior.mining_drill.resource_read_mode.entire_patch = 0



defines.control_behavior.roboport = {}
defines.control_behavior.roboport.read_items_mode = {}
---@class read_items_mode_def
---@field none integer 
---@field logistics integer 
---@field missing_requests integer 
defines.control_behavior.roboport.read_items_mode.none = 0
defines.control_behavior.roboport.read_items_mode.logistics = 0
defines.control_behavior.roboport.read_items_mode.missing_requests = 0



defines.control_behavior.rocket_silo = {}
defines.control_behavior.rocket_silo.read_mode = {}
---@class read_mode_def
---@field none integer 
---@field logistic_inventory integer 
---@field orbital_requests integer 
defines.control_behavior.rocket_silo.read_mode.none = 0
defines.control_behavior.rocket_silo.read_mode.logistic_inventory = 0
defines.control_behavior.rocket_silo.read_mode.orbital_requests = 0



defines.control_behavior.transport_belt = {}
defines.control_behavior.transport_belt.content_read_mode = {}
---@class content_read_mode_def
---@field pulse integer 
---@field hold integer 
---@field entire_belt_hold integer 
defines.control_behavior.transport_belt.content_read_mode.pulse = 0
defines.control_behavior.transport_belt.content_read_mode.hold = 0
defines.control_behavior.transport_belt.content_read_mode.entire_belt_hold = 0



defines.control_behavior.type = {}
---@class type_def
---@field container integer [LuaContainerControlBehavior](runtime:LuaContainerControlBehavior)
---@field generic_on_off integer [LuaGenericOnOffControlBehavior](runtime:LuaGenericOnOffControlBehavior)
---@field inserter integer [LuaInserterControlBehavior](runtime:LuaInserterControlBehavior)
---@field lamp integer [LuaLampControlBehavior](runtime:LuaLampControlBehavior)
---@field logistic_container integer [LuaLogisticContainerControlBehavior](runtime:LuaLogisticContainerControlBehavior)
---@field roboport integer [LuaRoboportControlBehavior](runtime:LuaRoboportControlBehavior)
---@field storage_tank integer [LuaStorageTankControlBehavior](runtime:LuaStorageTankControlBehavior)
---@field train_stop integer [LuaTrainStopControlBehavior](runtime:LuaTrainStopControlBehavior)
---@field decider_combinator integer [LuaDeciderCombinatorControlBehavior](runtime:LuaDeciderCombinatorControlBehavior)
---@field arithmetic_combinator integer [LuaArithmeticCombinatorControlBehavior](runtime:LuaArithmeticCombinatorControlBehavior)
---@field constant_combinator integer [LuaConstantCombinatorControlBehavior](runtime:LuaConstantCombinatorControlBehavior)
---@field transport_belt integer [LuaTransportBeltControlBehavior](runtime:LuaTransportBeltControlBehavior)
---@field accumulator integer [LuaAccumulatorControlBehavior](runtime:LuaAccumulatorControlBehavior)
---@field rail_signal integer [LuaRailSignalBaseControlBehavior](runtime:LuaRailSignalBaseControlBehavior)
---@field rail_chain_signal integer [LuaRailSignalBaseControlBehavior](runtime:LuaRailSignalBaseControlBehavior)
---@field wall integer [LuaWallControlBehavior](runtime:LuaWallControlBehavior)
---@field mining_drill integer [LuaMiningDrillControlBehavior](runtime:LuaMiningDrillControlBehavior)
---@field programmable_speaker integer [LuaProgrammableSpeakerControlBehavior](runtime:LuaProgrammableSpeakerControlBehavior)
---@field assembling_machine integer [LuaAssemblingMachineControlBehavior](runtime:LuaAssemblingMachineControlBehavior)
---@field pump integer [LuaPumpControlBehavior](runtime:LuaPumpControlBehavior)
---@field selector_combinator integer [LuaSelectorCombinatorControlBehavior](runtime:LuaSelectorCombinatorControlBehavior)
---@field rocket_silo integer [LuaRocketSiloControlBehavior](runtime:LuaRocketSiloControlBehavior)
---@field turret integer [LuaTurretControlBehavior](runtime:LuaTurretControlBehavior)
---@field reactor integer [LuaReactorControlBehavior](runtime:LuaReactorControlBehavior)
---@field space_platform_hub integer [LuaSpacePlatformHubControlBehavior](runtime:LuaSpacePlatformHubControlBehavior)
---@field artillery_turret integer [LuaArtilleryTurretControlBehavior](runtime:LuaArtilleryTurretControlBehavior)
---@field asteroid_collector integer [LuaAsteroidCollectorControlBehavior](runtime:LuaAsteroidCollectorControlBehavior)
---@field radar integer [LuaRadarControlBehavior](runtime:LuaRadarControlBehavior)
---@field display_panel integer [LuaDisplayPanelControlBehavior](runtime:LuaDisplayPanelControlBehavior)
---@field loader integer [LuaLoaderControlBehavior](runtime:LuaLoaderControlBehavior)
---@field cargo_landing_pad integer [LuaCargoLandingPadControlBehavior](runtime:LuaCargoLandingPadControlBehavior)
---@field agricultural_tower integer [LuaAgriculturalTowerControlBehavior](runtime:LuaAgriculturalTowerControlBehavior)
---@field furnace integer [LuaFurnaceControlBehavior](runtime:LuaFurnaceControlBehavior)
---@field proxy_container integer [LuaProxyContainerControlBehavior](runtime:LuaProxyContainerControlBehavior)
---@field splitter integer [LuaSplitterControlBehavior](runtime:LuaSplitterControlBehavior)
defines.control_behavior.type.container = 0
defines.control_behavior.type.generic_on_off = 0
defines.control_behavior.type.inserter = 0
defines.control_behavior.type.lamp = 0
defines.control_behavior.type.logistic_container = 0
defines.control_behavior.type.roboport = 0
defines.control_behavior.type.storage_tank = 0
defines.control_behavior.type.train_stop = 0
defines.control_behavior.type.decider_combinator = 0
defines.control_behavior.type.arithmetic_combinator = 0
defines.control_behavior.type.constant_combinator = 0
defines.control_behavior.type.transport_belt = 0
defines.control_behavior.type.accumulator = 0
defines.control_behavior.type.rail_signal = 0
defines.control_behavior.type.rail_chain_signal = 0
defines.control_behavior.type.wall = 0
defines.control_behavior.type.mining_drill = 0
defines.control_behavior.type.programmable_speaker = 0
defines.control_behavior.type.assembling_machine = 0
defines.control_behavior.type.pump = 0
defines.control_behavior.type.selector_combinator = 0
defines.control_behavior.type.rocket_silo = 0
defines.control_behavior.type.turret = 0
defines.control_behavior.type.reactor = 0
defines.control_behavior.type.space_platform_hub = 0
defines.control_behavior.type.artillery_turret = 0
defines.control_behavior.type.asteroid_collector = 0
defines.control_behavior.type.radar = 0
defines.control_behavior.type.display_panel = 0
defines.control_behavior.type.loader = 0
defines.control_behavior.type.cargo_landing_pad = 0
defines.control_behavior.type.agricultural_tower = 0
defines.control_behavior.type.furnace = 0
defines.control_behavior.type.proxy_container = 0
defines.control_behavior.type.splitter = 0



defines.controllers = {}
---@class controllers_def
---@field ghost integer Can't interact with the world, can only observe. Used in the multiplayer waiting-to-respawn screen.
---@field character integer The controller controls a character. This is the default controller in freeplay.
---@field god integer The controller isn't tied to a character. This is the default controller in sandbox.
---@field editor integer The Editor Controller near ultimate power to do almost anything in the game.
---@field cutscene integer The player can't interact with the world, and the camera pans around in a predefined manner.
---@field spectator integer Can't change anything in the world but can view anything.
---@field remote integer Can't move/change items but can build ghosts/change settings.
defines.controllers.ghost = 0
defines.controllers.character = 0
defines.controllers.god = 0
defines.controllers.editor = 0
defines.controllers.cutscene = 0
defines.controllers.spectator = 0
defines.controllers.remote = 0


defines.deconstruction_item = {}
defines.deconstruction_item.entity_filter_mode = {}
---@class entity_filter_mode_def
---@field whitelist integer 
---@field blacklist integer 
defines.deconstruction_item.entity_filter_mode.whitelist = 0
defines.deconstruction_item.entity_filter_mode.blacklist = 0


defines.deconstruction_item.tile_filter_mode = {}
---@class tile_filter_mode_def
---@field whitelist integer 
---@field blacklist integer 
defines.deconstruction_item.tile_filter_mode.whitelist = 0
defines.deconstruction_item.tile_filter_mode.blacklist = 0


defines.deconstruction_item.tile_selection_mode = {}
---@class tile_selection_mode_def
---@field normal integer 
---@field always integer 
---@field never integer 
---@field only integer 
defines.deconstruction_item.tile_selection_mode.normal = 0
defines.deconstruction_item.tile_selection_mode.always = 0
defines.deconstruction_item.tile_selection_mode.never = 0
defines.deconstruction_item.tile_selection_mode.only = 0



defines.difficulty = {}
---@class difficulty_def
---@field easy integer 
---@field normal integer 
---@field hard integer 
defines.difficulty.easy = 0
defines.difficulty.normal = 0
defines.difficulty.hard = 0


defines.direction = {}
---@class direction_def
---@field north integer 
---@field northnortheast integer 
---@field northeast integer 
---@field eastnortheast integer 
---@field east integer 
---@field eastsoutheast integer 
---@field southeast integer 
---@field southsoutheast integer 
---@field south integer 
---@field southsouthwest integer 
---@field southwest integer 
---@field westsouthwest integer 
---@field west integer 
---@field westnorthwest integer 
---@field northwest integer 
---@field northnorthwest integer 
defines.direction.north = 0
defines.direction.northnortheast = 0
defines.direction.northeast = 0
defines.direction.eastnortheast = 0
defines.direction.east = 0
defines.direction.eastsoutheast = 0
defines.direction.southeast = 0
defines.direction.southsoutheast = 0
defines.direction.south = 0
defines.direction.southsouthwest = 0
defines.direction.southwest = 0
defines.direction.westsouthwest = 0
defines.direction.west = 0
defines.direction.westnorthwest = 0
defines.direction.northwest = 0
defines.direction.northnorthwest = 0


defines.disconnect_reason = {}
---@class disconnect_reason_def
---@field quit integer 
---@field dropped integer 
---@field reconnect integer 
---@field wrong_input integer 
---@field desync_limit_reached integer 
---@field cannot_keep_up integer 
---@field afk integer 
---@field kicked integer 
---@field kicked_and_deleted integer 
---@field banned integer 
---@field switching_servers integer 
defines.disconnect_reason.quit = 0
defines.disconnect_reason.dropped = 0
defines.disconnect_reason.reconnect = 0
defines.disconnect_reason.wrong_input = 0
defines.disconnect_reason.desync_limit_reached = 0
defines.disconnect_reason.cannot_keep_up = 0
defines.disconnect_reason.afk = 0
defines.disconnect_reason.kicked = 0
defines.disconnect_reason.kicked_and_deleted = 0
defines.disconnect_reason.banned = 0
defines.disconnect_reason.switching_servers = 0


defines.distraction = {}
---@class distraction_def
---@field none integer Perform command even if someone attacks the unit.
---@field by_enemy integer Attack closer enemy entities with force.
---@field by_anything integer Attack closer enemy entities, including entities "built" by player (belts, inserters, chests).
---@field by_damage integer Attack when attacked.
defines.distraction.none = 0
defines.distraction.by_enemy = 0
defines.distraction.by_anything = 0
defines.distraction.by_damage = 0


defines.entity_status = {}
---@class entity_status_def
---@field working integer 
---@field normal integer 
---@field ghost integer Used by ghosts.
---@field broken integer Only used if set through [ContainerPrototype::default_status](prototype:ContainerPrototype::default_status).
---@field no_power integer 
---@field low_power integer 
---@field no_fuel integer 
---@field frozen integer 
---@field disabled_by_control_behavior integer 
---@field opened_by_circuit_network integer 
---@field closed_by_circuit_network integer 
---@field disabled_by_script integer 
---@field marked_for_deconstruction integer 
---@field paused integer Used by space platform hubs.
---@field not_plugged_in_electric_network integer Used by generators and solar panels.
---@field networks_connected integer Used by power switches.
---@field networks_disconnected integer Used by power switches.
---@field charging integer Used by accumulators.
---@field discharging integer Used by accumulators.
---@field fully_charged integer Used by accumulators.
---@field out_of_logistic_network integer Used by logistic containers.
---@field no_recipe integer Used by assembling machines.
---@field no_ingredients integer Used by furnaces.
---@field no_input_fluid integer Used by boilers, fluid turrets and fluid energy sources: Boiler has no fluid to work with.
---@field no_research_in_progress integer Used by labs.
---@field no_minable_resources integer Used by mining drills.
---@field not_connected_to_hub_or_pad integer Used by cargo bays.
---@field low_input_fluid integer Used by boilers and fluid turrets: Boiler still has some fluid but is about to run out.
---@field fluid_ingredient_shortage integer Used by crafting machines.
---@field full_output integer Used by crafting machines, boilers, burner energy sources and reactors: Reactor/burner has full burnt result inventory, boiler has full output fluidbox.
---@field not_enough_space_in_output integer Used by agricultural towers.
---@field full_burnt_result_output integer Used by burner energy sources.
---@field item_ingredient_shortage integer Used by crafting machines.
---@field missing_required_fluid integer Used by mining drills when the mining fluid is missing.
---@field missing_science_packs integer Used by labs.
---@field waiting_for_source_items integer Used by inserters.
---@field waiting_for_more_items integer Used by inserters when wait_for_full_hand is set.
---@field waiting_for_space_in_destination integer Used by inserters and mining drills.
---@field preparing_rocket_for_launch integer Used by the rocket silo.
---@field waiting_to_launch_rocket integer Used by the rocket silo.
---@field waiting_for_space_in_platform_hub integer Used by the rocket silo.
---@field launching_rocket integer Used by the rocket silo.
---@field thrust_not_required integer Used by thrusters.
---@field on_the_way integer Used by space platform hubs.
---@field waiting_in_orbit integer Used by space platform hubs.
---@field waiting_at_stop integer Used by trains.
---@field waiting_for_rockets_to_arrive integer Used by space platform hubs.
---@field not_enough_thrust integer Used by space platform hubs.
---@field destination_stop_full integer Used by trains.
---@field no_path integer Used by trains and space platform hubs.
---@field no_modules_to_transmit integer Used by beacons.
---@field recharging_after_power_outage integer Used by roboports.
---@field waiting_for_target_to_be_built integer Used by inserters targeting entity ghosts.
---@field waiting_for_train integer Used by inserters targeting rails.
---@field no_ammo integer Used by ammo turrets.
---@field low_temperature integer Used by heat energy sources.
---@field disabled integer Used by constant combinators: Combinator is turned off via switch in GUI.
---@field turned_off_during_daytime integer Used by lamps.
---@field not_connected_to_rail integer Used by rail signals.
---@field cant_divide_segments integer Used by rail signals.
---@field no_filter integer Used by filter inserters.
---@field no_spot_seedable_by_inputs integer Used by agricultural towers.
---@field waiting_for_plants_to_grow integer Used by agricultural towers.
---@field computing_navigation integer Used by asteroid collectors.
---@field pipeline_overextended integer Used by pipes, pipes to ground and storage tanks.
---@field recipe_not_researched integer Used by assembling machines.
---@field recipe_is_parameter integer Used by assembling machines.
defines.entity_status.working = 0
defines.entity_status.normal = 0
defines.entity_status.ghost = 0
defines.entity_status.broken = 0
defines.entity_status.no_power = 0
defines.entity_status.low_power = 0
defines.entity_status.no_fuel = 0
defines.entity_status.frozen = 0
defines.entity_status.disabled_by_control_behavior = 0
defines.entity_status.opened_by_circuit_network = 0
defines.entity_status.closed_by_circuit_network = 0
defines.entity_status.disabled_by_script = 0
defines.entity_status.marked_for_deconstruction = 0
defines.entity_status.paused = 0
defines.entity_status.not_plugged_in_electric_network = 0
defines.entity_status.networks_connected = 0
defines.entity_status.networks_disconnected = 0
defines.entity_status.charging = 0
defines.entity_status.discharging = 0
defines.entity_status.fully_charged = 0
defines.entity_status.out_of_logistic_network = 0
defines.entity_status.no_recipe = 0
defines.entity_status.no_ingredients = 0
defines.entity_status.no_input_fluid = 0
defines.entity_status.no_research_in_progress = 0
defines.entity_status.no_minable_resources = 0
defines.entity_status.not_connected_to_hub_or_pad = 0
defines.entity_status.low_input_fluid = 0
defines.entity_status.fluid_ingredient_shortage = 0
defines.entity_status.full_output = 0
defines.entity_status.not_enough_space_in_output = 0
defines.entity_status.full_burnt_result_output = 0
defines.entity_status.item_ingredient_shortage = 0
defines.entity_status.missing_required_fluid = 0
defines.entity_status.missing_science_packs = 0
defines.entity_status.waiting_for_source_items = 0
defines.entity_status.waiting_for_more_items = 0
defines.entity_status.waiting_for_space_in_destination = 0
defines.entity_status.preparing_rocket_for_launch = 0
defines.entity_status.waiting_to_launch_rocket = 0
defines.entity_status.waiting_for_space_in_platform_hub = 0
defines.entity_status.launching_rocket = 0
defines.entity_status.thrust_not_required = 0
defines.entity_status.on_the_way = 0
defines.entity_status.waiting_in_orbit = 0
defines.entity_status.waiting_at_stop = 0
defines.entity_status.waiting_for_rockets_to_arrive = 0
defines.entity_status.not_enough_thrust = 0
defines.entity_status.destination_stop_full = 0
defines.entity_status.no_path = 0
defines.entity_status.no_modules_to_transmit = 0
defines.entity_status.recharging_after_power_outage = 0
defines.entity_status.waiting_for_target_to_be_built = 0
defines.entity_status.waiting_for_train = 0
defines.entity_status.no_ammo = 0
defines.entity_status.low_temperature = 0
defines.entity_status.disabled = 0
defines.entity_status.turned_off_during_daytime = 0
defines.entity_status.not_connected_to_rail = 0
defines.entity_status.cant_divide_segments = 0
defines.entity_status.no_filter = 0
defines.entity_status.no_spot_seedable_by_inputs = 0
defines.entity_status.waiting_for_plants_to_grow = 0
defines.entity_status.computing_navigation = 0
defines.entity_status.pipeline_overextended = 0
defines.entity_status.recipe_not_researched = 0
defines.entity_status.recipe_is_parameter = 0


defines.entity_status_diode = {}
---@class entity_status_diode_def
---@field green integer 
---@field red integer 
---@field yellow integer 
defines.entity_status_diode.green = 0
defines.entity_status_diode.red = 0
defines.entity_status_diode.yellow = 0


defines.events = {}
---@class events_def
---@field on_achievement_gained integer 
---@field on_ai_command_completed integer 
---@field on_area_cloned integer 
---@field on_biter_base_built integer 
---@field on_brush_cloned integer 
---@field on_build_base_arrived integer 
---@field on_built_entity integer 
---@field on_cancelled_deconstruction integer 
---@field on_cancelled_upgrade integer 
---@field on_cargo_pod_delivered_cargo integer 
---@field on_cargo_pod_finished_ascending integer 
---@field on_cargo_pod_finished_descending integer 
---@field on_cargo_pod_started_ascending integer 
---@field on_character_corpse_expired integer 
---@field on_chart_tag_added integer 
---@field on_chart_tag_modified integer 
---@field on_chart_tag_removed integer 
---@field on_chunk_charted integer 
---@field on_chunk_deleted integer 
---@field on_chunk_generated integer 
---@field on_combat_robot_expired integer 
---@field on_console_chat integer 
---@field on_console_command integer 
---@field on_cutscene_cancelled integer 
---@field on_cutscene_finished integer 
---@field on_cutscene_started integer 
---@field on_cutscene_waypoint_reached integer 
---@field on_entity_cloned integer 
---@field on_entity_color_changed integer 
---@field on_entity_damaged integer 
---@field on_entity_died integer 
---@field on_entity_logistic_slot_changed integer 
---@field on_entity_renamed integer 
---@field on_entity_settings_pasted integer 
---@field on_entity_spawned integer 
---@field on_equipment_inserted integer 
---@field on_equipment_removed integer 
---@field on_force_cease_fire_changed integer 
---@field on_force_created integer 
---@field on_force_friends_changed integer 
---@field on_force_reset integer 
---@field on_forces_merged integer 
---@field on_forces_merging integer 
---@field on_game_created_from_scenario integer 
---@field on_gui_checked_state_changed integer 
---@field on_gui_click integer 
---@field on_gui_closed integer 
---@field on_gui_confirmed integer 
---@field on_gui_elem_changed integer 
---@field on_gui_hover integer 
---@field on_gui_leave integer 
---@field on_gui_location_changed integer 
---@field on_gui_opened integer 
---@field on_gui_selected_tab_changed integer 
---@field on_gui_selection_state_changed integer 
---@field on_gui_switch_state_changed integer 
---@field on_gui_text_changed integer 
---@field on_gui_value_changed integer 
---@field on_land_mine_armed integer 
---@field on_lua_shortcut integer 
---@field on_marked_for_deconstruction integer 
---@field on_marked_for_upgrade integer 
---@field on_market_item_purchased integer 
---@field on_mod_item_opened integer 
---@field on_multiplayer_init integer 
---@field on_object_destroyed integer 
---@field on_permission_group_added integer 
---@field on_permission_group_deleted integer 
---@field on_permission_group_edited integer 
---@field on_permission_string_imported integer 
---@field on_picked_up_item integer 
---@field on_player_alt_reverse_selected_area integer 
---@field on_player_alt_selected_area integer 
---@field on_player_ammo_inventory_changed integer 
---@field on_player_armor_inventory_changed integer 
---@field on_player_banned integer 
---@field on_player_built_tile integer 
---@field on_player_cancelled_crafting integer 
---@field on_player_changed_force integer 
---@field on_player_changed_position integer 
---@field on_player_changed_surface integer 
---@field on_player_cheat_mode_disabled integer 
---@field on_player_cheat_mode_enabled integer 
---@field on_player_clicked_gps_tag integer 
---@field on_player_configured_blueprint integer 
---@field on_player_controller_changed integer 
---@field on_player_crafted_item integer 
---@field on_player_created integer 
---@field on_player_cursor_stack_changed integer 
---@field on_player_deconstructed_area integer 
---@field on_player_demoted integer 
---@field on_player_died integer 
---@field on_player_display_density_scale_changed integer 
---@field on_player_display_resolution_changed integer 
---@field on_player_display_scale_changed integer 
---@field on_player_driving_changed_state integer 
---@field on_player_dropped_item integer 
---@field on_player_dropped_item_into_entity integer 
---@field on_player_fast_transferred integer 
---@field on_player_flipped_entity integer 
---@field on_player_flushed_fluid integer 
---@field on_player_gun_inventory_changed integer 
---@field on_player_input_method_changed integer 
---@field on_player_joined_game integer 
---@field on_player_kicked integer 
---@field on_player_left_game integer 
---@field on_player_locale_changed integer 
---@field on_player_main_inventory_changed integer 
---@field on_player_mined_entity integer 
---@field on_player_mined_item integer 
---@field on_player_mined_tile integer 
---@field on_player_muted integer 
---@field on_player_pipette integer 
---@field on_player_placed_equipment integer 
---@field on_player_promoted integer 
---@field on_player_removed integer 
---@field on_player_removed_equipment integer 
---@field on_player_repaired_entity integer 
---@field on_player_respawned integer 
---@field on_player_reverse_selected_area integer 
---@field on_player_rotated_entity integer 
---@field on_player_selected_area integer 
---@field on_player_set_quick_bar_slot integer 
---@field on_player_setup_blueprint integer 
---@field on_player_toggled_alt_mode integer 
---@field on_player_toggled_map_editor integer 
---@field on_player_trash_inventory_changed integer 
---@field on_player_unbanned integer 
---@field on_player_unmuted integer 
---@field on_player_used_capsule integer 
---@field on_player_used_spidertron_remote integer 
---@field on_post_entity_died integer 
---@field on_post_segmented_unit_died integer 
---@field on_pre_build integer 
---@field on_pre_chunk_deleted integer 
---@field on_pre_entity_settings_pasted integer 
---@field on_pre_ghost_deconstructed integer 
---@field on_pre_ghost_upgraded integer 
---@field on_pre_permission_group_deleted integer 
---@field on_pre_permission_string_imported integer 
---@field on_pre_player_crafted_item integer 
---@field on_pre_player_died integer 
---@field on_pre_player_left_game integer 
---@field on_pre_player_mined_item integer 
---@field on_pre_player_removed integer 
---@field on_pre_player_toggled_map_editor integer 
---@field on_pre_robot_exploded_cliff integer 
---@field on_pre_scenario_finished integer 
---@field on_pre_script_inventory_resized integer 
---@field on_pre_surface_cleared integer 
---@field on_pre_surface_deleted integer 
---@field on_redo_applied integer 
---@field on_research_cancelled integer 
---@field on_research_finished integer 
---@field on_research_moved integer 
---@field on_research_queued integer 
---@field on_research_reversed integer 
---@field on_research_started integer 
---@field on_resource_depleted integer 
---@field on_robot_built_entity integer 
---@field on_robot_built_tile integer 
---@field on_robot_exploded_cliff integer 
---@field on_robot_mined integer 
---@field on_robot_mined_entity integer 
---@field on_robot_mined_tile integer 
---@field on_robot_pre_mined integer 
---@field on_rocket_launch_ordered integer 
---@field on_rocket_launched integer 
---@field on_runtime_mod_setting_changed integer 
---@field on_script_inventory_resized integer 
---@field on_script_path_request_finished integer 
---@field on_script_trigger_effect integer 
---@field on_sector_scanned integer 
---@field on_segment_entity_created integer 
---@field on_segmented_unit_created integer 
---@field on_segmented_unit_damaged integer 
---@field on_segmented_unit_died integer 
---@field on_selected_entity_changed integer 
---@field on_singleplayer_init integer 
---@field on_space_platform_built_entity integer 
---@field on_space_platform_built_tile integer 
---@field on_space_platform_changed_state integer 
---@field on_space_platform_mined_entity integer 
---@field on_space_platform_mined_item integer 
---@field on_space_platform_mined_tile integer 
---@field on_space_platform_pre_mined integer 
---@field on_spider_command_completed integer 
---@field on_string_translated integer 
---@field on_surface_cleared integer 
---@field on_surface_created integer 
---@field on_surface_deleted integer 
---@field on_surface_imported integer 
---@field on_surface_renamed integer 
---@field on_technology_effects_reset integer 
---@field on_territory_created integer 
---@field on_territory_destroyed integer 
---@field on_tick integer 
---@field on_tower_mined_plant integer 
---@field on_tower_planted_seed integer 
---@field on_tower_pre_mined_plant integer 
---@field on_train_changed_state integer 
---@field on_train_created integer 
---@field on_train_schedule_changed integer 
---@field on_trigger_created_entity integer 
---@field on_trigger_fired_artillery integer 
---@field on_udp_packet_received integer 
---@field on_undo_applied integer 
---@field on_unit_added_to_group integer 
---@field on_unit_group_created integer 
---@field on_unit_group_finished_gathering integer 
---@field on_unit_removed_from_group integer 
---@field on_worker_robot_expired integer 
---@field script_raised_built integer 
---@field script_raised_destroy integer 
---@field script_raised_destroy_segmented_unit integer 
---@field script_raised_revive integer 
---@field script_raised_set_tiles integer 
---@field script_raised_teleported integer 
defines.events.on_achievement_gained = 0
defines.events.on_ai_command_completed = 0
defines.events.on_area_cloned = 0
defines.events.on_biter_base_built = 0
defines.events.on_brush_cloned = 0
defines.events.on_build_base_arrived = 0
defines.events.on_built_entity = 0
defines.events.on_cancelled_deconstruction = 0
defines.events.on_cancelled_upgrade = 0
defines.events.on_cargo_pod_delivered_cargo = 0
defines.events.on_cargo_pod_finished_ascending = 0
defines.events.on_cargo_pod_finished_descending = 0
defines.events.on_cargo_pod_started_ascending = 0
defines.events.on_character_corpse_expired = 0
defines.events.on_chart_tag_added = 0
defines.events.on_chart_tag_modified = 0
defines.events.on_chart_tag_removed = 0
defines.events.on_chunk_charted = 0
defines.events.on_chunk_deleted = 0
defines.events.on_chunk_generated = 0
defines.events.on_combat_robot_expired = 0
defines.events.on_console_chat = 0
defines.events.on_console_command = 0
defines.events.on_cutscene_cancelled = 0
defines.events.on_cutscene_finished = 0
defines.events.on_cutscene_started = 0
defines.events.on_cutscene_waypoint_reached = 0
defines.events.on_entity_cloned = 0
defines.events.on_entity_color_changed = 0
defines.events.on_entity_damaged = 0
defines.events.on_entity_died = 0
defines.events.on_entity_logistic_slot_changed = 0
defines.events.on_entity_renamed = 0
defines.events.on_entity_settings_pasted = 0
defines.events.on_entity_spawned = 0
defines.events.on_equipment_inserted = 0
defines.events.on_equipment_removed = 0
defines.events.on_force_cease_fire_changed = 0
defines.events.on_force_created = 0
defines.events.on_force_friends_changed = 0
defines.events.on_force_reset = 0
defines.events.on_forces_merged = 0
defines.events.on_forces_merging = 0
defines.events.on_game_created_from_scenario = 0
defines.events.on_gui_checked_state_changed = 0
defines.events.on_gui_click = 0
defines.events.on_gui_closed = 0
defines.events.on_gui_confirmed = 0
defines.events.on_gui_elem_changed = 0
defines.events.on_gui_hover = 0
defines.events.on_gui_leave = 0
defines.events.on_gui_location_changed = 0
defines.events.on_gui_opened = 0
defines.events.on_gui_selected_tab_changed = 0
defines.events.on_gui_selection_state_changed = 0
defines.events.on_gui_switch_state_changed = 0
defines.events.on_gui_text_changed = 0
defines.events.on_gui_value_changed = 0
defines.events.on_land_mine_armed = 0
defines.events.on_lua_shortcut = 0
defines.events.on_marked_for_deconstruction = 0
defines.events.on_marked_for_upgrade = 0
defines.events.on_market_item_purchased = 0
defines.events.on_mod_item_opened = 0
defines.events.on_multiplayer_init = 0
defines.events.on_object_destroyed = 0
defines.events.on_permission_group_added = 0
defines.events.on_permission_group_deleted = 0
defines.events.on_permission_group_edited = 0
defines.events.on_permission_string_imported = 0
defines.events.on_picked_up_item = 0
defines.events.on_player_alt_reverse_selected_area = 0
defines.events.on_player_alt_selected_area = 0
defines.events.on_player_ammo_inventory_changed = 0
defines.events.on_player_armor_inventory_changed = 0
defines.events.on_player_banned = 0
defines.events.on_player_built_tile = 0
defines.events.on_player_cancelled_crafting = 0
defines.events.on_player_changed_force = 0
defines.events.on_player_changed_position = 0
defines.events.on_player_changed_surface = 0
defines.events.on_player_cheat_mode_disabled = 0
defines.events.on_player_cheat_mode_enabled = 0
defines.events.on_player_clicked_gps_tag = 0
defines.events.on_player_configured_blueprint = 0
defines.events.on_player_controller_changed = 0
defines.events.on_player_crafted_item = 0
defines.events.on_player_created = 0
defines.events.on_player_cursor_stack_changed = 0
defines.events.on_player_deconstructed_area = 0
defines.events.on_player_demoted = 0
defines.events.on_player_died = 0
defines.events.on_player_display_density_scale_changed = 0
defines.events.on_player_display_resolution_changed = 0
defines.events.on_player_display_scale_changed = 0
defines.events.on_player_driving_changed_state = 0
defines.events.on_player_dropped_item = 0
defines.events.on_player_dropped_item_into_entity = 0
defines.events.on_player_fast_transferred = 0
defines.events.on_player_flipped_entity = 0
defines.events.on_player_flushed_fluid = 0
defines.events.on_player_gun_inventory_changed = 0
defines.events.on_player_input_method_changed = 0
defines.events.on_player_joined_game = 0
defines.events.on_player_kicked = 0
defines.events.on_player_left_game = 0
defines.events.on_player_locale_changed = 0
defines.events.on_player_main_inventory_changed = 0
defines.events.on_player_mined_entity = 0
defines.events.on_player_mined_item = 0
defines.events.on_player_mined_tile = 0
defines.events.on_player_muted = 0
defines.events.on_player_pipette = 0
defines.events.on_player_placed_equipment = 0
defines.events.on_player_promoted = 0
defines.events.on_player_removed = 0
defines.events.on_player_removed_equipment = 0
defines.events.on_player_repaired_entity = 0
defines.events.on_player_respawned = 0
defines.events.on_player_reverse_selected_area = 0
defines.events.on_player_rotated_entity = 0
defines.events.on_player_selected_area = 0
defines.events.on_player_set_quick_bar_slot = 0
defines.events.on_player_setup_blueprint = 0
defines.events.on_player_toggled_alt_mode = 0
defines.events.on_player_toggled_map_editor = 0
defines.events.on_player_trash_inventory_changed = 0
defines.events.on_player_unbanned = 0
defines.events.on_player_unmuted = 0
defines.events.on_player_used_capsule = 0
defines.events.on_player_used_spidertron_remote = 0
defines.events.on_post_entity_died = 0
defines.events.on_post_segmented_unit_died = 0
defines.events.on_pre_build = 0
defines.events.on_pre_chunk_deleted = 0
defines.events.on_pre_entity_settings_pasted = 0
defines.events.on_pre_ghost_deconstructed = 0
defines.events.on_pre_ghost_upgraded = 0
defines.events.on_pre_permission_group_deleted = 0
defines.events.on_pre_permission_string_imported = 0
defines.events.on_pre_player_crafted_item = 0
defines.events.on_pre_player_died = 0
defines.events.on_pre_player_left_game = 0
defines.events.on_pre_player_mined_item = 0
defines.events.on_pre_player_removed = 0
defines.events.on_pre_player_toggled_map_editor = 0
defines.events.on_pre_robot_exploded_cliff = 0
defines.events.on_pre_scenario_finished = 0
defines.events.on_pre_script_inventory_resized = 0
defines.events.on_pre_surface_cleared = 0
defines.events.on_pre_surface_deleted = 0
defines.events.on_redo_applied = 0
defines.events.on_research_cancelled = 0
defines.events.on_research_finished = 0
defines.events.on_research_moved = 0
defines.events.on_research_queued = 0
defines.events.on_research_reversed = 0
defines.events.on_research_started = 0
defines.events.on_resource_depleted = 0
defines.events.on_robot_built_entity = 0
defines.events.on_robot_built_tile = 0
defines.events.on_robot_exploded_cliff = 0
defines.events.on_robot_mined = 0
defines.events.on_robot_mined_entity = 0
defines.events.on_robot_mined_tile = 0
defines.events.on_robot_pre_mined = 0
defines.events.on_rocket_launch_ordered = 0
defines.events.on_rocket_launched = 0
defines.events.on_runtime_mod_setting_changed = 0
defines.events.on_script_inventory_resized = 0
defines.events.on_script_path_request_finished = 0
defines.events.on_script_trigger_effect = 0
defines.events.on_sector_scanned = 0
defines.events.on_segment_entity_created = 0
defines.events.on_segmented_unit_created = 0
defines.events.on_segmented_unit_damaged = 0
defines.events.on_segmented_unit_died = 0
defines.events.on_selected_entity_changed = 0
defines.events.on_singleplayer_init = 0
defines.events.on_space_platform_built_entity = 0
defines.events.on_space_platform_built_tile = 0
defines.events.on_space_platform_changed_state = 0
defines.events.on_space_platform_mined_entity = 0
defines.events.on_space_platform_mined_item = 0
defines.events.on_space_platform_mined_tile = 0
defines.events.on_space_platform_pre_mined = 0
defines.events.on_spider_command_completed = 0
defines.events.on_string_translated = 0
defines.events.on_surface_cleared = 0
defines.events.on_surface_created = 0
defines.events.on_surface_deleted = 0
defines.events.on_surface_imported = 0
defines.events.on_surface_renamed = 0
defines.events.on_technology_effects_reset = 0
defines.events.on_territory_created = 0
defines.events.on_territory_destroyed = 0
defines.events.on_tick = 0
defines.events.on_tower_mined_plant = 0
defines.events.on_tower_planted_seed = 0
defines.events.on_tower_pre_mined_plant = 0
defines.events.on_train_changed_state = 0
defines.events.on_train_created = 0
defines.events.on_train_schedule_changed = 0
defines.events.on_trigger_created_entity = 0
defines.events.on_trigger_fired_artillery = 0
defines.events.on_udp_packet_received = 0
defines.events.on_undo_applied = 0
defines.events.on_unit_added_to_group = 0
defines.events.on_unit_group_created = 0
defines.events.on_unit_group_finished_gathering = 0
defines.events.on_unit_removed_from_group = 0
defines.events.on_worker_robot_expired = 0
defines.events.script_raised_built = 0
defines.events.script_raised_destroy = 0
defines.events.script_raised_destroy_segmented_unit = 0
defines.events.script_raised_revive = 0
defines.events.script_raised_set_tiles = 0
defines.events.script_raised_teleported = 0


defines.flow_precision_index = {}
---@class flow_precision_index_def
---@field five_seconds integer 
---@field one_minute integer 
---@field ten_minutes integer 
---@field one_hour integer 
---@field ten_hours integer 
---@field fifty_hours integer 
---@field two_hundred_fifty_hours integer 
---@field one_thousand_hours integer 
defines.flow_precision_index.five_seconds = 0
defines.flow_precision_index.one_minute = 0
defines.flow_precision_index.ten_minutes = 0
defines.flow_precision_index.one_hour = 0
defines.flow_precision_index.ten_hours = 0
defines.flow_precision_index.fifty_hours = 0
defines.flow_precision_index.two_hundred_fifty_hours = 0
defines.flow_precision_index.one_thousand_hours = 0


defines.game_controller_interaction = {}
---@class game_controller_interaction_def
---@field always integer Game controller will always hover this element regardless of type or state.
---@field never integer Never hover this element with a game controller.
---@field normal integer Hover according to the element type and implementation.
defines.game_controller_interaction.always = 0
defines.game_controller_interaction.never = 0
defines.game_controller_interaction.normal = 0


defines.group_state = {}
---@class group_state_def
---@field gathering integer 
---@field moving integer 
---@field attacking_distraction integer 
---@field attacking_target integer 
---@field finished integer 
---@field pathfinding integer 
---@field wander_in_group integer 
defines.group_state.gathering = 0
defines.group_state.moving = 0
defines.group_state.attacking_distraction = 0
defines.group_state.attacking_target = 0
defines.group_state.finished = 0
defines.group_state.pathfinding = 0
defines.group_state.wander_in_group = 0


defines.gui_type = {}
---@class gui_type_def
---@field achievement integer 
---@field blueprint_library integer 
---@field bonus integer 
---@field controller integer 
---@field custom integer 
---@field entity integer 
---@field equipment integer 
---@field global_electric_network integer 
---@field item integer 
---@field logistic integer 
---@field none integer 
---@field opened_entity_grid integer 
---@field other_player integer 
---@field permissions integer 
---@field player_management integer 
---@field production integer 
---@field script_inventory integer 
---@field server_management integer 
---@field tile integer 
---@field trains integer 
defines.gui_type.achievement = 0
defines.gui_type.blueprint_library = 0
defines.gui_type.bonus = 0
defines.gui_type.controller = 0
defines.gui_type.custom = 0
defines.gui_type.entity = 0
defines.gui_type.equipment = 0
defines.gui_type.global_electric_network = 0
defines.gui_type.item = 0
defines.gui_type.logistic = 0
defines.gui_type.none = 0
defines.gui_type.opened_entity_grid = 0
defines.gui_type.other_player = 0
defines.gui_type.permissions = 0
defines.gui_type.player_management = 0
defines.gui_type.production = 0
defines.gui_type.script_inventory = 0
defines.gui_type.server_management = 0
defines.gui_type.tile = 0
defines.gui_type.trains = 0


defines.input_action = {}
---@class input_action_def
---@field activate_interrupt integer 
---@field activate_paste integer 
---@field add_decider_combinator_condition integer 
---@field add_decider_combinator_output integer 
---@field add_logistic_section integer 
---@field add_permission_group integer 
---@field add_pin integer 
---@field add_train_interrupt integer 
---@field add_train_station integer 
---@field adjust_blueprint_snapping integer 
---@field admin_action integer 
---@field alt_reverse_select_area integer 
---@field alt_select_area integer 
---@field alt_select_blueprint_entities integer 
---@field alternative_copy integer 
---@field begin_mining integer 
---@field begin_mining_terrain integer 
---@field build integer 
---@field build_rail integer 
---@field build_terrain integer 
---@field cancel_craft integer 
---@field cancel_deconstruct integer 
---@field cancel_delete_space_platform integer 
---@field cancel_new_blueprint integer 
---@field cancel_research integer 
---@field cancel_upgrade integer 
---@field change_active_character_tab integer 
---@field change_active_item_group_for_crafting integer 
---@field change_active_item_group_for_filters integer 
---@field change_active_quick_bar integer 
---@field change_arithmetic_combinator_parameters integer 
---@field change_entity_label integer 
---@field change_heading_riding_state integer 
---@field change_item_label integer 
---@field change_logistic_point_group integer 
---@field change_multiplayer_config integer 
---@field change_picking_state integer 
---@field change_programmable_speaker_alert_parameters integer 
---@field change_programmable_speaker_circuit_parameters integer 
---@field change_programmable_speaker_parameters integer 
---@field change_riding_state integer 
---@field change_selector_combinator_parameters integer 
---@field change_shooting_state integer 
---@field change_train_name integer 
---@field change_train_stop_station integer 
---@field change_train_wait_condition integer 
---@field change_train_wait_condition_data integer 
---@field cheat integer 
---@field clear_cursor integer 
---@field connect_rolling_stock integer 
---@field copy integer 
---@field copy_entity_settings integer 
---@field copy_large_opened_blueprint integer 
---@field copy_large_opened_item integer 
---@field copy_opened_blueprint integer 
---@field copy_opened_item integer 
---@field craft integer 
---@field create_space_platform integer 
---@field cursor_split integer 
---@field cursor_transfer integer 
---@field custom_input integer 
---@field cycle_blueprint_book_backwards integer 
---@field cycle_blueprint_book_forwards integer 
---@field cycle_quality_down integer 
---@field cycle_quality_up integer 
---@field deconstruct integer 
---@field delete_blueprint_library integer 
---@field delete_blueprint_record integer 
---@field delete_custom_tag integer 
---@field delete_logistic_group integer 
---@field delete_permission_group integer 
---@field delete_space_platform integer 
---@field destroy_item integer 
---@field destroy_opened_item integer 
---@field disconnect_rolling_stock integer 
---@field drag_decider_combinator_condition integer 
---@field drag_decider_combinator_output integer 
---@field drag_train_schedule integer 
---@field drag_train_schedule_interrupt integer 
---@field drag_train_wait_condition integer 
---@field drop_blueprint_record integer 
---@field drop_item integer 
---@field edit_blueprint_tool_preview integer 
---@field edit_custom_tag integer 
---@field edit_display_panel integer 
---@field edit_display_panel_always_show integer 
---@field edit_display_panel_icon integer 
---@field edit_display_panel_parameters integer 
---@field edit_display_panel_show_in_chart integer 
---@field edit_display_panel_single_entry integer 
---@field edit_interrupt integer 
---@field edit_permission_group integer 
---@field edit_pin integer 
---@field export_blueprint integer 
---@field fast_entity_split integer 
---@field fast_entity_transfer integer 
---@field flip_entity integer 
---@field flush_opened_entity_fluid integer 
---@field flush_opened_entity_specific_fluid integer 
---@field go_to_train_station integer 
---@field grab_blueprint_record integer 
---@field gui_checked_state_changed integer 
---@field gui_click integer 
---@field gui_confirmed integer 
---@field gui_elem_changed integer 
---@field gui_hover integer 
---@field gui_leave integer 
---@field gui_location_changed integer 
---@field gui_selected_tab_changed integer 
---@field gui_selection_state_changed integer 
---@field gui_switch_state_changed integer 
---@field gui_text_changed integer 
---@field gui_value_changed integer 
---@field import_blueprint integer 
---@field import_blueprint_string integer 
---@field import_blueprints_filtered integer 
---@field import_permissions_string integer 
---@field instantly_create_space_platform integer 
---@field inventory_split integer 
---@field inventory_transfer integer 
---@field land_at_planet integer 
---@field launch_rocket integer 
---@field lua_shortcut integer 
---@field map_editor_action integer 
---@field market_offer integer 
---@field mod_settings_changed integer 
---@field modify_decider_combinator_condition integer 
---@field modify_decider_combinator_output integer 
---@field move_pin integer 
---@field move_research integer 
---@field open_achievements_gui integer 
---@field open_blueprint_library_gui integer 
---@field open_blueprint_record integer 
---@field open_bonus_gui integer 
---@field open_character_gui integer 
---@field open_current_vehicle_gui integer 
---@field open_equipment integer 
---@field open_global_electric_network_gui integer 
---@field open_gui integer 
---@field open_item integer 
---@field open_logistics_gui integer 
---@field open_mod_item integer 
---@field open_new_platform_button_from_rocket_silo integer 
---@field open_opened_entity_grid integer 
---@field open_parent_of_opened_item integer 
---@field open_production_gui integer 
---@field open_train_gui integer 
---@field open_train_station_gui integer 
---@field open_trains_gui integer 
---@field parametrise_blueprint integer 
---@field paste_entity_settings integer 
---@field pin_alert_group integer 
---@field pin_custom_alert integer 
---@field pin_search_result integer 
---@field pipette integer 
---@field place_equipment integer 
---@field quick_bar_pick_slot integer 
---@field quick_bar_set_selected_page integer 
---@field quick_bar_set_slot integer 
---@field reassign_blueprint integer 
---@field redo integer 
---@field remote_view_entity integer 
---@field remote_view_surface integer 
---@field remove_cables integer 
---@field remove_decider_combinator_condition integer 
---@field remove_decider_combinator_output integer 
---@field remove_logistic_section integer 
---@field remove_pin integer 
---@field remove_train_interrupt integer 
---@field remove_train_station integer 
---@field rename_interrupt integer 
---@field rename_space_platform integer 
---@field reorder_logistic_section integer 
---@field request_missing_construction_materials integer 
---@field reset_assembling_machine integer 
---@field reverse_select_area integer 
---@field rotate_entity integer 
---@field select_area integer 
---@field select_asteroid_chunk_slot integer 
---@field select_blueprint_entities integer 
---@field select_entity_filter_slot integer 
---@field select_entity_slot integer 
---@field select_item_filter integer 
---@field select_mapper_slot_from integer 
---@field select_mapper_slot_to integer 
---@field select_next_valid_gun integer 
---@field select_tile_slot integer 
---@field send_spidertron integer 
---@field send_stack_to_trash integer 
---@field send_stacks_to_trash integer 
---@field send_train_to_pin_target integer 
---@field set_behavior_mode integer 
---@field set_car_weapons_control integer 
---@field set_cheat_mode_quality integer 
---@field set_circuit_condition integer 
---@field set_circuit_mode_of_operation integer 
---@field set_combinator_description integer 
---@field set_copy_color_from_train_stop integer 
---@field set_deconstruction_item_tile_selection_mode integer 
---@field set_deconstruction_item_trees_and_rocks_only integer 
---@field set_entity_color integer 
---@field set_entity_energy_property integer 
---@field set_filter integer 
---@field set_ghost_cursor integer 
---@field set_heat_interface_mode integer 
---@field set_heat_interface_temperature integer 
---@field set_infinity_container_filter_item integer 
---@field set_infinity_container_remove_unfiltered_items integer 
---@field set_infinity_pipe_filter integer 
---@field set_inserter_max_stack_size integer 
---@field set_inventory_bar integer 
---@field set_lamp_always_on integer 
---@field set_linked_container_link_i_d integer 
---@field set_loader_belt_stack_size_override integer 
---@field set_logistic_filter_item integer 
---@field set_logistic_network_name integer 
---@field set_logistic_section_active integer 
---@field set_player_color integer 
---@field set_pump_fluid_filter integer 
---@field set_request_from_buffers integer 
---@field set_research_finished_stops_game integer 
---@field set_rocket_silo_send_to_orbit_automated_mode integer 
---@field set_schedule_record_allow_unloading integer 
---@field set_signal integer 
---@field set_splitter_priority integer 
---@field set_spoil_priority integer 
---@field set_train_stop_priority integer 
---@field set_train_stopped integer 
---@field set_trains_limit integer 
---@field set_turret_ignore_unlisted integer 
---@field set_use_inserter_filters integer 
---@field set_vehicle_automatic_targeting_parameters integer 
---@field setup_assembling_machine integer 
---@field setup_blueprint integer 
---@field setup_single_blueprint_record integer 
---@field spawn_item integer 
---@field spectator_change_surface integer 
---@field stack_split integer 
---@field stack_transfer integer 
---@field start_repair integer 
---@field start_research integer 
---@field start_walking integer 
---@field stop_drag_build integer 
---@field swap_asteroid_chunk_slots integer 
---@field swap_entity_filter_slots integer 
---@field swap_entity_slots integer 
---@field swap_infinity_container_filter_items integer 
---@field swap_item_filters integer 
---@field swap_logistic_filter_items integer 
---@field swap_mappers integer 
---@field swap_tile_slots integer 
---@field switch_connect_to_logistic_network integer 
---@field switch_constant_combinator_state integer 
---@field switch_inserter_filter_mode_state integer 
---@field switch_loader_filter_mode integer 
---@field switch_mining_drill_filter_mode_state integer 
---@field switch_power_switch_state integer 
---@field take_equipment integer 
---@field toggle_artillery_auto_targeting integer 
---@field toggle_deconstruction_item_entity_filter_mode integer 
---@field toggle_deconstruction_item_tile_filter_mode integer 
---@field toggle_driving integer 
---@field toggle_enable_vehicle_logistics_while_moving integer 
---@field toggle_entity_logistic_requests integer 
---@field toggle_equipment_movement_bonus integer 
---@field toggle_map_editor integer 
---@field toggle_personal_logistic_requests integer 
---@field toggle_personal_roboport integer 
---@field toggle_selected_entity integer 
---@field toggle_show_entity_info integer 
---@field translate_string integer 
---@field trash_not_requested_items integer 
---@field undo integer 
---@field upgrade integer 
---@field upgrade_opened_blueprint_by_item integer 
---@field upgrade_opened_blueprint_by_record integer 
---@field use_item integer 
---@field wire_dragging integer 
---@field write_to_console integer 
defines.input_action.activate_interrupt = 0
defines.input_action.activate_paste = 0
defines.input_action.add_decider_combinator_condition = 0
defines.input_action.add_decider_combinator_output = 0
defines.input_action.add_logistic_section = 0
defines.input_action.add_permission_group = 0
defines.input_action.add_pin = 0
defines.input_action.add_train_interrupt = 0
defines.input_action.add_train_station = 0
defines.input_action.adjust_blueprint_snapping = 0
defines.input_action.admin_action = 0
defines.input_action.alt_reverse_select_area = 0
defines.input_action.alt_select_area = 0
defines.input_action.alt_select_blueprint_entities = 0
defines.input_action.alternative_copy = 0
defines.input_action.begin_mining = 0
defines.input_action.begin_mining_terrain = 0
defines.input_action.build = 0
defines.input_action.build_rail = 0
defines.input_action.build_terrain = 0
defines.input_action.cancel_craft = 0
defines.input_action.cancel_deconstruct = 0
defines.input_action.cancel_delete_space_platform = 0
defines.input_action.cancel_new_blueprint = 0
defines.input_action.cancel_research = 0
defines.input_action.cancel_upgrade = 0
defines.input_action.change_active_character_tab = 0
defines.input_action.change_active_item_group_for_crafting = 0
defines.input_action.change_active_item_group_for_filters = 0
defines.input_action.change_active_quick_bar = 0
defines.input_action.change_arithmetic_combinator_parameters = 0
defines.input_action.change_entity_label = 0
defines.input_action.change_heading_riding_state = 0
defines.input_action.change_item_label = 0
defines.input_action.change_logistic_point_group = 0
defines.input_action.change_multiplayer_config = 0
defines.input_action.change_picking_state = 0
defines.input_action.change_programmable_speaker_alert_parameters = 0
defines.input_action.change_programmable_speaker_circuit_parameters = 0
defines.input_action.change_programmable_speaker_parameters = 0
defines.input_action.change_riding_state = 0
defines.input_action.change_selector_combinator_parameters = 0
defines.input_action.change_shooting_state = 0
defines.input_action.change_train_name = 0
defines.input_action.change_train_stop_station = 0
defines.input_action.change_train_wait_condition = 0
defines.input_action.change_train_wait_condition_data = 0
defines.input_action.cheat = 0
defines.input_action.clear_cursor = 0
defines.input_action.connect_rolling_stock = 0
defines.input_action.copy = 0
defines.input_action.copy_entity_settings = 0
defines.input_action.copy_large_opened_blueprint = 0
defines.input_action.copy_large_opened_item = 0
defines.input_action.copy_opened_blueprint = 0
defines.input_action.copy_opened_item = 0
defines.input_action.craft = 0
defines.input_action.create_space_platform = 0
defines.input_action.cursor_split = 0
defines.input_action.cursor_transfer = 0
defines.input_action.custom_input = 0
defines.input_action.cycle_blueprint_book_backwards = 0
defines.input_action.cycle_blueprint_book_forwards = 0
defines.input_action.cycle_quality_down = 0
defines.input_action.cycle_quality_up = 0
defines.input_action.deconstruct = 0
defines.input_action.delete_blueprint_library = 0
defines.input_action.delete_blueprint_record = 0
defines.input_action.delete_custom_tag = 0
defines.input_action.delete_logistic_group = 0
defines.input_action.delete_permission_group = 0
defines.input_action.delete_space_platform = 0
defines.input_action.destroy_item = 0
defines.input_action.destroy_opened_item = 0
defines.input_action.disconnect_rolling_stock = 0
defines.input_action.drag_decider_combinator_condition = 0
defines.input_action.drag_decider_combinator_output = 0
defines.input_action.drag_train_schedule = 0
defines.input_action.drag_train_schedule_interrupt = 0
defines.input_action.drag_train_wait_condition = 0
defines.input_action.drop_blueprint_record = 0
defines.input_action.drop_item = 0
defines.input_action.edit_blueprint_tool_preview = 0
defines.input_action.edit_custom_tag = 0
defines.input_action.edit_display_panel = 0
defines.input_action.edit_display_panel_always_show = 0
defines.input_action.edit_display_panel_icon = 0
defines.input_action.edit_display_panel_parameters = 0
defines.input_action.edit_display_panel_show_in_chart = 0
defines.input_action.edit_display_panel_single_entry = 0
defines.input_action.edit_interrupt = 0
defines.input_action.edit_permission_group = 0
defines.input_action.edit_pin = 0
defines.input_action.export_blueprint = 0
defines.input_action.fast_entity_split = 0
defines.input_action.fast_entity_transfer = 0
defines.input_action.flip_entity = 0
defines.input_action.flush_opened_entity_fluid = 0
defines.input_action.flush_opened_entity_specific_fluid = 0
defines.input_action.go_to_train_station = 0
defines.input_action.grab_blueprint_record = 0
defines.input_action.gui_checked_state_changed = 0
defines.input_action.gui_click = 0
defines.input_action.gui_confirmed = 0
defines.input_action.gui_elem_changed = 0
defines.input_action.gui_hover = 0
defines.input_action.gui_leave = 0
defines.input_action.gui_location_changed = 0
defines.input_action.gui_selected_tab_changed = 0
defines.input_action.gui_selection_state_changed = 0
defines.input_action.gui_switch_state_changed = 0
defines.input_action.gui_text_changed = 0
defines.input_action.gui_value_changed = 0
defines.input_action.import_blueprint = 0
defines.input_action.import_blueprint_string = 0
defines.input_action.import_blueprints_filtered = 0
defines.input_action.import_permissions_string = 0
defines.input_action.instantly_create_space_platform = 0
defines.input_action.inventory_split = 0
defines.input_action.inventory_transfer = 0
defines.input_action.land_at_planet = 0
defines.input_action.launch_rocket = 0
defines.input_action.lua_shortcut = 0
defines.input_action.map_editor_action = 0
defines.input_action.market_offer = 0
defines.input_action.mod_settings_changed = 0
defines.input_action.modify_decider_combinator_condition = 0
defines.input_action.modify_decider_combinator_output = 0
defines.input_action.move_pin = 0
defines.input_action.move_research = 0
defines.input_action.open_achievements_gui = 0
defines.input_action.open_blueprint_library_gui = 0
defines.input_action.open_blueprint_record = 0
defines.input_action.open_bonus_gui = 0
defines.input_action.open_character_gui = 0
defines.input_action.open_current_vehicle_gui = 0
defines.input_action.open_equipment = 0
defines.input_action.open_global_electric_network_gui = 0
defines.input_action.open_gui = 0
defines.input_action.open_item = 0
defines.input_action.open_logistics_gui = 0
defines.input_action.open_mod_item = 0
defines.input_action.open_new_platform_button_from_rocket_silo = 0
defines.input_action.open_opened_entity_grid = 0
defines.input_action.open_parent_of_opened_item = 0
defines.input_action.open_production_gui = 0
defines.input_action.open_train_gui = 0
defines.input_action.open_train_station_gui = 0
defines.input_action.open_trains_gui = 0
defines.input_action.parametrise_blueprint = 0
defines.input_action.paste_entity_settings = 0
defines.input_action.pin_alert_group = 0
defines.input_action.pin_custom_alert = 0
defines.input_action.pin_search_result = 0
defines.input_action.pipette = 0
defines.input_action.place_equipment = 0
defines.input_action.quick_bar_pick_slot = 0
defines.input_action.quick_bar_set_selected_page = 0
defines.input_action.quick_bar_set_slot = 0
defines.input_action.reassign_blueprint = 0
defines.input_action.redo = 0
defines.input_action.remote_view_entity = 0
defines.input_action.remote_view_surface = 0
defines.input_action.remove_cables = 0
defines.input_action.remove_decider_combinator_condition = 0
defines.input_action.remove_decider_combinator_output = 0
defines.input_action.remove_logistic_section = 0
defines.input_action.remove_pin = 0
defines.input_action.remove_train_interrupt = 0
defines.input_action.remove_train_station = 0
defines.input_action.rename_interrupt = 0
defines.input_action.rename_space_platform = 0
defines.input_action.reorder_logistic_section = 0
defines.input_action.request_missing_construction_materials = 0
defines.input_action.reset_assembling_machine = 0
defines.input_action.reverse_select_area = 0
defines.input_action.rotate_entity = 0
defines.input_action.select_area = 0
defines.input_action.select_asteroid_chunk_slot = 0
defines.input_action.select_blueprint_entities = 0
defines.input_action.select_entity_filter_slot = 0
defines.input_action.select_entity_slot = 0
defines.input_action.select_item_filter = 0
defines.input_action.select_mapper_slot_from = 0
defines.input_action.select_mapper_slot_to = 0
defines.input_action.select_next_valid_gun = 0
defines.input_action.select_tile_slot = 0
defines.input_action.send_spidertron = 0
defines.input_action.send_stack_to_trash = 0
defines.input_action.send_stacks_to_trash = 0
defines.input_action.send_train_to_pin_target = 0
defines.input_action.set_behavior_mode = 0
defines.input_action.set_car_weapons_control = 0
defines.input_action.set_cheat_mode_quality = 0
defines.input_action.set_circuit_condition = 0
defines.input_action.set_circuit_mode_of_operation = 0
defines.input_action.set_combinator_description = 0
defines.input_action.set_copy_color_from_train_stop = 0
defines.input_action.set_deconstruction_item_tile_selection_mode = 0
defines.input_action.set_deconstruction_item_trees_and_rocks_only = 0
defines.input_action.set_entity_color = 0
defines.input_action.set_entity_energy_property = 0
defines.input_action.set_filter = 0
defines.input_action.set_ghost_cursor = 0
defines.input_action.set_heat_interface_mode = 0
defines.input_action.set_heat_interface_temperature = 0
defines.input_action.set_infinity_container_filter_item = 0
defines.input_action.set_infinity_container_remove_unfiltered_items = 0
defines.input_action.set_infinity_pipe_filter = 0
defines.input_action.set_inserter_max_stack_size = 0
defines.input_action.set_inventory_bar = 0
defines.input_action.set_lamp_always_on = 0
defines.input_action.set_linked_container_link_i_d = 0
defines.input_action.set_loader_belt_stack_size_override = 0
defines.input_action.set_logistic_filter_item = 0
defines.input_action.set_logistic_network_name = 0
defines.input_action.set_logistic_section_active = 0
defines.input_action.set_player_color = 0
defines.input_action.set_pump_fluid_filter = 0
defines.input_action.set_request_from_buffers = 0
defines.input_action.set_research_finished_stops_game = 0
defines.input_action.set_rocket_silo_send_to_orbit_automated_mode = 0
defines.input_action.set_schedule_record_allow_unloading = 0
defines.input_action.set_signal = 0
defines.input_action.set_splitter_priority = 0
defines.input_action.set_spoil_priority = 0
defines.input_action.set_train_stop_priority = 0
defines.input_action.set_train_stopped = 0
defines.input_action.set_trains_limit = 0
defines.input_action.set_turret_ignore_unlisted = 0
defines.input_action.set_use_inserter_filters = 0
defines.input_action.set_vehicle_automatic_targeting_parameters = 0
defines.input_action.setup_assembling_machine = 0
defines.input_action.setup_blueprint = 0
defines.input_action.setup_single_blueprint_record = 0
defines.input_action.spawn_item = 0
defines.input_action.spectator_change_surface = 0
defines.input_action.stack_split = 0
defines.input_action.stack_transfer = 0
defines.input_action.start_repair = 0
defines.input_action.start_research = 0
defines.input_action.start_walking = 0
defines.input_action.stop_drag_build = 0
defines.input_action.swap_asteroid_chunk_slots = 0
defines.input_action.swap_entity_filter_slots = 0
defines.input_action.swap_entity_slots = 0
defines.input_action.swap_infinity_container_filter_items = 0
defines.input_action.swap_item_filters = 0
defines.input_action.swap_logistic_filter_items = 0
defines.input_action.swap_mappers = 0
defines.input_action.swap_tile_slots = 0
defines.input_action.switch_connect_to_logistic_network = 0
defines.input_action.switch_constant_combinator_state = 0
defines.input_action.switch_inserter_filter_mode_state = 0
defines.input_action.switch_loader_filter_mode = 0
defines.input_action.switch_mining_drill_filter_mode_state = 0
defines.input_action.switch_power_switch_state = 0
defines.input_action.take_equipment = 0
defines.input_action.toggle_artillery_auto_targeting = 0
defines.input_action.toggle_deconstruction_item_entity_filter_mode = 0
defines.input_action.toggle_deconstruction_item_tile_filter_mode = 0
defines.input_action.toggle_driving = 0
defines.input_action.toggle_enable_vehicle_logistics_while_moving = 0
defines.input_action.toggle_entity_logistic_requests = 0
defines.input_action.toggle_equipment_movement_bonus = 0
defines.input_action.toggle_map_editor = 0
defines.input_action.toggle_personal_logistic_requests = 0
defines.input_action.toggle_personal_roboport = 0
defines.input_action.toggle_selected_entity = 0
defines.input_action.toggle_show_entity_info = 0
defines.input_action.translate_string = 0
defines.input_action.trash_not_requested_items = 0
defines.input_action.undo = 0
defines.input_action.upgrade = 0
defines.input_action.upgrade_opened_blueprint_by_item = 0
defines.input_action.upgrade_opened_blueprint_by_record = 0
defines.input_action.use_item = 0
defines.input_action.wire_dragging = 0
defines.input_action.write_to_console = 0


defines.input_method = {}
---@class input_method_def
---@field keyboard_and_mouse integer 
---@field game_controller integer 
defines.input_method.keyboard_and_mouse = 0
defines.input_method.game_controller = 0


defines.inventory = {}
---@class inventory_def
---@field fuel integer 
---@field burnt_result integer 
---@field chest integer 
---@field logistic_container_trash integer 
---@field furnace_source integer Deprecated, replaced by `"crafter_input"`.
---@field furnace_result integer Deprecated, replaced by `"crafter_output"`.
---@field furnace_modules integer Deprecated, replaced by `"crafter_modules"`.
---@field furnace_trash integer Deprecated, replaced by `"crafter_trash"`.
---@field character_main integer 
---@field character_guns integer 
---@field character_ammo integer 
---@field character_armor integer 
---@field character_vehicle integer 
---@field character_trash integer 
---@field god_main integer 
---@field editor_main integer 
---@field editor_guns integer 
---@field editor_ammo integer 
---@field editor_armor integer 
---@field roboport_robot integer 
---@field roboport_material integer 
---@field robot_cargo integer 
---@field robot_repair integer 
---@field assembling_machine_input integer Deprecated, replaced by `"crafter_input"`.
---@field assembling_machine_output integer Deprecated, replaced by `"crafter_output"`.
---@field assembling_machine_modules integer Deprecated, replaced by `"crafter_modules"`.
---@field assembling_machine_dump integer Used for ejected items, or items held by inserters that can't be inserted due the recipe being changed with the circuit network.
---@field assembling_machine_trash integer Deprecated, replaced by `"crafter_trash"`.
---@field lab_input integer 
---@field lab_modules integer 
---@field lab_trash integer 
---@field mining_drill_modules integer 
---@field item_main integer 
---@field rocket_silo_rocket integer 
---@field rocket_silo_trash integer 
---@field rocket_silo_input integer Deprecated, replaced by `"crafter_input"`.
---@field rocket_silo_output integer Deprecated, replaced by `"crafter_output"`.
---@field rocket_silo_modules integer Deprecated, replaced by `"crafter_modules"`.
---@field cargo_unit integer Inventory of cargo pod.
---@field car_trunk integer 
---@field car_ammo integer 
---@field car_trash integer 
---@field cargo_wagon integer 
---@field turret_ammo integer 
---@field beacon_modules integer 
---@field character_corpse integer 
---@field artillery_turret_ammo integer 
---@field artillery_wagon_ammo integer 
---@field spider_trunk integer 
---@field spider_ammo integer 
---@field spider_trash integer 
---@field hub_main integer 
---@field hub_trash integer 
---@field cargo_landing_pad_main integer 
---@field cargo_landing_pad_trash integer 
---@field proxy_main integer 
---@field agricultural_tower_input integer 
---@field agricultural_tower_output integer 
---@field linked_container_main integer 
---@field crafter_input integer 
---@field crafter_output integer 
---@field crafter_modules integer 
---@field crafter_trash integer Used for spoil result items that do not fit into the recipe slots, and for items that are ejected when changing the recipe via remote view.
---@field asteroid_collector_output integer 
---@field asteroid_collector_arm integer 
defines.inventory.fuel = 0
defines.inventory.burnt_result = 0
defines.inventory.chest = 0
defines.inventory.logistic_container_trash = 0
defines.inventory.furnace_source = 0
defines.inventory.furnace_result = 0
defines.inventory.furnace_modules = 0
defines.inventory.furnace_trash = 0
defines.inventory.character_main = 0
defines.inventory.character_guns = 0
defines.inventory.character_ammo = 0
defines.inventory.character_armor = 0
defines.inventory.character_vehicle = 0
defines.inventory.character_trash = 0
defines.inventory.god_main = 0
defines.inventory.editor_main = 0
defines.inventory.editor_guns = 0
defines.inventory.editor_ammo = 0
defines.inventory.editor_armor = 0
defines.inventory.roboport_robot = 0
defines.inventory.roboport_material = 0
defines.inventory.robot_cargo = 0
defines.inventory.robot_repair = 0
defines.inventory.assembling_machine_input = 0
defines.inventory.assembling_machine_output = 0
defines.inventory.assembling_machine_modules = 0
defines.inventory.assembling_machine_dump = 0
defines.inventory.assembling_machine_trash = 0
defines.inventory.lab_input = 0
defines.inventory.lab_modules = 0
defines.inventory.lab_trash = 0
defines.inventory.mining_drill_modules = 0
defines.inventory.item_main = 0
defines.inventory.rocket_silo_rocket = 0
defines.inventory.rocket_silo_trash = 0
defines.inventory.rocket_silo_input = 0
defines.inventory.rocket_silo_output = 0
defines.inventory.rocket_silo_modules = 0
defines.inventory.cargo_unit = 0
defines.inventory.car_trunk = 0
defines.inventory.car_ammo = 0
defines.inventory.car_trash = 0
defines.inventory.cargo_wagon = 0
defines.inventory.turret_ammo = 0
defines.inventory.beacon_modules = 0
defines.inventory.character_corpse = 0
defines.inventory.artillery_turret_ammo = 0
defines.inventory.artillery_wagon_ammo = 0
defines.inventory.spider_trunk = 0
defines.inventory.spider_ammo = 0
defines.inventory.spider_trash = 0
defines.inventory.hub_main = 0
defines.inventory.hub_trash = 0
defines.inventory.cargo_landing_pad_main = 0
defines.inventory.cargo_landing_pad_trash = 0
defines.inventory.proxy_main = 0
defines.inventory.agricultural_tower_input = 0
defines.inventory.agricultural_tower_output = 0
defines.inventory.linked_container_main = 0
defines.inventory.crafter_input = 0
defines.inventory.crafter_output = 0
defines.inventory.crafter_modules = 0
defines.inventory.crafter_trash = 0
defines.inventory.asteroid_collector_output = 0
defines.inventory.asteroid_collector_arm = 0


defines.logistic_group_type = {}
---@class logistic_group_type_def
---@field with_trash integer 
---@field roboport integer 
defines.logistic_group_type.with_trash = 0
defines.logistic_group_type.roboport = 0


defines.logistic_member_index = {}
---@class logistic_member_index_def
---@field logistic_container integer 
---@field logistic_container_trash_provider integer 
---@field vehicle_storage integer 
---@field character_requester integer 
---@field character_storage integer 
---@field character_provider integer 
---@field generic_on_off_behavior integer 
---@field spidertron_requester integer 
---@field spidertron_provider integer 
---@field car_requester integer 
---@field car_provider integer 
---@field roboport_provider integer 
---@field roboport_requester integer 
---@field rocket_silo_provider integer 
---@field rocket_silo_requester integer 
---@field rocket_silo_trash_provider integer 
---@field space_platform_hub_requester integer 
---@field space_platform_hub_provider integer 
---@field cargo_landing_pad_requester integer 
---@field cargo_landing_pad_provider integer 
---@field cargo_landing_pad_trash_provider integer 
defines.logistic_member_index.logistic_container = 0
defines.logistic_member_index.logistic_container_trash_provider = 0
defines.logistic_member_index.vehicle_storage = 0
defines.logistic_member_index.character_requester = 0
defines.logistic_member_index.character_storage = 0
defines.logistic_member_index.character_provider = 0
defines.logistic_member_index.generic_on_off_behavior = 0
defines.logistic_member_index.spidertron_requester = 0
defines.logistic_member_index.spidertron_provider = 0
defines.logistic_member_index.car_requester = 0
defines.logistic_member_index.car_provider = 0
defines.logistic_member_index.roboport_provider = 0
defines.logistic_member_index.roboport_requester = 0
defines.logistic_member_index.rocket_silo_provider = 0
defines.logistic_member_index.rocket_silo_requester = 0
defines.logistic_member_index.rocket_silo_trash_provider = 0
defines.logistic_member_index.space_platform_hub_requester = 0
defines.logistic_member_index.space_platform_hub_provider = 0
defines.logistic_member_index.cargo_landing_pad_requester = 0
defines.logistic_member_index.cargo_landing_pad_provider = 0
defines.logistic_member_index.cargo_landing_pad_trash_provider = 0


defines.logistic_mode = {}
---@class logistic_mode_def
---@field none integer 
---@field active_provider integer 
---@field storage integer 
---@field requester integer 
---@field passive_provider integer 
---@field buffer integer 
defines.logistic_mode.none = 0
defines.logistic_mode.active_provider = 0
defines.logistic_mode.storage = 0
defines.logistic_mode.requester = 0
defines.logistic_mode.passive_provider = 0
defines.logistic_mode.buffer = 0


defines.logistic_section_type = {}
---@class logistic_section_type_def
---@field manual integer 
---@field circuit_controlled integer 
---@field transitional_request_controlled integer Used by rocket silos.
---@field request_missing_materials_controlled integer Used by space platform hubs.
defines.logistic_section_type.manual = 0
defines.logistic_section_type.circuit_controlled = 0
defines.logistic_section_type.transitional_request_controlled = 0
defines.logistic_section_type.request_missing_materials_controlled = 0


defines.mouse_button_type = {}
---@class mouse_button_type_def
---@field none integer 
---@field left integer 
---@field right integer 
---@field middle integer 
defines.mouse_button_type.none = 0
defines.mouse_button_type.left = 0
defines.mouse_button_type.right = 0
defines.mouse_button_type.middle = 0


defines.moving_state = {}
---@class moving_state_def
---@field stale integer 
---@field moving integer 
---@field adaptive integer 
---@field stuck integer 
defines.moving_state.stale = 0
defines.moving_state.moving = 0
defines.moving_state.adaptive = 0
defines.moving_state.stuck = 0


defines.print_skip = {}
---@class print_skip_def
---@field never integer Print will not be skipped.
---@field if_redundant integer Print will be skipped if same text was recently printed (within last 60 ticks). Used by most game messages.
---@field if_visible integer Print will be skipped if same text is still visible (printed within last 1152 ticks). Used by some notifications.
defines.print_skip.never = 0
defines.print_skip.if_redundant = 0
defines.print_skip.if_visible = 0


defines.print_sound = {}
---@class print_sound_def
---@field always integer 
---@field never integer 
---@field use_player_settings integer 
defines.print_sound.always = 0
defines.print_sound.never = 0
defines.print_sound.use_player_settings = 0


defines.prototypes = {}
defines.prototypes.achievement = {}
---@class achievement_def
---@field achievement integer 
---@field build-entity-achievement integer 
---@field change-surface-achievement integer 
---@field combat-robot-count-achievement integer 
---@field complete-objective-achievement integer 
---@field construct-with-robots-achievement integer 
---@field create-platform-achievement integer 
---@field deconstruct-with-robots-achievement integer 
---@field deliver-by-robots-achievement integer 
---@field deplete-resource-achievement integer 
---@field destroy-cliff-achievement integer 
---@field dont-build-entity-achievement integer 
---@field dont-craft-manually-achievement integer 
---@field dont-kill-manually-achievement integer 
---@field dont-research-before-researching-achievement integer 
---@field dont-use-entity-in-energy-production-achievement integer 
---@field equip-armor-achievement integer 
---@field group-attack-achievement integer 
---@field kill-achievement integer 
---@field module-transfer-achievement integer 
---@field place-equipment-achievement integer 
---@field player-damaged-achievement integer 
---@field produce-achievement integer 
---@field produce-per-hour-achievement integer 
---@field research-achievement integer 
---@field research-with-science-pack-achievement integer 
---@field shoot-achievement integer 
---@field space-connection-distance-traveled-achievement integer 
---@field train-path-achievement integer 
---@field use-entity-in-energy-production-achievement integer 
---@field use-item-achievement integer 
defines.prototypes.achievement.achievement = 0
defines.prototypes.achievement["build-entity-achievement"] = 0
defines.prototypes.achievement["change-surface-achievement"] = 0
defines.prototypes.achievement["combat-robot-count-achievement"] = 0
defines.prototypes.achievement["complete-objective-achievement"] = 0
defines.prototypes.achievement["construct-with-robots-achievement"] = 0
defines.prototypes.achievement["create-platform-achievement"] = 0
defines.prototypes.achievement["deconstruct-with-robots-achievement"] = 0
defines.prototypes.achievement["deliver-by-robots-achievement"] = 0
defines.prototypes.achievement["deplete-resource-achievement"] = 0
defines.prototypes.achievement["destroy-cliff-achievement"] = 0
defines.prototypes.achievement["dont-build-entity-achievement"] = 0
defines.prototypes.achievement["dont-craft-manually-achievement"] = 0
defines.prototypes.achievement["dont-kill-manually-achievement"] = 0
defines.prototypes.achievement["dont-research-before-researching-achievement"] = 0
defines.prototypes.achievement["dont-use-entity-in-energy-production-achievement"] = 0
defines.prototypes.achievement["equip-armor-achievement"] = 0
defines.prototypes.achievement["group-attack-achievement"] = 0
defines.prototypes.achievement["kill-achievement"] = 0
defines.prototypes.achievement["module-transfer-achievement"] = 0
defines.prototypes.achievement["place-equipment-achievement"] = 0
defines.prototypes.achievement["player-damaged-achievement"] = 0
defines.prototypes.achievement["produce-achievement"] = 0
defines.prototypes.achievement["produce-per-hour-achievement"] = 0
defines.prototypes.achievement["research-achievement"] = 0
defines.prototypes.achievement["research-with-science-pack-achievement"] = 0
defines.prototypes.achievement["shoot-achievement"] = 0
defines.prototypes.achievement["space-connection-distance-traveled-achievement"] = 0
defines.prototypes.achievement["train-path-achievement"] = 0
defines.prototypes.achievement["use-entity-in-energy-production-achievement"] = 0
defines.prototypes.achievement["use-item-achievement"] = 0


defines.prototypes["active-trigger"] = {}
---@class active-trigger_def
---@field chain-active-trigger integer 
---@field delayed-active-trigger integer 
defines.prototypes["active-trigger"]["chain-active-trigger"] = 0
defines.prototypes["active-trigger"]["delayed-active-trigger"] = 0


defines.prototypes["airborne-pollutant"] = {}
---@class airborne-pollutant_def
---@field airborne-pollutant integer 
defines.prototypes["airborne-pollutant"]["airborne-pollutant"] = 0


defines.prototypes["ambient-sound"] = {}
---@class ambient-sound_def
---@field ambient-sound integer 
defines.prototypes["ambient-sound"]["ambient-sound"] = 0


defines.prototypes["ammo-category"] = {}
---@class ammo-category_def
---@field ammo-category integer 
defines.prototypes["ammo-category"]["ammo-category"] = 0


defines.prototypes.animation = {}
---@class animation_def
---@field animation integer 
defines.prototypes.animation.animation = 0


defines.prototypes["asteroid-chunk"] = {}
---@class asteroid-chunk_def
---@field asteroid-chunk integer 
defines.prototypes["asteroid-chunk"]["asteroid-chunk"] = 0


defines.prototypes["autoplace-control"] = {}
---@class autoplace-control_def
---@field autoplace-control integer 
defines.prototypes["autoplace-control"]["autoplace-control"] = 0


defines.prototypes["burner-usage"] = {}
---@class burner-usage_def
---@field burner-usage integer 
defines.prototypes["burner-usage"]["burner-usage"] = 0


defines.prototypes["collision-layer"] = {}
---@class collision-layer_def
---@field collision-layer integer 
defines.prototypes["collision-layer"]["collision-layer"] = 0


defines.prototypes["custom-event"] = {}
---@class custom-event_def
---@field custom-event integer 
defines.prototypes["custom-event"]["custom-event"] = 0


defines.prototypes["custom-input"] = {}
---@class custom-input_def
---@field custom-input integer 
defines.prototypes["custom-input"]["custom-input"] = 0


defines.prototypes["damage-type"] = {}
---@class damage-type_def
---@field damage-type integer 
defines.prototypes["damage-type"]["damage-type"] = 0


defines.prototypes.decorative = {}
---@class decorative_def
---@field optimized-decorative integer 
defines.prototypes.decorative["optimized-decorative"] = 0


defines.prototypes["deliver-category"] = {}
---@class deliver-category_def
---@field deliver-category integer 
defines.prototypes["deliver-category"]["deliver-category"] = 0


defines.prototypes["deliver-impact-combination"] = {}
---@class deliver-impact-combination_def
---@field deliver-impact-combination integer 
defines.prototypes["deliver-impact-combination"]["deliver-impact-combination"] = 0


defines.prototypes["editor-controller"] = {}
---@class editor-controller_def
---@field editor-controller integer 
defines.prototypes["editor-controller"]["editor-controller"] = 0


defines.prototypes.entity = {}
---@class entity_def
---@field accumulator integer 
---@field agricultural-tower integer 
---@field ammo-turret integer 
---@field arithmetic-combinator integer 
---@field arrow integer 
---@field artillery-flare integer 
---@field artillery-projectile integer 
---@field artillery-turret integer 
---@field artillery-wagon integer 
---@field assembling-machine integer 
---@field asteroid integer 
---@field asteroid-collector integer 
---@field beacon integer 
---@field beam integer 
---@field boiler integer 
---@field burner-generator integer 
---@field capture-robot integer 
---@field car integer 
---@field cargo-bay integer 
---@field cargo-landing-pad integer 
---@field cargo-pod integer 
---@field cargo-wagon integer 
---@field character integer 
---@field character-corpse integer 
---@field cliff integer 
---@field combat-robot integer 
---@field constant-combinator integer 
---@field construction-robot integer 
---@field container integer 
---@field corpse integer 
---@field curved-rail-a integer 
---@field curved-rail-b integer 
---@field decider-combinator integer 
---@field deconstructible-tile-proxy integer 
---@field display-panel integer 
---@field electric-energy-interface integer 
---@field electric-pole integer 
---@field electric-turret integer 
---@field elevated-curved-rail-a integer 
---@field elevated-curved-rail-b integer 
---@field elevated-half-diagonal-rail integer 
---@field elevated-straight-rail integer 
---@field entity-ghost integer 
---@field explosion integer 
---@field fire integer 
---@field fish integer 
---@field fluid-turret integer 
---@field fluid-wagon integer 
---@field furnace integer 
---@field fusion-generator integer 
---@field fusion-reactor integer 
---@field gate integer 
---@field generator integer 
---@field half-diagonal-rail integer 
---@field heat-interface integer 
---@field heat-pipe integer 
---@field highlight-box integer 
---@field infinity-cargo-wagon integer 
---@field infinity-container integer 
---@field infinity-pipe integer 
---@field inserter integer 
---@field item-entity integer 
---@field item-request-proxy integer 
---@field lab integer 
---@field lamp integer 
---@field land-mine integer 
---@field lane-splitter integer 
---@field legacy-curved-rail integer 
---@field legacy-straight-rail integer 
---@field lightning integer 
---@field lightning-attractor integer 
---@field linked-belt integer 
---@field linked-container integer 
---@field loader integer 
---@field loader-1x1 integer 
---@field locomotive integer 
---@field logistic-container integer 
---@field logistic-robot integer 
---@field market integer 
---@field mining-drill integer 
---@field offshore-pump integer 
---@field particle-source integer 
---@field pipe integer 
---@field pipe-to-ground integer 
---@field plant integer 
---@field player-port integer 
---@field power-switch integer 
---@field programmable-speaker integer 
---@field projectile integer 
---@field proxy-container integer 
---@field pump integer 
---@field radar integer 
---@field rail-chain-signal integer 
---@field rail-ramp integer 
---@field rail-remnants integer 
---@field rail-signal integer 
---@field rail-support integer 
---@field reactor integer 
---@field resource integer 
---@field roboport integer 
---@field rocket-silo integer 
---@field rocket-silo-rocket integer 
---@field rocket-silo-rocket-shadow integer 
---@field segment integer 
---@field segmented-unit integer 
---@field selector-combinator integer 
---@field simple-entity integer 
---@field simple-entity-with-force integer 
---@field simple-entity-with-owner integer 
---@field smoke-with-trigger integer 
---@field solar-panel integer 
---@field space-platform-hub integer 
---@field speech-bubble integer 
---@field spider-leg integer 
---@field spider-unit integer 
---@field spider-vehicle integer 
---@field splitter integer 
---@field sticker integer 
---@field storage-tank integer 
---@field straight-rail integer 
---@field stream integer 
---@field temporary-container integer 
---@field thruster integer 
---@field tile-ghost integer 
---@field train-stop integer 
---@field transport-belt integer 
---@field tree integer 
---@field turret integer 
---@field underground-belt integer 
---@field unit integer 
---@field unit-spawner integer 
---@field valve integer 
---@field wall integer 
defines.prototypes.entity.accumulator = 0
defines.prototypes.entity["agricultural-tower"] = 0
defines.prototypes.entity["ammo-turret"] = 0
defines.prototypes.entity["arithmetic-combinator"] = 0
defines.prototypes.entity.arrow = 0
defines.prototypes.entity["artillery-flare"] = 0
defines.prototypes.entity["artillery-projectile"] = 0
defines.prototypes.entity["artillery-turret"] = 0
defines.prototypes.entity["artillery-wagon"] = 0
defines.prototypes.entity["assembling-machine"] = 0
defines.prototypes.entity.asteroid = 0
defines.prototypes.entity["asteroid-collector"] = 0
defines.prototypes.entity.beacon = 0
defines.prototypes.entity.beam = 0
defines.prototypes.entity.boiler = 0
defines.prototypes.entity["burner-generator"] = 0
defines.prototypes.entity["capture-robot"] = 0
defines.prototypes.entity.car = 0
defines.prototypes.entity["cargo-bay"] = 0
defines.prototypes.entity["cargo-landing-pad"] = 0
defines.prototypes.entity["cargo-pod"] = 0
defines.prototypes.entity["cargo-wagon"] = 0
defines.prototypes.entity.character = 0
defines.prototypes.entity["character-corpse"] = 0
defines.prototypes.entity.cliff = 0
defines.prototypes.entity["combat-robot"] = 0
defines.prototypes.entity["constant-combinator"] = 0
defines.prototypes.entity["construction-robot"] = 0
defines.prototypes.entity.container = 0
defines.prototypes.entity.corpse = 0
defines.prototypes.entity["curved-rail-a"] = 0
defines.prototypes.entity["curved-rail-b"] = 0
defines.prototypes.entity["decider-combinator"] = 0
defines.prototypes.entity["deconstructible-tile-proxy"] = 0
defines.prototypes.entity["display-panel"] = 0
defines.prototypes.entity["electric-energy-interface"] = 0
defines.prototypes.entity["electric-pole"] = 0
defines.prototypes.entity["electric-turret"] = 0
defines.prototypes.entity["elevated-curved-rail-a"] = 0
defines.prototypes.entity["elevated-curved-rail-b"] = 0
defines.prototypes.entity["elevated-half-diagonal-rail"] = 0
defines.prototypes.entity["elevated-straight-rail"] = 0
defines.prototypes.entity["entity-ghost"] = 0
defines.prototypes.entity.explosion = 0
defines.prototypes.entity.fire = 0
defines.prototypes.entity.fish = 0
defines.prototypes.entity["fluid-turret"] = 0
defines.prototypes.entity["fluid-wagon"] = 0
defines.prototypes.entity.furnace = 0
defines.prototypes.entity["fusion-generator"] = 0
defines.prototypes.entity["fusion-reactor"] = 0
defines.prototypes.entity.gate = 0
defines.prototypes.entity.generator = 0
defines.prototypes.entity["half-diagonal-rail"] = 0
defines.prototypes.entity["heat-interface"] = 0
defines.prototypes.entity["heat-pipe"] = 0
defines.prototypes.entity["highlight-box"] = 0
defines.prototypes.entity["infinity-cargo-wagon"] = 0
defines.prototypes.entity["infinity-container"] = 0
defines.prototypes.entity["infinity-pipe"] = 0
defines.prototypes.entity.inserter = 0
defines.prototypes.entity["item-entity"] = 0
defines.prototypes.entity["item-request-proxy"] = 0
defines.prototypes.entity.lab = 0
defines.prototypes.entity.lamp = 0
defines.prototypes.entity["land-mine"] = 0
defines.prototypes.entity["lane-splitter"] = 0
defines.prototypes.entity["legacy-curved-rail"] = 0
defines.prototypes.entity["legacy-straight-rail"] = 0
defines.prototypes.entity.lightning = 0
defines.prototypes.entity["lightning-attractor"] = 0
defines.prototypes.entity["linked-belt"] = 0
defines.prototypes.entity["linked-container"] = 0
defines.prototypes.entity.loader = 0
defines.prototypes.entity["loader-1x1"] = 0
defines.prototypes.entity.locomotive = 0
defines.prototypes.entity["logistic-container"] = 0
defines.prototypes.entity["logistic-robot"] = 0
defines.prototypes.entity.market = 0
defines.prototypes.entity["mining-drill"] = 0
defines.prototypes.entity["offshore-pump"] = 0
defines.prototypes.entity["particle-source"] = 0
defines.prototypes.entity.pipe = 0
defines.prototypes.entity["pipe-to-ground"] = 0
defines.prototypes.entity.plant = 0
defines.prototypes.entity["player-port"] = 0
defines.prototypes.entity["power-switch"] = 0
defines.prototypes.entity["programmable-speaker"] = 0
defines.prototypes.entity.projectile = 0
defines.prototypes.entity["proxy-container"] = 0
defines.prototypes.entity.pump = 0
defines.prototypes.entity.radar = 0
defines.prototypes.entity["rail-chain-signal"] = 0
defines.prototypes.entity["rail-ramp"] = 0
defines.prototypes.entity["rail-remnants"] = 0
defines.prototypes.entity["rail-signal"] = 0
defines.prototypes.entity["rail-support"] = 0
defines.prototypes.entity.reactor = 0
defines.prototypes.entity.resource = 0
defines.prototypes.entity.roboport = 0
defines.prototypes.entity["rocket-silo"] = 0
defines.prototypes.entity["rocket-silo-rocket"] = 0
defines.prototypes.entity["rocket-silo-rocket-shadow"] = 0
defines.prototypes.entity.segment = 0
defines.prototypes.entity["segmented-unit"] = 0
defines.prototypes.entity["selector-combinator"] = 0
defines.prototypes.entity["simple-entity"] = 0
defines.prototypes.entity["simple-entity-with-force"] = 0
defines.prototypes.entity["simple-entity-with-owner"] = 0
defines.prototypes.entity["smoke-with-trigger"] = 0
defines.prototypes.entity["solar-panel"] = 0
defines.prototypes.entity["space-platform-hub"] = 0
defines.prototypes.entity["speech-bubble"] = 0
defines.prototypes.entity["spider-leg"] = 0
defines.prototypes.entity["spider-unit"] = 0
defines.prototypes.entity["spider-vehicle"] = 0
defines.prototypes.entity.splitter = 0
defines.prototypes.entity.sticker = 0
defines.prototypes.entity["storage-tank"] = 0
defines.prototypes.entity["straight-rail"] = 0
defines.prototypes.entity.stream = 0
defines.prototypes.entity["temporary-container"] = 0
defines.prototypes.entity.thruster = 0
defines.prototypes.entity["tile-ghost"] = 0
defines.prototypes.entity["train-stop"] = 0
defines.prototypes.entity["transport-belt"] = 0
defines.prototypes.entity.tree = 0
defines.prototypes.entity.turret = 0
defines.prototypes.entity["underground-belt"] = 0
defines.prototypes.entity.unit = 0
defines.prototypes.entity["unit-spawner"] = 0
defines.prototypes.entity.valve = 0
defines.prototypes.entity.wall = 0


defines.prototypes.equipment = {}
---@class equipment_def
---@field active-defense-equipment integer 
---@field battery-equipment integer 
---@field belt-immunity-equipment integer 
---@field energy-shield-equipment integer 
---@field equipment-ghost integer 
---@field generator-equipment integer 
---@field inventory-bonus-equipment integer 
---@field movement-bonus-equipment integer 
---@field night-vision-equipment integer 
---@field roboport-equipment integer 
---@field solar-panel-equipment integer 
defines.prototypes.equipment["active-defense-equipment"] = 0
defines.prototypes.equipment["battery-equipment"] = 0
defines.prototypes.equipment["belt-immunity-equipment"] = 0
defines.prototypes.equipment["energy-shield-equipment"] = 0
defines.prototypes.equipment["equipment-ghost"] = 0
defines.prototypes.equipment["generator-equipment"] = 0
defines.prototypes.equipment["inventory-bonus-equipment"] = 0
defines.prototypes.equipment["movement-bonus-equipment"] = 0
defines.prototypes.equipment["night-vision-equipment"] = 0
defines.prototypes.equipment["roboport-equipment"] = 0
defines.prototypes.equipment["solar-panel-equipment"] = 0


defines.prototypes["equipment-category"] = {}
---@class equipment-category_def
---@field equipment-category integer 
defines.prototypes["equipment-category"]["equipment-category"] = 0


defines.prototypes["equipment-grid"] = {}
---@class equipment-grid_def
---@field equipment-grid integer 
defines.prototypes["equipment-grid"]["equipment-grid"] = 0


defines.prototypes.fluid = {}
---@class fluid_def
---@field fluid integer 
defines.prototypes.fluid.fluid = 0


defines.prototypes.font = {}
---@class font_def
---@field font integer 
defines.prototypes.font.font = 0


defines.prototypes["fuel-category"] = {}
---@class fuel-category_def
---@field fuel-category integer 
defines.prototypes["fuel-category"]["fuel-category"] = 0


defines.prototypes["god-controller"] = {}
---@class god-controller_def
---@field god-controller integer 
defines.prototypes["god-controller"]["god-controller"] = 0


defines.prototypes["gui-style"] = {}
---@class gui-style_def
---@field gui-style integer 
defines.prototypes["gui-style"]["gui-style"] = 0


defines.prototypes["impact-category"] = {}
---@class impact-category_def
---@field impact-category integer 
defines.prototypes["impact-category"]["impact-category"] = 0


defines.prototypes.item = {}
---@class item_def
---@field ammo integer 
---@field armor integer 
---@field blueprint integer 
---@field blueprint-book integer 
---@field capsule integer 
---@field copy-paste-tool integer 
---@field deconstruction-item integer 
---@field gun integer 
---@field item integer 
---@field item-with-entity-data integer 
---@field item-with-inventory integer 
---@field item-with-label integer 
---@field item-with-tags integer 
---@field module integer 
---@field rail-planner integer 
---@field repair-tool integer 
---@field selection-tool integer 
---@field space-platform-starter-pack integer 
---@field spidertron-remote integer 
---@field tool integer 
---@field upgrade-item integer 
defines.prototypes.item.ammo = 0
defines.prototypes.item.armor = 0
defines.prototypes.item.blueprint = 0
defines.prototypes.item["blueprint-book"] = 0
defines.prototypes.item.capsule = 0
defines.prototypes.item["copy-paste-tool"] = 0
defines.prototypes.item["deconstruction-item"] = 0
defines.prototypes.item.gun = 0
defines.prototypes.item.item = 0
defines.prototypes.item["item-with-entity-data"] = 0
defines.prototypes.item["item-with-inventory"] = 0
defines.prototypes.item["item-with-label"] = 0
defines.prototypes.item["item-with-tags"] = 0
defines.prototypes.item.module = 0
defines.prototypes.item["rail-planner"] = 0
defines.prototypes.item["repair-tool"] = 0
defines.prototypes.item["selection-tool"] = 0
defines.prototypes.item["space-platform-starter-pack"] = 0
defines.prototypes.item["spidertron-remote"] = 0
defines.prototypes.item.tool = 0
defines.prototypes.item["upgrade-item"] = 0


defines.prototypes["item-group"] = {}
---@class item-group_def
---@field item-group integer 
defines.prototypes["item-group"]["item-group"] = 0


defines.prototypes["item-subgroup"] = {}
---@class item-subgroup_def
---@field item-subgroup integer 
defines.prototypes["item-subgroup"]["item-subgroup"] = 0


defines.prototypes["map-gen-presets"] = {}
---@class map-gen-presets_def
---@field map-gen-presets integer 
defines.prototypes["map-gen-presets"]["map-gen-presets"] = 0


defines.prototypes["map-settings"] = {}
---@class map-settings_def
---@field map-settings integer 
defines.prototypes["map-settings"]["map-settings"] = 0


defines.prototypes["mod-data"] = {}
---@class mod-data_def
---@field mod-data integer 
defines.prototypes["mod-data"]["mod-data"] = 0


defines.prototypes["module-category"] = {}
---@class module-category_def
---@field module-category integer 
defines.prototypes["module-category"]["module-category"] = 0


defines.prototypes["mouse-cursor"] = {}
---@class mouse-cursor_def
---@field mouse-cursor integer 
defines.prototypes["mouse-cursor"]["mouse-cursor"] = 0


defines.prototypes["noise-expression"] = {}
---@class noise-expression_def
---@field noise-expression integer 
defines.prototypes["noise-expression"]["noise-expression"] = 0


defines.prototypes["noise-function"] = {}
---@class noise-function_def
---@field noise-function integer 
defines.prototypes["noise-function"]["noise-function"] = 0


defines.prototypes.particle = {}
---@class particle_def
---@field optimized-particle integer 
defines.prototypes.particle["optimized-particle"] = 0


defines.prototypes.procession = {}
---@class procession_def
---@field procession integer 
defines.prototypes.procession.procession = 0


defines.prototypes["procession-layer-inheritance-group"] = {}
---@class procession-layer-inheritance-group_def
---@field procession-layer-inheritance-group integer 
defines.prototypes["procession-layer-inheritance-group"]["procession-layer-inheritance-group"] = 0


defines.prototypes.quality = {}
---@class quality_def
---@field quality integer 
defines.prototypes.quality.quality = 0


defines.prototypes.recipe = {}
---@class recipe_def
---@field recipe integer 
defines.prototypes.recipe.recipe = 0


defines.prototypes["recipe-category"] = {}
---@class recipe-category_def
---@field recipe-category integer 
defines.prototypes["recipe-category"]["recipe-category"] = 0


defines.prototypes["remote-controller"] = {}
---@class remote-controller_def
---@field remote-controller integer 
defines.prototypes["remote-controller"]["remote-controller"] = 0


defines.prototypes["resource-category"] = {}
---@class resource-category_def
---@field resource-category integer 
defines.prototypes["resource-category"]["resource-category"] = 0


defines.prototypes.shortcut = {}
---@class shortcut_def
---@field shortcut integer 
defines.prototypes.shortcut.shortcut = 0


defines.prototypes.sound = {}
---@class sound_def
---@field sound integer 
defines.prototypes.sound.sound = 0


defines.prototypes["space-connection"] = {}
---@class space-connection_def
---@field space-connection integer 
defines.prototypes["space-connection"]["space-connection"] = 0


defines.prototypes["space-location"] = {}
---@class space-location_def
---@field planet integer 
---@field space-location integer 
defines.prototypes["space-location"].planet = 0
defines.prototypes["space-location"]["space-location"] = 0


defines.prototypes["spectator-controller"] = {}
---@class spectator-controller_def
---@field spectator-controller integer 
defines.prototypes["spectator-controller"]["spectator-controller"] = 0


defines.prototypes.sprite = {}
---@class sprite_def
---@field sprite integer 
defines.prototypes.sprite.sprite = 0


defines.prototypes.surface = {}
---@class surface_def
---@field surface integer 
defines.prototypes.surface.surface = 0


defines.prototypes["surface-property"] = {}
---@class surface-property_def
---@field surface-property integer 
defines.prototypes["surface-property"]["surface-property"] = 0


defines.prototypes.technology = {}
---@class technology_def
---@field technology integer 
defines.prototypes.technology.technology = 0


defines.prototypes.tile = {}
---@class tile_def
---@field tile integer 
defines.prototypes.tile.tile = 0


defines.prototypes["tile-effect"] = {}
---@class tile-effect_def
---@field tile-effect integer 
defines.prototypes["tile-effect"]["tile-effect"] = 0


defines.prototypes["tips-and-tricks-item"] = {}
---@class tips-and-tricks-item_def
---@field tips-and-tricks-item integer 
defines.prototypes["tips-and-tricks-item"]["tips-and-tricks-item"] = 0


defines.prototypes["tips-and-tricks-item-category"] = {}
---@class tips-and-tricks-item-category_def
---@field tips-and-tricks-item-category integer 
defines.prototypes["tips-and-tricks-item-category"]["tips-and-tricks-item-category"] = 0


defines.prototypes["trigger-target-type"] = {}
---@class trigger-target-type_def
---@field trigger-target-type integer 
defines.prototypes["trigger-target-type"]["trigger-target-type"] = 0


defines.prototypes["trivial-smoke"] = {}
---@class trivial-smoke_def
---@field trivial-smoke integer 
defines.prototypes["trivial-smoke"]["trivial-smoke"] = 0


defines.prototypes.tutorial = {}
---@class tutorial_def
---@field tutorial integer 
defines.prototypes.tutorial.tutorial = 0


defines.prototypes["utility-constants"] = {}
---@class utility-constants_def
---@field utility-constants integer 
defines.prototypes["utility-constants"]["utility-constants"] = 0


defines.prototypes["utility-sounds"] = {}
---@class utility-sounds_def
---@field utility-sounds integer 
defines.prototypes["utility-sounds"]["utility-sounds"] = 0


defines.prototypes["utility-sprites"] = {}
---@class utility-sprites_def
---@field utility-sprites integer 
defines.prototypes["utility-sprites"]["utility-sprites"] = 0


defines.prototypes["virtual-signal"] = {}
---@class virtual-signal_def
---@field virtual-signal integer 
defines.prototypes["virtual-signal"]["virtual-signal"] = 0



defines.rail_connection_direction = {}
---@class rail_connection_direction_def
---@field left integer 
---@field straight integer 
---@field right integer 
---@field none integer 
defines.rail_connection_direction.left = 0
defines.rail_connection_direction.straight = 0
defines.rail_connection_direction.right = 0
defines.rail_connection_direction.none = 0


defines.rail_direction = {}
---@class rail_direction_def
---@field front integer 
---@field back integer 
defines.rail_direction.front = 0
defines.rail_direction.back = 0


defines.rail_layer = {}
---@class rail_layer_def
---@field ground integer 
---@field elevated integer 
defines.rail_layer.ground = 0
defines.rail_layer.elevated = 0


defines.relative_gui_position = {}
---@class relative_gui_position_def
---@field top integer 
---@field bottom integer 
---@field left integer 
---@field right integer 
defines.relative_gui_position.top = 0
defines.relative_gui_position.bottom = 0
defines.relative_gui_position.left = 0
defines.relative_gui_position.right = 0


defines.relative_gui_type = {}
---@class relative_gui_type_def
---@field accumulator_gui integer 
---@field achievement_gui integer 
---@field additional_entity_info_gui integer 
---@field admin_gui integer 
---@field agriculture_tower_gui integer 
---@field arithmetic_combinator_gui integer 
---@field armor_gui integer 
---@field assembling_machine_gui integer 
---@field assembling_machine_select_recipe_gui integer 
---@field asteroid_collector_gui integer 
---@field beacon_gui integer 
---@field blueprint_book_gui integer 
---@field blueprint_library_gui integer 
---@field blueprint_setup_gui integer 
---@field bonus_gui integer 
---@field burner_equipment_gui integer 
---@field car_gui integer 
---@field cargo_landing_pad_gui integer 
---@field constant_combinator_gui integer 
---@field container_gui integer 
---@field controller_gui integer 
---@field decider_combinator_gui integer 
---@field deconstruction_item_gui integer 
---@field display_panel_gui integer 
---@field electric_energy_interface_gui integer 
---@field electric_network_gui integer 
---@field entity_variations_gui integer 
---@field entity_with_energy_source_gui integer 
---@field equipment_grid_gui integer 
---@field furnace_gui integer 
---@field generic_on_off_entity_gui integer 
---@field ghost_picker_gui integer 
---@field global_electric_network_gui integer 
---@field heat_interface_gui integer 
---@field infinity_pipe_gui integer 
---@field inserter_gui integer 
---@field item_with_inventory_gui integer 
---@field lab_gui integer 
---@field lamp_gui integer 
---@field linked_container_gui integer 
---@field loader_gui integer 
---@field logistic_gui integer 
---@field market_gui integer 
---@field mining_drill_gui integer 
---@field other_player_gui integer 
---@field permissions_gui integer 
---@field pick_stop_gui integer 
---@field pipe_gui integer 
---@field power_switch_gui integer 
---@field production_gui integer 
---@field programmable_speaker_gui integer 
---@field proxy_container_gui integer 
---@field pump_gui integer 
---@field rail_signal_base_gui integer 
---@field reactor_gui integer 
---@field resource_entity_gui integer 
---@field roboport_gui integer 
---@field rocket_silo_gui integer 
---@field script_inventory_gui integer 
---@field selector_combinator_gui integer 
---@field server_config_gui integer 
---@field space_platform_hub_gui integer 
---@field spider_vehicle_gui integer 
---@field splitter_gui integer 
---@field standalone_character_gui integer 
---@field storage_tank_gui integer 
---@field tile_variations_gui integer 
---@field tips_and_tricks_gui integer 
---@field train_gui integer 
---@field train_stop_gui integer 
---@field trains_gui integer 
---@field transport_belt_gui integer 
---@field turret_gui integer 
---@field upgrade_item_gui integer 
---@field wall_gui integer 
defines.relative_gui_type.accumulator_gui = 0
defines.relative_gui_type.achievement_gui = 0
defines.relative_gui_type.additional_entity_info_gui = 0
defines.relative_gui_type.admin_gui = 0
defines.relative_gui_type.agriculture_tower_gui = 0
defines.relative_gui_type.arithmetic_combinator_gui = 0
defines.relative_gui_type.armor_gui = 0
defines.relative_gui_type.assembling_machine_gui = 0
defines.relative_gui_type.assembling_machine_select_recipe_gui = 0
defines.relative_gui_type.asteroid_collector_gui = 0
defines.relative_gui_type.beacon_gui = 0
defines.relative_gui_type.blueprint_book_gui = 0
defines.relative_gui_type.blueprint_library_gui = 0
defines.relative_gui_type.blueprint_setup_gui = 0
defines.relative_gui_type.bonus_gui = 0
defines.relative_gui_type.burner_equipment_gui = 0
defines.relative_gui_type.car_gui = 0
defines.relative_gui_type.cargo_landing_pad_gui = 0
defines.relative_gui_type.constant_combinator_gui = 0
defines.relative_gui_type.container_gui = 0
defines.relative_gui_type.controller_gui = 0
defines.relative_gui_type.decider_combinator_gui = 0
defines.relative_gui_type.deconstruction_item_gui = 0
defines.relative_gui_type.display_panel_gui = 0
defines.relative_gui_type.electric_energy_interface_gui = 0
defines.relative_gui_type.electric_network_gui = 0
defines.relative_gui_type.entity_variations_gui = 0
defines.relative_gui_type.entity_with_energy_source_gui = 0
defines.relative_gui_type.equipment_grid_gui = 0
defines.relative_gui_type.furnace_gui = 0
defines.relative_gui_type.generic_on_off_entity_gui = 0
defines.relative_gui_type.ghost_picker_gui = 0
defines.relative_gui_type.global_electric_network_gui = 0
defines.relative_gui_type.heat_interface_gui = 0
defines.relative_gui_type.infinity_pipe_gui = 0
defines.relative_gui_type.inserter_gui = 0
defines.relative_gui_type.item_with_inventory_gui = 0
defines.relative_gui_type.lab_gui = 0
defines.relative_gui_type.lamp_gui = 0
defines.relative_gui_type.linked_container_gui = 0
defines.relative_gui_type.loader_gui = 0
defines.relative_gui_type.logistic_gui = 0
defines.relative_gui_type.market_gui = 0
defines.relative_gui_type.mining_drill_gui = 0
defines.relative_gui_type.other_player_gui = 0
defines.relative_gui_type.permissions_gui = 0
defines.relative_gui_type.pick_stop_gui = 0
defines.relative_gui_type.pipe_gui = 0
defines.relative_gui_type.power_switch_gui = 0
defines.relative_gui_type.production_gui = 0
defines.relative_gui_type.programmable_speaker_gui = 0
defines.relative_gui_type.proxy_container_gui = 0
defines.relative_gui_type.pump_gui = 0
defines.relative_gui_type.rail_signal_base_gui = 0
defines.relative_gui_type.reactor_gui = 0
defines.relative_gui_type.resource_entity_gui = 0
defines.relative_gui_type.roboport_gui = 0
defines.relative_gui_type.rocket_silo_gui = 0
defines.relative_gui_type.script_inventory_gui = 0
defines.relative_gui_type.selector_combinator_gui = 0
defines.relative_gui_type.server_config_gui = 0
defines.relative_gui_type.space_platform_hub_gui = 0
defines.relative_gui_type.spider_vehicle_gui = 0
defines.relative_gui_type.splitter_gui = 0
defines.relative_gui_type.standalone_character_gui = 0
defines.relative_gui_type.storage_tank_gui = 0
defines.relative_gui_type.tile_variations_gui = 0
defines.relative_gui_type.tips_and_tricks_gui = 0
defines.relative_gui_type.train_gui = 0
defines.relative_gui_type.train_stop_gui = 0
defines.relative_gui_type.trains_gui = 0
defines.relative_gui_type.transport_belt_gui = 0
defines.relative_gui_type.turret_gui = 0
defines.relative_gui_type.upgrade_item_gui = 0
defines.relative_gui_type.wall_gui = 0


defines.render_mode = {}
---@class render_mode_def
---@field game integer 
---@field chart integer 
---@field chart_zoomed_in integer 
defines.render_mode.game = 0
defines.render_mode.chart = 0
defines.render_mode.chart_zoomed_in = 0


defines.rich_text_setting = {}
---@class rich_text_setting_def
---@field enabled integer 
---@field disabled integer 
---@field highlight integer 
defines.rich_text_setting.enabled = 0
defines.rich_text_setting.disabled = 0
defines.rich_text_setting.highlight = 0


defines.riding = {}
defines.riding.acceleration = {}
---@class acceleration_def
---@field nothing integer 
---@field accelerating integer 
---@field braking integer 
---@field reversing integer 
defines.riding.acceleration.nothing = 0
defines.riding.acceleration.accelerating = 0
defines.riding.acceleration.braking = 0
defines.riding.acceleration.reversing = 0


defines.riding.direction = {}
---@class direction_def
---@field left integer 
---@field straight integer 
---@field right integer 
defines.riding.direction.left = 0
defines.riding.direction.straight = 0
defines.riding.direction.right = 0



defines.robot_order_type = {}
---@class robot_order_type_def
---@field construct integer Construct a ghost.
---@field pickup integer Pickup an item.
---@field deliver integer Deliver an item.
---@field repair integer Repair an entity.
---@field deconstruct integer Deconstruct an entity.
---@field deliver_items integer Deliver specific items to an entity (item request proxy).
---@field upgrade integer Upgrade an entity.
---@field explode_cliff integer Explode a cliff.
---@field pickup_items integer Pickup items from an entity (item request proxy).
defines.robot_order_type.construct = 0
defines.robot_order_type.pickup = 0
defines.robot_order_type.deliver = 0
defines.robot_order_type.repair = 0
defines.robot_order_type.deconstruct = 0
defines.robot_order_type.deliver_items = 0
defines.robot_order_type.upgrade = 0
defines.robot_order_type.explode_cliff = 0
defines.robot_order_type.pickup_items = 0


defines.rocket_silo_status = {}
---@class rocket_silo_status_def
---@field building_rocket integer The rocket silo is crafting rocket parts. When there are enough rocket parts, the silo will switch into the `create_rocket` state.
---@field create_rocket integer The next state is `lights_blinking_open`. The rocket silo rocket entity gets created.
---@field lights_blinking_open integer The next state is `doors_opening`. The rocket is getting prepared for launch.
---@field doors_opening integer The next state is `doors_opened`. The rocket is getting prepared for launch.
---@field doors_opened integer The next state is `rocket_rising` or if the rocket is destroyed in this state then the next state will be `lights_blinking_close`. The rocket is getting prepared for launch.
---@field rocket_rising integer The next state is `arms_advance` or if the rocket is destroyed in this state then the next state will be `lights_blinking_close`. The rocket is getting prepared for launch.
---@field arms_advance integer The next state is `rocket_ready` or if the rocket is destroyed in this state then the next state will be `lights_blinking_close`. The rocket is getting prepared for launch.
---@field rocket_ready integer The rocket launch can be started by the player. When the launch is started, the silo switches into the `launch_starting` state.
---@field launch_starting integer The next state is `launch_started`.
---@field engine_starting integer The next state is `arms_retract` or if the rocket is destroyed in this state then the next state will be `lights_blinking_close`. The rocket is getting launched.
---@field arms_retract integer The next state is `rocket_flying` or if the rocket is destroyed in this state then the next state will be `lights_blinking_close`. The rocket is getting launched.
---@field rocket_flying integer The next state is `lights_blinking_close`. The rocket is getting launched.
---@field lights_blinking_close integer The next state is `doors_closing`.
---@field doors_closing integer The next state is `building_rocket`.
---@field launch_started integer The next state is `engine_starting` or if the rocket is destroyed in this state then the next state will be `lights_blinking_close`. The rocket is getting launched.
defines.rocket_silo_status.building_rocket = 0
defines.rocket_silo_status.create_rocket = 0
defines.rocket_silo_status.lights_blinking_open = 0
defines.rocket_silo_status.doors_opening = 0
defines.rocket_silo_status.doors_opened = 0
defines.rocket_silo_status.rocket_rising = 0
defines.rocket_silo_status.arms_advance = 0
defines.rocket_silo_status.rocket_ready = 0
defines.rocket_silo_status.launch_starting = 0
defines.rocket_silo_status.engine_starting = 0
defines.rocket_silo_status.arms_retract = 0
defines.rocket_silo_status.rocket_flying = 0
defines.rocket_silo_status.lights_blinking_close = 0
defines.rocket_silo_status.doors_closing = 0
defines.rocket_silo_status.launch_started = 0


defines.segmented_unit_activity_mode = {}
---@class segmented_unit_activity_mode_def
---@field asleep integer The segmented unit is completely asleep, only performing the bare minimum checks to wake up if needed.
---@field minimal integer The segmented unit is minimally active, reducing unnecessary entity movement and trigger effects while continuing to patrol around its territory.
---@field full integer The segmented unit is fully active and simulated as if it is being observed by a player.
defines.segmented_unit_activity_mode.asleep = 0
defines.segmented_unit_activity_mode.minimal = 0
defines.segmented_unit_activity_mode.full = 0


defines.segmented_unit_ai_state = {}
---@class segmented_unit_ai_state_def
---@field patrolling integer The segmented unit is navigating its territory's patrol path. If the unit is not assigned to a territory, then it is patrolling around the position it was created.
---@field investigating integer The segmented unit is investigating a location where it detected a disturbance.
---@field attacking integer The segmented unit is attacking an entity that is trespassing on its territory, but the segmented unit is not using its full strength.
---@field enraged_at_target integer The segmented unit is angry because it was attacked and is aggressively attacking an entity with its full strength.
---@field enraged_at_nothing integer The segmented unit is angry because it was attacked but it does not have a valid attack target, so it is wandering around trying to find a valid attack target.
defines.segmented_unit_ai_state.patrolling = 0
defines.segmented_unit_ai_state.investigating = 0
defines.segmented_unit_ai_state.attacking = 0
defines.segmented_unit_ai_state.enraged_at_target = 0
defines.segmented_unit_ai_state.enraged_at_nothing = 0


defines.segmented_unit_created_cause = {}
---@class segmented_unit_created_cause_def
---@field map_generated integer The segmented unit was spawned naturally by the map generator.
---@field script_created integer The segmented unit was created manually via script.
---@field script_cloned integer The segmented unit was cloned from an existing segmented unit via script.
defines.segmented_unit_created_cause.map_generated = 0
defines.segmented_unit_created_cause.script_created = 0
defines.segmented_unit_created_cause.script_cloned = 0


defines.selection_mode = {}
---@class selection_mode_def
---@field select integer 
---@field alt_select integer 
---@field reverse_select integer 
---@field alt_reverse_select integer 
defines.selection_mode.select = 0
defines.selection_mode.alt_select = 0
defines.selection_mode.reverse_select = 0
defines.selection_mode.alt_reverse_select = 0


defines.shooting = {}
---@class shooting_def
---@field not_shooting integer 
---@field shooting_enemies integer 
---@field shooting_selected integer 
defines.shooting.not_shooting = 0
defines.shooting.shooting_enemies = 0
defines.shooting.shooting_selected = 0


defines.signal_state = {}
---@class signal_state_def
---@field open integer Green.
---@field closed integer Red.
---@field reserved integer Orange.
---@field reserved_by_circuit_network integer Red - From circuit network.
defines.signal_state.open = 0
defines.signal_state.closed = 0
defines.signal_state.reserved = 0
defines.signal_state.reserved_by_circuit_network = 0


defines.space_platform_state = {}
---@class space_platform_state_def
---@field waiting_for_starter_pack integer Waiting for a starter pack.
---@field starter_pack_requested integer Starter pack was requested from the logistics system.
---@field starter_pack_on_the_way integer Starter pack is on the way.
---@field on_the_path integer Following the path.
---@field waiting_for_departure integer Platform is ready to leave this planet and does not accept deliveries.
---@field no_schedule integer Doesn't have any stations in schedule.
---@field no_path integer Doesn't have anywhere to go.
---@field waiting_at_station integer Waiting at a station.
---@field paused integer Paused.
defines.space_platform_state.waiting_for_starter_pack = 0
defines.space_platform_state.starter_pack_requested = 0
defines.space_platform_state.starter_pack_on_the_way = 0
defines.space_platform_state.on_the_path = 0
defines.space_platform_state.waiting_for_departure = 0
defines.space_platform_state.no_schedule = 0
defines.space_platform_state.no_path = 0
defines.space_platform_state.waiting_at_station = 0
defines.space_platform_state.paused = 0


defines.target_type = {}
---@class target_type_def
---@field entity integer 
---@field equipment integer 
---@field equipment_grid integer 
---@field item integer 
---@field logistic_cell integer 
---@field logistic_network integer 
---@field logistic_section integer 
---@field permission_group integer 
---@field planet integer 
---@field player integer 
---@field rail_path integer 
---@field render_object integer 
---@field space_platform integer 
---@field surface integer 
---@field train integer 
---@field commandable integer 
---@field custom_chart_tag integer 
---@field gui_element integer 
---@field cargo_hatch integer 
---@field schedule integer 
---@field territory integer 
---@field segmented_unit integer 
defines.target_type.entity = 0
defines.target_type.equipment = 0
defines.target_type.equipment_grid = 0
defines.target_type.item = 0
defines.target_type.logistic_cell = 0
defines.target_type.logistic_network = 0
defines.target_type.logistic_section = 0
defines.target_type.permission_group = 0
defines.target_type.planet = 0
defines.target_type.player = 0
defines.target_type.rail_path = 0
defines.target_type.render_object = 0
defines.target_type.space_platform = 0
defines.target_type.surface = 0
defines.target_type.train = 0
defines.target_type.commandable = 0
defines.target_type.custom_chart_tag = 0
defines.target_type.gui_element = 0
defines.target_type.cargo_hatch = 0
defines.target_type.schedule = 0
defines.target_type.territory = 0
defines.target_type.segmented_unit = 0


defines.territory_created_cause = {}
---@class territory_created_cause_def
---@field map_generated integer The territory was spawned naturally by the map generator.
---@field script_created integer The territory was created manually via script.
defines.territory_created_cause.map_generated = 0
defines.territory_created_cause.script_created = 0


defines.train_state = {}
---@class train_state_def
---@field on_the_path integer Normal state -- following the path.
---@field no_schedule integer Doesn't have anywhere to go.
---@field no_path integer Has no path and is stopped.
---@field arrive_signal integer Braking before a rail signal.
---@field wait_signal integer Waiting at a signal.
---@field arrive_station integer Braking before a station.
---@field manual_control_stop integer Switched to manual control and has to stop.
---@field manual_control integer Can move if user explicitly sits in and rides the train.
---@field wait_station integer Waiting at a station.
---@field destination_full integer Same as no_path but all candidate train stops are full
defines.train_state.on_the_path = 0
defines.train_state.no_schedule = 0
defines.train_state.no_path = 0
defines.train_state.arrive_signal = 0
defines.train_state.wait_signal = 0
defines.train_state.arrive_station = 0
defines.train_state.manual_control_stop = 0
defines.train_state.manual_control = 0
defines.train_state.wait_station = 0
defines.train_state.destination_full = 0


defines.transport_line = {}
---@class transport_line_def
---@field left_line integer 
---@field right_line integer 
---@field left_underground_line integer 
---@field right_underground_line integer 
---@field secondary_left_line integer 
---@field secondary_right_line integer 
---@field left_split_line integer 
---@field right_split_line integer 
---@field secondary_left_split_line integer 
---@field secondary_right_split_line integer 
defines.transport_line.left_line = 0
defines.transport_line.right_line = 0
defines.transport_line.left_underground_line = 0
defines.transport_line.right_underground_line = 0
defines.transport_line.secondary_left_line = 0
defines.transport_line.secondary_right_line = 0
defines.transport_line.left_split_line = 0
defines.transport_line.right_split_line = 0
defines.transport_line.secondary_left_split_line = 0
defines.transport_line.secondary_right_split_line = 0


defines.wire_connector_id = {}
---@class wire_connector_id_def
---@field circuit_red integer 
---@field circuit_green integer 
---@field combinator_input_red integer 
---@field combinator_input_green integer 
---@field combinator_output_red integer 
---@field combinator_output_green integer 
---@field pole_copper integer 
---@field power_switch_left_copper integer 
---@field power_switch_right_copper integer 
defines.wire_connector_id.circuit_red = 0
defines.wire_connector_id.circuit_green = 0
defines.wire_connector_id.combinator_input_red = 0
defines.wire_connector_id.combinator_input_green = 0
defines.wire_connector_id.combinator_output_red = 0
defines.wire_connector_id.combinator_output_green = 0
defines.wire_connector_id.pole_copper = 0
defines.wire_connector_id.power_switch_left_copper = 0
defines.wire_connector_id.power_switch_right_copper = 0


defines.wire_origin = {}
---@class wire_origin_def
---@field player integer These wires can be modified by players, scripts, and the game. They are visible to the player if the entity's `draw_circuit_wires` prototype property is set to `true` and both ends of it are on the sa...
---@field script integer These wires can be modified by scripts and the game. They are not visible to the player, irrespective of the `draw_circuit_wires` prototype property.
---@field radars integer These wires can only be modified by the game. They are not visible to the player, irrespective of the `draw_circuit_wires` prototype property.
defines.wire_origin.player = 0
defines.wire_origin.script = 0
defines.wire_origin.radars = 0


defines.wire_type = {}
---@class wire_type_def
---@field red integer 
---@field green integer 
---@field copper integer 
defines.wire_type.red = 0
defines.wire_type.green = 0
defines.wire_type.copper = 0


