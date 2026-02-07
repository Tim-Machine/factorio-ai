---@meta

--- Factorio Runtime API: concepts (generated from runtime-api.json).


---@class AccumulatorBlueprintControlBehavior
---@field output_signal SignalID 
---@field read_charge boolean? Defaults to `true`.

---@class AchievementPrototypeFilter
---@field filter "allowed-without-fight"|"type" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class AddRecordData
---@field station string? One of station or rail must be given.
---@field rail LuaEntity? 
---@field rail_direction defines.rail_direction? When `rail` is given, this can be provided to further narrow down direction from which that rail should be approached.
---@field temporary boolean? Defaults to `false`.
---@field created_by_interrupt boolean? Defaults to `false`.
---@field allows_unloading boolean? Defaults to `true`.
---@field wait_conditions table<number, WaitCondition> 
---@field index ScheduleRecordPosition? If record position is not given, the record is appended.

---@class AdvancedMapGenSettings
---@field asteroids AsteroidMapSettings 
---@field pollution PollutionMapSettings 
---@field enemy_evolution EnemyEvolutionMapSettings 
---@field enemy_expansion EnemyExpansionMapSettings 
---@field difficulty_settings DifficultySettings 

---@class AgriculturalTowerBlueprintControlBehavior
---@field read_contents boolean? Defaults to `false`.
---@field circuit_enabled boolean? Defaults to `false`.
---@field circuit_condition CircuitCondition? 
---@field connect_to_logistic_network boolean? Defaults to `false`.
---@field logistic_condition CircuitCondition? 

---@class Alert
---@field tick number The tick this alert was created.
---@field target LuaEntity? 
---@field prototype LuaEntityPrototype? 
---@field position MapPosition? 
---@field icon SignalID? The SignalID used for a custom alert. Only present for custom alerts.
---@field message LocalisedString? The message for a custom alert. Only present for custom alerts.

---@class Alignment
--- A string that specifies where a GUI element should be.

---@class AmmoType
---@field action table<number, TriggerItem> 
---@field target_type TargetType 
---@field clamp_position boolean? When `true`, the gun will be able to shoot even when the target is out of range. Only applies when `target_type` is `position`. The gun will fire at the maximum range in the direction of the target po...
---@field energy_consumption number? Energy consumption of a single shot, if applicable. Defaults to `0`.
---@field range_modifier number? 
---@field cooldown_modifier number? 
---@field consumption_modifier number? 
---@field target_filter table<number, string> The entity prototype filter names.

---@class Any
--- Any basic type (string, number, boolean), table, or LuaObject.

---@class AnyBasic
--- Any basic type (string, number, boolean) or table.

---@class ArithmeticCombinatorBlueprintControlBehavior
---@field arithmetic_conditions ArithmeticCombinatorParameters 

---@class ArithmeticCombinatorParameterOperation

---@class ArithmeticCombinatorParameters
---@field first_signal SignalID? First signal to use in an operation. If not specified, the second argument will be the value of `first_constant`.
---@field first_signal_networks CircuitNetworkSelection? Which circuit networks (red/green) to read `first_signal` from. Defaults to both.
---@field first_constant number? Constant to use as the first argument of the operation. Has no effect when `first_signal` is set. Defaults to `0`.
---@field operation ArithmeticCombinatorParameterOperation? When not specified, defaults to `"*"`.
---@field second_signal SignalID? Second signal to use in an operation. If not specified, the second argument will be the value of `second_constant`.
---@field second_signal_networks CircuitNetworkSelection? Which circuit networks (red/green) to read `second_signal` from. Defaults to both.
---@field second_constant number? Constant to use as the second argument of the operation. Has no effect when `second_signal` is set. Defaults to `0`.
---@field output_signal SignalID? Specifies the signal to output.

---@class ArtilleryTurretBlueprintControlBehavior
---@field read_ammo boolean? 
---@field circuit_enabled boolean? Defaults to `false`.
---@field circuit_condition CircuitCondition? 
---@field connect_to_logistic_network boolean? Defaults to `false`.
---@field logistic_condition CircuitCondition? 

---@class AssemblingMachineBlueprintControlBehavior
---@field set_recipe boolean? Defaults to `false`.
---@field read_contents boolean? Defaults to `false`.
---@field include_in_crafting boolean? Defaults to `true`.
---@field include_fuel boolean? Defaults to `false`.
---@field read_recipe_finished boolean? Defaults to `false`.
---@field read_ingredients boolean? Defaults to `false`.
---@field read_working boolean? Defaults to `false`
---@field recipe_finished_signal SignalID? 
---@field working_signal SignalID? 
---@field circuit_enabled boolean? Defaults to `false`.
---@field circuit_condition CircuitCondition? 
---@field connect_to_logistic_network boolean? Defaults to `false`.
---@field logistic_condition CircuitCondition? 

---@class AsteroidChunk
---@field name string The name of the asteroid chunk prototype.
---@field position MapPosition 
---@field movement Vector 

---@class AsteroidChunkID
--- An asteroid chunk prototype may be specified in one of two ways.

---@class AsteroidChunkPrototypeFilter
---@field filter "minable" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class AsteroidCollectorBlueprintControlBehavior
---@field circuit_set_filters boolean? Defaults to `false`.
---@field circuit_read_contents boolean? Defaults to `false`.
---@field include_hands boolean? Defaults to `false`.
---@field circuit_enabled boolean? Defaults to `false`.
---@field circuit_condition CircuitCondition? 
---@field connect_to_logistic_network boolean? Defaults to `false`.
---@field logistic_condition CircuitCondition? 

---@class AsteroidMapSettings
---@field spawning_rate number 
---@field max_ray_portals_expanded_per_tick number 

---@class AttackParameterFluid
---@field type string Name of the [LuaFluidPrototype](runtime:LuaFluidPrototype).
---@field damage_modifier number Multiplier applied to the damage of an attack.

---@class AttackParameters
---@field type "projectile"|"stream"|"beam" The type of AttackParameter.
---@field range number Maximum range of attack.
---@field min_range number Minimum range of attack. Used with flamethrower turrets to prevent self-immolation.
---@field range_mode RangeMode Defines how the range is determined.
---@field fire_penalty number When searching for the nearest enemy to attack, `fire_penalty` is added to the enemy's distance if they are on fire.
---@field rotate_penalty number When searching for an enemy to attack, a higher `rotate_penalty` will discourage targeting enemies that would take longer to turn to face.
---@field health_penalty number When searching for an enemy to attack, a higher `health_penalty` will discourage targeting enemies with high health. A negative penalty will do the opposite.
---@field min_attack_distance number If less than `range`, the entity will choose a random distance between `range` and `min_attack_distance` and attack from that distance. Used for spitters.
---@field turn_range number The arc that the entity can attack in as a fraction of a circle. A value of `1` means the full 360 degrees.
---@field damage_modifier number Multiplier applied to the damage of an attack.
---@field ammo_consumption_modifier number Multiplier applied to the ammo consumption of an attack.
---@field cooldown number Minimum amount of ticks between shots. If this is less than `1`, multiple shots can be performed per tick.
---@field warmup number Number of ticks it takes for the weapon to actually shoot after it has been ordered to do so.
---@field movement_slow_down_factor number 
---@field movement_slow_down_cooldown number 
---@field ammo_type AmmoType? 
---@field ammo_categories table<number, string> List of the names of compatible [LuaAmmoCategoryPrototypes](runtime:LuaAmmoCategoryPrototype).

---@class AttackReactionItem
---@field range number 
---@field action TriggerItem? 
---@field reaction_modifier number 
---@field damage_type LuaDamagePrototype? 

---@class AutoplaceControl
---@field frequency MapGenSize For things that are placed as spots such as ores and enemy bases, frequency is generally proportional to number of spots placed per unit area. For continuous features such as forests, frequency is how...
---@field size MapGenSize For things that are placed as spots, size is proportional to the area of each spot. For continuous features, size affects how much of the map is covered with the thing, and is called 'coverage' in the...
---@field richness MapGenSize Has different effects for different things, but generally affects the 'health' or density of a thing that is placed without affecting where it is placed. For trees, richness affects tree health. For o...

---@class AutoplaceSettings
---@field treat_missing_as_default boolean? Whether missing autoplace names for this type should be default enabled. Always defined when reading autoplace settings.
---@field settings table<string, AutoplaceControl> Always defined when reading autoplace settings.

---@class AutoplaceSpecification
--- Specifies how probability and richness are calculated when placing something on the map.
---@field placement_density number 
---@field control string? Control prototype name.
---@field probability_expression NoiseExpressionSourceString 
---@field richness_expression NoiseExpressionSourceString? 
---@field order string 
---@field default_enabled boolean 
---@field tile_restriction table<number, AutoplaceSpecificationRestriction> 
---@field force string 

---@class AutoplaceSpecificationRestriction
---@field first string? Tile prototype name.
---@field second string? Second prototype name.

---@class BeamTarget
---@field entity LuaEntity? The target entity.
---@field position MapPosition? The target position.

---@class BeltConnectionType

---@class BlueprintEntity
--- The representation of an entity inside of a blueprint.
---@field entity_number number The entity's unique identifier in the blueprint.
---@field name string The prototype name of the entity.
---@field position MapPosition The position of the entity.
---@field direction defines.direction? The direction the entity is facing. Only present for entities that can face in different directions and when the entity is not facing north.
---@field mirror boolean? Whether this entity is mirrored.
---@field quality string? The prototype name of the entity's quality.
---@field items table<number, BlueprintInsertPlan> The items that the entity will request when revived, if any.
---@field tags Tags? The entity tags of the entity, if there are any.
---@field wires table<number, BlueprintWire> Wires connected to this entity in the blueprint.
---@field burner_fuel_inventory BlueprintInventoryWithFilters? Used by entities with a burner energy source.

---@class BlueprintEquipment
---@field equipment EquipmentWithQualityID 
---@field position EquipmentPosition 

---@class BlueprintInfinityInventorySettings
---@field filters table<number, InfinityInventoryFilter> 
---@field remove_unfiltered_items boolean? Defaults to `false`.

---@class BlueprintInsertPlan
--- Defines an item type that a blueprint entity will request.
---@field id BlueprintItemIDAndQualityIDPair The prototype name and quality of the item to request.
---@field items ItemInventoryPositions Describes the inventories to insert these items into.

---@alias BlueprintInventory table

---@class BlueprintInventoryWithFilters
---@field bar ItemStackIndex? 
---@field filters table<number, BlueprintItemFilter> 

---@class BlueprintItemFilter
---@field index number 
---@field name ItemID? The item.
---@field quality QualityID? The quality.
---@field comparator ComparatorString? The quality comparison type.

---@class BlueprintItemIDAndQualityIDPair
--- An item prototype with optional quality specification.
---@field name string Item prototype name.
---@field quality string? Quality prototype name. Defaults to "normal".

---@class BlueprintLogisticFilter
---@field index LogisticFilterIndex 
---@field type SignalIDType? The type of the logistic filter.
---@field name string? Name of the logistic filter.
---@field quality string? The prototype name of the quality. `nil` for any quality.
---@field comparator ComparatorString? The comparator for quality. `nil` if any quality.
---@field count number 
---@field max_count ItemCountType? 
---@field minimum_delivery_count ItemCountType? Defaults to 0.
---@field import_from string? 

---@class BlueprintLogisticSections
---@field sections table<number, LogisticSection> 
---@field trash_not_requested boolean? Defaults to `false`.
---@field request_from_buffers boolean? Defaults to `false`.

---@class BlueprintMiningDrillFilter
---@field filters table<number, SlotFilter> 
---@field mode ("whitelist"|"blacklist")? Defaults to `"whitelist"`.

---@class BlueprintQualityID
---@field name string? The name of the quality prototype. Defaults to `"normal"`.

---@class BlueprintSchedule
---@field records table<number, BlueprintScheduleRecord> 
---@field group string? 
---@field interrupts table<number, BlueprintScheduleInterrupt> 

---@class BlueprintScheduleInterrupt
---@field name string? Defaults to an empty string.
---@field conditions table<number, WaitCondition> 
---@field targets table<number, BlueprintScheduleRecord> 
---@field inside_interrupt boolean? Defaults to `false`.

---@class BlueprintScheduleRecord
---@field station string? Name of the station.
---@field wait_conditions table<number, WaitCondition> 
---@field temporary boolean? 
---@field created_by_interrupt boolean? 
---@field allows_unloading boolean? 

---@class BlueprintSignalIcon
---@field signal SignalID The icon to use.
---@field index number Index of the icon in the blueprint icons slots. An integer in the range [1, 4].

---@class BlueprintWire
--- Describes a single wire in the blueprint. The members of the tuple are, in order: - `source_entity_number` - `source_wire_connector_id` - `target_entity_number` - `target_wire_connector_id`

---@class BlueprintWireEnd
---@field entity BlueprintEntity 
---@field surface_index number? 
---@field connector defines.wire_connector_id 

---@class BoundingBox
--- Two positions, specifying the top-left and bottom-right corner of the box respectively. Like with [MapPosition](runtime:MapPosition), the names of the members may be omitted. When read from the game, ...

---@class CapsuleAction
---@field type "throw"|"equipment-remote"|"use-on-self"|"artillery-remote"|"destroy-cliffs" 

---@class CargoDestination
--- The destination of a cargo pod.
---@field type defines.cargo_destination The type of destination.
---@field station LuaEntity? Only used if `type` is [station](runtime:defines.cargo_destination.station). Must be entity of type `cargo-landing-pad` or `space-platform-hub`.
---@field hatch LuaCargoHatch? Only used if `type` is [station](runtime:defines.cargo_destination.station). Must be connected to the station and not reserved.
---@field transform_launch_products boolean? Only used if `type` is [station](runtime:defines.cargo_destination.station) or [surface](runtime:defines.cargo_destination.surface). If true, items with [rocket_launch_products](prototype:ItemPrototyp...
---@field surface SurfaceIdentification? Only used if `type` is [surface](runtime:defines.cargo_destination.surface).
---@field position MapPosition? Only used if `type` is [surface](runtime:defines.cargo_destination.surface). Determines the position on the surface to land near. If not provided, cargo pod will switch destination type from [surface]...
---@field land_at_exact_position boolean? Only used if `type` is [surface](runtime:defines.cargo_destination.surface) and `position` is specified. Determines whether to land at `position` exactly or at a random location nearby. Defaults to `f...
---@field space_platform LuaSpacePlatform? Only used if `type` is [space_platform](runtime:defines.cargo_destination.space_platform). Only used for sending space platform starter packs to a platform that is waiting for a starter pack.

---@class CargoLandingPadBlueprintControlBehavior
---@field circuit_mode_of_operation defines.control_behavior.cargo_landing_pad.exclusive_mode? Defaults to `send_contents`.

---@class ChartTagSpec
--- Either `icon`, `text`, or both must be provided.
---@field position MapPosition 
---@field icon SignalID? 
---@field text string? 
---@field last_user PlayerIdentification? 

---@class ChunkPosition
--- Coordinates of a chunk in a [LuaSurface](runtime:LuaSurface) where each integer `x`/`y` represents a different chunk. This uses the same format as [MapPosition](runtime:MapPosition), meaning it can be...

---@class ChunkPositionAndArea
--- A [ChunkPosition](runtime:ChunkPosition) with an added bounding box for the area of the chunk.
---@field x number 
---@field y number 
---@field area BoundingBox 

---@class CircuitCondition
---@field comparator ComparatorString? Specifies how the inputs should be compared. If not specified, defaults to `"<"`.
---@field first_signal SignalID? Defaults to blank.
---@field second_signal SignalID? What to compare `first_signal` to. If not specified, `first_signal` will be compared to `constant`.
---@field constant number? Constant to compare `first_signal` to. Has no effect when `second_signal` is set. When neither `second_signal` nor `constant` are specified, the effect is as though `constant` were specified with the ...

---@class CircuitConditionDefinition
---@field comparator ComparatorString? Specifies how the inputs should be compared. If not specified, defaults to `"<"`.
---@field first_signal SignalID? Defaults to blank.
---@field second_signal SignalID? What to compare `first_signal` to. If not specified, `first_signal` will be compared to `constant`.
---@field constant number? Constant to compare `first_signal` to. Has no effect when `second_signal` is set. When neither `second_signal` nor `constant` are specified, the effect is as though `constant` were specified with the ...
---@field fulfilled boolean? Whether the condition is currently fulfilled.

---@class CircuitNetworkSelection
---@field red boolean? Defaults to `true`.
---@field green boolean? Defaults to `true`.

---@class CircularParticleCreationSpecification
---@field name string Name of the [LuaEntityPrototype](runtime:LuaEntityPrototype).
---@field direction number 
---@field direction_deviation number 
---@field speed number 
---@field speed_deviation number 
---@field starting_frame_speed number 
---@field starting_frame_speed_deviation number 
---@field height number 
---@field height_deviation number 
---@field vertical_speed number 
---@field vertical_speed_deviation number 
---@field center Vector 
---@field creation_distance number 
---@field creation_distance_orientation number 
---@field use_source_position boolean 

---@class CircularProjectileCreationSpecification

---@class CliffOrientation

---@class CliffPlacementSettings
---@field name string Name of the cliff prototype.
---@field control string Name of the autoplace control prototype.
---@field cliff_elevation_0 number Elevation at which the first row of cliffs is placed. The default is `10`, and this cannot be set from the map generation GUI.
---@field cliff_elevation_interval number Elevation difference between successive rows of cliffs. This is inversely proportional to 'frequency' in the map generation GUI. Specifically, when set from the GUI the value is `40 / frequency`.
---@field cliff_smoothing number Smoothing makes cliffs straighter on rough elevation but makes placement inaccurate. 0 is no smoothing, 1 is full smoothing. Values outside of 0-1 are possible for specific effects but not recommended...
---@field richness MapGenSize Corresponds to 'continuity' in the GUI. This value is not used directly, but is used by the 'cliffiness' noise expression, which in combination with elevation and the two cliff elevation properties dr...

---@alias CollisionLayerID string
--- The name of a [LuaCollisionLayerPrototype](runtime:LuaCollisionLayerPrototype).

---@class CollisionMask
---@field layers table<string, true> Every key in the dictionary is the name of one [layer](runtime:LuaCollisionLayerPrototype) the object collides with. The value is meaningless and always `true`. An empty table means that no layers are...
---@field not_colliding_with_itself boolean? Any two entities that both have this option enabled on their prototype and have an identical collision mask layers list will not collide. Other collision mask options are not included in the identical...
---@field consider_tile_transitions boolean? Uses the prototypes position rather than its collision box when doing collision checks with tile prototypes. Allows the prototype to overlap colliding tiles up until its center point. This is only res...
---@field colliding_with_tiles_only boolean? Any prototype with this collision option will only be checked for collision with other prototype's collision masks if they are a tile. Defaults to `false`.

---@class Color
--- Red, green, blue and alpha values, all in range [0, 1] or all in range [0, 255] if any value is > 1. All values here are optional. Color channels default to `0`, the alpha channel defaults to `1`. Sim...

---@class ColorModifier
--- Same as [Color](runtime:Color), but red, green, blue and alpha values can be any floating point number, without any special handling of the range [1, 255].

---@class Command
--- Commands can be given to enemies and unit groups.
---@field type defines.command Type of command. The remaining fields depend on the value of this field.

---@class ComparatorString
--- A string that specifies how the inputs should be compared. While the API accepts both versions for `"less/greater than or equal to"` and `"not equal"`, it'll always return `"≥"`, `"≤"` or `"≠"` respec...

---@class CompiledLogisticFilter
---@field index LogisticFilterIndex 
---@field type SignalIDType? The type of the logistic filter.
---@field name string? Name of the logistic filter.
---@field quality string? The prototype name of the quality. `nil` for any quality.
---@field comparator ComparatorString? The comparator for quality. `nil` if any quality.
---@field count number 
---@field max_count ItemCountType? 
---@field minimum_delivery_count ItemCountType? Defaults to 0.

---@class ConfigurationChangedData
---@field old_version string? Old version of the map. Present only when loading map version other than the current version.
---@field new_version string? New version of the map. Present only when loading map version other than the current version.
---@field mod_changes table<string, ModChangeData> Dictionary of mod changes. It is indexed by mod name.
---@field mod_startup_settings_changed boolean `true` when mod startup settings have changed since the last time this save was loaded.
---@field migration_applied boolean `true` when mod prototype migrations have been applied since the last time this save was loaded.
---@field migrations table<IDType, table<string, string>> Dictionary of prototype changes due to [migrations](runtime:migrations). The inner dictionary maps the old prototype name to the new prototype name. The new name will be an empty string if the prototy...

---@class ConstantCombinatorBlueprintControlBehavior
---@field sections LogisticSections 
---@field is_on boolean? Defaults to `true`.

---@class ContainerBlueprintControlBehavior
---@field read_contents boolean? Defaults to `true`.

---@class CraftingQueueItem
---@field index number The index of the item in the crafting queue.
---@field recipe string The recipe being crafted.
---@field count number The amount of items being crafted.
---@field prerequisite boolean The item is a prerequisite for another item in the queue.

---@class CursorBoxRenderType

---@class CustomCommandData
---@field name string The name of the command.
---@field tick number The tick the command was used in.
---@field player_index number? The player who issued the command, or `nil` if it was issued from the server console.
---@field parameter string? The parameter passed after the command, if there is one.

---@class CustomEntityStatus
---@field diode defines.entity_status_diode 
---@field label LocalisedString 

---@class CustomTooltipField
---@field name LocalisedString 
---@field value LocalisedString 
---@field quality_header string 
---@field quality_values table<string, LocalisedString> Dictionary of quality name to localised string representing the value.
---@field order number 
---@field show_in_factoriopedia boolean 
---@field show_in_tooltip boolean 

---@class CutsceneWaypoint
---@field position MapPosition? Position to pan the camera to.
---@field target (LuaEntity|LuaCommandable)? Entity or unit group to pan the camera to.
---@field transition_time number How many ticks it will take to reach this waypoint from the previous one.
---@field time_to_wait number Time in ticks to wait before moving to the next waypoint.
---@field zoom number? Zoom level to be set when the waypoint is reached. When not specified, the previous waypoint's zoom is used.

---@class DamageTypeFilters
---@field whitelist boolean Whether this is a whitelist or a blacklist of damage types. `true` means whitelist.
---@field types table<string, true> The damage types to filter for. The value in the dictionary is meaningless and exists just to allow for easy lookup.

---@class DamageTypeID
--- A damage type prototype may be specified in one of two ways.

---@class DeciderCombinatorBlueprintControlBehavior
---@field decider_conditions DeciderCombinatorParameters 

---@class DeciderCombinatorCondition
---@field first_signal SignalID? Defaults to blank
---@field first_signal_networks CircuitNetworkSelection? Which circuit networks (red/green) to read `first_signal` from. Defaults to both.
---@field second_signal SignalID? What to compare `first_signal` to. If not specified, `first_signal` will be compared to `constant`.
---@field second_signal_networks CircuitNetworkSelection? Which circuit networks (red/green) to read `second_signal` from. Defaults to both.
---@field constant number? Constant to compare `first_signal` to. Has no effect when `second_signal` is set. When neither `second_signal` nor `constant` are specified, the effect is as though `constant` were specified with the ...
---@field comparator ComparatorString? Specifies how the inputs should be compared. If not specified, defaults to `"<"`.
---@field compare_type ("and"|"or")? Tells how this condition is compared with the preceding conditions in the corresponding `conditions` array. Defaults to `"or"`.

---@class DeciderCombinatorOutput
---@field signal SignalID Specifies a signal to output.
---@field copy_count_from_input boolean? Defaults to `true`. When `false`, will output the value from `constant` for the given `output_signal`.
---@field constant number? The value to output when not copying input. Defaults to `1`.
---@field networks CircuitNetworkSelection? Sets which input network to read the value of `signal` from if `copy_count_from_input` is `true`. Defaults to both.

---@class DeciderCombinatorParameters
---@field conditions table<number, DeciderCombinatorCondition> List of conditions.
---@field outputs table<number, DeciderCombinatorOutput> List of outputs.

---@class Decorative
---@field name string The name of the decorative prototype.
---@field position TilePosition 
---@field amount number 

---@class DecorativeID
--- A decorative prototype may be specified in one of two ways.

---@class DecorativePrototypeFilter
---@field filter "decal"|"autoplace"|"collision-mask" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class DecorativeResult
---@field position TilePosition 
---@field decorative LuaDecorativePrototype 
---@field amount number 

---@class DetailedItemOnLine
---@field stack LuaItemStack 
---@field position number Linear position of this stack on this line.
---@field unique_id number Unique identifier of this item while it is on transport lines.

---@class DifficultySettings
--- Technology difficulty settings. Updating any of the attributes will immediately take effect in the game engine.
---@field technology_price_multiplier number A value in range [0.001, 1000].
---@field spoil_time_modifier number A value in range [0.01, 100].

---@class DisplayPanelBlueprintControlBehavior
---@field parameters table<number, DisplayPanelMessageDefinition> 

---@class DisplayPanelMessageDefinition
---@field text string The message to show.
---@field icon SignalID The icon to show alongside the message.
---@field condition CircuitConditionDefinition The circuit condition under which to show the message.

---@class DisplayResolution
---@field width number 
---@field height number 

---@class DragTarget
---@field target_entity LuaEntity 
---@field wire_connector_id defines.wire_connector_id Identifier of the wire connector from which the wire is being dragged.

---@class EffectReceiver
---@field base_effect ModuleEffects 
---@field uses_module_effects boolean 
---@field uses_beacon_effects boolean 
---@field uses_surface_effects boolean Controls whether [LuaSurface::global_effect](runtime:LuaSurface::global_effect) affects this receiver.

---@class EjectedItem
--- An item thrown overboard on a space platform.
---@field item ItemIDAndQualityIDPair 
---@field position MapPosition 
---@field movement Vector 
---@field platform_speed_at_creation number 
---@field creation_tick MapTick 
---@field expiration_tick MapTick 

---@class ElemID
---@field type ElemType 
---@field name string Name of a prototype as defined by `type`.
---@field quality string? Name of a quality prototype if `type` uses quality.
---@field signal_type SignalIDType? Only loaded, and mandatory if `type` is `"signal"`.

---@class ElemType
--- A [string](runtime:string) specifying a type for [choose elem buttons](runtime:LuaGuiElement::elem_type). It's also used by [ElemID](runtime:ElemID) for [LuaGuiElement::elem_tooltip](runtime:LuaGuiEle...

---@class EnemyEvolutionMapSettings
--- These values represent a percentual increase in evolution. This means a value of `0.1` would increase evolution by 10%.
---@field enabled boolean Whether enemy evolution is enabled at all.
---@field time_factor number The amount evolution naturally progresses by every second. Defaults to `0.000004`.
---@field destroy_factor number The amount evolution progresses for every destroyed spawner. Defaults to `0.002`.
---@field pollution_factor number The amount evolution progresses for every unit of pollution. Defaults to `0.0000009`.

---@class EnemyExpansionMapSettings
--- Candidate chunks are given scores to determine which one of them should be expanded into. This score takes into account various settings noted below. The iteration is over a square region centered aro...
---@field enabled boolean Whether enemy expansion is enabled at all.
---@field max_expansion_distance number Distance in chunks from the furthest base around to prevent expansions from reaching too far into the player's territory. Defaults to `7`.
---@field friendly_base_influence_radius number Defaults to `2`.
---@field enemy_building_influence_radius number Defaults to `2`.
---@field building_coefficient number Defaults to `0.1`.
---@field other_base_coefficient number Defaults to `2.0`.
---@field neighbouring_chunk_coefficient number Defaults to `0.5`.
---@field neighbouring_base_chunk_coefficient number Defaults to `0.4`.
---@field max_colliding_tiles_coefficient number A chunk has to have at most this high of a percentage of unbuildable tiles for it to be considered a candidate to avoid chunks full of water as candidates. Defaults to `0.9`, or 90%.
---@field settler_group_min_size number The minimum size of a biter group that goes to build a new base. This is multiplied by the evolution factor. Defaults to `5`.
---@field settler_group_max_size number The maximum size of a biter group that goes to build a new base. This is multiplied by the evolution factor. Defaults to `20`.
---@field min_expansion_cooldown number The minimum time between expansions in ticks. The actual cooldown is adjusted to the current evolution levels. Defaults to `4*3 600=14 400` ticks.
---@field max_expansion_cooldown number The maximum time between expansions in ticks. The actual cooldown is adjusted to the current evolution levels. Defaults to `60*3 600=216 000` ticks.

---@class EntityID
--- An entity prototype may be specified in one of three ways.

---@class EntityIDAndQualityIDPair
--- An entity prototype with optional quality specification.
---@field name EntityID Entity prototype.
---@field quality QualityID? Quality prototype. Normal quality will be used if not specified.

---@class EntityIDFilter
---@field name string The entity name.
---@field quality string? The name of the quality.
---@field comparator ComparatorString? The quality comparison type.

---@class EntityPrototypeFilter
---@field filter "flying-robot"|"robot-with-logistics-interface"|"rail"|"ghost"|"explosion"|"vehicle"|"crafting-machine"|"rolling-stock"|"turret"|"transport-belt-connectable"|"wall-connectable"|"buildable"|"placable-in-editor"|"clonable"|"selectable"|"hidden"|"entity-with-health"|"building"|"fast-replaceable"|"uses-direction"|"minable"|"circuit-connectable"|"autoplace"|"blueprintable"|"item-to-place"|"name"|"type"|"collision-mask"|"flag"|"build-base-evolution-requirement"|"selection-priority"|"emissions-per-second"|"crafting-category" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class EntityPrototypeFlag
--- A [string](runtime:string) specifying an entity prototype flag.

---@class EntityPrototypeFlags
--- A set of flags. Active flags are in the dictionary as `true`, while inactive flags aren't present at all. By default, none of these flags are set.

---@class EntitySearchFilters
---@field area BoundingBox? 
---@field position MapPosition? Has precedence over area field.
---@field radius number? If given with position, will return all entities within the radius of the position.
---@field name (EntityID|table<number, EntityID>)? An empty array means nothing matches the name filter.
---@field type (string|table<number, string>)? An empty array means nothing matches the type filter.
---@field ghost_name (EntityID|table<number, EntityID>)? An empty array means nothing matches the ghost_name filter.
---@field ghost_type (string|table<number, string>)? An empty array means nothing matches the ghost_type filter.
---@field direction (defines.direction|table<number, defines.direction>)? 
---@field collision_mask (CollisionLayerID|table<number, CollisionLayerID>|table<CollisionLayerID, true>)? 
---@field force ForceSet? 
---@field to_be_deconstructed boolean? 
---@field to_be_upgraded boolean? 
---@field limit number? 
---@field is_military_target boolean? 
---@field has_item_inside ItemWithQualityID? 
---@field quality QualityCondition? 
---@field invert boolean? Whether the filters should be inverted.

---@class EntityWithQualityID
--- An entity prototype with optional quality specification. Can be specified in one of four ways.

---@class EquipmentID
--- An equipment prototype may be specified in one of three ways.

---@class EquipmentIDAndQualityIDPair
--- An equipment prototype with optional quality specification.
---@field name EquipmentID Equipment prototype.
---@field quality QualityID? Quality prototype. Normal quality will be used if not specified.

---@class EquipmentPoint
--- A table used to define a manual shape for a piece of equipment.
---@field x number 
---@field y number 

---@class EquipmentPosition
--- Position inside an equipment grid. This uses the same format as [MapPosition](runtime:MapPosition), meaning it can be specified either with or without explicit keys.

---@class EquipmentPrototypeFilter
---@field filter "item-to-place"|"type" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class EquipmentWithQualityCounts
---@field name string Name of the equipment prototype.
---@field count number The number of equipment items.
---@field quality string Name of the equipment's quality prototype.

---@class EquipmentWithQualityID
--- An equipment prototype with optional quality specification.

---@class EventData
--- Information about the event that has been raised. The table can also contain other fields depending on the type of event. See [the list of Factorio events](runtime:events) for more information on thes...
---@field name defines.events The identifier of the event this handler was registered to.
---@field tick number The tick during which the event happened.
---@field mod_name string? The name of the mod that raised the event if it was raised using [LuaBootstrap::raise_event](runtime:LuaBootstrap::raise_event).

---@class EventFilter
--- Used to filter out irrelevant event callbacks in a performant way. Filters are always used as an array of filters of a specific type. Every filter can only be used with its corresponding event, and di...

---@class ExplosionDefinition
---@field name LuaEntityPrototype 
---@field offset Vector 

---@class FactoriopediaID

---@class FlowStatisticsID
--- Identifies a statistics prototype, depending on the statistics type.

---@class Fluid
---@field name string Fluid prototype name of the fluid.
---@field amount number Amount of the fluid.
---@field temperature number? The temperature. When reading from [LuaFluidBox](runtime:LuaFluidBox), this field will always be present. It is not necessary to specify it when writing, however. When not specified, the fluid will be...

---@alias FluidAmount double
--- A fluid amount. The amount is stored as a fixed-size signed 64 bit integer, with 24 bits reserved for decimal precision, meaning the smallest value step is `1/2^24`.

---@class FluidBoxConnectionRecord
---@field this_linked_connection_id number 
---@field other_entity LuaEntity 
---@field other_linked_connection_id number 

---@class FluidBoxFilter
---@field name string Fluid prototype name of the filtered fluid.
---@field minimum_temperature number The minimum temperature allowed into the fluidbox.
---@field maximum_temperature number The maximum temperature allowed into the fluidbox.

---@class FluidBoxFilterSpec
---@field name string Fluid prototype name of the filtered fluid.
---@field minimum_temperature number? The minimum temperature allowed into the fluidbox.
---@field maximum_temperature number? The maximum temperature allowed into the fluidbox.
---@field force boolean? Force the filter to be set, regardless of current fluid content.

---@class FluidFlowDirection

---@class FluidID
--- A fluid may be specified in one of three ways.

---@class FluidProduct
---@field type "fluid" 
---@field name string Prototype name of the result.
---@field amount number? Amount of the fluid to give. If not returned, `amount_min` and `amount_max` will be present instead.
---@field amount_min number? Minimal amount of the fluid to give. Not returned if `amount` is returned.
---@field amount_max number? Maximum amount of the fluid to give. Not returned if `amount` is returned.
---@field probability number A value in range `[0, 1]`. Fluid is only given with this probability; otherwise no product is produced.
---@field ignored_by_stats number? How much of this product is ignored by statistics.
---@field ignored_by_productivity number? How much of this product is ignored by productivity.
---@field temperature number? The fluid temperature of this product.
---@field fluidbox_index number? 

---@class FluidPrototypeFilter
---@field filter "hidden"|"name"|"subgroup"|"default-temperature"|"max-temperature"|"heat-capacity"|"fuel-value"|"emissions-multiplier"|"gas-temperature" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class ForceCondition

---@class ForceID
--- A force may be specified in one of three ways.

---@class ForceSet
--- Set of forces. Can be specified in one of two ways.

---@class FurnaceBlueprintControlBehavior
---@field read_contents boolean? Defaults to `false`.
---@field include_in_crafting boolean? Defaults to `true`.
---@field include_fuel boolean? Defaults to `false`.
---@field read_recipe_finished boolean? Defaults to `false`.
---@field read_ingredients boolean? Defaults to `false`
---@field read_working boolean? Defaults to `false`.
---@field recipe_finished_signal SignalID? 
---@field working_signal SignalID? 
---@field circuit_enabled boolean? Defaults to `false`.
---@field circuit_condition CircuitCondition? 
---@field connect_to_logistic_network boolean? Defaults to `false`.
---@field logistic_condition CircuitCondition? 

---@class GameViewSettings
--- Parameters that affect the look and control of the game. Updating any of the member attributes here will immediately take effect in the game engine.
---@field show_controller_gui boolean Show the controller GUI elements. This includes the toolbar, the selected tool slot, the armour slot, and the gun and ammunition slots.
---@field show_minimap boolean Show the chart in the upper right-hand corner of the screen.
---@field show_research_info boolean Show research progress and name in the upper right-hand corner of the screen.
---@field show_entity_info boolean Show overlay icons on entities. Also known as "alt-mode".
---@field show_alert_gui boolean Show the flashing alert icons next to the player's toolbar.
---@field update_entity_selection boolean When `true` (the default), mousing over an entity will select it. Otherwise, moving the mouse won't update entity selection.
---@field show_rail_block_visualisation boolean When `true` (`false` is default), the rails will always show the rail block visualisation.
---@field show_side_menu boolean Shows or hides the buttons row.
---@field show_map_view_options boolean Shows or hides the view options when map is opened.
---@field show_entity_tooltip boolean Shows or hides the tooltip that is displayed when selecting an entity.
---@field show_quickbar boolean Shows or hides quickbar of shortcuts.
---@field show_shortcut_bar boolean Shows or hides the shortcut bar.
---@field show_crafting_queue boolean Shows or hides the crafting queue.
---@field show_tool_bar boolean Shows or hides the tool window with the weapons and armor.
---@field show_hotkey_suggestions boolean Shows or hides the mouse and keyboard/controller button hints in the bottom left corner if they are enabled in the interface settings.
---@field show_surface_list boolean Shows or hides the surface list while in Remote View.

---@class GuiAnchor
---@field gui defines.relative_gui_type 
---@field position defines.relative_gui_position 
---@field type string? If provided, only anchors the GUI element when the opened things type matches the type.
---@field name string? If provided, only anchors the GUI element when the opened thing matches the name. `name` takes precedence over `names`.
---@field names table<number, string> If provided, only anchors the GUI element when the opened thing matches one of the names. When reading an anchor, `names` is always populated.
---@field ghost_mode ("both"|"only_ghosts"|"only_real")? Defaults to `"only_real"`.

---@class GuiArrowSpecification
--- Used for specifying where a GUI arrow should point to.
---@field margin number 
---@field type GuiArrowType This determines which of the following fields will be required.

---@class GuiArrowType
--- Used by [GuiArrowSpecification](runtime:GuiArrowSpecification).

---@class GuiDirection
--- Direction of a [LuaGuiElement's](runtime:LuaGuiElement::direction) layout.

---@class GuiElementType

---@class GuiLocation
--- Screen coordinates of a GUI element in a [LuaGui](runtime:LuaGui). This uses the same format as [TilePosition](runtime:TilePosition), meaning it can be specified either with or without explicit keys.

---@class GunShift4Way
---@field north Vector 
---@field east Vector 
---@field south Vector 
---@field west Vector 

---@class HeatConnection
---@field position Vector 
---@field direction defines.direction 

---@class HeatSetting
--- The settings used by a heat-interface type entity.
---@field temperature number? The target temperature. Defaults to the minimum temperature of the heat buffer.
---@field mode HeatSettingMode? Defaults to `"at-least"`.

---@class HeatSettingMode

---@class IDType
--- All base prototype types.

---@class IconDrawSpecification
---@field shift Vector 
---@field scale number 
---@field scale_for_many number 
---@field render_layer "entity-info-icon"|"entity-info-icon-above"|"air-entity-info-icon" 

---@class IconSequencePositioning
---@field inventory_index defines.inventory 
---@field max_icons_per_row number 
---@field max_icon_rows number 
---@field shift Vector 
---@field scale number 
---@field separation_multiplier number 
---@field multi_row_initial_height_modifier number 

---@class InfinityInventoryFilter
--- A single filter used by an infinity-filters instance.
---@field name ItemID Name of the item. When reading a filter, this is a string.
---@field quality QualityID? Quality of the item. Defaults to `"normal"`. When reading a filter, this is a string.
---@field count ItemCountType? The count of the filter. Defaults to 0.
---@field mode ("at-least"|"at-most"|"exactly")? Defaults to `"at-least"`.
---@field index number? The index of this filter in the filters list. Not required when writing a filter.

---@class InfinityPipeFilter
--- A single filter used by an infinity-pipe type entity.
---@field name string Name of the fluid.
---@field percentage number? The fill percentage the pipe (for example `0.5` for 50%). Can't be negative.
---@field temperature number? The temperature of the fluid. Defaults to the default/minimum temperature of the fluid.
---@field mode ("at-least"|"at-most"|"exactly"|"add"|"remove")? Defaults to `"at-least"`.

---@class Ingredient
---@field type "item"|"fluid" 
---@field name string Prototype name of the required item or fluid.
---@field amount number Amount of the item or fluid.
---@field ignored_by_stats (number|number)? How much of this ingredient is ignored by statistics.

---@class InserterBlueprintControlBehavior
---@field circuit_set_filters boolean? Defaults to `false`.
---@field circuit_read_hand_contents boolean? Defaults to `false`.
---@field circuit_hand_read_mode defines.control_behavior.inserter.hand_read_mode? Defaults to `pulse`.
---@field circuit_set_stack_size boolean? Defaults to `false`.
---@field stack_control_input_signal SignalID? 
---@field circuit_enabled boolean? Defaults to `false`.
---@field circuit_condition CircuitCondition? 
---@field connect_to_logistic_network boolean? Defaults to `false`.
---@field logistic_condition CircuitCondition? 

---@alias InventoryIndex uint8

---@class InventoryPosition
---@field inventory defines.inventory The ID of the inventory to insert into.
---@field stack ItemStackIndex The stack index of the inventory to insert into. Uses 0-based indexing, in contrast to the 1-based indexing of most other inventory-related functions.
---@field count ItemCountType? How many items to insert. Defaults to `1`.

---@class InventoryWithCustomStackSizeSpecification
---@field stack_size_multiplier number 
---@field stack_size_min ItemCountType 
---@field stack_size_max ItemCountType 
---@field stack_size_override table<string, ItemCountType> 
---@field with_bar boolean 

---@alias ItemCountType uint32

---@class ItemFilter
--- An item filter may be specified in two ways, either as a string which is an item prototype name or as a table.

---@class ItemID
--- An item prototype may be specified in one of four ways.

---@class ItemIDAndQualityIDPair
--- An item prototype with optional quality specification.
---@field name ItemID Item prototype. Returns `LuaItemPrototype` when read.
---@field quality QualityID? Quality prototype. Normal quality will be used if not specified. Returns `LuaQualityPrototype` when read.

---@class ItemIDFilter
---@field name string The item name.
---@field quality string? The name of the quality.
---@field comparator ComparatorString? The quality comparison type.

---@class ItemInventoryPositions
---@field in_inventory table<number, InventoryPosition> A list of stacks into which items should be inserted.
---@field grid_count ItemCountType? Defaults to `0`. Number of items to request for the equipment grid. When the items arrive they will be used to revive the first matching ghost equipment.

---@class ItemLocationData
---@field surface LuaSurface 
---@field entity LuaEntity? 
---@field player LuaPlayer? 
---@field position MapPosition 
---@field force LuaForce 

---@class ItemProduct
---@field type "item" 
---@field name string Prototype name of the result.
---@field amount number? Amount of the item to give. If not returned, `amount_min` and `amount_max` will be present instead.
---@field amount_min number? Minimal amount of the item to give. Not returned if `amount` is returned.
---@field amount_max number? Maximum amount of the item to give. Not returned if `amount` is returned.
---@field probability number A value in range `[0, 1]`. Item is only given with this probability; otherwise no product is produced.
---@field ignored_by_stats number? How much of this product is ignored by statistics.
---@field ignored_by_productivity number? How much of this product is ignored by productivity.
---@field extra_count_fraction number? Probability that a craft will yield one additional product. Also applies to bonus crafts caused by productivity.
---@field percent_spoiled number? 

---@class ItemPrototypeFilter
---@field filter "tool"|"mergeable"|"hidden"|"hidden-in-factoriopedia"|"is-parameter"|"item-with-inventory"|"selection-tool"|"item-with-label"|"has-rocket-launch-products"|"fuel"|"place-result"|"burnt-result"|"place-as-tile"|"placed-as-equipment-result"|"plant-result"|"spoil-result"|"name"|"type"|"flag"|"subgroup"|"fuel-category"|"stack-size"|"fuel-value"|"fuel-acceleration-multiplier"|"fuel-top-speed-multiplier"|"fuel-emissions-multiplier" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class ItemPrototypeFlag
--- A [string](runtime:string) specifying an item prototype flag.

---@class ItemPrototypeFlags
--- A set of flags. Active flags are in the dictionary as `true`, while inactive flags aren't present at all. By default, none of these flags are set.

---@class ItemStackDefinition
---@field name string Prototype name of the item the stack holds.
---@field count ItemCountType? Number of items the stack holds. Defaults to `1`.
---@field quality string? Quality of the item the stack holds. Defaults to `"normal"`.
---@field health number? Health of the items in the stack. Defaults to `1.0`.
---@field durability number? Durability of the tool items in the stack.
---@field ammo number? Amount of ammo in the ammo items in the stack.
---@field tags table<number, string> Tags of the items with tags in the stack.
---@field custom_description LocalisedString? Description of the items with tags in the stack.
---@field spoil_percent number? The spoil percent for this item if the item can spoil. Defaults to `0`.

---@class ItemStackIdentification
--- An item may be specified in one of three ways.

---@alias ItemStackIndex uint16

---@class ItemStackLocation
---@field inventory defines.inventory 
---@field slot number 

---@class ItemToPlace
---@field name string Name of the item prototype.
---@field count ItemCountType The number of items.

---@class ItemWithQualityCount
---@field name string Name of the item prototype.
---@field quality string Quality of the item prototype.
---@field count ItemCountType The number of items.

---@class ItemWithQualityCounts

---@class ItemWithQualityID
--- An item prototype with optional quality specification. Can be specified in one of four ways.

---@class LampBlueprintControlBehavior
---@field use_colors boolean? Defaults to `false`.
---@field red_signal SignalID? 
---@field green_signal SignalID? 
---@field blue_signal SignalID? 
---@field rgb_signal SignalID? 
---@field color_mode defines.control_behavior.lamp.color_mode? Defaults to `defines.control_behavior.lamp.color_mapping`.
---@field circuit_enabled boolean? Defaults to `false`.
---@field circuit_condition CircuitCondition? 
---@field connect_to_logistic_network boolean? Defaults to `false`.
---@field logistic_condition CircuitCondition? 

---@class LinkedGameControl
--- The internal name of a game control (key binding).

---@class LoaderBlueprintControlBehavior
---@field circuit_set_filters boolean? Defaults to `false`.
---@field circuit_read_transfers boolean? Defaults to `false`.
---@field circuit_enabled boolean? Defaults to `false`.
---@field circuit_condition CircuitCondition? 
---@field connect_to_logistic_network boolean? Defaults to `false`.
---@field logistic_condition CircuitCondition? 

---@class LocalisedString
--- Localised strings are a way to support translation of in-game text. It is an array where the first element is the key and the remaining elements are parameters that will be substituted for placeholder...

---@class LogisticContainerBlueprintControlBehavior
---@field circuit_mode_of_operation defines.control_behavior.logistic_container.exclusive_mode? Defaults to `send_contents`.
---@field circuit_condition_enabled boolean 
---@field circuit_condition CircuitCondition? 

---@class LogisticFilter
---@field value SignalFilter? The item filter to put into the slot.
---@field min number? The minimum amount to satisfy. If `min` is non-zero, and `value` is present, then the quality condition inside `value` does not allow quality ranges.
---@field max ItemCountType? The maximum amount to keep in inventory. `nil` for infinite.
---@field minimum_delivery_count ItemCountType? The minimum count that will be delivered to a space platform. `nil` if unchanged from the default.
---@field import_from SpaceLocationID? The space location to import from.

---@alias LogisticFilterIndex uint16

---@class LogisticGroup
---@field members table<number, LuaLogisticSection> 
---@field filters table<number, LogisticFilter> 

---@class LogisticSection
---@field index number 
---@field filters table<number, BlueprintLogisticFilter> 
---@field group string? 
---@field multiplier number? Defaults to 1.
---@field active boolean? Defaults to true.

---@class LogisticSections
---@field sections table<number, LogisticSection> 
---@field trash_not_requested boolean? Defaults to `false`.

---@class LogisticsNetworkSupplyCounts
---@field storage number Number of available items in the storage members.
---@field passive-provider number Number of available items in the passive provider members.
---@field buffer number Number of available items in the buffer members.
---@field active-provider number Number of available items in the active provider members.

---@class LogisticsNetworkSupplyPoints
---@field storage table<number, LuaLogisticPoint> 
---@field passive-provider table<number, LuaLogisticPoint> 
---@field buffer table<number, LuaLogisticPoint> 
---@field active-provider table<number, LuaLogisticPoint> 

---@class Loot
---@field item string Item prototype name of the result.
---@field probability number Probability that any loot at all will drop, as a number in range [0, 1].
---@field count_min number Minimum amount of loot to drop.
---@field count_max number Maximum amount of loot to drop.

---@class LuaEntityClonedEventFilter
---@field filter "ghost"|"rail"|"rail-signal"|"rolling-stock"|"robot-with-logistics-interface"|"vehicle"|"turret"|"crafting-machine"|"wall-connectable"|"transport-belt-connectable"|"circuit-network-connectable"|"type"|"name"|"ghost_type"|"ghost_name" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class LuaEntityDamagedEventFilter
---@field filter "ghost"|"rail"|"rail-signal"|"rolling-stock"|"robot-with-logistics-interface"|"vehicle"|"turret"|"crafting-machine"|"wall-connectable"|"transport-belt-connectable"|"circuit-network-connectable"|"type"|"name"|"ghost_type"|"ghost_name"|"original-damage-amount"|"final-damage-amount"|"damage-type"|"final-health" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class LuaEntityDeconstructionCancelledEventFilter
---@field filter "ghost"|"rail"|"rail-signal"|"rolling-stock"|"robot-with-logistics-interface"|"vehicle"|"turret"|"crafting-machine"|"wall-connectable"|"transport-belt-connectable"|"circuit-network-connectable"|"type"|"name"|"ghost_type"|"ghost_name" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class LuaEntityDiedEventFilter
---@field filter "ghost"|"rail"|"rail-signal"|"rolling-stock"|"robot-with-logistics-interface"|"vehicle"|"turret"|"crafting-machine"|"wall-connectable"|"transport-belt-connectable"|"circuit-network-connectable"|"type"|"name"|"ghost_type"|"ghost_name"|"force" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class LuaEntityMarkedForDeconstructionEventFilter
---@field filter "ghost"|"rail"|"rail-signal"|"rolling-stock"|"robot-with-logistics-interface"|"vehicle"|"turret"|"crafting-machine"|"wall-connectable"|"transport-belt-connectable"|"circuit-network-connectable"|"type"|"name"|"ghost_type"|"ghost_name" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class LuaEntityMarkedForUpgradeEventFilter
---@field filter "ghost"|"rail"|"rail-signal"|"rolling-stock"|"robot-with-logistics-interface"|"vehicle"|"turret"|"crafting-machine"|"wall-connectable"|"transport-belt-connectable"|"circuit-network-connectable"|"type"|"name"|"ghost_type"|"ghost_name" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class LuaEventType
--- Event name may be specified in one of four ways.

---@class LuaObject
--- Any LuaObject listed on the [Classes](runtime:classes) page.

---@class LuaPlatformBuiltEntityEventFilter
---@field filter "ghost"|"rail"|"rail-signal"|"rolling-stock"|"robot-with-logistics-interface"|"vehicle"|"turret"|"crafting-machine"|"wall-connectable"|"transport-belt-connectable"|"circuit-network-connectable"|"type"|"name"|"ghost_type"|"ghost_name"|"force" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class LuaPlatformMinedEntityEventFilter
---@field filter "ghost"|"rail"|"rail-signal"|"rolling-stock"|"robot-with-logistics-interface"|"vehicle"|"turret"|"crafting-machine"|"wall-connectable"|"transport-belt-connectable"|"circuit-network-connectable"|"type"|"name"|"ghost_type"|"ghost_name" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class LuaPlayerBuiltEntityEventFilter
---@field filter "ghost"|"rail"|"rail-signal"|"rolling-stock"|"robot-with-logistics-interface"|"vehicle"|"turret"|"crafting-machine"|"wall-connectable"|"transport-belt-connectable"|"circuit-network-connectable"|"type"|"name"|"ghost_type"|"ghost_name"|"force" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class LuaPlayerMinedEntityEventFilter
---@field filter "ghost"|"rail"|"rail-signal"|"rolling-stock"|"robot-with-logistics-interface"|"vehicle"|"turret"|"crafting-machine"|"wall-connectable"|"transport-belt-connectable"|"circuit-network-connectable"|"type"|"name"|"ghost_type"|"ghost_name" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class LuaPlayerRepairedEntityEventFilter
---@field filter "ghost"|"rail"|"rail-signal"|"rolling-stock"|"robot-with-logistics-interface"|"vehicle"|"turret"|"crafting-machine"|"wall-connectable"|"transport-belt-connectable"|"circuit-network-connectable"|"type"|"name"|"ghost_type"|"ghost_name" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class LuaPostEntityDiedEventFilter
---@field filter "type" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class LuaPostSegmentedUnitDiedEventFilter
---@field filter "name" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class LuaPreGhostDeconstructedEventFilter
---@field filter "ghost"|"rail"|"rail-signal"|"rolling-stock"|"robot-with-logistics-interface"|"vehicle"|"turret"|"crafting-machine"|"wall-connectable"|"transport-belt-connectable"|"circuit-network-connectable"|"type"|"name"|"ghost_type"|"ghost_name" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class LuaPreGhostUpgradedEventFilter
---@field filter "ghost"|"rail"|"rail-signal"|"rolling-stock"|"robot-with-logistics-interface"|"vehicle"|"turret"|"crafting-machine"|"wall-connectable"|"transport-belt-connectable"|"circuit-network-connectable"|"type"|"name"|"ghost_type"|"ghost_name" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class LuaPrePlatformMinedEntityEventFilter
---@field filter "ghost"|"rail"|"rail-signal"|"rolling-stock"|"robot-with-logistics-interface"|"vehicle"|"turret"|"crafting-machine"|"wall-connectable"|"transport-belt-connectable"|"circuit-network-connectable"|"type"|"name"|"ghost_type"|"ghost_name" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class LuaPrePlayerMinedEntityEventFilter
---@field filter "ghost"|"rail"|"rail-signal"|"rolling-stock"|"robot-with-logistics-interface"|"vehicle"|"turret"|"crafting-machine"|"wall-connectable"|"transport-belt-connectable"|"circuit-network-connectable"|"type"|"name"|"ghost_type"|"ghost_name" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class LuaPreRobotMinedEntityEventFilter
---@field filter "ghost"|"rail"|"rail-signal"|"rolling-stock"|"robot-with-logistics-interface"|"vehicle"|"turret"|"crafting-machine"|"wall-connectable"|"transport-belt-connectable"|"circuit-network-connectable"|"type"|"name"|"ghost_type"|"ghost_name" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class LuaRobotBuiltEntityEventFilter
---@field filter "ghost"|"rail"|"rail-signal"|"rolling-stock"|"robot-with-logistics-interface"|"vehicle"|"turret"|"crafting-machine"|"wall-connectable"|"transport-belt-connectable"|"circuit-network-connectable"|"type"|"name"|"ghost_type"|"ghost_name"|"force" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class LuaRobotMinedEntityEventFilter
---@field filter "ghost"|"rail"|"rail-signal"|"rolling-stock"|"robot-with-logistics-interface"|"vehicle"|"turret"|"crafting-machine"|"wall-connectable"|"transport-belt-connectable"|"circuit-network-connectable"|"type"|"name"|"ghost_type"|"ghost_name" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class LuaScriptRaisedBuiltEventFilter
---@field filter "ghost"|"rail"|"rail-signal"|"rolling-stock"|"robot-with-logistics-interface"|"vehicle"|"turret"|"crafting-machine"|"wall-connectable"|"transport-belt-connectable"|"circuit-network-connectable"|"type"|"name"|"ghost_type"|"ghost_name" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class LuaScriptRaisedDestroyEventFilter
---@field filter "ghost"|"rail"|"rail-signal"|"rolling-stock"|"robot-with-logistics-interface"|"vehicle"|"turret"|"crafting-machine"|"wall-connectable"|"transport-belt-connectable"|"circuit-network-connectable"|"type"|"name"|"ghost_type"|"ghost_name" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class LuaScriptRaisedDestroySegmentedUnitEventFilter
---@field filter "name" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class LuaScriptRaisedReviveEventFilter
---@field filter "ghost"|"rail"|"rail-signal"|"rolling-stock"|"robot-with-logistics-interface"|"vehicle"|"turret"|"crafting-machine"|"wall-connectable"|"transport-belt-connectable"|"circuit-network-connectable"|"type"|"name"|"ghost_type"|"ghost_name" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class LuaScriptRaisedTeleportedEventFilter
---@field filter "ghost"|"rail"|"rail-signal"|"rolling-stock"|"robot-with-logistics-interface"|"vehicle"|"turret"|"crafting-machine"|"wall-connectable"|"transport-belt-connectable"|"circuit-network-connectable"|"type"|"name"|"ghost_type"|"ghost_name" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class LuaSectorScannedEventFilter
---@field filter "ghost"|"rail"|"rail-signal"|"rolling-stock"|"robot-with-logistics-interface"|"vehicle"|"turret"|"crafting-machine"|"wall-connectable"|"transport-belt-connectable"|"circuit-network-connectable"|"type"|"name"|"ghost_type"|"ghost_name" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class LuaSegmentedUnitCreatedEventFilter
---@field filter "name"|"cause" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class LuaSegmentedUnitDamagedEventFilter
---@field filter "name"|"original-damage-amount"|"final-damage-amount"|"damage-type"|"final-health" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class LuaSegmentedUnitDiedEventFilter
---@field filter "name" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class LuaUpgradeCancelledEventFilter
---@field filter "ghost"|"rail"|"rail-signal"|"rolling-stock"|"robot-with-logistics-interface"|"vehicle"|"turret"|"crafting-machine"|"wall-connectable"|"transport-belt-connectable"|"circuit-network-connectable"|"type"|"name"|"ghost_type"|"ghost_name" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class MapAndDifficultySettings
--- A standard table containing all [MapSettings](runtime:MapSettings) attributes plus an additional table that contains all [DifficultySettings](runtime:DifficultySettings) properties.
---@field pollution PollutionMapSettings 
---@field enemy_evolution EnemyEvolutionMapSettings 
---@field enemy_expansion EnemyExpansionMapSettings 
---@field unit_group UnitGroupMapSettings 
---@field steering SteeringMapSettings 
---@field path_finder PathFinderMapSettings 
---@field asteroids AsteroidMapSettings 
---@field max_failed_behavior_count number If a behavior fails this many times, the enemy (or enemy group) is destroyed. This solves biters getting stuck within their own base.
---@field difficulty_settings MapDifficultySettings 

---@class MapDifficultySettings
---@field technology_price_multiplier number A value in range [0.001, 1000].
---@field spoil_time_modifier number A value in range [0.01, 100].

---@class MapExchangeStringData
--- The data that can be extracted from a map exchange string, as a plain table.
---@field map_settings MapAndDifficultySettings 
---@field map_gen_settings MapGenSettings 

---@class MapGenPreset
---@field order string The string used to alphabetically sort the presets. It is a simple string that has no additional semantic meaning.
---@field default boolean? Whether this is the preset that is selected by default.
---@field basic_settings MapGenSettings? 
---@field advanced_settings AdvancedMapGenSettings? 

---@class MapGenSettings
---@field autoplace_controls table<string, AutoplaceControl> Indexed by autoplace control prototype name.
---@field default_enable_all_autoplace_controls boolean Whether undefined `autoplace_controls` should fall back to the default controls or not. Defaults to `true`.
---@field autoplace_settings table<"entity"|"tile"|"decorative", AutoplaceSettings> Each setting in this dictionary maps the string type to the settings for that type.
---@field seed number The random seed used to generated this map.
---@field width number Width in tiles. If `0`, the map has 'infinite' width, with the actual limitation being one million tiles in each direction from the center.
---@field height number Height in tiles. If `0`, the map has 'infinite' height, with the actual limitation being one million tiles in each direction from the center.
---@field starting_area MapGenSize Size of the starting area.
---@field starting_points table<number, MapPosition> Positions of the starting areas.
---@field peaceful_mode boolean Whether enemy creatures will not attack unless the player first attacks them.
---@field no_enemies_mode boolean Whether enemy creatures will not naturally spawn from spawners, map gen, or trigger effects.
---@field property_expression_names PropertyExpressionNames Overrides for tile property value generators.
---@field cliff_settings CliffPlacementSettings Map generation settings for entities of the type "cliff".
---@field territory_settings TerritorySettings 

---@class MapGenSize
--- A floating point number specifying an amount. For backwards compatibility, MapGenSizes can also be specified as a string, which will be converted to a number (when queried, a number will always be ret...

---@class MapLocation
---@field position MapLocation 
---@field direction defines.direction 

---@class MapPosition
--- Coordinates on a surface, for example of an entity. MapPositions may be specified either as a dictionary with `x`, `y` as keys, or simply as an array with two elements. The coordinates are saved as a ...

---@class MapSettings
--- Various game-related settings. Updating any of the attributes will immediately take effect in the game engine.
---@field pollution PollutionMapSettings 
---@field enemy_evolution EnemyEvolutionMapSettings 
---@field enemy_expansion EnemyExpansionMapSettings 
---@field unit_group UnitGroupMapSettings 
---@field steering SteeringMapSetting 
---@field path_finder PathFinderMapSettings 
---@field asteroids AsteroidMapSettings 
---@field max_failed_behavior_count number If a behavior fails this many times, the enemy (or enemy group) is destroyed. This solves biters getting stuck within their own base.

---@alias MapTick uint64
--- `math.huge` represents the maximum possible tick.

---@class MapViewSettings
--- What is shown in the map view. If a field is not given, that setting will not be changed.
---@field show-logistic-network boolean? 
---@field show-electric-network boolean? 
---@field show-turret-range boolean? 
---@field show-pollution boolean? 
---@field show-networkless-logistic-members boolean? 
---@field show-train-station-names boolean? 
---@field show-player-names boolean? 
---@field show-tags boolean? 
---@field show-worker-robots boolean? 
---@field show-rail-signal-states boolean? 
---@field show-recipe-icons boolean? 
---@field show-pipelines boolean? 
---@field show-non-standard-map-info boolean? 

---@class MarketIngredient
---@field name string Prototype name of the required item.
---@field quality string? Normal quality will be used if not specified.
---@field count ItemCountType Count of the item. Cannot be 0.

---@alias MathExpression string
--- A string that represents a math expression. The expression parser recognizes four basic token types (with their regex): - Whitespace: `[ \n\r\t]*` - Number: `(0x[0-9a-f]+|([0-9]+\.?[0-9]*|\.[0-9]+)(e-...

---@class MineableProperties
---@field minable boolean Is this entity mineable at all?
---@field mining_time number Energy required to mine an entity.
---@field transfer_entity_health_to_products boolean 
---@field mining_particle string? Prototype name of the particle produced when mining this entity. Will only be present if this entity produces any particle during mining.
---@field products table<number, Product> Products obtained by mining this entity.
---@field fluid_amount number? The required fluid amount if any.
---@field required_fluid string? The prototype name of the required fluid if any.
---@field mining_trigger table<number, TriggerItem> The mining trigger if any.

---@class MiningDrillBlueprintControlBehavior
---@field circuit_read_resources boolean 
---@field circuit_resource_read_mode defines.control_behavior.mining_drill.resource_read_mode 
---@field circuit_enabled boolean? Defaults to `false`.
---@field circuit_condition CircuitCondition? 
---@field connect_to_logistic_network boolean? Defaults to `false`.
---@field logistic_condition CircuitCondition? 

---@class ModChangeData
---@field old_version string? Old version of the mod. `nil` if the mod wasn't previously present (i.e. it was just added).
---@field new_version string? New version of the mod. `nil` if the mod is no longer present (i.e. it was just removed).

---@class ModSetting
---@field value number|number|boolean|string|Color The value of the mod setting. The type depends on the kind of setting.

---@class ModSettingPrototypeFilter
---@field filter "type"|"mod"|"setting-type" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class ModifierType
--- Used by [TechnologyModifier](runtime:TechnologyModifier).

---@alias ModuleEffectValue float
--- The percentual increase of the attribute. A value of `0.6` means a 60% increase. Quality values are multiplied by [LuaQualityPrototype::next_probability](runtime:LuaQualityPrototype::next_probability)...

---@class ModuleEffects
---@field consumption ModuleEffectValue? 
---@field speed ModuleEffectValue? 
---@field productivity ModuleEffectValue? 
---@field pollution ModuleEffectValue? 
---@field quality ModuleEffectValue? 

---@class MouseButtonFlags
--- A set of flags. Active flags are in the dictionary as `true`, while inactive flags aren't present at all. To write to this, use an array[[string](runtime:string)] of the mouse buttons that should be p...

---@class NeighbourConnectable
---@field affected_by_direction boolean 
---@field neighbour_search_distance number 
---@field connections table<number, NeighbourConnectableConnectionDefinition> 

---@class NeighbourConnectableConnectionDefinition
---@field location MapLocation 
---@field category string 
---@field neighbour_category table<number, string> 

---@alias NoiseExpressionSourceString string
--- The string representation of a noise expression. More detailed information is found on the [prototype docs](prototype:NamedNoiseExpression).

---@class NthTickEventData
---@field tick number The tick during which the event happened.
---@field nth_tick number The nth tick this handler was registered to.

---@class Offer
--- A single offer on a market entity.
---@field price table<number, MarketIngredient> List of prices.
---@field offer TechnologyModifier The action that will take place when a player accepts the offer. Usually a `"give-item"` modifier.

---@class OldTileAndPosition
---@field old_tile LuaTilePrototype 
---@field position TilePosition 

---@class ParticleID
--- A particle prototype may be specified in one of two ways.

---@class PathFinderMapSettings
---@field fwd2bwd_ratio number The pathfinder performs a step of the backward search every `fwd2bwd_ratio`'th step. The minimum allowed value is `2`, which means symmetric search. The default value is `5`.
---@field goal_pressure_ratio number When looking at which node to check next, their heuristic value is multiplied by this ratio. The higher it is, the more the search is directed straight at the goal. Defaults to `2`.
---@field use_path_cache boolean Whether to cache paths at all. Defaults to `true`.
---@field max_steps_worked_per_tick number The maximum number of nodes that are expanded per tick. Defaults to `1 000`.
---@field max_work_done_per_tick number The maximum amount of work each pathfinding job is allowed to do per tick. Defaults to `8 000`.
---@field short_cache_size number Number of elements in the short cache. Defaults to `5`.
---@field long_cache_size number Number of elements in the long cache. Defaults to `25`.
---@field short_cache_min_cacheable_distance number The minimal distance to the goal in tiles required to be searched in the short path cache. Defaults to `10`.
---@field short_cache_min_algo_steps_to_cache number The minimal number of nodes required to be searched in the short path cache. Defaults to `50`.
---@field long_cache_min_cacheable_distance number The minimal distance to the goal in tiles required to be searched in the long path cache. Defaults to `30`.
---@field cache_max_connect_to_cache_steps_multiplier number When looking for a connection to a cached path, search at most for this number of steps times the original estimate. Defaults to `100`.
---@field cache_accept_path_start_distance_ratio number When looking for a path from cache, make sure it doesn't start too far from the requested start in relative terms. Defaults to `0.2`.
---@field cache_accept_path_end_distance_ratio number When looking for a path from cache, make sure it doesn't end too far from the requested end in relative terms. This is typically more lenient than the start ratio since the end target could be moving....
---@field negative_cache_accept_path_start_distance_ratio number Same principle as `cache_accept_path_start_distance_ratio`, but used for negative cache queries. Defaults to `0.3`.
---@field negative_cache_accept_path_end_distance_ratio number Same principle as `cache_accept_path_end_distance_ratio`, but used for negative cache queries. Defaults to `0.3`.
---@field cache_path_start_distance_rating_multiplier number When assigning a rating to the best path, this multiplier times start distances is considered. Defaults to `10`.
---@field cache_path_end_distance_rating_multiplier number When assigning a rating to the best path, this multiplier times end distances is considered. This value is typically higher than the start multiplier as this results in better end path quality. Defaul...
---@field stale_enemy_with_same_destination_collision_penalty number A penalty that is applied for another unit that is on the way to the goal. This is mainly relevant for situations where a group of units has arrived at the target they are supposed to attack, making u...
---@field ignore_moving_enemy_collision_distance number The distance in tiles after which other moving units are not considered for pathfinding. Defaults to `5`.
---@field enemy_with_different_destination_collision_penalty number A penalty that is applied for another unit that is too close and either not moving or has a different goal. Defaults to `30`.
---@field general_entity_collision_penalty number The general collision penalty with other units. Defaults to `10`.
---@field general_entity_subsequent_collision_penalty number The collision penalty for positions that require the destruction of an entity to get to. Defaults to `3`.
---@field extended_collision_penalty number The collision penalty for collisions in the extended bounding box but outside the entity's actual bounding box. Defaults to `3`.
---@field max_clients_to_accept_any_new_request number The amount of path finder requests accepted per tick regardless of the requested path's length. Defaults to `10`.
---@field max_clients_to_accept_short_new_request number When the `max_clients_to_accept_any_new_request` amount is exhausted, only path finder requests with a short estimate will be accepted until this amount (per tick) is reached. Defaults to `100`.
---@field direct_distance_to_consider_short_request number The maximum direct distance in tiles before a request is no longer considered short. Defaults to `100`.
---@field short_request_max_steps number The maximum amount of nodes a short request will traverse before being rescheduled as a long request. Defaults to `1000`.
---@field short_request_ratio number The amount of steps that are allocated to short requests each tick, as a percentage of all available steps. Defaults to `0.5`, or 50%.
---@field min_steps_to_check_path_find_termination number The minimum amount of steps that are guaranteed to be performed for every request. Defaults to `2000`.
---@field start_to_goal_cost_multiplier_to_terminate_path_find number If the actual amount of steps is higher than the initial estimate by this factor, pathfinding is terminated. Defaults to `2000.0`.
---@field overload_levels table<number, number> The thresholds of waiting clients after each of which the per-tick work limit will be increased by the corresponding value in `overload_multipliers`. This is to avoid clients having to wait too long. ...
---@field overload_multipliers table<number, number> The multipliers to the amount of per-tick work applied after the corresponding thresholds in `overload_levels` have been reached. Must have the same number of elements as `overload_multipliers`. Defau...
---@field negative_path_cache_delay_interval number The delay in ticks between decrementing the score of all paths in the negative cache by one. Defaults to `20`.

---@class PathfinderFlags
---@field allow_destroy_friendly_entities boolean? Allows pathing through friendly entities. Defaults to `false`.
---@field allow_paths_through_own_entities boolean? Allows the pathfinder to path through entities of the same force. Defaults to `false`.
---@field cache boolean? Enables path caching. This can be more efficient, but might fail to respond to changes in the environment. Defaults to `true`.
---@field prefer_straight_paths boolean? Makes the pathfinder try to path in straight lines. Defaults to `false`.
---@field low_priority boolean? Sets lower priority on the path request, meaning it might take longer to find a path at the expense of speeding up others. Defaults to `false`.
---@field no_break boolean? Makes the pathfinder not break in the middle of processing this pathfind, no matter how much work is needed. Defaults to `false`.

---@class PathfinderWaypoint
---@field position MapPosition The position of the waypoint on its surface.
---@field needs_destroy_to_reach boolean `true` if the path from the previous waypoint to this one goes through an entity that must be destroyed.

---@class PerceivedPerformance
---@field minimum number 
---@field maximum number 
---@field performance_to_activity_rate number 

---@class PipeConnection
--- A single pipe connection for a given fluidbox.
---@field flow_direction FluidFlowDirection 
---@field connection_type PipeConnectionType 
---@field position MapPosition The absolute position of this connection within the entity.
---@field target_position MapPosition The absolute position of the connection's intended target.
---@field target LuaFluidBox? The connected fluidbox, if any.
---@field target_fluidbox_index number? The index of the target fluidbox, if any.
---@field target_pipe_connection_index number? The index of the target fluidbox pipe connection, if any.

---@class PipeConnectionDefinition
---@field connection_type PipeConnectionType 
---@field positions table<number, MapPosition> The 4 cardinal direction connection points for this pipe.
---@field max_underground_distance number? The maximum tile distance this underground connection can connect.
---@field flow_direction FluidFlowDirection 
---@field direction defines.direction 
---@field connection_category table<number, string> 
---@field linked_connection_id number? Only supplied if `connection_type` is `"linked"`.

---@class PipeConnectionType

---@class PipetteID

---@class PlaceAsTileResult
---@field result LuaTilePrototype The tile prototype.
---@field condition_size number 
---@field condition CollisionMask 
---@field invert boolean 
---@field tile_condition table<number, LuaTilePrototype> 

---@class PlatformSchedule
---@field current number Index of the currently active record
---@field records table<number, ScheduleRecord> 

---@class PlaySoundSpecification
---@field path SoundPath The sound to play.
---@field position MapPosition? Where the sound should be played. If not given, it's played globally on the player's controller's surface.
---@field volume_modifier number? The volume of the sound to play. Must be between 0 and 1 inclusive.
---@field override_sound_type SoundType? The volume mixer to play the sound through. Defaults to the default mixer for the given sound type.

---@class PlayerIdentification
--- A player may be specified in one of three ways.

---@class PollutionMapSettings
--- These values are for the time frame of one second (60 ticks).
---@field enabled boolean Whether pollution is enabled at all.
---@field diffusion_ratio number The amount that is diffused to a neighboring chunk (possibly repeated for other directions as well). Defaults to `0.02`.
---@field min_to_diffuse number The amount of PUs that need to be in a chunk for it to start diffusing. Defaults to `15`.
---@field ageing number The amount of pollution eaten by a chunk's tiles as a percentage of 1. Also known as absorption modifier. Defaults to `1`.
---@field expected_max_per_chunk number Any amount of pollution larger than this value is visualized as this value instead. Defaults to `150`.
---@field min_to_show_per_chunk number Any amount of pollution smaller than this value (but bigger than zero) is visualized as this value instead. Defaults to `50`.
---@field min_pollution_to_damage_trees number Defaults to `60`.
---@field pollution_with_max_forest_damage number Defaults to `150`.
---@field pollution_per_tree_damage number Defaults to `50`.
---@field pollution_restored_per_tree_damage number Defaults to `10`.
---@field max_pollution_to_restore_trees number Defaults to `20`.
---@field enemy_attack_pollution_consumption_modifier number Defaults to `1`.

---@class PostSegmentDiedData
--- Information about an individual segment in a segmented unit when the unit died.
---@field position MapPosition? The segment's position when the unit died, if it had one.
---@field orientation RealOrientation? The segment's orientation when the unit died, if it had one.

---@class PowerSwitchBlueprintControlBehavior
---@field circuit_enabled boolean? Defaults to `false`.
---@field circuit_condition CircuitCondition? 
---@field connect_to_logistic_network boolean? Defaults to `false`.
---@field logistic_condition CircuitCondition? 

---@class PrintSettings
---@field color Color? Color of the message to print. Defaults to white.
---@field sound defines.print_sound? If a sound should be emitted for this message. Defaults to `defines.print_sound.use_player_settings`.
---@field skip defines.print_skip? Condition when to skip adding message. Defaults to `defines.print_skip.if_redundant`.
---@field sound_path SoundPath? The sound to play. If not given, [UtilitySounds::console_message](prototype:UtilitySounds::console_message) will be used instead.
---@field volume_modifier number? The volume of the sound to play. Must be between 0 and 1 inclusive. Defaults to 1.
---@field game_state boolean? If set to false, message will not be part of game state and will disappear from output console after save-load. Defaults to `true`.

---@class Product
--- Returns one of the subtypes, depending on the value of `type`.

---@class ProductionType
--- Specifies how the entity will utilize this fluidbox. `input-output` should only be used for boilers in fluid heating mode.

---@class ProgrammableSpeakerAlertParameters
---@field show_alert boolean 
---@field show_on_map boolean 
---@field icon_signal_id SignalID 
---@field alert_message string 

---@class ProgrammableSpeakerBlueprintControlBehavior
---@field circuit_condition CircuitCondition 
---@field circuit_parameters ProgrammableSpeakerCircuitParameters 

---@class ProgrammableSpeakerCircuitParameters
---@field signal_value_is_pitch boolean 
---@field stop_playing_sounds boolean 
---@field instrument_id number 
---@field note_id number 

---@class ProgrammableSpeakerInstrument
---@field name string 
---@field notes table<number, string> 

---@class ProgrammableSpeakerParameters
---@field playback_volume number 
---@field playback_mode ProgrammableSpeakerPlaybackMode 
---@field allow_polyphony boolean 
---@field volume_controlled_by_signal boolean 
---@field volume_signal_id SignalID 

---@class ProgrammableSpeakerPlaybackMode
--- Specifies from where the programmable speaker's sound will be heard.

---@class PropertyExpressionNames
--- All other MapGenSettings feed into named noise expressions, and therefore placement can be overridden by including the name of a property in this dictionary. The probability and richness functions for...

---@class PrototypeFilter
--- Types `"signal"` and `"item-group"` do not support filters. Filters are always used as an array of filters of a specific type. Every filter can only be used with its corresponding event, and different...

---@class PrototypeFilterMode

---@class PrototypeHistory
---@field created string The mod that created this prototype.
---@field changed table<number, string> The mods that changed this prototype in the order they changed it.

---@class PrototypeWithQuality
---@field name string Name of a prototype.
---@field quality string? Name of a quality prototype. Always defined when reading, defaults to "normal" when writing.

---@class ProxyContainerBlueprintControlBehavior
---@field read_contents boolean? Defaults to `true`.

---@class PumpBlueprintControlBehavior
---@field set_filter boolean? Defaults to `false`.
---@field circuit_enabled boolean? Defaults to `false`.
---@field circuit_condition CircuitCondition? 
---@field connect_to_logistic_network boolean? Defaults to `false`.
---@field logistic_condition CircuitCondition? 

---@class QualityCondition
--- An item filter may be specified in two ways, either as a string which is a quality prototype name or as a table.

---@class QualityID
--- A quality prototype may be specified in one of two ways.

---@class RadiusVisualisationSpecification
---@field distance number 
---@field offset Vector 
---@field draw_in_cursor boolean 
---@field draw_on_selection boolean 

---@class RailEndGoal
---@field rail LuaEntity Rail target.
---@field direction defines.rail_direction 
---@field priority number? Goal priority. If not provided, defaults to 50.

---@class RailEndStart
---@field rail LuaEntity 
---@field direction defines.rail_direction 
---@field allow_path_within_segment boolean? Defaults to `true`. Providing false will cause the pathfinder to reject a path that starts here and ends in the same segment as the path would be too short to provide correct alignment with a goal.
---@field is_front boolean? Defaults to `false`.
---@field priority number? Start priority. Defaults to `50`.

---@class RailExtensionData
---@field name string Name of the entity prototype to be built
---@field position MapPosition Position of the entity to be built
---@field direction defines.direction Direction of the entity to be built
---@field goal RailLocation Goal where this rail extension will go to

---@class RailLocation
---@field position MapPosition 
---@field direction defines.direction 
---@field rail_layer defines.rail_layer 

---@class RailSignalBaseBlueprintControlBehavior
---@field circuit_close_signal boolean 
---@field circuit_read_signal boolean 
---@field red_output_signal SignalID? 
---@field orange_output_signal SignalID? 
---@field green_output_signal SignalID? 
---@field blue_output_signal SignalID? 
---@field circuit_condition CircuitCondition 

---@class RangeMode

---@class ReactorBlueprintControlBehavior
---@field read_burner_fuel boolean? Defaults to `false`.
---@field read_temperature boolean? Defaults to `false`.
---@field temperature_signal SignalID 

---@alias RealOrientation float
--- The smooth orientation. It is a `float` in the range `[0, 1)` that covers a full circle, starting at the top and going clockwise. This means a value of `0` indicates "north", a value of `0.5` indicate...

---@class RecipeCategoryID
--- A recipe category may be specified in one of two ways.

---@class RecipeID
--- A recipe may be specified in one of three ways.

---@class RecipeIDAndQualityIDPair
--- A recipe prototype with optional quality specification.
---@field name RecipeID Recipe prototype.
---@field quality QualityID Quality prototype.

---@class RecipePrototypeFilter
---@field filter "enabled"|"hidden"|"hidden-from-flow-stats"|"hidden-from-player-crafting"|"allow-as-intermediate"|"allow-intermediates"|"allow-decomposition"|"always-show-made-in"|"always-show-products"|"show-amount-in-title"|"has-ingredients"|"has-products"|"has-ingredient-item"|"has-ingredient-fluid"|"has-product-item"|"has-product-fluid"|"subgroup"|"category"|"energy"|"emissions-multiplier"|"request-paste-multiplier"|"overload-multiplier" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class RegistrationTarget
--- Represents an object that can be [registered](runtime:LuaBootstrap::register_on_object_destroyed) for the [on_object_destroyed](runtime:on_object_destroyed) event. Each target has an associated [defin...

---@class RenderLayer
--- A number between 0 and 255 inclusive, represented by one of the following named strings or the string version of the number. For example `"10"` and `"decals"` are both valid. Higher values are rendere...

---@class ResearchIngredient
---@field name string Prototype name of the required item.
---@field amount number Amount of items required to research one unit of technology.

---@class ResearchTrigger
---@field type "craft-item"|"mine-entity"|"craft-fluid"|"send-item-to-orbit"|"capture-spawner"|"build-entity"|"create-space-platform"|"scripted" 

---@class Resistance
---@field decrease number Absolute damage decrease.
---@field percent number Percentual damage decrease.

---@class RidingState
---@field acceleration defines.riding.acceleration 
---@field direction defines.riding.direction 

---@class RoboportBlueprintControlBehavior
---@field read_items_mode boolean? 
---@field read_robot_stats boolean? 
---@field available_logistic_output_signal SignalID? 
---@field total_logistic_output_signal SignalID? 
---@field available_construction_output_signal SignalID? 
---@field total_construction_output_signal SignalID? 
---@field roboport_count_output_signal SignalID? 

---@class RocketSiloBlueprintControlBehavior
---@field read_items_mode defines.control_behavior.rocket_silo.read_mode? Defaults to `logistic_inventory`.

---@class RollingStockDrawData
---@field position MapPosition 
---@field orientation RealOrientation 
---@field slope number 
---@field height number 

---@class ScheduleInterrupt
---@field name string? Defaults to an empty string.
---@field conditions table<number, WaitCondition> 
---@field targets table<number, ScheduleRecord> 
---@field inside_interrupt boolean? Defaults to `false`.

---@class ScheduleRecord
---@field station string? Name of the station.
---@field rail LuaEntity? 
---@field rail_direction defines.rail_direction? When a train is allowed to reach rail target from any direction it will be `nil`. If rail has to be reached from specific direction, this value allows to choose the direction. This value corresponds t...
---@field wait_conditions table<number, WaitCondition> 
---@field temporary boolean? 
---@field created_by_interrupt boolean? 
---@field allows_unloading boolean? 

---@class ScheduleRecordPosition
---@field schedule_index number? The schedule index
---@field interrupt_index number? The interrupt index

---@class ScriptArea
--- An area defined using the map editor.
---@field area BoundingBox 
---@field name string 
---@field color Color 
---@field id number 

---@class ScriptPosition
--- A position defined using the map editor.
---@field position MapPosition 
---@field name string 
---@field color Color 
---@field id number 

---@class ScriptRenderMode

---@class ScriptRenderTarget
--- When writing it is possible to give LuaEntity or MapPosition directly. However, reading always returns the full ScriptRenderTargetTable.

---@class ScriptRenderTargetTable
---@field entity LuaEntity? 
---@field offset Vector? Only used if `entity` was given.
---@field position MapPosition? Only used, and mandatory if `entity` is not given.

---@class ScrollPolicy
--- Scroll policy of a [scroll pane](runtime:LuaGuiElement).

---@class SegmentEngineSpecification
--- A runtime representation of [SegmentEngineSpecification](prototype:SegmentEngineSpecification).
---@field segments table<number, SegmentSpecification> All segments (except for the head segment) that compose the body of the segmented unit.
---@field max_body_nodes number The maximum number of body nodes that a segmented unit instance can have.

---@class SegmentSpecification
--- A runtime representation of [SegmentSpecification](prototype:SegmentSpecification).
---@field segment LuaEntityPrototype The [SegmentPrototype](prototype:SegmentPrototype) at this position in the unit.
---@field distance_from_head number The distance (in tiles) along the unit's body between this segment's center and the head [SegmentedUnitPrototype](prototype:SegmentedUnitPrototype)'s center. This value is automatically pre-calculated...

---@class SegmentedUnitAIState
--- A structure describing the state of a [LuaSegmentedUnit](runtime:LuaSegmentedUnit)'s AI.
---@field type defines.segmented_unit_ai_state Type of the AI state.

---@class SelectedPrototypeData
---@field base_type IDType The base type of the prototype. E.g. `"entity"`.
---@field derived_type string The `type` of the prototype. E.g. `"tree"`.
---@field name string The `name` of the prototype. E.g. `"tree-05"`.
---@field quality string? The `name` of the quality prototype if any. E.g. `"normal"`.

---@class SelectionModeFlags
--- A set of flags on a selection tool that define how entities and tiles are selected. Active flags are in the dictionary as `true`, while inactive flags aren't present at all.

---@class SelectorCombinatorParameterOperation

---@class SelectorCombinatorParameters
---@field operation SelectorCombinatorParameterOperation? Defaults to `"select"`.

---@class Signal
--- An actual signal transmitted by the network.
---@field signal SignalID ID of the signal.
---@field count number Value of the signal.

---@class SignalFilter
--- A signal filter may be specified in two ways, either as a string which is a virtual signal name or item prototype name or as a table. When the LogisticFilter that this is used in has a non-zero `min` ...

---@class SignalID
---@field type SignalIDType? The type of the signal. If the type is `"item"`, this will be `nil` when reading.
---@field name string? Name of the prototype.
---@field quality QualityID? The prototype name of the signal's quality. Defaults to `normal`.

---@class SignalIDBase
---@field type SignalIDType? The type of the signal. If the type is `"item"`, this will be `nil` when reading.
---@field name string? Name of the prototype.

---@class SignalIDType

---@class SimulationWidgetType

---@class SlotFilter
---@field index number Position of the corresponding filter slot.
---@field name string Name of the prototype to filter for.

---@class SmokeSource
---@field name string 
---@field frequency number 
---@field offset number 
---@field position Vector? 
---@field north_position Vector? 
---@field north_east_position Vector? 
---@field east_position Vector? 
---@field south_east_position Vector? 
---@field south_position Vector? 
---@field south_west_position Vector? 
---@field west_position Vector? 
---@field north_west_position Vector? 
---@field deviation MapPosition? 
---@field starting_frame number 
---@field starting_frame_deviation number 
---@field height number 
---@field height_deviation number 
---@field starting_vertical_speed number 
---@field starting_vertical_speed_deviation number 
---@field vertical_speed_slowdown number 

---@alias SoundPath string
--- It can be either the name of a [SoundPrototype](prototype:SoundPrototype) defined in the data stage, or a path in the form `"type/name"`. The latter option can be sorted into four categories. The vali...

---@class SoundType
--- Defines which slider in the game's sound settings affects the volume of this sound. Furthermore, some sound types are mixed differently than others, e.g. zoom level effects are applied.

---@class SpaceConnectionAsteroidSpawnDefinition
---@field type string `asteroid-chunk` or `entity`
---@field asteroid string The asteroid chunk or entity name.
---@field spawn_points table<number, SpaceConnectionAsteroidSpawnPoint> 

---@class SpaceConnectionAsteroidSpawnPoint
---@field probability number 
---@field speed number 
---@field distance number 

---@class SpaceConnectionID
--- A space connection prototype may be specified in one of two ways.

---@class SpaceLocationAsteroidSpawnDefinition
---@field type string `asteroid-chunk` or `entity`
---@field asteroid string The asteroid chunk or entity name.
---@field probability number 
---@field speed number 
---@field angle_when_stopped number 

---@class SpaceLocationID
--- A space location prototype may be specified in one of two ways.

---@class SpaceLocationPrototypeFilter
---@field filter "fly-condition"|"type"|"solar-power-in-space" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class SpacePlatformHubBlueprintControlBehavior
---@field read_contents boolean? Defaults to `true`.
---@field send_to_platform boolean? Defaults to `true`.
---@field read_moving_from boolean? Defaults to `false`.
---@field read_moving_to boolean? Defaults to `false`.
---@field read_speed boolean? Defaults to `false`.
---@field speed_signal SignalID? 
---@field read_damage_taken boolean? Defaults to `false`.
---@field damage_taken_signal SignalID? 

---@class SpacePlatformTileDefinition
---@field tile LuaTilePrototype 
---@field position TilePosition 

---@class SpawnPointDefinition
---@field evolution_factor number Evolution factor for which this weight applies.
---@field weight number Probability of spawning this unit at this evolution factor.

---@class SpiderEngineSpecification
---@field legs table<number, SpiderLegSpecification> 
---@field walking_group_overlap number 

---@class SpiderLegSpecification
---@field leg string Name of the spider leg prototype.
---@field mount_position Vector 
---@field ground_position Vector 
---@field leg_hit_the_ground_trigger table<number, TriggerEffectItem> 
---@field leg_hit_the_ground_when_attacking_trigger table<number, TriggerEffectItem> 
---@field walking_group number 

---@class SplitterBlueprintControlBehavior
---@field set_input_side boolean? Defaults to `false`.
---@field input_left_condition CircuitCondition? 
---@field input_right_condition CircuitCondition? 
---@field set_output_side boolean? Defaults to `false`.
---@field output_left_condition CircuitCondition? 
---@field output_right_condition CircuitCondition? 
---@field set_filter boolean? Defaults to `false`.

---@class SplitterPriority

---@class SpoilPriority

---@class SpoilToTriggerResult
---@field trigger table<number, TriggerItem> The trigger items that are run.
---@field items_per_trigger number The trigger runs (count-in-stack / items_per_trigger) times; rounded up.

---@alias SpritePath string
--- It can be either the name of a [SpritePrototype](prototype:SpritePrototype) defined in the data stage, or a path in form "type/name" or "type.name". The validity of a SpritePath can be verified at run...

---@class SteeringMapSetting
---@field radius number Does not include the radius of the unit.
---@field separation_factor number 
---@field separation_force number 
---@field force_unit_fuzzy_goto_behavior boolean Used to make steering look better for aesthetic purposes.

---@class SteeringMapSettings
---@field default SteeringMapSetting 
---@field moving SteeringMapSetting 

---@class StorageTankBlueprintControlBehavior
---@field read_contents boolean? Defaults to `true`.

---@class SurfaceCondition
---@field property string 
---@field min number 
---@field max number 

---@class SurfaceIdentification
--- A surface may be specified in one of three ways.

---@class SurfacePropertyID
--- Surface property prototype may be specified in one of two ways.

---@class SwitchState
--- State of a GUI [switch](runtime:LuaGuiElement::switch_state).

---@class TabAndContent
---@field tab LuaGuiElement 
---@field content LuaGuiElement 

---@class Tags
--- A dictionary of string to the four basic Lua types: `string`, `boolean`, `number`, `table`. Note that the API returns tags as a simple table, meaning any modifications to it will not propagate back to...

---@class TargetType
--- Target type of an [AmmoType](runtime:AmmoType).

---@class TechnologyID
--- An technology prototype may be specified in one of three ways.

---@class TechnologyModifier
--- The effect that is applied when a technology is researched.
---@field type ModifierType Modifier type. Specifies which of the other fields will be available.

---@class TechnologyPrototypeFilter
---@field filter "enabled"|"hidden"|"upgrade"|"visible-when-disabled"|"has-effects"|"has-prerequisites"|"research-unit-ingredient"|"unlocks-recipe"|"level"|"max-level"|"time" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class TerritorySettings
---@field units table<number, string> 
---@field territory_index_expression string 
---@field territory_variation_expression string 
---@field minimum_territory_size number 

---@class TextAlign
--- The text is aligned so that the target position is at the given side of the text. For example, `"right"` aligned text means the right side of the text is at the target position. Or in other words, the...

---@class ThrusterPerformancePoint
---@field fluid_volume number 
---@field fluid_usage number 
---@field effectivity number 

---@class Tile
---@field position TilePosition The position of the tile.
---@field name string The prototype name of the tile.

---@class TileBuildabilityRule
--- A runtime representation of [TileBuildabilityRule](prototype:TileBuildabilityRule).
---@field area BoundingBox The area that this rule applies to.
---@field colliding_tiles CollisionMask The tiles that this rule collides with.
---@field required_tiles CollisionMask The tiles that this rule requires to be present.
---@field remove_on_collision boolean If the entity should be removed upon collision.

---@class TileID
--- A tile may be specified in one of three ways.

---@class TilePosition
--- Coordinates of a tile on a [LuaSurface](runtime:LuaSurface) where each integer `x`/`y` represents a different tile. This uses the same format as [MapPosition](runtime:MapPosition), except it rounds an...

---@class TilePrototypeFilter
---@field filter "minable"|"autoplace"|"blueprintable"|"item-to-place"|"collision-mask"|"walking-speed-modifier"|"vehicle-friction-modifier"|"decorative-removal-probability"|"absorptions-per-second" The condition to filter on.
---@field mode ("or"|"and")? How to combine this with the previous filter. Defaults to `"or"`. When evaluating the filters, `"and"` has higher precedence than `"or"`.
---@field invert boolean? Inverts the condition. Default is `false`.

---@class TileSearchFilters
---@field area BoundingBox? 
---@field position MapPosition? Ignored if not given with radius.
---@field radius number? If given with position, will return all tiles within the radius of the position.
---@field name (TileID|table<number, TileID>)? An empty array means nothing matches the name filter.
---@field limit number? 
---@field has_hidden_tile boolean? 
---@field has_double_hidden_tile boolean? Can be further filtered by supplying a `force` filter.
---@field has_tile_ghost boolean? Can be further filtered by supplying a `force` filter.
---@field to_be_deconstructed boolean? Can be further filtered by supplying a `force` filter.
---@field collision_mask (CollisionLayerID|table<number, CollisionLayerID>|table<CollisionLayerID, true>)? 
---@field force ForceSet? 
---@field invert boolean? If the filters should be inverted.

---@class TrainFilter
---@field train_id number? Train ID filter
---@field surface SurfaceIdentification? Surface the train must be on in order to pass
---@field force ForceID? Train must contain at least one rolling stock of this force to pass
---@field stock (EntityID|table<number, EntityID>)? Train must contain a rolling stock of any of provided prototype to pass
---@field min_stocks number? Train must have at least that many stocks to pass
---@field max_stocks number? Train must have at most that many stocks to pass
---@field is_moving boolean? Checks if train is moving (has speed != 0) or not moving.
---@field has_passenger boolean? Checks if train has a passenger.
---@field is_manual boolean? Checks if train is in manual controller.
---@field group string? Train must belong to a group of a given name.

---@class TrainPathAllGoalsResult
---@field amount_accessible number Amount of goals that are accessible.
---@field accessible table<number, boolean> Array of the same length as requested goals: each field will tell if related goal is accessible for the train.
---@field penalties table<number, number> Array of the same length as requested goals. Only present if request type was `"all-goals-penalties"`.
---@field steps_count number Amount of steps pathfinder performed. This is a measure of how expensive this search was.

---@class TrainPathFinderGoal

---@class TrainPathFinderOneGoalResult
---@field found_path boolean True if found path.
---@field goal_index number? If path was found, provides index of the specific goal to which the path goes to.
---@field start_index number? If path was found, provides index of the specific start from which the path to target goes from
---@field penalty number? Penalty of the path to goal if path was found.
---@field is_front boolean? If path was found, tells if the path was reached from the train's front end or from [RailEndStart](runtime:RailEndStart) with [RailEndStart::is_front](runtime:RailEndStart::is_front) set.
---@field total_length number? If path was found and search was of type `"path"`, provides total length of all rails of the path.
---@field path table<number, LuaEntity> Only if search was of type `"path"`, `return_path` was set to true and path was found. Contains all rails in order that are part of the found path.
---@field steps_count number Amount of steps pathfinder performed. This is a measure of how expensive this search was.

---@class TrainPathRequestType
--- A [string](runtime:string) specifying the type of request for [LuaTrainManager::request_train_path](runtime:LuaTrainManager::request_train_path).

---@class TrainSchedule
---@field current number Index of the currently active record
---@field records table<number, ScheduleRecord> 

---@class TrainStopBlueprintControlBehavior
---@field send_to_train boolean? Defaults to `true`.
---@field read_from_train boolean? Defaults to `false`.
---@field read_stopped_train boolean? Defaults to `false`.
---@field train_stopped_signal SignalID 
---@field set_trains_limit boolean? Defaults to `false`.
---@field trains_limit_signal SignalID? 
---@field read_trains_count boolean? Defaults to `false`.
---@field trains_count_signal SignalID? 
---@field set_priority boolean? Defaults to `false`.
---@field priority_signal SignalID? 
---@field circuit_enabled boolean? Defaults to `false`.
---@field circuit_condition CircuitCondition? 
---@field connect_to_logistic_network boolean? Defaults to `false`.
---@field logistic_condition CircuitCondition? 

---@class TrainStopFilter
---@field surface SurfaceIdentification? Surface the train stop must be on in order to pass
---@field force ForceID? ForceID the train stop must have to pass
---@field is_full boolean? Checks if train stop is full (trains count >= trains limit or disabled) or not full.
---@field is_connected_to_rail boolean? Checks if train stop has a rail next to it.
---@field type (EntityID|table<number, EntityID>)? If given, only train stops of this type will pass
---@field station_name (string|table<number, string>)? Train stop must belong to given station name to pass
---@field limit_set_by_control_behavior boolean? If train stop has limit set by control behavior
---@field is_disabled boolean? If train stop is disabled by a control behavior

---@class TrainStopGoal
---@field train_stop LuaEntity Train stop target. Must be connected to rail ([LuaEntity::connected_rail](runtime:LuaEntity::connected_rail) returns valid LuaEntity).
---@field priority number? Goal priority. If not provided, defaults to [LuaEntity::train_stop_priority](runtime:LuaEntity::train_stop_priority) of provided train_stop.

---@class TransportBeltBlueprintControlBehavior
---@field circuit_read_hand_contents boolean 
---@field circuit_contents_read_mode defines.control_behavior.transport_belt.content_read_mode 
---@field circuit_enabled boolean? Defaults to `false`.
---@field circuit_condition CircuitCondition? 
---@field connect_to_logistic_network boolean? Defaults to `false`.
---@field logistic_condition CircuitCondition? 

---@class TriggerDelivery
---@field type "instant"|"projectile"|"beam"|"stream"|"artillery"|"chain"|"delayed" 
---@field source_effects table<number, TriggerEffectItem> 
---@field target_effects table<number, TriggerEffectItem> 

---@class TriggerEffectItem
---@field type TriggerEffectItemType 
---@field repeat_count number 
---@field repeat_count_deviation number 
---@field probability number 
---@field affects_target boolean 
---@field show_in_tooltip boolean 
---@field damage_type_filters DamageTypeFilters? 

---@class TriggerEffectItemType
--- Used by [TriggerEffectItem](runtime:TriggerEffectItem).

---@class TriggerEffectWithCooldown
---@field distance_cooldown number The travel distance between triggers that the triggerer must travel between effects.
---@field initial_distance_cooldown number The travel distance between triggers that the triggerer must travel between effects.
---@field time_cooldown MapTick The number of ticks that elapse between triggers.
---@field initial_time_cooldown MapTick The initial amount of time to wait before triggering the effect for the first time.
---@field effect table<number, TriggerEffectItem> 

---@class TriggerItem
---@field type "direct"|"area"|"line"|"cluster" 
---@field action_delivery table<number, TriggerDelivery> 
---@field entity_flags EntityPrototypeFlags? The trigger will only affect entities that contain any of these flags.
---@field ignore_collision_condition boolean 
---@field collision_mask CollisionMask The trigger will only affect entities that would collide with given collision mask.
---@field trigger_target_mask TriggerTargetMask 
---@field force ForceCondition If `"enemy"`, the trigger will only affect entities whose force is different from the attacker's and for which there is no cease-fire set. `"ally"` is the opposite of `"enemy"`.
---@field repeat_count number 
---@field probability number 

---@class TriggerModifierData
---@field damage_modifier number? 
---@field damage_addition number? 
---@field radius_modifier number? 

---@class TriggerTargetMask
--- A set of trigger target masks.

---@class TrivialSmokeID
--- A trivial smoke prototype may be specified in one of two ways.

---@class TurretBlueprintControlBehavior
---@field set_priority_list boolean? Defaults to `false`.
---@field set_ignore_unlisted_targets boolean? Defaults to `false`.
---@field read_ammo boolean? Defaults to `false`.
---@field ignore_unlisted_targets_condition CircuitCondition? 
---@field circuit_enabled boolean? Defaults to `false`.
---@field circuit_condition CircuitCondition? 
---@field connect_to_logistic_network boolean? Defaults to `false`.
---@field logistic_condition CircuitCondition? 

---@class UndoRedoAction
---@field type "built-entity"|"built-tile"|"copy-entity-settings"|"removed-entity"|"removed-tile"|"upgraded-entity"|"upgraded-modules"|"wire-added"|"wire-removed"|"rotated-entity" The type of action that was undone or redone.
---@field tags Tags? The tags attached to the undo action, if any.

---@class UnitGroupMapSettings
---@field min_group_gathering_time number The minimum amount of time in ticks a group will spend gathering before setting off. The actual time is a random time between the minimum and maximum times. Defaults to `3 600` ticks.
---@field max_group_gathering_time number The maximum amount of time in ticks a group will spend gathering before setting off. The actual time is a random time between the minimum and maximum times. Defaults to `10*3 600=36 000` ticks.
---@field max_wait_time_for_late_members number After gathering has finished, the group is allowed to wait this long in ticks for delayed members. New members are not accepted anymore however. Defaults to `2*3 600=7 200` ticks.
---@field min_group_radius number The minimum group radius in tiles. The actual radius is adjusted based on the number of members. Defaults to `5.0`.
---@field max_group_radius number The maximum group radius in tiles. The actual radius is adjusted based on the number of members. Defaults to `30.0`.
---@field max_member_speedup_when_behind number The maximum speed a percentage of its regular speed that a group member can speed up to when catching up with the group. Defaults to `1.4`, or 140%.
---@field max_member_slowdown_when_ahead number The minimum speed a percentage of its regular speed that a group member can slow down to when ahead of the group. Defaults to `0.6`, or 60%.
---@field max_group_slowdown_factor number The minimum speed as a percentage of its maximum speed that a group will slow down to so members that fell behind can catch up. Defaults to `0.3`, or 30%.
---@field max_group_member_fallback_factor number When a member of a group falls back more than this factor times the group radius, the group will slow down to its `max_group_slowdown_factor` speed to let them catch up. Defaults to `3`.
---@field member_disown_distance number When a member of a group falls back more than this factor times the group radius, it will be dropped from the group. Defaults to `10`.
---@field tick_tolerance_when_member_arrives number 
---@field max_gathering_unit_groups number The maximum number of automatically created unit groups gathering for attack at any time. Defaults to `30`.
---@field max_unit_group_size number The maximum number of members for an attack unit group. This only affects automatically created unit groups, manual groups created through the API are unaffected. Defaults to `200`.

---@class UnitSpawnDefinition
---@field unit string Prototype name of the unit that would be spawned.
---@field spawn_points table<number, SpawnPointDefinition> The points at which to spawn the unit.

---@class UpgradeMapperDestination
---@field type "item"|"entity" 
---@field name string? Name of the item or entity.
---@field quality string? Name of the quality prototype.
---@field module_limit number? When upgrading modules, this defines the maximum number of this module to be installed in the destination entity. `0` or `nil` means no limit.
---@field module_slots table<number, BlueprintItemIDAndQualityIDPair> When upgrading entities, this defines explicit modules to be installed in the destination entity. Lists empty slots as `{}`.

---@class UpgradeMapperSource
---@field type "item"|"entity" 
---@field name string? Name of the item or entity.
---@field quality string? Name of the quality prototype.
---@field comparator ComparatorString? The quality comparison type.
---@field module_filter EntityIDFilter? When upgrading modules, this defines the specific entities to apply the upgrade to. `nil` applies it to all entities.

---@class ValveMode
--- Defines the mode of operation for a [ValvePrototype](prototype:ValvePrototype).

---@class Vector
--- A vector is a two-element array or dictionary containing the `x` and `y` components. The game will always provide the array format. Positive x goes east, positive y goes south.

---@class Vector3D
--- Reading this always returns the table with the named keys. If this is specified as a three-element array then the array items are x, y and z, in that order.

---@class VehicleAutomaticTargetingParameters
---@field auto_target_without_gunner boolean 
---@field auto_target_with_gunner boolean 

---@class VerticalTextAlign
--- The text is aligned so that the target position is at the given side of the text. For example, `"top"` aligned text means the top of the text is at the target position. Or in other words, the target i...

---@class VirtualSignalID
--- A virtual signal prototype may be specified in one of two ways.

---@class WaitCondition
---@field type WaitConditionType 
---@field compare_type ("and"|"or")? Specifies how this condition is to be compared with the preceding conditions in the corresponding `wait_conditions` array. Always present when reading, defaults to `"and"` when writing.
---@field ticks number? Number of ticks to wait when `type` is `"time"`, or number of ticks of inactivity when `type` is `"inactivity"`.
---@field condition (CircuitCondition|BlueprintItemIDAndQualityIDPair)? This is a CircuitCondition and only present when `type` is `"item_count"`, `"circuit"`, `"fluid_count"`, `"fuel_item_count_all"`, or `"fuel_item_count_any"`, and a circuit condition is configured. Thi...
---@field planet string? Name of the space location. Only present when `type` is "`any_planet_import_zero`" and a planet is configured.
---@field station string? Name of the station. Only present when `type` is "`specific_destination_full`", "`specific_destination_not_full`", "`at_station`", or "`not_at_station`", and a station is configured.
---@field damage number? Amount of damage to take when `type` is `"damage_taken"`.

---@class WaitConditionType
--- Type of a [WaitCondition](runtime:WaitCondition).

---@class WallBlueprintControlBehavior
---@field circuit_open_gate boolean 
---@field circuit_read_sensor boolean 
---@field output_signal SignalID? 
---@field circuit_condition CircuitCondition 

---@alias Weight double
--- Weight of an object. The weight is stored as a fixed-size 64 bit integer, with 16 bits reserved for decimal precision, meaning the smallest value step is `1/2^16`.

---@class WireConnection
---@field target LuaWireConnector 
---@field origin defines.wire_origin? Defaults to `defines.wire_origin.player`.

---@class WorkerRobotOrder
---@field type defines.robot_order_type The type of the order.
---@field target LuaEntity? The target of the order.
---@field item_to_place ItemWithQualityCount? The item to place if relevant.
---@field secondary_target LuaEntity? The secondary target of the upgrade order.
---@field cliff_explosive_id LuaItemPrototype? The cliff explosive for the cliff explode job.
---@field target_item ItemIDAndQualityIDPair? The target item of the pickup or deliver order.
---@field target_count ItemCountType? The target count of the pickup or deliver order.

---@class ZoomLimits
--- A set of limitations for the player zoom level.
---@field closest ZoomSpecification? The closest zoom level that the player's current controller can have. If not defined when overwriting [LuaPlayer::zoom_limits](runtime:LuaPlayer::zoom_limits), then the default value for the current c...
---@field furthest ZoomSpecification? The furthest zoom level that the player's current controller can have. If for any reason the `furthest` limit is closer than `closest`, then the player's zoom will be locked to the closer of the two v...
---@field furthest_game_view ZoomSpecification? The furthest zoom level at which the engine will render the game view. Zoom levels further than this limit will render using chart (map) view. Set this to the same value as `furthest` to force the gam...

---@class ZoomSpecification
--- A table specifying a fixed or dynamically-computed zoom level using one of the supported methods. Used by [ZoomLimits](runtime:ZoomLimits). Method 1 only uses the `zoom` field. The zoom level is fixed...
---@field zoom number? A fixed zoom level. Must be a positive value. 1.0 is the default zoom level. Mutually exclusive with `distance`.
---@field distance number? The number of game tiles across the horizontal axis at the game's default 16:9 aspect ratio. Must be a positive number. This specification is designed to comfortably accommodate displays with extreme ...
---@field max_distance number? The absolute maximum number of game tiles permitted along the window's longest axis, setting a hard limit on how far a player can see by simply manipulating the game window. Must be a positive number....

---@class boolean
--- Either `true` or `false`.

---@class double
--- A double-precision floating-point number. This is the same data type as all Lua numbers use.

---@class float
--- A floating-point number. This is a single-precision floating point number. Whilst Lua only uses double-precision numbers, when a function takes a float, the game engine will immediately convert the do...

---@class int16
--- 16 bit signed integer. Possible values are `-32 768` to `32 767`. Since Lua 5.2 only uses doubles, any API that asks for `int16` will floor the given double.

---@class int32
--- 32-bit signed integer. Possible values are `-2 147 483 648` to `2 147 483 647`. Since Lua 5.2 only uses doubles, any API that asks for `int` will floor the given double.

---@class int8
--- 8-bit signed integer. Possible values are `-128` to `127`. Since Lua 5.2 only uses doubles, any API that asks for `int8` will floor the given double.

---@class nil
--- Nil is the type of the value `nil`, whose main property is to be different from any other value. It usually represents the absence of a useful value.

---@class number
--- Any kind of integer or floating point number.

---@class string
--- Strings are enclosed in double-quotes, like this `"hi"`.

---@class table
--- Tables are enclosed in curly brackets, like this `{}`. Throughout the API docs, the terms "array" and "dictionary" are used. These are fundamentally just [Lua tables](http://www.lua.org/pil/2.5.html),...

---@class uint16
--- 16-bit unsigned integer. Possible values are `0` to `65 535`. Since Lua 5.2 only uses doubles, any API that asks for `uint16` will floor the given double.

---@class uint32
--- 32-bit unsigned integer. Possible values are `0` to `4 294 967 295`. Since Lua 5.2 only uses doubles, any API that asks for `uint` will floor the given double.

---@class uint64
--- 64-bit unsigned integer. Possible values are `0` to `18 446 744 073 709 551 615`. Since Lua 5.2 only uses doubles, any API that asks for `uint64` will floor the given double.

---@class uint8
--- 8-bit unsigned integer. Possible values are `0` to `255`. Since Lua 5.2 only uses doubles, any API that asks for `uint8` will floor the given double.

