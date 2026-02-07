---@meta

--- Factorio Prototype API: types (generated from prototype-api.json).


---@class ActivateEquipmentCapsuleAction
---@field type "equipment-remote" 
---@field equipment EquipmentID Activation is only implemented for [ActiveDefenseEquipmentPrototype](prototype:ActiveDefenseEquipmentPrototype).

---@class ActivateImpactTriggerEffectItem : TriggerEffectItem
---@field type "activate-impact" 
---@field deliver_category string? Name of a [DeliverCategory](prototype:DeliverCategory).

---@class ActivatePasteTipTrigger : CountBasedTipTrigger
---@field type "activate-paste" 

---@alias ActiveTriggerID string
--- The name of an [ActiveTriggerPrototype](prototype:ActiveTriggerPrototype).

---@class ActivityBarStyleSpecification : BaseStyleSpecification
---@field type "activity_bar_style" 
---@field speed number? 
---@field bar_width number? 
---@field color Color? 
---@field bar_background ElementImageSet? 
---@field bar ElementImageSet? 
---@field bar_size_ratio number? 

---@class ActivityMatchingModifiers
---@field multiplier number? 
---@field minimum number? Cannot be larger than `maximum`.
---@field maximum number? 
---@field offset number? 
---@field inverted boolean? 

---@class AdvancedMapGenSettings
---@field asteroids MapGenPresetAsteroidSettings? 
---@field pollution MapGenPresetPollutionSettings? 
---@field enemy_evolution MapGenPresetEnemyEvolutionSettings? 
---@field enemy_expansion MapGenPresetEnemyExpansionSettings? 
---@field difficulty_settings MapGenPresetDifficultySettings? 

---@class AdvancedVolumeControl
---@field attenuation Fade? Volume reduction (fade-out) controlled by distance (fraction of audible distance).
---@field fades Fades? Volume reduction (fade-out) or increase (fade-in) controlled by zoom level.
---@field darkness_threshold number? Has to be in the range [-1.0, 1.0]. Positive values are used for night sounds, the volume of the sound is 1.0 when darkness = threshold, 0.0 when darkness = 0.0 and linearly interpolated in between. N...

---@class AggregationSpecification
---@field max_count number 
---@field progress_threshold number? If `count_already_playing` is `true`, this will determine maximum progress when instance is counted toward playing sounds.
---@field volume_reduction_rate number? Has to be greater than or equal to 0.0.
---@field remove boolean If `false`, the volume of sound instances above `max_count` is calculated according to the formula `volume = (x + 1) ^ (-volume_reduction_rate)`, where `x` is the order number of an instance above the...
---@field count_already_playing boolean? If `true`, already playing sounds are taken into account when checking `max_count`.
---@field priority ("closest"|"farthest"|"newest"|"oldest")? 

---@class AgriculturalCraneProperties
---@field speed AgriculturalCraneSpeed 
---@field min_arm_extent number? 
---@field min_grappler_extent number? 
---@field operation_angle number? In degrees.
---@field telescope_default_extention number? 
---@field origin Vector3D 
---@field shadow_direction Vector3D 
---@field parts table<number, CranePart> 

---@class AgriculturalCraneSpeed
---@field arm AgriculturalCraneSpeedArm 
---@field grappler AgriculturalCraneSpeedGrappler 

---@class AgriculturalCraneSpeedArm
---@field turn_rate number? May not be 0.
---@field extension_speed number? Must be positive.

---@class AgriculturalCraneSpeedGrappler
---@field vertical_turn_rate number? May not be 0.
---@field horizontal_turn_rate number? May not be 0.
---@field extension_speed number? Must be positive.
---@field allow_transpolar_movement boolean? 

---@alias AirbornePollutantID string
--- The name of an [AirbornePollutantPrototype](prototype:AirbornePollutantPrototype).

---@class Alignment
--- A string that specifies where a GUI element should be.

---@class AlternativeBuildTipTrigger : CountBasedTipTrigger
---@field type "alternative-build" 

---@class AmbientSoundType
--- Lets the game know in what instances the audio file is played.

---@alias AmmoCategoryID string
--- The name of an [AmmoCategory](prototype:AmmoCategory).

---@class AmmoDamageModifier : BaseModifier
---@field type "ammo-damage" 
---@field infer_icon boolean? If set to `false`, use the icon from [UtilitySprites](prototype:UtilitySprites) for this technology effect icon.
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.
---@field ammo_category AmmoCategoryID Name of the [AmmoCategory](prototype:AmmoCategory) that is affected.
---@field modifier number Modification value, which will be added to the current ammo damage modifier upon researching.

---@class AmmoSourceType
--- Used to allow specifying different ammo effects depending on which kind of entity the ammo is used in. If ammo is used in an entity that isn't covered by the defined source_types, e.g. only `"player"`...

---@class AmmoType
--- Definition of actual parameters used in attack.
---@field action Trigger? Describes actions taken upon attack happening.
---@field clamp_position boolean? When true, the gun will be able to shoot even when the target is out of range. Only applies when `target_type` equals `"position"`. The gun will fire at the maximum range in the direction of the targe...
---@field energy_consumption Energy? Energy consumption of a single shot, if applicable.
---@field range_modifier number? Affects the `range` value of the shooting gun prototype's [BaseAttackParameters](prototype:BaseAttackParameters) to give a modified maximum range. The `min_range` value of the gun is unaffected. This ...
---@field cooldown_modifier number? 
---@field consumption_modifier number? 
---@field target_type ("entity"|"position"|"direction")? `"entity"` fires at an entity, `"position"` fires directly at a position, `"direction"` fires in a direction. If this is `"entity"`, `clamp_position` is forced to be `false`.
---@field source_type AmmoSourceType? Only exists (and is then mandatory) if the [AmmoItemPrototype::ammo_type](prototype:AmmoItemPrototype::ammo_type) this AmmoType is defined on has multiple ammo types. Defines for which kind of entity ...
---@field target_filter table<number, EntityID> List of entities that can be targeted by this ammo type.

---@class AndTipTrigger
---@field type "and" 
---@field triggers table<number, TipTrigger> If all of the triggers are fulfilled, this trigger is considered fulfilled.

---@class AnimatedVector
---@field rotations table<number, VectorRotation> 
---@field render_layer RenderLayer? Default render layer for the rotations.
---@field direction_shift DirectionShift? 

---@class Animation : AnimationParameters
--- Specifies an animation that can be used in the game. Note that if any frame of the animation is specified from the same source as any other [Sprite](prototype:Sprite) or frame of other animation, it w...
---@field layers table<number, Animation> If this property is present, all Animation definitions have to be placed as entries in the array, and they will all be loaded from there. `layers` may not be an empty table. Each definition in the arr...
---@field filename FileName? Only loaded if `layers` is not defined. Mandatory if neither `stripes` nor `filenames` are defined. The path to the sprite file to use.
---@field stripes table<number, Stripe> Only loaded if `layers` is not defined.
---@field filenames table<number, FileName> Only loaded if neither `layers` nor `stripes` are defined.
---@field slice number? Only loaded if `layers` is not defined and if `filenames` is defined.
---@field lines_per_file number? Only loaded if `layers` is not defined. Mandatory if `filenames` is defined.

---@class Animation4Way
--- If this is loaded as a single Animation, it applies to all directions. Any direction that is not defined defaults to the north animation.
---@field north Animation 
---@field north_east Animation? 
---@field east Animation? 
---@field south_east Animation? 
---@field south Animation? 
---@field south_west Animation? 
---@field west Animation? 
---@field north_west Animation? 

---@class AnimationElement
---@field render_layer RenderLayer? 
---@field secondary_draw_order number? Used to determine render order for sprites with the same `render_layer` in the same position. Sprites with a higher `secondary_draw_order` are drawn on top.
---@field apply_tint boolean? 
---@field always_draw boolean? 
---@field animation Animation? 

---@class AnimationFrameSequence
--- This is a list of 1-based frame indices into the spritesheet. The actual length of the animation will then be the length of the frame_sequence (times `repeat_count`, plus the length minus two if `run_...

---@class AnimationParameters : SpriteParameters
---@field size (SpriteSizeType|(SpriteSizeType, SpriteSizeType))? The width and height of one frame. If this is a tuple, the first member of the tuple is the width and the second is the height. Otherwise the size is both width and height. Width and height may only b...
---@field width SpriteSizeType? Mandatory if `size` is not defined. Width of one frame in pixels, from 0-4096.
---@field height SpriteSizeType? Mandatory if `size` is not defined. Height of one frame in pixels, from 0-4096.
---@field run_mode AnimationRunMode? 
---@field frame_count number? Can't be `0`.
---@field line_length number? Specifies how many pictures are on each horizontal line in the image file. `0` means that all the pictures are in one horizontal line. Once the specified number of pictures are loaded from a line, the...
---@field animation_speed number? Modifier of the animation playing speed, the default of `1` means one animation frame per tick (60 fps). The speed of playing can often vary depending on the usage (output of steam engine for example)...
---@field max_advance number? Maximum amount of frames the animation can move forward in one update. Useful to cap the animation speed on entities where it is variable, such as car animations.
---@field repeat_count number? How many times to repeat the animation to complete an animation cycle. E.g. if one layer is 10 frames, a second layer of 1 frame would need `repeat_count = 10` to match the complete cycle.
---@field dice number? Number of slices this is sliced into when using the "optimized atlas packing" option. If you are a modder, you can just ignore this property. Example: If this is 4, the sprite will be sliced into a 4×...
---@field dice_x number? Same as `dice` above, but this specifies only how many slices there are on the x axis.
---@field dice_y number? Same as `dice` above, but this specifies only how many slices there are on the y axis.
---@field frame_sequence AnimationFrameSequence? 
---@field mipmap_count number? Only loaded if this is an icon, that is it has the flag `"group=icon"` or `"group=gui"`. Note that `mipmap_count` doesn't make sense in an animation, as it is not possible to layout mipmaps in a way t...
---@field generate_sdf boolean? Unused.

---@class AnimationRunMode

---@class AnimationSheet : AnimationParameters
---@field variation_count number 
---@field line_length number? 
---@field filename FileName? Only loaded, and mandatory if `filenames` is not defined. The path to the animation file to use.
---@field filenames table<number, FileName> 
---@field lines_per_file number? Mandatory if `filenames` is defined.

---@class AnimationVariations
---@field sheet AnimationSheet? The variations are arranged vertically in the file, one row for each variation.
---@field sheets table<number, AnimationSheet> Only loaded if `sheet` is not defined.

---@class AnyBasic
--- Any basic type (string, number, boolean) or table.

---@class AnyPrototype
--- A union of all prototypes. A specific prototype is loaded based on the value of the `type` key. See the [Prototypes page](prototype:prototypes) for more information.

---@class ApplyStarterPackTipTrigger : CountBasedTipTrigger
---@field type "apply-starter-pack" 

---@class AreaTriggerItem : TriggerItem
---@field type "area" 
---@field radius number 
---@field trigger_from_target boolean? 
---@field target_entities boolean? 
---@field target_enemies boolean? 
---@field show_in_tooltip boolean? 
---@field collision_mode ("distance-from-collision-box"|"distance-from-center")? 

---@class ArtilleryRangeModifier : SimpleModifier
---@field type "artillery-range" 
---@field infer_icon boolean? If set to `false`, use the icon from [UtilitySprites](prototype:UtilitySprites) for this technology effect icon.
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class ArtilleryRemoteCapsuleAction
---@field type "artillery-remote" 
---@field flare EntityID Name of an [ArtilleryFlarePrototype](prototype:ArtilleryFlarePrototype).
---@field play_sound_on_failure boolean? 

---@class ArtilleryTriggerDelivery : TriggerDeliveryItem
---@field type "artillery" 
---@field projectile EntityID Name of a [ArtilleryProjectilePrototype](prototype:ArtilleryProjectilePrototype).
---@field starting_speed number 
---@field starting_speed_deviation number? 
---@field direction_deviation number? Maximum deviation of the projectile from source orientation, in +/- (`x radians / 2`). Example: `3.14 radians -> +/- (180° / 2)`, meaning up to 90° deviation in either direction of rotation.
---@field range_deviation number? 
---@field trigger_fired_artillery boolean? 

---@alias AsteroidChunkID string
--- The name of an [AsteroidChunkPrototype](prototype:AsteroidChunkPrototype).

---@class AsteroidCollectorGraphicsSet
---@field animation Animation4Way? 
---@field status_lamp_picture_on RotatedSprite? 
---@field status_lamp_picture_full RotatedSprite? 
---@field status_lamp_picture_off RotatedSprite? 
---@field below_arm_pictures RotatedSprite? 
---@field below_ground_pictures RotatedSprite? 
---@field arm_head_animation RotatedAnimation? 
---@field arm_head_top_animation RotatedAnimation? 
---@field arm_link RotatedSprite? 
---@field water_reflection WaterReflectionDefinition? Refer to [EntityPrototype::water_reflection](prototype:EntityPrototype::water_reflection).

---@class AsteroidGraphicsSet
---@field rotation_speed number? 
---@field normal_strength number? 
---@field light_width number? 
---@field brightness number? 
---@field specular_strength number? 
---@field specular_power number? 
---@field specular_purity number? 
---@field sss_contrast number? 
---@field sss_amount number? 
---@field sprite Sprite? 
---@field variations (AsteroidVariation|table<number, AsteroidVariation>)? 
---@field lights (LightProperties|table<number, LightProperties>)? 
---@field ambient_light Color? 
---@field water_reflection WaterReflectionDefinition? Refer to [EntityPrototype::water_reflection](prototype:EntityPrototype::water_reflection).

---@class AsteroidSettings
---@field spawning_rate number 
---@field max_ray_portals_expanded_per_tick number 

---@class AsteroidSpawnPoint
---@field probability number Must be >= 0.
---@field speed number Must be > 0.
---@field angle_when_stopped number? Facing the north. Must be in `[0, 1]` range.

---@class AsteroidVariation
---@field color_texture Sprite 
---@field normal_map Sprite 
---@field roughness_map Sprite 
---@field shadow_shift Vector? 

---@class AttackParameters
--- Loaded as one of the [BaseAttackParameters](prototype:BaseAttackParameters) extensions, based on the value of the `type` key.

---@class AttackReactionItem
---@field range number 
---@field action Trigger? 
---@field reaction_modifier number? 
---@field damage_type DamageTypeID? 

---@class Attenuation
---@field curve_type AttenuationType 
---@field tuning_parameter number? 

---@class AttenuationType

---@alias AutoplaceControlID string
--- The name of an [AutoplaceControl](prototype:AutoplaceControl).

---@class AutoplaceSettings
---@field treat_missing_as_default boolean? Whether missing autoplace names for this type should be default enabled.
---@field settings table<EntityID|TileID|DecorativeID, FrequencySizeRichness> Overrides the FrequencySizeRichness provided to the [AutoplaceSpecification](prototype:AutoplaceSpecification) of the entity/tile/decorative. Takes priority over the FrequencySizeRichness set in the [...

---@class AutoplaceSpecification
--- Autoplace specification is used to determine which entities are placed when generating map. Currently it is used for enemy bases, tiles, resources and other entities (trees, fishes, etc.). Autoplace s...
---@field control AutoplaceControlID? Name of the [AutoplaceControl](prototype:AutoplaceControl) (row in the map generator GUI) that applies to this entity.
---@field default_enabled boolean? Indicates whether the thing should be placed even if [MapGenSettings](runtime:MapGenSettings) do not provide frequency/size/richness for it. (either for the specific prototype or for the control named...
---@field force ("enemy"|"player"|"neutral"|string)? Force of the placed entity. Can be a custom force name. Only relevant for [EntityWithOwnerPrototype](prototype:EntityWithOwnerPrototype).
---@field order Order? Order for placing the entity (has no effect when placing tiles). Entities whose order compares less are placed earlier (this influences placing multiple entities which collide with itself), from entit...
---@field placement_density number? For entities and decoratives, how many times to attempt to place on each tile. Probability and collisions are taken into account each attempt.
---@field tile_restriction table<number, TileIDRestriction> Restricts tiles or tile transitions the entity can appear on.
---@field probability_expression NoiseExpression Provides a noise expression that will be evaluated at every point on the map to determine probability.
---@field richness_expression NoiseExpression? If specified, provides a noise expression that will be evaluated to determine richness. Otherwise, `probability_expression` will be used instead.
---@field local_expressions table<string, NoiseExpression> A map of expression name to expression. Used by `probability_expression` and `richness_expression`. Local expressions are meant to store data locally similar to local variables in Lua. Their purpose i...
---@field local_functions table<string, NoiseFunction> A map of function name to function. Used by `probability_expression` and `richness_expression`. Local functions serve the same purpose as local expressions - they aren't visible outside of the specifi...

---@class BaseAttackParameters
--- The abstract base of all [AttackParameters](prototype:AttackParameters).
---@field range number Before an entity can attack, the distance (in tiles) between the entity and target must be less than or equal to this.
---@field cooldown number Number of ticks in which it will be possible to shoot again. If < 1, multiple shots can be performed in one tick.
---@field min_range number? The minimum distance (in tiles) between an entity and target. If a unit's target is less than this, the unit will attempt to move away before attacking. A [flamethrower turret](https://wiki.factorio.c...
---@field turn_range number? If this is <= 0, it is set to 1. Arc from 0 to 1, so for example 0.25 is 90°. Used by the [flamethrower turret](https://wiki.factorio.com/Flamethrower_turret) in the base game. Arcs greater than 0.5 b...
---@field fire_penalty number? Used when searching for the nearest enemy, when this is > 0, enemies that aren't burning are preferred over burning enemies. Definition of "burning" for this: Entity has sticker attached to it, and th...
---@field rotate_penalty number? A higher penalty will discourage turrets from targeting units that would take longer to turn to face.
---@field health_penalty number? A higher penalty will discourage turrets from targeting units with higher health. A negative penalty will encourage turrets to target units with higher health.
---@field range_mode RangeMode? 
---@field min_attack_distance number? If less than `range`, the entity will choose a random distance between `range` and `min_attack_distance` and attack from that distance.
---@field damage_modifier number? 
---@field ammo_consumption_modifier number? Must be greater than or equal to `0`.
---@field cooldown_deviation number? Must be between `0` and `1`.
---@field warmup number? Number of ticks it takes for the weapon to actually shoot after the order for shooting has been made. This also allows to "adjust" the shooting animation to the effect of shooting. [CapsuleActions](pr...
---@field lead_target_for_projectile_speed number? Setting this to anything but zero causes homing projectiles to aim for the predicted location based on enemy movement instead of the current enemy location. If set, this property specifies the distanc...
---@field lead_target_for_projectile_delay number? Setting this to anything but zero causes projectiles to aim for the predicted location based on enemy movement instead of the current enemy location. If set, this property adds a flat number of ticks ...
---@field movement_slow_down_cooldown number? 
---@field movement_slow_down_factor number? 
---@field ammo_type AmmoType? Can be mandatory.
---@field activation_type ("shoot"|"throw"|"consume"|"activate")? Used in tooltips to set the tooltip category. It is also used to get the locale keys for activation instructions and speed of the action for the tooltip. For example, an activation_type of "throw" wil...
---@field sound LayeredSound? Played once at the start of the attack if these are [ProjectileAttackParameters](prototype:ProjectileAttackParameters).
---@field animation RotatedAnimation? 
---@field cyclic_sound CyclicSound? Played during the attack.
---@field use_shooter_direction boolean? 
---@field ammo_categories table<number, AmmoCategoryID> Mandatory if `ammo_category` is not defined.
---@field ammo_category AmmoCategoryID? Mandatory if `ammo_categories` is not defined.
---@field true_collinear_ejection boolean? Projectile will be creation position and orientation will be collinear with shooter and target (unless offset projectile center is specified). Used for railgun turrets to avoid unexpected friendly fir...

---@class BaseEnergySource
--- The abstract base of all [EnergySources](prototype:EnergySource). Specifies the way an entity gets its energy.
---@field emissions_per_minute table<AirbornePollutantID, number> The pollution an entity emits per minute at full energy consumption. This is exactly the value that is shown in the entity tooltip.
---@field render_no_power_icon boolean? Whether to render the "no power" icon if the entity is low on power. Also applies to the "no fuel" icon when using burner energy sources.
---@field render_no_network_icon boolean? Whether to render the "no network" icon if the entity is not connected to an electric network.

---@class BaseModifier
--- The abstract base of all [Modifiers](prototype:Modifier).
---@field icons table<number, IconData> Can't be an empty array.
---@field icon FileName? Path to the icon file. Only loaded if `icons` is not defined.
---@field icon_size SpriteSizeType? The size of the square icon, in pixels. E.g. `32` for a 32px by 32px icon. Must be larger than `0`. Only loaded if `icons` is not defined.
---@field hidden boolean? 

---@class BaseStyleSpecification
--- The abstract base of all [StyleSpecifications](prototype:StyleSpecification).
---@field parent string? Name of a [StyleSpecification](prototype:StyleSpecification). This style inherits all property values from its parent. Styles without a parent property default to the root style for their type. The ex...
---@field horizontal_align HorizontalAlign? 
---@field vertical_align VerticalAlign? 
---@field ignored_by_search boolean? 
---@field never_hide_by_search boolean? 
---@field horizontally_stretchable StretchRule? 
---@field vertically_stretchable StretchRule? 
---@field horizontally_squashable StretchRule? 
---@field vertically_squashable StretchRule? 
---@field natural_size (number|(number, number))? If this is a tuple, the first member sets `natural_width` and the second sets `natural_height`. Otherwise, both `natural_width` and `natural_height` are set to the same value.
---@field size (number|(number, number))? If this is a tuple, the first member sets `width`, and the second sets `height`. Otherwise, both `width` and `height` are set to the same value.
---@field width number? Sets `minimal_width`, `maximal_width` and `natural_width` to the same value.
---@field minimal_width number? Minimal width ensures that the widget will never be smaller than than that size. It can't be squashed to be smaller.
---@field maximal_width number? Maximal width ensures that the widget will never be bigger than than that size. It can't be stretched to be bigger.
---@field natural_width number? Natural width specifies the width of the element tries to have, but it can still be squashed/stretched to have a different size.
---@field height number? Sets `minimal_height`, `maximal_height` and `natural_height` to the same value.
---@field minimal_height number? Minimal height ensures that the widget will never be smaller than than that size. It can't be squashed to be smaller.
---@field maximal_height number? Maximal height ensures that the widget will never be bigger than than that size. It can't be stretched to be bigger.
---@field natural_height number? Natural height specifies the height of the element tries to have, but it can still be squashed/stretched to have a different size.
---@field padding number? Sets `top_padding`, `right_padding`, `bottom_padding` and `left_padding` to the same value.
---@field top_padding number? 
---@field right_padding number? 
---@field bottom_padding number? 
---@field left_padding number? 
---@field margin number? Sets `top_margin`, `right_margin`, `bottom_margin` and `left_margin` to the same value.
---@field top_margin number? 
---@field right_margin number? 
---@field bottom_margin number? 
---@field left_margin number? 
---@field effect ("compilatron-hologram")? Name of a custom GUI effect, which are hard-coded in the game's engine. Only has one option currently.
---@field effect_opacity number? 
---@field tooltip LocalisedString? 

---@class BeaconDistributionModifier : SimpleModifier
---@field type "beacon-distribution" 
---@field infer_icon boolean? If set to `false`, use the icon from [UtilitySprites](prototype:UtilitySprites) for this technology effect icon.
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class BeaconGraphicsSet
---@field draw_animation_when_idle boolean? 
---@field draw_light_when_idle boolean? 
---@field random_animation_offset boolean? 
---@field module_icons_suppressed boolean? 
---@field reset_animation_when_frozen boolean? 
---@field base_layer RenderLayer? 
---@field animation_layer RenderLayer? 
---@field top_layer RenderLayer? 
---@field animation_progress number? 
---@field apply_module_tint ModuleTint? Which tint set in [ModulePrototype::beacon_tint](prototype:ModulePrototype::beacon_tint) should be applied to elements of the `animation_list`, if any.
---@field no_modules_tint Color? 
---@field animation_list table<number, AnimationElement> 
---@field frozen_patch Sprite? 
---@field light LightDefinition? 
---@field module_visualisations table<number, BeaconModuleVisualizations> The visualisations available for displaying the modules in the beacon. The visualisation is chosen based on art style, see [BeaconModuleVisualizations::art_style](prototype:BeaconModuleVisualizations:...
---@field module_tint_mode ("single-module"|"mix")? 
---@field water_reflection WaterReflectionDefinition? Refer to [EntityPrototype::water_reflection](prototype:EntityPrototype::water_reflection).

---@class BeaconModuleVisualization
---@field has_empty_slot boolean? 
---@field secondary_draw_order number? Used to determine render order for sprites with the same `render_layer` in the same position. Sprites with a higher `secondary_draw_order` are drawn on top.
---@field apply_module_tint ModuleTint? Which tint set in [ModulePrototype::beacon_tint](prototype:ModulePrototype::beacon_tint) should be applied to this, if any.
---@field render_layer RenderLayer? 
---@field pictures SpriteVariations? 

---@class BeaconModuleVisualizations
---@field art_style string The visualization is chosen based on the [ModulePrototype::art_style](prototype:ModulePrototype::art_style), meaning if module art style equals beacon module visualization art style then this visualiz...
---@field use_for_empty_slots boolean? 
---@field tier_offset number? 
---@field slots table<number, table<number, BeaconModuleVisualization>> The outer array contains the different slots, the inner array contains the different layers for those slots (with different tints etc). Example:

---@class BeaconVisualizationTints
---@field primary Color? 
---@field secondary Color? 
---@field tertiary Color? 
---@field quaternary Color? 

---@class BeamAnimationSet
---@field start Animation? Start point of the beam.
---@field ending Animation? End point of the beam.
---@field head Animation? Head segment of the beam.
---@field tail Animation? Tail segment of the beam.
---@field body AnimationVariations? Body segment of the beam.
---@field render_layer RenderLayer? 

---@class BeamAttackParameters : BaseAttackParameters
---@field type "beam" 
---@field source_direction_count number? 
---@field source_offset Vector? 

---@class BeamGraphicsSet
---@field beam BeamAnimationSet? 
---@field ground BeamAnimationSet? 
---@field desired_segment_length number? Must be larger than 0.
---@field random_end_animation_rotation boolean? 
---@field transparent_start_end_animations boolean? 
---@field randomize_animation_per_segment boolean? 
---@field water_reflection WaterReflectionDefinition? Refer to [EntityPrototype::water_reflection](prototype:EntityPrototype::water_reflection).

---@class BeamTriggerDelivery : TriggerDeliveryItem
---@field type "beam" 
---@field beam EntityID Name of a [BeamPrototype](prototype:BeamPrototype).
---@field add_to_shooter boolean? 
---@field max_length number? 
---@field duration number? 
---@field source_offset Vector? 
---@field destroy_with_source_or_target boolean? 

---@class BeltReaderLayer
---@field render_layer RenderLayer? 
---@field sprites RotatedAnimation Must have a `frame_count` of `4`, one for each direction.

---@class BeltStackSizeBonusModifier : SimpleModifier
---@field type "belt-stack-size-bonus" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class BeltTraverseTipTrigger : CountBasedTipTrigger
---@field type "belt-traverse" 

---@class BlendMode
--- Determines how sprites/animations should blend with the background. The possible values are listed below. Note that in most of Factorio it is assumed colors are in alpha pre-multiplied format, see [FF...

---@class BoilerPictureSet
---@field north BoilerPictures 
---@field east BoilerPictures 
---@field south BoilerPictures 
---@field west BoilerPictures 

---@class BoilerPictures
---@field structure Animation 
---@field patch Sprite? Drawn above the `structure`, in the "higher-object-under" [RenderLayer](prototype:RenderLayer). May be useful to correct problems with neighboring pipes overlapping the structure graphics.
---@field fire Animation? Animation that is drawn on top of the `structure` when `burning_cooldown` is larger than 1. The animation alpha can be controlled by the energy source light intensity, depending on `fire_flicker_enabl...
---@field fire_glow Animation? Animation that is drawn on top of the `structure` when `burning_cooldown` is larger than 1. The animation alpha can be controlled by the energy source light intensity, depending on `fire_glow_flicker_...

---@class BonusGuiOrdering
---@field artillery_range Order 
---@field worker_robots Order 
---@field character Order 
---@field follower_robots Order 
---@field research_speed Order 
---@field beacon_distribution Order 
---@field inserter Order 
---@field stack_inserter Order 
---@field bulk_inserter Order 
---@field turret_attack Order 
---@field mining_productivity Order 
---@field train_braking_force Order 

---@class BoolModifier : BaseModifier
---@field modifier boolean The state this modifier will be in upon researching.

---@class BorderImageSet
---@field scale number? 
---@field border_width number? 
---@field vertical_line Sprite? 
---@field horizontal_line Sprite? 
---@field top_right_corner Sprite? 
---@field bottom_right_corner Sprite? 
---@field bottom_left_corner Sprite? 
---@field top_left_coner Sprite? 
---@field top_t Sprite? 
---@field right_t Sprite? 
---@field bottom_t Sprite? 
---@field left_t Sprite? 
---@field cross Sprite? 
---@field top_end Sprite? 
---@field right_end Sprite? 
---@field bottom_end Sprite? 
---@field left_end Sprite? 

---@class BoundingBox
--- BoundingBoxes are typically centered around the position of an entity. BoundingBoxes are usually specified with the short-hand notation of passing an array of exactly 2 or 3 items. The first tuple ite...
---@field left_top MapPosition 
---@field right_bottom MapPosition 
---@field orientation RealOrientation? 

---@class BoxSpecification
--- A cursor box, for use in [UtilitySprites](prototype:UtilitySprites).
---@field sprite Sprite 
---@field is_whole_box boolean? Whether this is a complete box or just the top left corner. If this is true, `side_length` and `side_height` must be present. Otherwise `max_side_length` must be present.
---@field side_length number? Only loaded, and mandatory if `is_whole_box` is `true`.
---@field side_height number? Only loaded, and mandatory if `is_whole_box` is `true`.
---@field max_side_length number? Only loaded, and mandatory if `is_whole_box` is `false`.

---@class BuildEntityByRobotTipTrigger : CountBasedTipTrigger
---@field type "build-entity-by-robot" 

---@class BuildEntityTechnologyTrigger
---@field type "build-entity" 
---@field entity EntityIDFilter 

---@class BuildEntityTipTrigger : CountBasedTipTrigger
---@field type "build-entity" 
---@field entity EntityID? 
---@field match_type_only boolean? 
---@field build_by_dragging boolean? 
---@field consecutive boolean? Building is considered consecutive when the built entity is the same as the last built entity.
---@field linear_power_pole_line boolean? 
---@field build_in_line boolean? 
---@field quality QualityID? 

---@class BuildMode

---@class BulkInserterCapacityBonusModifier : SimpleModifier
---@field type "bulk-inserter-capacity-bonus" 
---@field infer_icon boolean? If set to `false`, use the icon from [UtilitySprites](prototype:UtilitySprites) for this technology effect icon.
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class BurnerEnergySource : BaseEnergySource
---@field type "burner" 
---@field fuel_inventory_size ItemStackIndex 
---@field burnt_inventory_size ItemStackIndex? 
---@field smoke table<number, SmokeSource> 
---@field light_flicker LightFlickeringDefinition? 
---@field effectivity number? `1` means 100% effectivity. Must be greater than `0`. Multiplier of the energy output.
---@field burner_usage BurnerUsageID? 
---@field fuel_categories table<number, FuelCategoryID> The energy source can be used with fuel from these [fuel categories](prototype:FuelCategory).
---@field initial_fuel ItemID? 
---@field initial_fuel_percent number? 

---@alias BurnerUsageID string
--- The name of a [BurnerUsagePrototype](prototype:BurnerUsagePrototype).

---@class ButtonStyleSpecification : StyleWithClickableGraphicalSetSpecification
---@field type "button_style" 
---@field font string? Name of a [FontPrototype](prototype:FontPrototype).
---@field default_font_color Color? 
---@field hovered_font_color Color? 
---@field clicked_font_color Color? 
---@field disabled_font_color Color? 
---@field selected_font_color Color? 
---@field selected_hovered_font_color Color? 
---@field selected_clicked_font_color Color? 
---@field strikethrough_color Color? 
---@field pie_progress_color Color? 
---@field clicked_vertical_offset number? 
---@field draw_shadow_under_picture boolean? 
---@field draw_grayscale_picture boolean? 
---@field invert_colors_of_picture_when_hovered_or_toggled boolean? 
---@field invert_colors_of_picture_when_disabled boolean? 
---@field icon_horizontal_align HorizontalAlign? 

---@class CameraEffectTriggerEffectItem : TriggerEffectItem
---@field type "camera-effect" 
---@field duration number 
---@field ease_in_duration number? 
---@field ease_out_duration number? 
---@field delay number? 
---@field full_strength_max_distance number? 
---@field max_distance number? 
---@field strength number? 

---@class CameraStyleSpecification : EmptyWidgetStyleSpecification
---@field type "camera_style" 

---@class CapsuleAction
--- Loaded as one of the capsule actions, based on the value of the `type` key.

---@class CaptureSpawnerTechnologyTrigger
---@field type "capture-spawner" 
---@field entity EntityID? 

---@class CargoBayConnectableGraphicsSet
---@field picture LayeredSprite? 
---@field animation Animation? 
---@field animation_render_layer RenderLayer? 
---@field connections CargoBayConnections? 
---@field water_reflection WaterReflectionDefinition? Only loaded if this graphics set is used in a property called `graphics_set`, refer to [EntityPrototype::water_reflection](prototype:EntityPrototype::water_reflection).

---@class CargoBayConnections
--- Walls should have an even number of variations because they are interleaved.
---@field top_wall LayeredSpriteVariations? 
---@field right_wall LayeredSpriteVariations? 
---@field bottom_wall LayeredSpriteVariations? 
---@field left_wall LayeredSpriteVariations? 
---@field top_left_outer_corner LayeredSpriteVariations? 
---@field top_right_outer_corner LayeredSpriteVariations? 
---@field bottom_left_outer_corner LayeredSpriteVariations? 
---@field bottom_right_outer_corner LayeredSpriteVariations? 
---@field top_left_inner_corner LayeredSpriteVariations? 
---@field top_right_inner_corner LayeredSpriteVariations? 
---@field bottom_left_inner_corner LayeredSpriteVariations? 
---@field bottom_right_inner_corner LayeredSpriteVariations? 
---@field bridge_horizontal_narrow LayeredSpriteVariations? 
---@field bridge_horizontal_wide LayeredSpriteVariations? 
---@field bridge_vertical_narrow LayeredSpriteVariations? 
---@field bridge_vertical_wide LayeredSpriteVariations? 
---@field bridge_crossing LayeredSpriteVariations? 

---@class CargoHatchDefinition
---@field hatch_graphics Animation? 
---@field hatch_render_layer RenderLayer? render layer for the hatch itself.
---@field entering_render_layer RenderLayer? render layer for objects entering the hatch.
---@field offset Vector? 
---@field pod_shadow_offset Vector? 
---@field sky_slice_height number? y height relative to hatch position where the pod art gets clipped from sky to regular sorting layer.
---@field slice_height number? y height relative to hatch position where the pod art gets cut off.
---@field travel_height number? y height relative to hatch position where the pod travels to during preparing and parking.
---@field busy_timeout_ticks number? 
---@field hatch_opening_ticks number? 
---@field opening_sound InterruptibleSound? Cannot use `fade_ticks`.
---@field closing_sound InterruptibleSound? Cannot use `fade_ticks`.
---@field cargo_unit_entity_to_spawn EntityID? 
---@field illumination_graphic_index number? [ProcessionGraphic](prototype:ProcessionGraphic) index pointing to the [ProcessionGraphicCatalogue](prototype:ProcessionGraphicCatalogue) inside the current [SpaceLocationPrototype](prototype:SpaceLoc...
---@field receiving_cargo_units table<number, EntityID> 

---@class CargoLandingPadLimitModifier : SimpleModifier
---@field type "cargo-landing-pad-count" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class CargoStationParameters
--- A cargo station is any entity that has the capacity to send cargo units. In Space Age those are [RocketSiloPrototype](prototype:RocketSiloPrototype), [SpacePlatformHubPrototype](prototype:SpacePlatfor...
---@field prefer_packed_cargo_units boolean? Packed cargo units will wait for the full order to be completed. This is useful to save rockets in rocket silos when items trickle in slowly. The platform hub has immediate access to items so false is...
---@field hatch_definitions table<number, CargoHatchDefinition> 
---@field giga_hatch_definitions table<number, GigaCargoHatchDefinition> Big additional hatch that goes over the actual hatches.
---@field is_input_station boolean? If set to false, this station will not accept incoming cargo units even if it has hatches that can. (can occur through linked cargo bays)
---@field is_output_station boolean? If set to false, this station will not dispatch cargo units even if it has hatches that can. (can occur through linked cargo bays)

---@class ChainTriggerDelivery : TriggerDeliveryItem
---@field type "chain" 
---@field chain ActiveTriggerID 

---@class ChangeRecipeProductivityModifier : BaseModifier
---@field type "change-recipe-productivity" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.
---@field recipe RecipeID 
---@field change EffectValue 

---@class ChangeSurfaceTipTrigger : CountBasedTipTrigger
---@field type "change-surface" 
---@field surface string 

---@class CharacterArmorAnimation
--- The data for one variation of [character animations](prototype:CharacterPrototype::animations).
---@field idle RotatedAnimation? 
---@field idle_with_gun RotatedAnimation 
---@field running RotatedAnimation? 
---@field running_with_gun RotatedAnimation Must contain exactly 18 or 40 directions, so all of the combination of gun direction and moving direction can be covered. Some of these variations are used in reverse to save space. You can use the ch...
---@field mining_with_tool RotatedAnimation 
---@field flipped_shadow_running_with_gun RotatedAnimation? flipped_shadow_running_with_gun must be nil or contain exactly 18 directions, so all of the combination of gun direction and moving direction can be covered. Some of these variations are used in rever...
---@field idle_in_air RotatedAnimation? 
---@field idle_with_gun_in_air RotatedAnimation? 
---@field flying RotatedAnimation? 
---@field flying_with_gun RotatedAnimation? Must contain exactly 18 or 40 directions, so all of the combination of gun direction and moving direction can be covered. Some of these variations are used in reverse to save space. You can use the ch...
---@field take_off RotatedAnimation? 
---@field landing RotatedAnimation? 
---@field armors table<number, ItemID> The names of the armors this animation data is used for. Don't define this if you want the animations to be used for the player without armor.
---@field smoke_in_air table<number, SmokeSource> Smoke generator for when in air.
---@field smoke_cycles_per_tick number? Will be clamped to range [0, 1000]. When the character is flying, each [SmokeSource](prototype:SmokeSource) in `smoke_in_air` will generate `smoke_cycles_per_tick` * [SmokeSource::frequency](prototype...
---@field extra_smoke_cycles_per_tile number? Will be clamped to range [0, 1000]. When the character is flying, each [SmokeSource](prototype:SmokeSource) in `smoke_in_air` will generate `extra_smoke_cycles_per_tile` * [SmokeSource::frequency](pro...
---@field mining_with_tool_particles_animation_positions table<number, number> List of positions in the mining with tool animation when the mining sound and mining particles are created. Overrides [CharacterPrototype::mining_with_tool_particles_animation_positions](prototype:Cha...

---@class CharacterBuildDistanceModifier : SimpleModifier
---@field type "character-build-distance" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class CharacterCraftingSpeedModifier : SimpleModifier
---@field type "character-crafting-speed" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class CharacterHealthBonusModifier : SimpleModifier
---@field type "character-health-bonus" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class CharacterInventorySlotsBonusModifier : SimpleModifier
---@field type "character-inventory-slots-bonus" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class CharacterItemDropDistanceModifier : SimpleModifier
---@field type "character-item-drop-distance" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class CharacterItemPickupDistanceModifier : SimpleModifier
---@field type "character-item-pickup-distance" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class CharacterLogisticRequestsModifier : BoolModifier
---@field type "character-logistic-requests" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class CharacterLogisticTrashSlotsModifier : SimpleModifier
---@field type "character-logistic-trash-slots" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class CharacterLootPickupDistanceModifier : SimpleModifier
---@field type "character-loot-pickup-distance" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class CharacterMiningSpeedModifier : SimpleModifier
---@field type "character-mining-speed" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class CharacterReachDistanceModifier : SimpleModifier
---@field type "character-reach-distance" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class CharacterResourceReachDistanceModifier : SimpleModifier
---@field type "character-resource-reach-distance" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class CharacterRunningSpeedModifier : SimpleModifier
---@field type "character-running-speed" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class ChargableGraphics
---@field picture Sprite? 
---@field charge_animation Animation? 
---@field charge_animation_is_looped boolean? 
---@field charge_light LightDefinition? 
---@field charge_cooldown number? 
---@field discharge_animation Animation? 
---@field discharge_light LightDefinition? 
---@field discharge_cooldown number? 

---@class ChartUtilityConstants
---@field copper_wire_color Color 
---@field electric_power_pole_color Color 
---@field enabled_switch_color Color 
---@field disabled_switch_color Color 
---@field electric_line_width number 
---@field electric_line_minimum_absolute_width number 
---@field red_wire_color Color 
---@field green_wire_color Color 
---@field circuit_network_member_color Color 
---@field turret_range_color Color 
---@field artillery_range_color Color 
---@field default_friendly_color Color 
---@field default_enemy_color Color 
---@field default_enemy_territory_color Color 
---@field rail_color Color 
---@field elevated_rail_color Color 
---@field rail_ramp_color Color 
---@field entity_ghost_color Color 
---@field tile_ghost_color Color 
---@field vehicle_outer_color Color 
---@field vehicle_outer_color_selected Color 
---@field vehicle_inner_color Color 
---@field vehicle_wagon_connection_color Color 
---@field resource_outline_selection_color Color 
---@field chart_train_stop_text_color Color 
---@field chart_train_stop_disabled_text_color Color 
---@field chart_train_stop_full_text_color Color 
---@field red_signal_color Color 
---@field green_signal_color Color 
---@field blue_signal_color Color 
---@field yellow_signal_color Color 
---@field chart_deconstruct_tint Color 
---@field chart_deconstruct_active_color Color 
---@field default_friendly_color_by_type table<string, Color> The strings are entity types.
---@field default_color_by_type table<string, Color> The strings are entity types.
---@field explosion_visualization_duration MapTick 
---@field train_path_color Color 
---@field train_preview_path_outline_color Color 
---@field train_current_path_outline_color Color 
---@field chart_logistic_robot_color Color 
---@field chart_construction_robot_color Color 
---@field chart_mobile_construction_robot_color Color 
---@field chart_personal_construction_robot_color Color 
---@field chart_delivery_to_me_logistic_robot_color Color 
---@field zoom_threshold_to_draw_spider_path number 
---@field chart_player_circle_size number 
---@field custom_tag_scale number? 
---@field custom_tag_max_scale number? 
---@field custom_tag_selected_overlay_tint Color? 
---@field recipe_icon_scale number Must be larger than 0. This number is multiplied by the crafting machine's [radius](runtime:LuaEntityPrototype::radius) to get the final recipe icon scale for the chart.

---@class CheckBoxStyleSpecification : StyleWithClickableGraphicalSetSpecification
---@field type "checkbox_style" 
---@field font string? Name of a [FontPrototype](prototype:FontPrototype).
---@field font_color Color? 
---@field disabled_font_color Color? 
---@field checkmark Sprite? 
---@field disabled_checkmark Sprite? 
---@field intermediate_mark Sprite? 
---@field text_padding number? 

---@class CircuitConditionConnector
---@field first SignalIDConnector? 
---@field comparator ComparatorString? 
---@field second (SignalIDConnector|number)? 

---@class CircuitConnectorDefinition
--- Definition of a circuit connector.
---@field sprites CircuitConnectorSprites? The pictures displayed for circuit connector.
---@field points WireConnectionPoint? Defines how wires visually connect to this circuit connector.

---@class CircuitConnectorLayer
---@field north RenderLayer? 
---@field east RenderLayer? 
---@field south RenderLayer? 
---@field west RenderLayer? 

---@class CircuitConnectorSecondaryDrawOrder
---@field north number? 
---@field east number? 
---@field south number? 
---@field west number? 

---@class CircuitConnectorSprites
---@field led_red Sprite 
---@field led_green Sprite 
---@field led_blue Sprite 
---@field led_light LightDefinition 
---@field connector_main Sprite? Drawn when the entity is connected to a circuit network or a logistic network.
---@field connector_shadow Sprite? Drawn when the entity is connected to a circuit network or a logistic network.
---@field wire_pins Sprite? Drawn when the entity is connected to a circuit network.
---@field wire_pins_shadow Sprite? Drawn when the entity is connected to a circuit network.
---@field led_blue_off Sprite? 
---@field blue_led_light_offset Vector? 
---@field red_green_led_light_offset Vector? 

---@class CircuitNetworkModifier : BoolModifier
---@field type "unlock-circuit-network" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class CircularParticleCreationSpecification
---@field name ParticleID 
---@field starting_frame_speed number 
---@field direction number? 
---@field direction_deviation number? 
---@field speed number? 
---@field speed_deviation number? 
---@field starting_frame_speed_deviation number? 
---@field height number? 
---@field height_deviation number? 
---@field vertical_speed number? 
---@field vertical_speed_deviation number? 
---@field center Vector? 
---@field creation_distance number? 
---@field creation_distance_orientation number? 
---@field use_source_position boolean? 

---@class CircularProjectileCreationSpecification

---@class ClearCursorTipTrigger : CountBasedTipTrigger
---@field type "clear-cursor" 

---@class CliffDeconstructionEnabledModifier : BoolModifier
---@field type "cliff-deconstruction-enabled" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class CliffPlacementSettings
---@field name EntityID? Name of the [CliffPrototype](prototype:CliffPrototype).
---@field control AutoplaceControlID? Name of the [AutoplaceControl](prototype:AutoplaceControl).
---@field cliff_elevation_0 number? Elevation at which the first row of cliffs is placed. Can not be set from the map generation GUI.
---@field cliff_elevation_interval number? Elevation difference between successive rows of cliffs. This is inversely proportional to 'frequency' in the map generation GUI. Specifically, when set from the GUI the value is `40 / frequency`.
---@field cliff_smoothing number? Smoothing makes cliffs straighter on rough elevation but makes placement inaccurate. 0 is no smoothing, 1 is full smoothing. Values outside of 0-1 are possible for specific effects but not recommended...
---@field richness number? Corresponds to 'continuity' in the GUI. This value is not used directly, but is used by the 'cliffiness' noise expression, which in combination with elevation and the two cliff elevation properties dr...

---@class CloudEffectStyle
--- Additional mask which dictates where in the world certain [ProcessionLayers](prototype:ProcessionLayer) are drawn. Origin determined by [EffectRelativeTo](prototype:EffectRelativeTo).

---@class CloudsEffectProperties
---@field shape_noise_texture EffectTexture 
---@field detail_noise_texture EffectTexture 
---@field warp_sample_1 CloudsTextureCoordinateTransformation 
---@field warp_sample_2 CloudsTextureCoordinateTransformation 
---@field warped_shape_sample CloudsTextureCoordinateTransformation 
---@field additional_density_sample CloudsTextureCoordinateTransformation 
---@field detail_sample_1 CloudsTextureCoordinateTransformation 
---@field detail_sample_2 CloudsTextureCoordinateTransformation 
---@field scale number? 
---@field movement_speed_multiplier number? 
---@field shape_warp_strength number? 
---@field shape_warp_weight number? 
---@field opacity number? 
---@field opacity_at_night number? 
---@field density number? 
---@field density_at_night number? 
---@field detail_factor number? 
---@field detail_factor_at_night number? 
---@field shape_factor number? 
---@field detail_exponent number? 
---@field detail_sample_morph_duration number? When set to 0, detail textures are not being "morphed" to each other, but lerped with ratio 0.5 instead.

---@class CloudsTextureCoordinateTransformation
---@field scale number 
---@field wind_speed_factor number? 

---@class ClusterTriggerItem : TriggerItem
---@field type "cluster" 
---@field cluster_count number Must be at least `2`.
---@field distance number 
---@field distance_deviation number? 

---@alias CollisionLayerID string
--- The name of a [CollisionLayerPrototype](prototype:CollisionLayerPrototype).

---@class CollisionMaskConnector
--- The base game provides common collision mask functions in a Lua file in the core [lualib](https://github.com/wube/factorio-data/blob/master/core/lualib/collision-mask-util.lua).
---@field layers table<CollisionLayerID, true> Every key in the dictionary is the name of one [layer](prototype:CollisionLayerPrototype) the object collides with. The value is meaningless and always `true`. An empty table means that no layers are ...
---@field not_colliding_with_itself boolean? Any two entities that both have this option enabled on their prototype and have an identical collision mask layers list will not collide. Other collision mask options are not included in the identical...
---@field consider_tile_transitions boolean? Uses the prototypes position rather than its collision box when doing collision checks with tile prototypes. Allows the prototype to overlap colliding tiles up until its center point. This is only res...
---@field colliding_with_tiles_only boolean? Any prototype with this collision option will only be checked for collision with other prototype's collision masks if they are a tile.

---@class Color
--- Table of red, green, blue, and alpha float values between 0 and 1. Alternatively, values can be from 0-255, they are interpreted as such if at least one value is `> 1`. Color allows the short-hand not...
---@field r number? red value
---@field g number? green value
---@field b number? blue value
---@field a number? alpha value (opacity)

---@class ColorFilterData
---@field name string 
---@field localised_name LocalisedString 
---@field matrix table<number, table<number, number>> 4 arrays of 4-length float arrays, essentially a 4x4 matrix.

---@class ColorHintSpecification
---@field text string? 
---@field text_color Color? 

---@class ColorLookupTable
--- A lookup table (LUT) for the color which maps the original color to a position in the sprite where the replacement color is found. The file pointed to by the filename must be a sprite of size 256×16.

---@class ColumnAlignment
---@field column number Column index.
---@field alignment Alignment 

---@class ColumnWidth : ColumnWidthItem
---@field column number Column index.

---@class ColumnWidthItem
---@field minimal_width number? 
---@field maximal_width number? 
---@field width number? Sets `minimal_width` and `maximal_width` to the same value.

---@class ComparatorString
--- A string that specifies how the inputs should be compared.

---@class ConnectableEntityGraphics
--- Graphics for the heat pipe.
---@field single SpriteVariations 
---@field straight_vertical SpriteVariations 
---@field straight_horizontal SpriteVariations 
---@field corner_right_down SpriteVariations 
---@field corner_left_down SpriteVariations 
---@field corner_right_up SpriteVariations 
---@field corner_left_up SpriteVariations 
---@field t_up SpriteVariations 
---@field t_right SpriteVariations 
---@field t_down SpriteVariations 
---@field t_left SpriteVariations 
---@field ending_up SpriteVariations 
---@field ending_right SpriteVariations 
---@field ending_down SpriteVariations 
---@field ending_left SpriteVariations 
---@field cross SpriteVariations 

---@class ConsumingType
--- Defines which other inputs a [CustomInputPrototype](prototype:CustomInputPrototype) consumes.

---@class ControlPoint
---@field control number 
---@field volume_percentage number Has to be in range (0.0, 100.0).

---@class CountBasedTipTrigger
---@field count number? 

---@class CoverGraphicEffectData
--- Clips the CoverGraphicProcessionLayer.
---@field style CloudEffectStyle? 
---@field relative_to EffectRelativeTo? Where the effect mask is centered.
---@field distance_traveled_strength Vector? How much the pod's distance traveled moves the effect
---@field pod_movement_strength Vector? How much the pod's position moves the effect

---@class CoverGraphicProcessionLayer
--- Draws a layer of cloud texture covering the screen. It can fade in an out based on opacity and using the picture mask as gradient of areas which fade in soon or later. There are two important concepts...
---@field type "cover-graphic" 
---@field reference_group ProcessionLayerInheritanceGroupID? The group this layer belongs to, for inheritance.
---@field inherit_from ProcessionLayerInheritanceGroupID? Adds the final position value from given layer to this one.
---@field graphic ProcessionGraphic? Main texture of the layer.
---@field mask_graphic ProcessionGraphic? Opacity gradient of the layer.
---@field effect_graphic ProcessionGraphic? Used by certain effects.
---@field render_layer RenderLayer? 
---@field secondary_draw_order number? 
---@field is_cloud_effect_advanced boolean? Advanced cloud effect mask modifies the regular mask thresholds instead of being a flat multiplication of the resulting opacity.
---@field is_quad_texture boolean? The texture and mask are interpreted as four smaller textures that are randomly tiled.
---@field rotate_with_pod boolean? Add rotation of the pod to the cloud rotation.
---@field texture_relative_to EffectRelativeTo? Where the tiled texture is centered and rotated.
---@field distance_traveled_strength Vector? How much the pod's distance traveled moves the cloud coordinates
---@field pod_movement_strength Vector? How much the pod's position moves the cloud coordinates
---@field world_size Vector? Size the textures are scaled to in the world.
---@field effect CoverGraphicEffectData? Clips the graphic.
---@field alt_effect CoverGraphicEffectData? Clips the graphic.
---@field frames table<number, CoverGraphicProcessionLayerBezierControlPoint> Default values if unspecified: - opacity : 1.0 - rotation : 0.0 - effect_scale_min : 0.0 - effect_scale_max : 1.0 - effect_shift : {0, 0} - alt_effect_scale_min : 0.0 - alt_effect_scale_max : 1.0 - al...

---@class CoverGraphicProcessionLayerBezierControlPoint
--- One frame in time for a Bezier interpolation.
---@field timestamp MapTick? Mandatory if `opacity` or `rotation` or `effect_scale_min` or `effect_scale_max` is defined.
---@field opacity number? `opacity` and `opacity_t` interpolate a double smoothly over time.
---@field opacity_t number? Bidirectional tangent at the given timestamp.
---@field rotation number? `rotation` and `rotation_t` interpolate a double smoothly over time.
---@field rotation_t number? Bidirectional tangent at the given timestamp.
---@field effect_scale_min number? `effect_scale_min` and `effect_scale_min_t` interpolate a double smoothly over time.
---@field effect_scale_min_t number? Bidirectional tangent at the given timestamp.
---@field effect_scale_max number? `effect_scale_max` and `effect_scale_max_t` interpolate a double smoothly over time.
---@field effect_scale_max_t number? Bidirectional tangent at the given timestamp.
---@field alt_effect_scale_min number? `alt_effect_scale_min` and `alt_effect_scale_min_t` interpolate a double smoothly over time.
---@field alt_effect_scale_min_t number? Bidirectional tangent at the given timestamp.
---@field alt_effect_scale_max number? `alt_effect_scale_max` and `alt_effect_scale_max_t` interpolate a double smoothly over time.
---@field alt_effect_scale_max_t number? Bidirectional tangent at the given timestamp.
---@field effect_shift Vector? `effect_shift` and `effect_shift_t` interpolate a vector smoothly over time using `effect_shift_rate` and `effect_shift_rate_t` for a 0-1 rate curve. Vector value.
---@field effect_shift_t Vector? Vector tangent.
---@field effect_shift_rate number? Rate 0-1 value.
---@field effect_shift_rate_t number? Rate tangent.
---@field alt_effect_shift Vector? `alt_effect_shift` and `alt_effect_shift_t` interpolate a vector smoothly over time using `alt_effect_shift_rate` and `alt_effect_shift_rate_t` for a 0-1 rate curve. Vector value.
---@field alt_effect_shift_t Vector? Vector tangent.
---@field alt_effect_shift_rate number? Rate 0-1 value.
---@field alt_effect_shift_rate_t number? Rate tangent.
---@field offset Vector? `offset` and `offset_t` interpolate a vector smoothly over time using `offset_rate` and `offset_rate_t` for a 0-1 rate curve. Vector value.
---@field offset_t Vector? Vector tangent.
---@field offset_rate number? Rate 0-1 value.
---@field offset_rate_t number? Rate tangent.

---@class CraftFluidTechnologyTrigger
---@field type "craft-fluid" 
---@field fluid FluidID 
---@field amount number? 

---@class CraftItemTechnologyTrigger
---@field type "craft-item" 
---@field item ItemIDFilter 
---@field count ItemCountType? 

---@class CraftItemTipTrigger : CountBasedTipTrigger
---@field type "craft-item" 
---@field item ItemID? 
---@field event_type "crafting-of-single-item-ordered"|"crafting-of-multiple-items-ordered"|"crafting-finished" 
---@field consecutive boolean? Can only be used when `event_type` is `"crafting-finished"`.

---@class CraftingMachineGraphicsSet : WorkingVisualisations
---@field frozen_patch Sprite4Way? 
---@field circuit_connector_layer (RenderLayer|CircuitConnectorLayer)? Render layer(s) for all directions of the circuit connectors.
---@field circuit_connector_secondary_draw_order (number|CircuitConnectorSecondaryDrawOrder)? Secondary draw order(s) for all directions of the circuit connectors.
---@field animation_progress number? 
---@field reset_animation_when_frozen boolean? 
---@field water_reflection WaterReflectionDefinition? Only loaded if this graphics set is used in a property called `graphics_set`, refer to [EntityPrototype::water_reflection](prototype:EntityPrototype::water_reflection).

---@class CranePart
---@field orientation_shift number? Angle in radian, which is internally converted to a [RealOrientation](prototype:RealOrientation).
---@field is_contractible_by_cropping boolean? 
---@field should_scale_for_perspective boolean? 
---@field scale_to_fit_model boolean? 
---@field allow_sprite_rotation boolean? 
---@field snap_start number? 
---@field snap_end number? 
---@field snap_end_arm_extent_multiplier number? 
---@field name string? 
---@field dying_effect CranePartDyingEffect? 
---@field relative_position Vector3D? 
---@field relative_position_grappler Vector3D? 
---@field static_length Vector3D? 
---@field extendable_length Vector3D? 
---@field static_length_grappler Vector3D? 
---@field extendable_length_grappler Vector3D? 
---@field sprite Sprite? 
---@field rotated_sprite RotatedSprite? Only loaded if `sprite` is not defined.
---@field sprite_shadow Sprite? 
---@field rotated_sprite_shadow RotatedSprite? Only loaded if `sprite_shadow` is not defined.
---@field sprite_reflection Sprite? 
---@field rotated_sprite_reflection RotatedSprite? Only loaded if `sprite_reflection` is not defined.
---@field layer number? 

---@class CranePartDyingEffect
---@field particle_effect_linear_distance_step number? 
---@field explosion_linear_distance_step number? 
---@field particle_effects (CreateParticleTriggerEffectItem|table<number, CreateParticleTriggerEffectItem>)? 
---@field explosion ExplosionDefinition? 

---@class CraterPlacementDefinition
---@field minimum_segments_to_place number? 
---@field segment_probability number? 
---@field segments table<number, CraterSegment> 

---@class CraterSegment
---@field orientation number 
---@field offset Vector 

---@class CreateAsteroidChunkEffectItem : TriggerEffectItem
---@field type "create-asteroid-chunk" 
---@field asteroid_name AsteroidChunkID 
---@field offset_deviation BoundingBox? 
---@field offsets table<number, Vector> 

---@class CreateDecorativesTriggerEffectItem : TriggerEffectItem
---@field type "create-decorative" 
---@field decorative DecorativeID 
---@field spawn_max number 
---@field spawn_min_radius number 
---@field spawn_max_radius number Must be less than 24.
---@field spawn_min number? 
---@field radius_curve number? 
---@field apply_projection boolean? 
---@field spread_evenly boolean? 

---@class CreateEntityTriggerEffectItem : TriggerEffectItem
---@field type "create-entity" 
---@field entity_name EntityID The name of the entity that should be created.
---@field offset_deviation BoundingBox? 
---@field trigger_created_entity boolean? If `true`, the [on_trigger_created_entity](runtime:on_trigger_created_entity) event will be raised.
---@field check_buildability boolean? 
---@field show_in_tooltip boolean? 
---@field only_when_visible boolean? Create the entity only when they are within a 200 tile range of any connected player.
---@field tile_collision_mask CollisionMaskConnector? Entity creation will not occur if any tile matches the collision condition. Defaults to no collisions.
---@field offsets table<number, Vector> If multiple offsets are specified, multiple entities are created. The projectile of the [Distractor capsule](https://wiki.factorio.com/Distractor_capsule) uses this property to spawn three Distractors...
---@field as_enemy boolean? If true, creates the entity as a member of the enemy force. If the surface.no_enemies_mode is true, the entity will not be created.
---@field ignore_no_enemies_mode boolean? If true and `as_enemy` is true, allows the entity to be created even if the current surface.no_enemies_mode is true.
---@field find_non_colliding_position boolean? 
---@field abort_if_over_space boolean? 
---@field non_colliding_search_radius number? 
---@field non_colliding_search_precision number? 
---@field non_colliding_fail_result Trigger? Only loaded if `find_non_colliding_position` is defined.
---@field protected boolean? The result entity will be protected from automated attacks of enemies.

---@class CreateExplosionTriggerEffectItem : CreateEntityTriggerEffectItem
---@field type "create-explosion" 
---@field max_movement_distance number? 
---@field max_movement_distance_deviation number? 
---@field inherit_movement_distance_from_projectile boolean? 
---@field cycle_while_moving boolean? 

---@class CreateFireTriggerEffectItem : CreateEntityTriggerEffectItem
---@field type "create-fire" 
---@field initial_ground_flame_count number? 

---@class CreateGhostOnEntityDeathModifier : BoolModifier
---@field type "create-ghost-on-entity-death" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class CreateParticleTriggerEffectItem : TriggerEffectItem
---@field type "create-particle" 
---@field particle_name ParticleID 
---@field initial_height number 
---@field offset_deviation SimpleBoundingBox? 
---@field show_in_tooltip boolean? 
---@field tile_collision_mask CollisionMaskConnector? 
---@field offsets table<number, Vector> 
---@field initial_height_deviation number? 
---@field initial_vertical_speed number? 
---@field initial_vertical_speed_deviation number? 
---@field speed_from_center number? 
---@field speed_from_center_deviation number? 
---@field frame_speed number? 
---@field frame_speed_deviation number? 
---@field movement_multiplier number? 
---@field tail_length number? Silently capped to a maximum of 100.
---@field tail_length_deviation number? Silently capped to a maximum of 100.
---@field tail_width number? 
---@field rotate_offsets boolean? 
---@field only_when_visible boolean? Create the particle only when they are within a 200 tile range of any connected player.
---@field apply_tile_tint ("primary"|"secondary")? 
---@field tint Color? Only loaded if `apply_tile_tint` is not defined.

---@class CreateSmokeTriggerEffectItem : CreateEntityTriggerEffectItem
---@field type "create-smoke" 
---@field initial_height number? 
---@field speed Vector? 
---@field speed_multiplier number? 
---@field speed_multiplier_deviation number? 
---@field starting_frame number? 
---@field starting_frame_deviation number? 
---@field speed_from_center number? 
---@field speed_from_center_deviation number? 

---@class CreateSpacePlatformTechnologyTrigger
---@field type "create-space-platform" 

---@class CreateStickerTriggerEffectItem : TriggerEffectItem
---@field type "create-sticker" 
---@field sticker EntityID Name of a [StickerPrototype](prototype:StickerPrototype) that should be created.
---@field show_in_tooltip boolean? 
---@field trigger_created_entity boolean? If `true`, [on_trigger_created_entity](runtime:on_trigger_created_entity) will be triggered when the sticker is created.

---@class CreateTrivialSmokeEffectItem : TriggerEffectItem
---@field type "create-trivial-smoke" 
---@field smoke_name TrivialSmokeID 
---@field offset_deviation BoundingBox? 
---@field offsets table<number, Vector> 
---@field initial_height number? 
---@field max_radius number? 
---@field speed Vector? 
---@field speed_multiplier number? 
---@field speed_multiplier_deviation number? 
---@field starting_frame number? 
---@field starting_frame_deviation number? 
---@field speed_from_center number? 
---@field speed_from_center_deviation number? 
---@field only_when_visible boolean? 

---@class CursorBoxSpecification
---@field regular table<number, BoxSpecification> 
---@field multiplayer_selection table<number, BoxSpecification> 
---@field not_allowed table<number, BoxSpecification> 
---@field copy table<number, BoxSpecification> 
---@field electricity table<number, BoxSpecification> 
---@field logistics table<number, BoxSpecification> 
---@field pair table<number, BoxSpecification> 
---@field train_visualization table<number, BoxSpecification> 
---@field blueprint_snap_rectangle table<number, BoxSpecification> 
---@field spidertron_remote_selected table<number, BoxSpecification> 
---@field spidertron_remote_to_be_selected table<number, BoxSpecification> 

---@class CursorBoxType
--- One of the following values:

---@class CustomTooltipField
--- Allows to add extra description items to the tooltip.
---@field name LocalisedString 
---@field value LocalisedString 
---@field quality_header string? 
---@field quality_values table<QualityID, LocalisedString> Custom values per quality level. If a value is not provided for a specific quality, [CustomTooltipField::value](prototype:CustomTooltipField::value) will be used instead.
---@field order number? Ordering within all description items (modded and un-modded). Items with smaller order values are shown above items with larger values.
---@field show_in_factoriopedia boolean? 
---@field show_in_tooltip boolean? 

---@class CyclicSound
--- Used by [BaseAttackParameters](prototype:BaseAttackParameters) to play a sound during the attack.
---@field begin_sound Sound? Played once at the beginning of the overall cyclic sound.
---@field middle_sound Sound? Played repeatedly after the begin_sound was played.
---@field end_sound Sound? Played once when the overall cyclic sound is requested to end.

---@class DamageEntityTriggerEffectItem : TriggerEffectItem
---@field type "damage" 
---@field damage DamageParameters 
---@field apply_damage_to_trees boolean? 
---@field vaporize boolean? If `true`, no corpse for killed entities will be created.
---@field use_substitute boolean? 
---@field lower_distance_threshold number? 
---@field upper_distance_threshold number? 
---@field lower_damage_modifier number? 
---@field upper_damage_modifier number? 

---@class DamageParameters
--- Used to specify what type of damage and how much damage something deals.
---@field amount number 
---@field type DamageTypeID The type of damage. See [here](https://wiki.factorio.com/Data.raw#damage-type) for a list of built-in types, and [DamageType](prototype:DamageType) for creating custom types.

---@class DamageTileTriggerEffectItem : TriggerEffectItem
---@field type "damage-tile" 
---@field damage DamageParameters 
---@field radius number? 

---@class DamageTypeFilters
---@field types DamageTypeID|table<number, DamageTypeID> The damage types to filter for.
---@field whitelist boolean? Whether this is a whitelist or a blacklist of damage types. Defaults to being a blacklist.

---@alias DamageTypeID string
--- The name of a [DamageType](prototype:DamageType).

---@class Data
--- The data table is read by the game to load all prototypes. At the end of the prototype stage, the data table is loaded by the game engine and the format of the prototypes is validated. Any extra prope...
---@field raw table<string, table<string, AnyPrototype>> A dictionary of prototype types to values that themselves are dictionaries of prototype names to specific prototypes. This means that individual prototypes can be accessed with `local prototype = data...
---@field extend DataExtendMethod The primary way to add prototypes to the data table.
---@field is_demo boolean Set by the game based on whether the demo or retail version is running. Should not be used by mods.

---@alias DataExtendMethod any
--- The data.extend method. It's the primary way to add prototypes to the data table. The method has two positional function parameters: - `self` :: [Data](prototype:Data)?: Usually provided by calling `d...

---@class DaytimeColorLookupTable
--- The first member of the tuple states at which time of the day the LUT should be used. If the current game time is between two values defined in the color lookup that have different LUTs, the color is ...

---@class DeconstructionTimeToLiveModifier : SimpleModifier
---@field type "deconstruction-time-to-live" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@alias DecorativeID string
--- The name of a [DecorativePrototype](prototype:DecorativePrototype).

---@class DelayedTriggerDelivery : TriggerDeliveryItem
---@field type "delayed" 
---@field delayed_trigger ActiveTriggerID 

---@class DependenciesMetTipTrigger
--- This trigger is considered fulfilled when the [TipsAndTricksItem::dependencies](prototype:TipsAndTricksItem::dependencies) are fulfilled.
---@field type "dependencies-met" 

---@class DestroyCliffsCapsuleAction
---@field type "destroy-cliffs" 
---@field attack_parameters AttackParameters 
---@field radius number 
---@field timeout number? 
---@field play_sound_on_failure boolean? 
---@field uses_stack boolean? Whether using the capsule consumes an item from the stack.

---@class DestroyCliffsTriggerEffectItem : TriggerEffectItem
---@field type "destroy-cliffs" 
---@field radius number 
---@field explosion_at_trigger EntityID? Entity created at trigger location every time trigger executes.
---@field explosion_at_cliff EntityID? Entity created at cliff location when a cliff is destroyed.

---@class DestroyDecorativesTriggerEffectItem : TriggerEffectItem
---@field type "destroy-decoratives" 
---@field radius number 
---@field from_render_layer RenderLayer? 
---@field to_render_layer RenderLayer? 
---@field include_soft_decoratives boolean? Soft decoratives are those where [DecorativePrototype::grows_through_rail_path](prototype:DecorativePrototype::grows_through_rail_path) is `true`.
---@field include_decals boolean? 
---@field invoke_decorative_trigger boolean? 
---@field decoratives_with_trigger_only boolean? If `true`, only decoratives with a [DecorativePrototype::trigger_effect](prototype:DecorativePrototype::trigger_effect) will be destroyed.

---@class DifficultySettings
---@field technology_price_multiplier number? Must be >= 0.001 and <= 1000.
---@field spoil_time_modifier number? Must be >= 0.01 and <= 100.

---@class DirectTriggerItem : TriggerItem
---@field type "direct" 
---@field filter_enabled boolean? 

---@class DirectionShift
---@field north Vector? 
---@field east Vector? 
---@field south Vector? 
---@field west Vector? 

---@class DirectionString
--- One of the 16 directions, specified with a string.

---@class DoubleSliderStyleSpecification : SliderStyleSpecification
---@field type "double_slider_style" 

---@class DropDownStyleSpecification : BaseStyleSpecification
---@field type "dropdown_style" 
---@field button_style ButtonStyleSpecification? 
---@field icon Sprite? 
---@field list_box_style ListBoxStyleSpecification? 
---@field selector_and_title_spacing number? 
---@field opened_sound Sound? 

---@class DropItemTipTrigger : CountBasedTipTrigger
---@field type "drop-item" 
---@field drop_into_entity boolean? 

---@class Effect
--- When applied to [modules](prototype:ModulePrototype), the resulting effect is a sum of all module effects, multiplied through calculations: `(1 + sum module effects)`, or `(0 + sum)` for productivity....
---@field consumption EffectValue? Multiplier to energy used during operation (not idle/drain use). The minimum possible sum is -80%.
---@field speed EffectValue? Modifier to crafting speed, research speed, etc. The minimum possible sum is -80%.
---@field productivity EffectValue? Multiplied against work completed, adds to the bonus results of operating. E.g. an extra crafted recipe or immediate research bonus. The minimum possible sum is 0%.
---@field pollution EffectValue? Multiplier to the pollution factor of an entity's pollution during use. The minimum possible sum is -80%.
---@field quality EffectValue? Adds a bonus chance to increase a product's quality. The minimum possible sum is 0%. The quality effect is is multiplied by [QualityPrototype::next_probability](prototype:QualityPrototype::next_probab...

---@class EffectReceiver
---@field base_effect Effect? 
---@field uses_module_effects boolean? 
---@field uses_beacon_effects boolean? 
---@field uses_surface_effects boolean? Controls whether [LuaSurface::global_effect](runtime:LuaSurface::global_effect) affects this receiver.

---@class EffectRelativeTo
--- Identifies what [CloudEffectStyle](prototype:CloudEffectStyle) refers to.

---@class EffectTexture : SpriteSource

---@class EffectTypeLimitation
--- A list of [module](prototype:ModulePrototype) effects, or just a single effect. Modules with other effects cannot be used on the machine. This means that both effects from modules and from surrounding...

---@alias EffectValue float
--- Precision is ignored beyond two decimals - `0.567` results in `0.56` and means 56% etc. Values can range from `-327.68` to `327.67`. Numbers outside of this range will wrap around. Quality values are ...

---@class EffectVariation

---@class ElectricEnergySource : BaseEnergySource
---@field type "electric" 
---@field buffer_capacity Energy? How much energy this entity can hold.
---@field usage_priority ElectricUsagePriority 
---@field input_flow_limit Energy? The rate at which energy can be taken, from the network, to refill the energy buffer. `0` means no transfer.
---@field output_flow_limit Energy? The rate at which energy can be provided, to the network, from the energy buffer. `0` means no transfer.
---@field drain Energy? How much energy (per second) will be continuously removed from the energy buffer. In-game, this is shown in the tooltip as "Min. [Minimum] Consumption". Applied as a constant consumption-per-tick, eve...

---@class ElectricUsagePriority
--- Used to specify priority of energy usage in the [electric system](https://wiki.factorio.com/Electric_system).

---@class ElementImageSet
--- If this is loaded as a single ElementImageSetLayer, it gets used as `base`.
---@field base ElementImageSetLayer? 
---@field shadow ElementImageSetLayer? 
---@field glow ElementImageSetLayer? 

---@class ElementImageSetLayer
--- If this is loaded as a Sprite, it gets used as `center`.
---@field draw_type ("inner"|"outer")? Defines whether the border should be drawn inside the widget, which affects the padding and content size of the widget, or outside of the widget which doesn't affect size. The outer draw type is most ...
---@field type ("none"|"composition")? 
---@field tint Color? Only loaded if `type` is `"composition"`.
---@field center Sprite? Only loaded if `type` is `"composition"`.
---@field left Sprite? Only loaded if `type` is `"composition"`.
---@field left_top Sprite? Only loaded if `type` is `"composition"`.
---@field left_bottom Sprite? Only loaded if `type` is `"composition"`.
---@field right Sprite? Only loaded if `type` is `"composition"`.
---@field right_top Sprite? Only loaded if `type` is `"composition"`.
---@field right_bottom Sprite? Only loaded if `type` is `"composition"`.
---@field top Sprite? Only loaded if `type` is `"composition"`.
---@field bottom Sprite? Only loaded if `type` is `"composition"`.
---@field corner_size (number|(number, number))? If this is a tuple, the first member of the tuple is width and the second is height. Otherwise the size is both width and height. Only loaded if `type` is `"composition"`.
---@field filename FileName? Only loaded if `corner_size` is defined. Only loaded if `type` is `"composition"`.
---@field position MapPosition? Mandatory if `corner_size` is defined. Only loaded if `type` is `"composition"`.
---@field load_in_minimal_mode boolean? Only loaded if `corner_size` is defined. Only loaded if `type` is `"composition"`.
---@field top_width SpriteSizeType? Only loaded if `corner_size` is defined. Only loaded if `type` is `"composition"`.
---@field bottom_width SpriteSizeType? Only loaded if `corner_size` is defined. Only loaded if `type` is `"composition"`.
---@field left_height SpriteSizeType? Only loaded if `corner_size` is defined. Only loaded if `type` is `"composition"`.
---@field right_height SpriteSizeType? Only loaded if `corner_size` is defined. Only loaded if `type` is `"composition"`.
---@field center_width SpriteSizeType? Only loaded if `corner_size` is defined. Only loaded if `type` is `"composition"`.
---@field center_height SpriteSizeType? Only loaded if `corner_size` is defined. Only loaded if `type` is `"composition"`.
---@field scale number? Only loaded if `corner_size` is defined. Only loaded if `type` is `"composition"`.
---@field top_border number? Only loaded if `type` is `"composition"`.
---@field right_border number? Only loaded if `type` is `"composition"`.
---@field bottom_border number? Only loaded if `type` is `"composition"`.
---@field left_border number? Only loaded if `type` is `"composition"`.
---@field border number? Sets `top_border`, `right_border`, `bottom_border` and `left_border`. Only loaded if `corner_size` is not defined. Only loaded if `type` is `"composition"`.
---@field stretch_monolith_image_to_size boolean? Only loaded if `type` is `"composition"`.
---@field left_tiling boolean? Tiling is used to make a side (not corner) texture repeat instead of being stretched.
---@field right_tiling boolean? 
---@field top_tiling boolean? 
---@field bottom_tiling boolean? 
---@field center_tiling_vertical boolean? 
---@field center_tiling_horizontal boolean? 
---@field overall_tiling_horizontal_size number? Overall tiling is used to make the overall texture repeat instead of being stretched.
---@field overall_tiling_horizontal_spacing number? 
---@field overall_tiling_horizontal_padding number? 
---@field overall_tiling_vertical_size number? 
---@field overall_tiling_vertical_spacing number? 
---@field overall_tiling_vertical_padding number? 
---@field custom_horizontal_tiling_sizes table<number, number> 
---@field opacity number? 
---@field background_blur boolean? 
---@field background_blur_sigma number? 
---@field top_outer_border_shift number? 
---@field bottom_outer_border_shift number? 
---@field right_outer_border_shift number? 
---@field left_outer_border_shift number? 

---@class EmptyWidgetStyleSpecification : BaseStyleSpecification
---@field type "empty_widget_style" 
---@field graphical_set ElementImageSet? 

---@class EnemyEvolutionSettings
---@field enabled boolean 
---@field time_factor number Percentual increase in the evolution factor for every second (60 ticks)
---@field destroy_factor number Percentual increase in the evolution factor for every destroyed spawner
---@field pollution_factor number Percentual increase in the evolution factor for 1 pollution unit

---@class EnemyExpansionSettings
---@field enabled boolean 
---@field max_expansion_distance number Distance in chunks from the furthest base around. This prevents expansions from reaching too far into the player's territory.
---@field friendly_base_influence_radius number 
---@field enemy_building_influence_radius number 
---@field building_coefficient number 
---@field other_base_coefficient number 
---@field neighbouring_chunk_coefficient number 
---@field neighbouring_base_chunk_coefficient number 
---@field max_colliding_tiles_coefficient number A chunk has to have at most this much percent unbuildable tiles for it to be considered a candidate. This is to avoid chunks full of water to be marked as candidates.
---@field settler_group_min_size number Size of the group that goes to build new base (the game interpolates between min size and max size based on evolution factor).
---@field settler_group_max_size number 
---@field min_expansion_cooldown number Ticks to expand to a single position for a base is used. Cooldown is calculated as follows: `cooldown = lerp(max_expansion_cooldown, min_expansion_cooldown, -e^2 + 2 * e)` where `lerp` is the linear i...
---@field max_expansion_cooldown number 

---@class EnemySpawnerAbsorption
---@field absolute number 
---@field proportional number 

---@class EnemySpawnerGraphicsSet
---@field animations AnimationVariations? 
---@field underwater_animations AnimationVariations? 
---@field underwater_layer_offset number? 
---@field water_effect_map_animations AnimationVariations? 
---@field integration SpriteVariations? 
---@field random_animation_offset boolean? 
---@field water_reflection WaterReflectionDefinition? Refer to [EntityPrototype::water_reflection](prototype:EntityPrototype::water_reflection).

---@alias Energy string
--- Specifies an amount of electric energy in joules, or electric energy per time in watts. Internally, the input in `Watt` or `Joule/second` is always converted into `Joule/tick`, where 1 second is equal...

---@class EnergySource
--- Loaded as one of the [BaseEnergySource](prototype:BaseEnergySource) extensions, based on the value of the `type` key.

---@class EnterVehicleTipTrigger : CountBasedTipTrigger
---@field type "enter-vehicle" 
---@field vehicle EntityID? 
---@field match_type_only boolean? 

---@class EntityBuildAnimationPiece
--- A single tiles worth of animations used when building entities.
---@field top Animation The animation must have a total of 32 frames.
---@field body Animation The animation must have a total of 32 frames.

---@class EntityBuildAnimations
--- A set of animations used when building entities on space platforms. All EntityBuildAnimationPieces must have the same animation speed.
---@field back_left EntityBuildAnimationPiece 
---@field back_right EntityBuildAnimationPiece 
---@field front_left EntityBuildAnimationPiece 
---@field front_right EntityBuildAnimationPiece 

---@alias EntityID string
--- The name of an [EntityPrototype](prototype:EntityPrototype).

---@class EntityIDFilter
---@field name EntityID 
---@field quality QualityID? 
---@field comparator ComparatorString? Only loaded if `quality` is defined.

---@class EntityPrototypeFlags
--- An array containing the following values. If an entity is a [building](runtime:LuaEntityPrototype::is_building) and has the `"player-creation"` flag set, it is considered for multiple enemy/unit behav...

---@class EntityRendererSearchBoxLimits
--- How far (in tiles) entities should be rendered outside the visible area of the screen.
---@field left number Min value 6, max value 15. Min value 6 to compensate for shadows.
---@field top number Min value 3, max value 15.
---@field right number Min value 3, max value 15.
---@field bottom number Min value 4, max value 15. Min value 4 to compensate for tall entities like electric poles.

---@class EntityStatus

---@class EntityTransferTipTrigger : CountBasedTipTrigger
---@field type "entity-transfer" 
---@field transfer ("in"|"out")? 

---@alias EquipmentCategoryID string
--- The name of an [EquipmentCategory](prototype:EquipmentCategory).

---@alias EquipmentGridID string
--- The name of an [EquipmentGridPrototype](prototype:EquipmentGridPrototype).

---@alias EquipmentID string
--- The name of an [EquipmentPrototype](prototype:EquipmentPrototype).

---@class EquipmentShape
--- The shape and dimensions of an equipment module.
---@field width number 
---@field height number 
---@field type "full"|"manual" The shape. When using "manual", `points` must be defined.
---@field points table<number, table<number, number>> Only used when when `type` is `"manual"`. Each inner array is a "position" inside width×height of the equipment. Each positions that is defined is a filled squares of the equipment shape. `{0, 0}` is ...

---@class ExplosionDefinition
---@field name EntityID 
---@field offset Vector? 

---@class Fade : Attenuation
---@field from ControlPoint? 
---@field to ControlPoint? 

---@class Fades
---@field fade_in Fade? At least one of `fade_in`and `fade_out` needs to be defined.
---@field fade_out Fade? At least one of `fade_in`and `fade_out` needs to be defined.

---@class FastBeltBendTipTrigger : CountBasedTipTrigger
---@field type "fast-belt-bend" 

---@class FastReplaceTipTrigger : CountBasedTipTrigger
---@field type "fast-replace" 
---@field source EntityID? 
---@field target EntityID? 
---@field match_type_only boolean? 

---@class FeatureFlags
--- A dictionary of feature flags and their status. It can be used to adjust prototypes based on whether the feature flags are enabled. It is accessible through the global object named `feature_flags`.
---@field quality boolean 
---@field rail_bridges boolean 
---@field space_travel boolean 
---@field spoiling boolean 
---@field freezing boolean 
---@field segmented_units boolean 
---@field expansion_shaders boolean 

---@alias FileName string
--- A slash `"/"` is always used as the directory delimiter. A path always begins with the specification of a root, which can be one of three formats: - **core**: A path starting with `__core__` will acce...

---@class FlipEntityTipTrigger : CountBasedTipTrigger
---@field type "flip-entity" 

---@class FlowStyleSpecification : BaseStyleSpecification
---@field type "flow_style" 
---@field max_on_row number? 
---@field horizontal_spacing number? 
---@field vertical_spacing number? 

---@alias FluidAmount double
--- A fluid amount. The amount is stored as a fixed-size signed 64 bit integer, with 24 bits reserved for decimal precision, meaning the smallest value step is `1/2^24`.

---@class FluidBox
--- Used to set the fluid amount an entity can hold, as well as the connection points for pipes leading into and out of the entity. Entities can have multiple fluidboxes. These can be part of a [FluidEner...
---@field volume FluidAmount Must be greater than 0.
---@field pipe_connections table<number, PipeConnectionDefinition> Connection points to connect to other fluidboxes. This is also marked as blue arrows in alt mode. Fluid may flow in or out depending on the `type` field of each connection. Connection points may depen...
---@field filter FluidID? Can be used to specify which fluid is allowed to enter this fluid box. See [here](https://forums.factorio.com/viewtopic.php?f=28&t=46302).
---@field render_layer RenderLayer? 
---@field draw_only_when_connected boolean? 
---@field hide_connection_info boolean? Hides the blue input/output arrows and icons at each connection point.
---@field volume_reservation_fraction number? A fraction of the volume that will be "reserved" and cannot be removed by flow operations. This does nothing if the fluidbox is part of a fluid segment.
---@field pipe_covers Sprite4Way? The pictures to show when no fluid box is connected to this one.
---@field pipe_covers_frozen Sprite4Way? 
---@field pipe_picture Sprite4Way? 
---@field pipe_picture_frozen Sprite4Way? 
---@field mirrored_pipe_picture Sprite4Way? Pipe picture variation used when owner machine is flipped. If no picture is loaded, pipe_picture is used instead.
---@field mirrored_pipe_picture_frozen Sprite4Way? Frozen pipe picture variation used when owner machine is flipped. If no picture is loaded, pipe_picture_frozen is used instead.
---@field minimum_temperature number? The minimum temperature allowed into the fluidbox. Only applied if a `filter` is specified.
---@field maximum_temperature number? The maximum temperature allowed into the fluidbox. Only applied if a `filter` is specified.
---@field max_pipeline_extent number? The max extent that a pipeline with this fluidbox can span. A given pipeline's extent is calculated as the min extent of all the fluidboxes that comprise it.
---@field production_type ProductionType? 
---@field secondary_draw_order number? Set the secondary draw order for all orientations. Used to determine render order for sprites with the same `render_layer` in the same position. Sprites with a higher `secondary_draw_order` are drawn ...
---@field secondary_draw_orders FluidBoxSecondaryDrawOrders? Set the secondary draw order for each orientation. Used to determine render order for sprites with the same `render_layer` in the same position. Sprites with a higher `secondary_draw_order` are drawn ...
---@field always_draw_covers boolean? Defaults to true if `pipe_picture` is not defined, otherwise defaults to false.
---@field enable_working_visualisations table<number, string> Array of the [WorkingVisualisation::name](prototype:WorkingVisualisation::name) of working visualisations to enable when this fluidbox is present. If `draw_only_when_connected` is `true`, then the wor...

---@alias FluidBoxLinkedConnectionID uint32

---@class FluidBoxSecondaryDrawOrders
---@field north number? 
---@field east number? 
---@field south number? 
---@field west number? 

---@class FluidEnergySource : BaseEnergySource
---@field type "fluid" 
---@field fluid_box FluidBox All standard fluid box configurations are acceptable, but the type must be `"input"` or `"input-output"` to function correctly. `scale_fluid_usage = true`, `fluid_usage_per_tick`, or a filter on the f...
---@field smoke table<number, SmokeSource> 
---@field light_flicker LightFlickeringDefinition? 
---@field effectivity number? `1` means 100% effectivity. Must be greater than `0`. Multiplier of the energy output.
---@field burns_fluid boolean? If set to `true`, the available power output is based on the [FluidPrototype::fuel_value](prototype:FluidPrototype::fuel_value). Otherwise, the available power output will be based on the fluid temper...
---@field scale_fluid_usage boolean? If set to `true`, the energy source will consume as much fluid as required to produce the desired power, otherwise it will consume as much as it is allowed to, wasting any excess.
---@field destroy_non_fuel_fluid boolean? Property is only used when `burns_fluid` is `true` and the fluid has a [fuel_value](prototype:FluidPrototype::fuel_value) of `0`, or when `burns_fluid` is `false` and the fluid is at its `default_temp...
---@field fluid_usage_per_tick FluidAmount? The number of fluid units the energy source uses per tick. If used with `scale_fluid_usage`, this specifies the maximum. If this value is not set, `scale_energy_usage` is `false` and a fluid box filte...
---@field maximum_temperature number? `0` means unlimited maximum temperature. If this is non-zero while `scale_fluid_usage` is `false` and `fluid_usage_per_tick` is not specified, the game will use this value to calculate `fluid_usage_pe...

---@class FluidFlowDirection

---@alias FluidID string
--- The name of a [FluidPrototype](prototype:FluidPrototype).

---@class FluidIngredientPrototype
--- A fluid ingredient definition.
---@field type "fluid" 
---@field name FluidID The name of a [FluidPrototype](prototype:FluidPrototype).
---@field amount FluidAmount Can not be `<= 0`.
---@field temperature number? Sets the expected temperature of the fluid ingredient.
---@field minimum_temperature number? If `temperature` is not set, this sets the expected minimum temperature of the fluid ingredient.
---@field maximum_temperature number? If `temperature` is not set, this sets the expected maximum temperature of the fluid ingredient.
---@field ignored_by_stats FluidAmount? Amount that should not be included in the consumption statistics, typically with a matching product having the same amount set as [ignored_by_stats](prototype:FluidProductPrototype::ignored_by_stats).
---@field fluidbox_index number? Used to specify which [CraftingMachinePrototype::fluid_boxes](prototype:CraftingMachinePrototype::fluid_boxes) this ingredient should use. It will use this one fluidbox. The index is 1-based and separ...
---@field fluidbox_multiplier number? Used to set crafting machine fluidbox volumes. Must be at least 1.

---@class FluidProductPrototype
--- A fluid product definition.
---@field type "fluid" 
---@field name FluidID The name of a [FluidPrototype](prototype:FluidPrototype).
---@field amount FluidAmount? Can not be `< 0`.
---@field amount_min FluidAmount? Only loaded, and mandatory if `amount` is not defined. Can not be `< 0`.
---@field amount_max FluidAmount? Only loaded, and mandatory if `amount` is not defined. If set to a number that is less than `amount_min`, the game will use `amount_min` instead.
---@field probability number? Value between 0 and 1, `0` for 0% chance and `1` for 100% chance. The effect of probability is no product, or a linear distribution on [min, max]. For a recipe with probability `p`, amount_min `min`, ...
---@field ignored_by_stats FluidAmount? Amount that should not be included in the fluid production statistics, typically with a matching ingredient having the same amount set as [ignored_by_stats](prototype:FluidIngredientPrototype::ignored...
---@field ignored_by_productivity FluidAmount? Amount that should be deducted from any productivity induced bonus crafts. This value can safely be set larger than the maximum expected craft amount, any excess is ignored. This value is ignored when...
---@field temperature number? The temperature of the fluid product.
---@field fluidbox_index number? Used to specify which [CraftingMachinePrototype::fluid_boxes](prototype:CraftingMachinePrototype::fluid_boxes) this product should use. It will use this one fluidbox. The index is 1-based and separate...
---@field show_details_in_recipe_tooltip boolean? When hovering over a recipe in the crafting menu the recipe tooltip will be shown. An additional item tooltip will be shown for every product, as a separate tooltip, if the item tooltip has a descript...

---@class FluidWagonConnectorGraphics
---@field load_animations PumpConnectorGraphics 
---@field unload_animations PumpConnectorGraphics 

---@class FogEffectProperties
---@field fog_type ("vulcanus"|"gleba")? `gleba` type is rendered per chunk and opacity of fog depends on count of tiles with [lowland_fog](prototype:TilePrototype::lowland_fog) set to `true` on the chunk.
---@field shape_noise_texture EffectTexture 
---@field detail_noise_texture EffectTexture 
---@field color1 Color? 
---@field color2 Color? 
---@field tick_factor number? 

---@class FogMaskShapeDefinition
---@field rect SimpleBoundingBox 
---@field falloff number? 

---@class FollowerRobotLifetimeModifier : SimpleModifier
---@field type "follower-robot-lifetime" 
---@field infer_icon boolean? If set to `false`, use the icon from [UtilitySprites](prototype:UtilitySprites) for this technology effect icon.
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class FootprintParticle
---@field tiles table<number, TileID> The tiles this footprint particle is shown on when the player walks over them.
---@field particle_name ParticleID? The name of the particle that should be created when the character walks on the defined tiles.
---@field use_as_default boolean? Whether this footprint particle should be the default particle that is used for `tiles` that don't have an associated footprint particle.

---@class FootstepTriggerEffectItem : CreateParticleTriggerEffectItem
---@field tiles table<number, TileID> 
---@field actions table<number, CreateParticleTriggerEffectItem> Can be used to specify multiple CreateParticleTriggerEffectItems. If this property is defined, all properties inherited from CreateParticleTriggerEffectItem are ignored.
---@field use_as_default boolean? When `true`, the trigger(s) defined in `actions` are the default triggers for tiles that don't have an associated footstep particle trigger. (ie. don't show up in one of the "tiles" lists).

---@class FootstepTriggerEffectList

---@class ForceCondition

---@class FrameStyleSpecification : BaseStyleSpecification
---@field type "frame_style" 
---@field graphical_set ElementImageSet? 
---@field horizontal_flow_style HorizontalFlowStyleSpecification? 
---@field vertical_flow_style VerticalFlowStyleSpecification? 
---@field header_flow_style HorizontalFlowStyleSpecification? 
---@field header_filler_style EmptyWidgetStyleSpecification? 
---@field title_style LabelStyleSpecification? 
---@field use_header_filler boolean? 
---@field drag_by_title boolean? 
---@field header_background ElementImageSet? 
---@field background_graphical_set ElementImageSet? 
---@field border BorderImageSet? 

---@class FrequencySizeRichness
---@field frequency MapGenSize? 
---@field size MapGenSize? 
---@field richness MapGenSize? 

---@alias FuelCategoryID string
--- The name of a [FuelCategory](prototype:FuelCategory).

---@class FusionGeneratorDirectionGraphicsSet
---@field animation Animation? 
---@field working_light Animation? 
---@field fusion_effect_uv_map Sprite? 
---@field fluid_input_graphics table<number, FusionGeneratorFluidInputGraphics> The amount of items in this array has to match the amount of [input fluid connections](prototype:FusionGeneratorPrototype::input_fluid_box). Empty tables can be used as items to fulfill this requireme...

---@class FusionGeneratorFluidInputGraphics
---@field sprite Sprite? 
---@field working_light Sprite? 
---@field fusion_effect_uv_map Sprite? 

---@class FusionGeneratorGraphicsSet
---@field north_graphics_set FusionGeneratorDirectionGraphicsSet 
---@field east_graphics_set FusionGeneratorDirectionGraphicsSet 
---@field south_graphics_set FusionGeneratorDirectionGraphicsSet 
---@field west_graphics_set FusionGeneratorDirectionGraphicsSet 
---@field render_layer RenderLayer? 
---@field light LightDefinition? 
---@field glow_color Color? 
---@field water_reflection WaterReflectionDefinition? Refer to [EntityPrototype::water_reflection](prototype:EntityPrototype::water_reflection).

---@class FusionReactorConnectionGraphics
---@field pictures Animation? 
---@field working_light_pictures Animation? 
---@field fusion_effect_uv_map Sprite? 

---@class FusionReactorGraphicsSet
---@field structure Sprite4Way? 
---@field render_layer RenderLayer? 
---@field default_fuel_glow_color Color? 
---@field light LightDefinition? 
---@field working_light_pictures Sprite4Way? 
---@field use_fuel_glow_color boolean? 
---@field fusion_effect_uv_map Sprite? 
---@field connections_graphics table<number, FusionReactorConnectionGraphics> 
---@field direction_to_connections_graphics table<DirectionString, table<number, number>> 
---@field plasma_category NeighbourConnectableConnectionCategory Cannot be an empty string.
---@field water_reflection WaterReflectionDefinition? Refer to [EntityPrototype::water_reflection](prototype:EntityPrototype::water_reflection).

---@class GameControllerVibrationData
---@field low_frequency_vibration_intensity number? Vibration intensity must be between 0 and 1.
---@field high_frequency_vibration_intensity number? Vibration intensity must be between 0 and 1.
---@field duration number? Duration in milliseconds.
---@field play_for PlayFor? 

---@class GameViewSettings
---@field default_show_value boolean? If this is defined then it sets the default value for all other properties.
---@field show_controller_gui boolean? 
---@field show_minimap boolean? 
---@field show_research_info boolean? 
---@field show_entity_info boolean? 
---@field show_alert_gui boolean? 
---@field update_entity_selection boolean? 
---@field show_rail_block_visualisation boolean? 
---@field show_side_menu boolean? 
---@field show_map_view_options boolean? 
---@field show_entity_tooltip boolean? 
---@field show_quickbar boolean? 
---@field show_shortcut_bar boolean? 
---@field show_crafting_queue boolean? 
---@field show_tool_bar boolean? 
---@field show_hotkey_suggestions boolean? 
---@field show_surface_list boolean? 

---@class GateOverRailBuildTipTrigger : CountBasedTipTrigger
---@field type "gate-over-rail-build" 

---@class GeneratingPowerTipTrigger : CountBasedTipTrigger
---@field type "generating-power" 

---@class GhostShimmerConfig
---@field tint Color 
---@field distortion number 
---@field blend_mode number 
---@field visualize_borders boolean 
---@field proportional_distortion boolean 
---@field world_uv_modulo number 
---@field overlay_layers table<number, GhostShimmerOverlayData> The array must have at least 6 elements.
---@field distortion_layers table<number, GhostShimmerDistortionData> The array must have at least 6 elements.

---@class GhostShimmerDistortionData
---@field shape number 
---@field intensity number 
---@field x number 
---@field y number 

---@class GhostShimmerOverlayData
---@field blend_mode number 
---@field shape number 
---@field x number 
---@field y number 
---@field tint Color 
---@field cutoff number 

---@class GhostTintSet
---@field ghost_tint Color 
---@field ghost_delivery_tint Color 
---@field tile_ghost_tint Color 
---@field tile_ghost_delivery_tint Color 
---@field wire_tint Color Wires are hard to read when the ghost_tint is very saturated, so they use a separate tint color for better fine tuning.

---@class GigaCargoHatchDefinition
---@field hatch_graphics_back Animation? 
---@field hatch_graphics_front Animation? 
---@field hatch_render_layer_back RenderLayer? 
---@field hatch_render_layer_front RenderLayer? 
---@field covered_hatches table<number, number> 
---@field opening_sound InterruptibleSound? Cannot use `fade_ticks`.
---@field closing_sound InterruptibleSound? Cannot use `fade_ticks`.

---@class GiveItemModifier : BaseModifier
--- Note that when any technology prototype changes (regardless of which mod it belongs to), the game re-applies all researched technology effects, including `"give-item"` modifiers. This means that playe...
---@field type "give-item" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.
---@field item ItemID 
---@field quality QualityID? 
---@field count ItemCountType? Must be >= `1`.

---@class GlobalRecipeTints
---@field primary Color? 
---@field secondary Color? 
---@field tertiary Color? 
---@field quaternary Color? 

---@class GlobalTintEffectProperties
---@field noise_texture EffectTexture 
---@field offset Vector4f 
---@field intensity Vector4f 
---@field scale_u Vector4f 
---@field scale_v Vector4f 
---@field global_intensity number 
---@field global_scale number 
---@field zoom_factor number 
---@field zoom_intensity number 

---@class GlowStyleSpecification : BaseStyleSpecification
---@field type "glow_style" 
---@field image_set ElementImageSet? 

---@class GraphStyleSpecification : BaseStyleSpecification
---@field type "graph_style" 
---@field background_color Color? 
---@field line_colors table<number, Color> 
---@field horizontal_label_style LabelStyleSpecification? 
---@field vertical_label_style LabelStyleSpecification? 
---@field minimal_horizontal_label_spacing number? 
---@field minimal_vertical_label_spacing number? 
---@field horizontal_labels_margin number? 
---@field vertical_labels_margin number? 
---@field graph_top_margin number? 
---@field graph_right_margin number? 
---@field data_line_highlight_distance number? 
---@field selection_dot_radius number? 
---@field grid_lines_color Color? 
---@field guide_lines_color Color? 
---@field font string? Name of a [FontPrototype](prototype:FontPrototype).

---@class GroupAttackTipTrigger : CountBasedTipTrigger
---@field type "group-attack" 

---@class GunShift4Way
---@field north Vector 
---@field east Vector? 
---@field south Vector? 
---@field west Vector? 

---@class GunSpeedModifier : BaseModifier
---@field type "gun-speed" 
---@field infer_icon boolean? If set to `false`, use the icon from [UtilitySprites](prototype:UtilitySprites) for this technology effect icon.
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.
---@field ammo_category AmmoCategoryID Name of the [AmmoCategory](prototype:AmmoCategory) that is affected.
---@field modifier number Modification value, which will be added to the current gun speed modifier upon researching.

---@class HeatBuffer
--- Used to specify heat capacity properties without a [heat energy source](prototype:HeatEnergySource).
---@field max_temperature number Must be >= `default_temperature`.
---@field specific_heat Energy 
---@field max_transfer Energy 
---@field default_temperature number? 
---@field min_temperature_gradient number? 
---@field min_working_temperature number? Must be >= `default_temperature` and <= `max_temperature`.
---@field minimum_glow_temperature number? 
---@field pipe_covers Sprite4Way? 
---@field heat_pipe_covers Sprite4Way? 
---@field heat_picture Sprite4Way? 
---@field heat_glow Sprite4Way? 
---@field connections table<number, HeatConnection> May contain up to 32 connections.

---@class HeatConnection
--- Defines the connections for [HeatEnergySource](prototype:HeatEnergySource) and [HeatBuffer](prototype:HeatBuffer).
---@field position MapPosition The location of the heat pipe connection, relative to the center of the entity in the north-facing direction.
---@field direction defines.direction The "outward" direction of this heat connection. For a connection to succeed, the other heat connection must face the opposite direction (a south-facing connection needs a north-facing connection to s...

---@class HeatEnergySource : BaseEnergySource
---@field type "heat" 
---@field max_temperature number Must be >= `default_temperature`.
---@field specific_heat Energy 
---@field max_transfer Energy 
---@field default_temperature number? 
---@field min_temperature_gradient number? 
---@field min_working_temperature number? Must be >= `default_temperature` and <= `max_temperature`.
---@field minimum_glow_temperature number? 
---@field pipe_covers Sprite4Way? 
---@field heat_pipe_covers Sprite4Way? 
---@field heat_picture Sprite4Way? 
---@field heat_glow Sprite4Way? 
---@field connections table<number, HeatConnection> May contain up to 32 connections.
---@field emissions_per_minute table<AirbornePollutantID, number> 

---@class HorizontalAlign

---@class HorizontalFlowStyleSpecification : BaseStyleSpecification
---@field type "horizontal_flow_style" 
---@field horizontal_spacing number? 

---@class HorizontalScrollBarStyleSpecification : ScrollBarStyleSpecification
---@field type "horizontal_scrollbar_style" 

---@class IconData
--- One layer of an icon. Icon layering follows the following rules: - The rendering order of the individual icon layers follows the array order: Later added icon layers (higher index) are drawn on top of...
---@field icon FileName Path to the icon file.
---@field icon_size SpriteSizeType? The size of the square icon, in pixels. E.g. `32` for a 32px by 32px icon. Must be larger than `0`.
---@field tint Color? The tint to apply to the icon.
---@field shift Vector? Used to offset the icon "layer" from the overall icon. The shift is applied from the center (so negative shifts are left and up, respectively). Shift values are "in pixels" where the overall icon is a...
---@field scale number? Defaults to `(expected_icon_size / 2) / icon_size`. Specifies the scale of the icon on the GUI scale. A scale of `2` means that the icon will be two times bigger on screen (and thus more pixelated). E...
---@field draw_background boolean? Outline is drawn using signed distance field generated on load. One icon image will have only one SDF generated. That means if the image is used in multiple icons with different scales, the outline wi...
---@field floating boolean? When `true` the layer is not considered for calculating bounds of the icon, so it can go out of bounds of rectangle into which the icon is drawn in GUI.

---@class IconDrawSpecification
--- Specification of where and how the alt-mode icons of entities should be drawn.
---@field shift Vector? 
---@field scale number? 
---@field scale_for_many number? Scale of the icon when there are many items.
---@field render_layer ("entity-info-icon"|"entity-info-icon-above"|"air-entity-info-icon")? Render layer of the icon.

---@class IconSequencePositioning
--- Specification of where and how should be the icons of individual inventories be drawn.
---@field inventory_index defines.inventory 
---@field max_icons_per_row number? 
---@field max_icon_rows number? 
---@field shift Vector? 
---@field scale number? 
---@field separation_multiplier number? 
---@field multi_row_initial_height_modifier number? 

---@class ImageStyleSpecification : BaseStyleSpecification
---@field type "image_style" 
---@field graphical_set ElementImageSet? 
---@field stretch_image_to_widget_size boolean? 
---@field invert_colors_of_picture_when_hovered_or_toggled boolean? 

---@class IngredientPrototype
--- Item or fluid ingredient.

---@class InsertItemTriggerEffectItem : TriggerEffectItem
---@field type "insert-item" 
---@field item ItemID Name of the [ItemPrototype](prototype:ItemPrototype) that should be created.
---@field quality QualityID? 
---@field count ItemCountType? 

---@class InserterStackSizeBonusModifier : SimpleModifier
---@field type "inserter-stack-size-bonus" 
---@field infer_icon boolean? If set to `false`, use the icon from [UtilitySprites](prototype:UtilitySprites) for this technology effect icon.
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class InstantTriggerDelivery : TriggerDeliveryItem
---@field type "instant" 

---@class InterruptibleSound
---@field sound Sound? At least one of sound and stopped_sound has to be defined.
---@field minimal_change_per_tick number? 
---@field stopped_sound Sound? At least one of sound and stopped_sound has to be defined.
---@field minimal_sound_duration_for_stopped_sound number? Has to be greater or equal to `1`.
---@field fade_ticks number? 

---@class InventoryWithCustomStackSizeSpecification
---@field stack_size_multiplier number? Must be >= 0.
---@field stack_size_min ItemCountType? Must be >= 1.
---@field stack_size_max ItemCountType? Must be >= stack_size_min.
---@field stack_size_override table<ItemID, ItemCountType> Each record value must be >= 1. For non-stackable items this value will be ignored.
---@field with_bar boolean? 

---@class InvokeTileEffectTriggerEffectItem : TriggerEffectItem
---@field type "invoke-tile-trigger" 
---@field tile_collision_mask CollisionMaskConnector? 

---@alias ItemCountType uint32

---@alias ItemGroupID string
--- The name of an [ItemGroup](prototype:ItemGroup).

---@class ItemHealthColorData
---@field threshold number Cannot be negative.
---@field color Color 

---@alias ItemID string
--- The name of an [ItemPrototype](prototype:ItemPrototype).

---@class ItemIDFilter
---@field name ItemID 
---@field quality QualityID? 
---@field comparator ComparatorString? Only loaded if `quality` is defined.

---@class ItemIngredientPrototype
--- An item ingredient definition.
---@field type "item" 
---@field name ItemID 
---@field amount number Cannot be `0`.
---@field ignored_by_stats number? Amount that should not be included in the consumption statistics, typically with a matching product having the same amount set as [ignored_by_stats](prototype:ItemProductPrototype::ignored_by_stats).

---@class ItemProductPrototype
--- An item product definition.
---@field type "item" 
---@field name ItemID The name of an [ItemPrototype](prototype:ItemPrototype).
---@field amount number? 
---@field amount_min number? Only loaded, and mandatory if `amount` is not defined.
---@field amount_max number? Only loaded, and mandatory if `amount` is not defined. If set to a number that is less than `amount_min`, the game will use `amount_min` instead.
---@field probability number? Value between 0 and 1, `0` for 0% chance and `1` for 100% chance. The effect of probability is no product, or a linear distribution on [min, max]. For a recipe with probability `p`, amount_min `min`, ...
---@field ignored_by_stats number? Amount that should not be included in the item production statistics, typically with a matching ingredient having the same amount set as [ignored_by_stats](prototype:ItemIngredientPrototype::ignored_b...
---@field ignored_by_productivity number? Amount that should be deducted from any productivity induced bonus crafts. This value can safely be set larger than the maximum expected craft amount, any excess is ignored. This value is ignored when...
---@field show_details_in_recipe_tooltip boolean? When hovering over a recipe in the crafting menu the recipe tooltip will be shown. An additional item tooltip will be shown for every product, as a separate tooltip, if the item tooltip has a descript...
---@field extra_count_fraction number? Probability that a craft will yield one additional product. Also applies to bonus crafts caused by productivity.
---@field percent_spoiled number? Must be >= `0` and < `1`.

---@class ItemPrototypeFlags
--- An array containing the following values.

---@alias ItemStackIndex uint16

---@alias ItemSubGroupID string
--- The name of an [ItemSubGroup](prototype:ItemSubGroup).

---@class ItemToPlace
--- Item that when placed creates this entity/tile.
---@field item ItemID The item used to place this entity/tile.
---@field count ItemCountType How many items are used to place one of this entity/tile. Can't be larger than the stack size of the item.

---@class KillTipTrigger : CountBasedTipTrigger
---@field type "kill" 
---@field entity EntityID? 
---@field match_type_only boolean? 
---@field damage_type DamageTypeID? 

---@class LabelStyleSpecification : BaseStyleSpecification
---@field type "label_style" 
---@field font string? Name of a [FontPrototype](prototype:FontPrototype).
---@field font_color Color? 
---@field hovered_font_color Color? 
---@field game_controller_hovered_font_color Color? 
---@field clicked_font_color Color? 
---@field disabled_font_color Color? 
---@field parent_hovered_font_color Color? 
---@field rich_text_setting RichTextSetting? 
---@field single_line boolean? 
---@field underlined boolean? 
---@field rich_text_highlight_error_color Color? 
---@field rich_text_highlight_warning_color Color? 
---@field rich_text_highlight_ok_color Color? 

---@class LaboratoryProductivityModifier : SimpleModifier
---@field type "laboratory-productivity" 
---@field infer_icon boolean? If set to `false`, use the icon from [UtilitySprites](prototype:UtilitySprites) for this technology effect icon.
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class LaboratorySpeedModifier : SimpleModifier
---@field type "laboratory-speed" 
---@field infer_icon boolean? If set to `false`, use the icon from [UtilitySprites](prototype:UtilitySprites) for this technology effect icon.
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class LayeredSound
---@field layers table<number, Sound> 

---@class LayeredSprite : Sprite
---@field render_layer RenderLayer 

---@class LayeredSpriteVariations

---@class LightDefinition
--- Specifies a light source. This is loaded either as a single light source or as an array of light sources.
---@field type ("basic"|"oriented")? 
---@field picture Sprite? Only loaded, and mandatory if `type` is `"oriented"`.
---@field rotation_shift RealOrientation? Only loaded if `type` is `"oriented"`.
---@field intensity number Brightness of the light in the range `[0, 1]`, where `0` is no light and `1` is the maximum light.
---@field size number The radius of the light in tiles. Note that the light gets darker near the edges, so the effective size of the light will appear to be smaller.
---@field source_orientation_offset RealOrientation? 
---@field add_perspective boolean? 
---@field flicker_interval number? 
---@field flicker_min_modifier number? 
---@field flicker_max_modifier number? 
---@field offset_flicker boolean? Offsets tick used to calculate flicker by position hash. Useful to desynchronize flickering of multiple stationary lights.
---@field shift Vector? 
---@field color Color? Color of the light.
---@field minimum_darkness number? 

---@class LightFlickeringDefinition
--- Specifies the light flicker. Note that this defaults to "showing a white light" instead of the usually expected "showing nothing".
---@field minimum_intensity number? Brightness of the light in the range `[0, 1]` where `0` is no light and `1` is the maximum light.
---@field maximum_intensity number? Brightness of the light in the range `[0, 1]` where `0` is no light and `1` is the maximum light.
---@field derivation_change_frequency number? 
---@field derivation_change_deviation number? 
---@field border_fix_speed number? 
---@field minimum_light_size number? The radius of the light in tiles. Note, that the light gets darker near the edges, so the effective size of the light seems to be smaller.
---@field light_intensity_to_size_coefficient number? 
---@field color Color? Color of the light.

---@class LightProperties
---@field color Color? 
---@field direction Vector3D? 

---@class LightningGraphicsSet
---@field shader_configuration table<number, LightningShaderConfiguration> If not empty, enables the lightning shader.
---@field bolt_half_width number? 
---@field bolt_midpoint_variance number? 
---@field max_bolt_offset number? 
---@field max_fork_probability number? 
---@field min_relative_fork_length number? 
---@field max_relative_fork_length number? 
---@field fork_orientation_variance number? 
---@field fork_intensity_multiplier number? Cannot be 1.
---@field relative_cloud_fork_length number? 
---@field cloud_fork_orientation_variance number? 
---@field min_ground_streamer_distance number? 
---@field max_ground_streamer_distance number? 
---@field ground_streamer_variance number? 
---@field cloud_forks number? Cannot be 255.
---@field cloud_detail_level number? Must be less than or equal to `bolt_detail_level`.
---@field bolt_detail_level number? 
---@field cloud_background Animation? 
---@field explosion AnimationVariations? 
---@field attractor_hit_animation Animation? 
---@field ground_streamers table<number, Animation> 
---@field light LightDefinition? 
---@field water_reflection WaterReflectionDefinition? Refer to [EntityPrototype::water_reflection](prototype:EntityPrototype::water_reflection).

---@class LightningPriorityRule : LightningRuleBase
---@field priority_bonus number 

---@class LightningProperties
---@field lightnings_per_chunk_per_tick number 
---@field search_radius number 
---@field lightning_types table<number, EntityID> Cannot be an empty array. Names of [lightning entities](prototype:LightningPrototype).
---@field priority_rules table<number, LightningPriorityRule> 
---@field exemption_rules table<number, LightningRuleBase> 
---@field lightning_multiplier_at_day number? Must be in range `[0, 1]`.
---@field lightning_multiplier_at_night number? Must be in range `[0, 1]`.
---@field multiplier_surface_property SurfacePropertyID? When set, value of that surface property will be used as an additional multiplier to the lightning frequency. Value of that surface property is divided by [default_value](prototype:SurfacePropertyProt...
---@field lightning_warning_icon Sprite? Icon to render on top of entities that are endangered by lightning. When not provided, a [UtilitySprites::lightning_warning_icon](prototype:UtilitySprites::lightning_warning_icon) will be used instead...

---@class LightningRuleBase
---@field type "impact-soundset"|"prototype"|"id"|"countAsRockForFilteredDeconstruction" 
---@field string string 

---@class LightningShaderConfiguration
---@field color Color 
---@field distortion number 
---@field thickness number 
---@field power number 

---@class LimitChestTipTrigger : CountBasedTipTrigger
---@field type "limit-chest" 

---@class LineStyleSpecification : BaseStyleSpecification
---@field type "line_style" 
---@field border BorderImageSet? 

---@class LineTriggerItem : TriggerItem
---@field type "line" 
---@field range number 
---@field width number 
---@field range_effects TriggerEffect? 

---@class LinkedBeltStructure
---@field direction_in Sprite4Way? 
---@field direction_out Sprite4Way? 
---@field back_patch Sprite4Way? 
---@field front_patch Sprite4Way? 
---@field direction_in_side_loading Sprite4Way? 
---@field direction_out_side_loading Sprite4Way? 

---@class LinkedGameControl
--- The internal name of a game control (key binding).

---@class ListBoxStyleSpecification : BaseStyleSpecification
---@field type "list_box_style" 
---@field item_style ButtonStyleSpecification? 
---@field scroll_pane_style ScrollPaneStyleSpecification? 

---@class LoaderStructure
---@field direction_in Sprite4Way? 
---@field direction_out Sprite4Way? 
---@field back_patch Sprite4Way? 
---@field front_patch Sprite4Way? 
---@field frozen_patch_in Sprite4Way? 
---@field frozen_patch_out Sprite4Way? 

---@class LocalisedString
--- Localised strings are a way to support translation of in-game text. They offer a language-independent code representation of the text that should be shown to players. It is an array where the first el...

---@alias LogisticFilterIndex uint16

---@class LootItem
--- The items generated when an [EntityWithHealthPrototype](prototype:EntityWithHealthPrototype) is killed.
---@field item ItemID The item to spawn.
---@field probability number? `0` is 0% and `1` is 100%. Must be `> 0`.
---@field count_min number? 
---@field count_max number? Must be `> 0`.

---@class LowPowerTipTrigger : CountBasedTipTrigger
---@field type "low-power" 

---@class MainSound
---@field sound Sound? Cannot be empty.
---@field probability number? Modifies how often the sound is played. Silently clamped to the [0.0, 1.0] range. Unused when [WorkingSound::persistent](prototype:WorkingSound::persistent) is `true`.
---@field fade_in_ticks number? Can't be used when `match_progress_to_activity` is `true`.
---@field fade_out_ticks number? Can't be used when `match_progress_to_activity` is `true`.
---@field activity_to_volume_modifiers ActivityMatchingModifiers? 
---@field activity_to_speed_modifiers ActivityMatchingModifiers? 
---@field match_progress_to_activity boolean? Unused when [WorkingSound::persistent](prototype:WorkingSound::persistent) is `true`.
---@field match_volume_to_activity boolean? 
---@field match_speed_to_activity boolean? 
---@field play_for_working_visualisations table<number, string> Array of [WorkingVisualisation::name](prototype:WorkingVisualisation::name)s, individual names cannot be empty. The `sound` is played when at least one of the specified working visualisations is drawn...
---@field volume_smoothing_window_size number? Only used if [WorkingSound::persistent](prototype:WorkingSound::persistent) is `true`.

---@class ManualTransferTipTrigger : CountBasedTipTrigger
---@field type "manual-transfer" 

---@class ManualWireDragTipTrigger : CountBasedTipTrigger
---@field type "manual-wire-drag" 
---@field source EntityID? 
---@field target EntityID? 
---@field match_type_only boolean? 
---@field wire_type ("red"|"green"|"copper")? 

---@class MapEditorConstants
---@field clone_editor_copy_source_color Color 
---@field clone_editor_copy_destination_allowed_color Color 
---@field clone_editor_copy_destination_not_allowed_color Color 
---@field clone_editor_brush_source_color Color 
---@field clone_editor_brush_destination_color Color 
---@field clone_editor_brush_cursor_preview_tint Color 
---@field clone_editor_brush_world_preview_tint Color 
---@field script_editor_select_area_color Color 
---@field script_editor_drag_area_color Color 
---@field force_editor_select_area_color Color 
---@field cliff_editor_remove_cliffs_color Color 
---@field tile_editor_selection_preview_tint Color 
---@field tile_editor_area_selection_color Color 
---@field decorative_editor_selection_preview_tint Color 
---@field tile_editor_selection_preview_radius number 
---@field decorative_editor_selection_preview_radius number 

---@class MapGenPreset
---@field order Order Specifies the ordering in the [map generator GUI](https://wiki.factorio.com/Map_generator).
---@field default boolean? Whether this is the default preset. If `true`, this preset may not have any other properties besides this and order. If no MapGenPreset has `default = true`, the preset selector will have a blank pres...
---@field basic_settings MapGenSettings? If any setting is not set, it will use the default values.
---@field advanced_settings AdvancedMapGenSettings? If any setting is not set, it will use the default values.

---@class MapGenPresetAsteroidSettings
---@field spawning_rate number? 
---@field max_ray_portals_expanded_per_tick number? 

---@class MapGenPresetDifficultySettings
---@field technology_price_multiplier number? 

---@class MapGenPresetEnemyEvolutionSettings
---@field enabled boolean? 
---@field time_factor number? Percentual increase in the evolution factor for every second (60 ticks)
---@field destroy_factor number? Percentual increase in the evolution factor for every destroyed spawner
---@field pollution_factor number? Percentual increase in the evolution factor for 1 pollution unit

---@class MapGenPresetEnemyExpansionSettings
---@field enabled boolean? 
---@field max_expansion_distance number? Distance in chunks from the furthest base around. This prevents expansions from reaching too far into the player's territory.
---@field settler_group_min_size number? Size of the group that goes to build new base (the game interpolates between min size and max size based on evolution factor).
---@field settler_group_max_size number? 
---@field min_expansion_cooldown number? Ticks to expand to a single position for a base is used. Cooldown is calculated as follows: `cooldown = lerp(max_expansion_cooldown, min_expansion_cooldown, -e^2 + 2 * e)` where `lerp` is the linear i...
---@field max_expansion_cooldown number? In ticks.

---@class MapGenPresetPollutionSettings
--- The pollution settings, the values are for 60 ticks (1 second).
---@field enabled boolean? 
---@field diffusion_ratio number? Must be <= 0.25. Amount that is diffused to neighboring chunks.
---@field ageing number? Must be >= 0.1. Also known as absorption modifier.
---@field min_pollution_to_damage_trees number? 
---@field enemy_attack_pollution_consumption_modifier number? Must be >= 0.1.
---@field pollution_restored_per_tree_damage number? 

---@class MapGenSettings
---@field default_enable_all_autoplace_controls boolean? Whether undefined `autoplace_controls` should fall back to the default controls or not.
---@field autoplace_controls table<AutoplaceControlID, FrequencySizeRichness> 
---@field autoplace_settings table<"entity"|"tile"|"decorative", AutoplaceSettings> Each setting in this table maps the string type to the settings for that type.
---@field property_expression_names table<string, string|boolean|number> Map of property name (`"elevation"`, etc) to name of noise expression that will provide it. Entries may be omitted. A notable usage is changing autoplace behavior of an entity based on the preset, whi...
---@field starting_points table<number, MapPosition> Array of the positions of the starting areas.
---@field seed number? Read by the game, but not used or set in the GUI.
---@field width number? Width of the map in tiles. Silently limited to 2 000 000, ie. +/- 1 million tiles from the center in both directions.
---@field height number? Height of the map in tiles. Silently limited to 2 000 000, ie. +/- 1 million tiles from the center in both directions.
---@field starting_area MapGenSize? Size of the starting area. The starting area only effects enemy placement, and has no effect on resources.
---@field peaceful_mode boolean? If true, enemy creatures will not attack unless the player first attacks them.
---@field no_enemies_mode boolean? If true, enemy creatures will not naturally spawn from spawners, map gen, or trigger effects.
---@field cliff_settings CliffPlacementSettings? 
---@field territory_settings TerritorySettings? 

---@class MapGenSize
--- A floating point number specifying an amount. For backwards compatibility, MapGenSizes can also be specified as a string, which will be converted to a number (when queried, a number will always be ret...

---@class MapLocation
---@field position MapPosition Position relative to entity's position where the connection point will be located at.
---@field direction defines.direction Direction this connection point will be facing to.

---@class MapPosition
--- Coordinates of a tile in a map. Positive x goes towards east, positive y goes towards south, and x is the first dimension in the array format. The coordinates are stored as a fixed-size 32 bit integer...
---@field x number 
---@field y number 

---@alias MapTick uint64
--- `math.huge` represents the maximum possible tick.

---@alias MaterialAmountType double

---@class MaterialTextureParameters
--- Used by [TilePrototype](prototype:TilePrototype).
---@field count number Frame count.
---@field picture FileName 
---@field scale number? 
---@field x SpriteSizeType? Horizontal position of the sprite in the source file in pixels.
---@field y SpriteSizeType? Vertical position of the sprite in the source file in pixels.
---@field line_length number? Once the specified number of pictures is loaded, other pictures are loaded on other line. This is to allow having longer animations in matrix, to input files with too high width. The game engine limit...

---@alias MathExpression string
--- A string that represents a math expression. The expression parser recognizes four basic token types (with their regex): - Whitespace: `[ \n\r\t]*` - Number: `(0x[0-9a-f]+|([0-9]+\.?[0-9]*|\.[0-9]+)(e-...

---@class MaxFailedAttemptsPerTickPerConstructionQueueModifier : SimpleModifier
---@field type "max-failed-attempts-per-tick-per-construction-queue" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class MaxSuccessfulAttemptsPerTickPerConstructionQueueModifier : SimpleModifier
---@field type "max-successful-attempts-per-tick-per-construction-queue" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class MaximumFollowingRobotsCountModifier : SimpleModifier
---@field type "maximum-following-robots-count" 
---@field infer_icon boolean? If set to `false`, use the icon from [UtilitySprites](prototype:UtilitySprites) for this technology effect icon.
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class MinableProperties
--- The mining properties of objects. For formulas for the mining time, see [mining](https://wiki.factorio.com/Mining).
---@field mining_time number How many seconds are required to mine this object at 1 mining speed.
---@field include_in_show_counts boolean? 
---@field transfer_entity_health_to_products boolean? 
---@field results table<number, ProductPrototype> The items or fluids that are returned when this object is mined.
---@field result ItemID? Only loaded if `results` is not defined. Which item is dropped when this is mined. Cannot be empty. If you want the entity to not be minable, don't specify the minable properties, if you want it to be...
---@field fluid_amount FluidAmount? The amount of fluid that is used up when this object is mined. If this is > 0, this object cannot be mined by hand.
---@field mining_particle ParticleID? Name of a [ParticlePrototype](prototype:ParticlePrototype). Which set of particles to use.
---@field required_fluid FluidID? Name of a [FluidPrototype](prototype:FluidPrototype). The fluid that is used up when this object is mined.
---@field count number? Only loaded if `results` is not defined. How many of result are dropped.
---@field mining_trigger Trigger? 

---@class MineEntityTechnologyTrigger
---@field type "mine-entity" 
---@field entity EntityID 

---@class MineItemByRobotTipTrigger : CountBasedTipTrigger
---@field type "mine-item-by-robot" 

---@class MinimapStyleSpecification : EmptyWidgetStyleSpecification
---@field type "minimap_style" 

---@class MiningDrillGraphicsSet : WorkingVisualisations
--- Used by [MiningDrillPrototype](prototype:MiningDrillPrototype).
---@field frozen_patch Sprite4Way? 
---@field reset_animation_when_frozen boolean? 
---@field circuit_connector_layer (RenderLayer|CircuitConnectorLayer)? Render layer(s) for all directions of the circuit connectors.
---@field circuit_connector_secondary_draw_order (number|CircuitConnectorSecondaryDrawOrder)? Secondary draw order(s) for all directions of the circuit connectors.
---@field drilling_vertical_movement_duration number? 
---@field animation_progress number? 
---@field water_reflection WaterReflectionDefinition? Only loaded if this graphics set is used in a property called `graphics_set`, refer to [EntityPrototype::water_reflection](prototype:EntityPrototype::water_reflection).

---@class MiningDrillProductivityBonusModifier : SimpleModifier
---@field type "mining-drill-productivity-bonus" 
---@field infer_icon boolean? If set to `false`, use the icon from [UtilitySprites](prototype:UtilitySprites) for this technology effect icon.
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class MiningWithFluidModifier : BoolModifier
---@field type "mining-with-fluid" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class Mirroring

---@class ModSetting
--- The user-set value of a startup [mod setting](https://wiki.factorio.com/Tutorial:Mod_settings).
---@field value number|number|boolean|string|Color The value of the mod setting. The type depends on the kind of setting.

---@class Modifier
--- The effect that is applied when a [TechnologyPrototype](prototype:TechnologyPrototype) is researched. Loaded as one of the [BaseModifier](prototype:BaseModifier) extensions, based on the value of the ...

---@class Mods
--- A dictionary of mod names to mod versions of all active mods. It can be used to adjust mod functionality based on the presence of other mods.

---@alias ModuleCategoryID string
--- The name of a [ModuleCategory](prototype:ModuleCategory).

---@class ModuleTint

---@class ModuleTransferTipTrigger : CountBasedTipTrigger
---@field type "module-transfer" 
---@field module ItemID 

---@alias MouseCursorID string
--- The name of a [MouseCursor](prototype:MouseCursor).

---@class NeighbourConnectable
--- Defines how this entity connects to its neighbours
---@field affected_by_direction boolean? If the connection positions and directions will be affected by entity's direction.
---@field neighbour_search_distance number? Distance by which connection point is shifted along its direction to select a position where neighbor will be searched.
---@field connections table<number, NeighbourConnectableConnectionDefinition> Definitions of the connection points.

---@alias NeighbourConnectableConnectionCategory string

---@class NeighbourConnectableConnectionDefinition
--- In order for 2 NeighbourConnectable to connect they need to share a connection point at the same position with opposite direction and both accept neighbor's category.
---@field location MapLocation 
---@field category NeighbourConnectableConnectionCategory Name of a category this connection should belong to. Used when deciding which connections are allowed to connect to this. Cannot be an empty string.
---@field neighbour_category table<number, NeighbourConnectableConnectionCategory> Table of neighbor categories this connection will connect to.

---@class NestedTriggerEffectItem : TriggerEffectItem
---@field type "nested-result" 
---@field action Trigger 

---@class NoiseExpression
--- A boolean or double as simple values or a string that represents a math expression. The expression parser recognizes five basic token types (with their regex): - **Whitespace:** `[ \n\r\t]*` - **Ident...

---@class NoiseFunction
--- The advantage of noise functions over [noise expressions](prototype:NoiseExpression) is that they have parameters.
---@field parameters table<number, string> The order of the parameters matters because functions can also be called with positional arguments. A function can't have more than 255 parameters.
---@field expression NoiseExpression 
---@field local_expressions table<string, NoiseExpression> A map of expression name to expression. Local expressions are meant to store data locally similar to local variables in Lua. Their purpose is to hold noise expressions used multiple times in the named...
---@field local_functions table<string, NoiseFunction> A map of function name to function. Local functions serve the same purpose as local expressions - they aren't visible outside of the specific prototype and they have access to other local definitions.

---@class NothingModifier : BaseModifier
--- Modifier that does nothing. Can be used to show custom scripted effects in the technology GUI.
---@field type "nothing" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.
---@field effect_description LocalisedString? 

---@class OffshorePumpGraphicsSet
---@field animation Animation4Way? Rendered in "object" layer, with secondary draw order 0.
---@field base_render_layer RenderLayer? 
---@field underwater_layer_offset number? 
---@field fluid_animation Animation4Way? Rendered in "object" layer, with secondary draw order 20.
---@field glass_pictures Sprite4Way? Rendered in "object" layer, with secondary draw order 40.
---@field base_pictures Sprite4Way? Rendered in layer specified by `base_render_layer`, with secondary draw order 0.
---@field underwater_pictures Sprite4Way? Drawn by tile renderer when water animation is enabled.
---@field water_reflection WaterReflectionDefinition? Refer to [EntityPrototype::water_reflection](prototype:EntityPrototype::water_reflection).

---@class OrTipTrigger
---@field type "or" 
---@field triggers table<number, TipTrigger> If at least one of the triggers is fulfilled, this trigger is considered fulfilled.

---@alias Order string
--- The order property is a simple `string`. When the game needs to sort prototypes (of the same type), it looks at their order properties and sorts those alphabetically. A prototype with an order string ...

---@class OrientedCliffPrototype
---@field render_layer RenderLayer? 
---@field collision_bounding_box BoundingBox 
---@field pictures SpriteVariations? 
---@field pictures_lower SpriteVariations? 

---@class OrientedCliffPrototypeSet
---@field west_to_east OrientedCliffPrototype 
---@field north_to_south OrientedCliffPrototype 
---@field east_to_west OrientedCliffPrototype 
---@field south_to_north OrientedCliffPrototype 
---@field west_to_north OrientedCliffPrototype 
---@field north_to_east OrientedCliffPrototype 
---@field east_to_south OrientedCliffPrototype 
---@field south_to_west OrientedCliffPrototype 
---@field west_to_south OrientedCliffPrototype 
---@field north_to_west OrientedCliffPrototype 
---@field east_to_north OrientedCliffPrototype 
---@field south_to_east OrientedCliffPrototype 
---@field west_to_none OrientedCliffPrototype 
---@field none_to_east OrientedCliffPrototype 
---@field north_to_none OrientedCliffPrototype 
---@field none_to_south OrientedCliffPrototype 
---@field east_to_none OrientedCliffPrototype 
---@field none_to_west OrientedCliffPrototype 
---@field south_to_none OrientedCliffPrototype 
---@field none_to_north OrientedCliffPrototype 

---@class OtherColors
---@field less_than number 
---@field color Color? 
---@field bar ElementImageSet? 

---@alias ParticleID string
--- The name of a [ParticlePrototype](prototype:ParticlePrototype).

---@class PasteEntitySettingsTipTrigger : CountBasedTipTrigger
---@field type "paste-entity-settings" 
---@field source EntityID? 
---@field target EntityID? 
---@field match_type_only boolean? 

---@class PathFinderSettings
---@field fwd2bwd_ratio number The pathfinder performs a step of the backward search every `fwd2bwd_ratio`'th step. The minimum allowed value is 2, which means symmetric search.
---@field goal_pressure_ratio number When comparing nodes in open which one to check next, heuristic value is multiplied by this ratio. The higher the number the more is the search directed directly towards the goal.
---@field use_path_cache boolean 
---@field max_steps_worked_per_tick number When this is exhausted no more requests are allowed, at the moment the first path to exhaust this will be finished (even if it is hundreds of steps).
---@field max_work_done_per_tick number 
---@field short_cache_size number Number of elements in the cache.
---@field long_cache_size number 
---@field short_cache_min_cacheable_distance number Minimal distance to goal for path to be searched in short path cache.
---@field short_cache_min_algo_steps_to_cache number Minimal number of algorithm steps for path to be inserted into the short path cache.
---@field long_cache_min_cacheable_distance number Minimal distance to goal for path to be searched in long path cache.
---@field cache_max_connect_to_cache_steps_multiplier number When searching for connection to path cache path, search at most for this number of steps times the initial estimate.
---@field cache_accept_path_start_distance_ratio number When looking for path from cache make sure it doesn't start too far from requested start in relative distance terms.
---@field cache_accept_path_end_distance_ratio number When looking for path from cache make sure it doesn't end too far from requested end. This is typically higher than accept value for the start because the end target can be moving.
---@field negative_cache_accept_path_start_distance_ratio number Same as cache_accept_path_start_distance_ratio, but used for negative cache queries.
---@field negative_cache_accept_path_end_distance_ratio number Same as cache_accept_path_end_distance_ratio, but used for negative cache queries.
---@field cache_path_start_distance_rating_multiplier number When assigning rating to the best path this * start distances is considered.
---@field cache_path_end_distance_rating_multiplier number When assigning rating to the best path this * end distances is considered. This is typically higher than value for the start to achieve better path end quality.
---@field stale_enemy_with_same_destination_collision_penalty number Somewhere along the path is stuck enemy we need to avoid. This is mainly to handle situations when units have arrived and are attacking the target then units further in the back will use this and run ...
---@field ignore_moving_enemy_collision_distance number If there is a moving unit further than this we don't really care.
---@field enemy_with_different_destination_collision_penalty number Enemy is not moving/or is too close and has different destination.
---@field general_entity_collision_penalty number Simplification for now; collision with everything else is this.
---@field general_entity_subsequent_collision_penalty number Collision penalty for successors of positions that require destroy to reach.
---@field extended_collision_penalty number Collision penalty for collisions in the extended bounding box but outside the entity's actual bounding box.
---@field max_clients_to_accept_any_new_request number Up until this amount any client will be served by the path finder (no estimate on the path length).
---@field max_clients_to_accept_short_new_request number From max_clients_to_accept_any_new_request till this one only those that have a short estimate will be served.
---@field direct_distance_to_consider_short_request number This is the "threshold" to decide what is short and what is not.
---@field short_request_max_steps number If a short request takes more than this many steps, it will be rescheduled as a long request.
---@field short_request_ratio number How many steps will be allocated to short requests each tick, as a ratio of all available steps per tick.
---@field min_steps_to_check_path_find_termination number Absolute minimum of steps that will be performed for every path find request no matter what.
---@field start_to_goal_cost_multiplier_to_terminate_path_find number If the current actual cost from start is higher than this times estimate of start to goal then path finding is terminated.
---@field overload_levels table<number, number> 
---@field overload_multipliers table<number, number> 
---@field negative_path_cache_delay_interval number 

---@class PerceivedPerformance
--- Not all prototypes that use this type are affected by all properties.
---@field minimum number? Affects animation speed. Must be less than or equal to `maximum`.
---@field maximum number? Affects animation speed.
---@field performance_to_activity_rate number? Affects [MainSound](prototype:MainSound) if [MainSound::match_progress_to_activity](prototype:MainSound::match_progress_to_activity), [MainSound::match_volume_to_activity](prototype:MainSound::match_v...

---@class PersistentWorldAmbientSoundDefinition
---@field sound Sound 

---@class PersistentWorldAmbientSoundsDefinition
---@field base_ambience (PersistentWorldAmbientSoundDefinition|table<number, PersistentWorldAmbientSoundDefinition>)? Mandatory if `crossfade` is defined.
---@field wind (PersistentWorldAmbientSoundDefinition|table<number, PersistentWorldAmbientSoundDefinition>)? Mandatory if `crossfade` is defined.
---@field crossfade PersistentWorldAmbientSoundsDefinitionCrossfade? 
---@field semi_persistent (SemiPersistentWorldAmbientSoundDefinition|table<number, SemiPersistentWorldAmbientSoundDefinition>)? 

---@class PersistentWorldAmbientSoundsDefinitionCrossfade : Fade
---@field order ("wind"|"base_ambience", "wind"|"base_ambience") 

---@class PipeConnectionDefinition
---@field flow_direction FluidFlowDirection? Allowed direction of fluid flow at this connection. Pipeline entities (`pipe`, `pipe-to-ground`, and `storage-tank`) do not support this property.
---@field connection_type PipeConnectionType? Selects set of rules to follow when looking for other FluidBox this connection should connect to.
---@field enable_working_visualisations table<number, string> Array of the [WorkingVisualisation::name](prototype:WorkingVisualisation::name) of working visualisations to enable when this pipe connection is present. If the owning fluidbox has [draw_only_when_con...
---@field direction defines.direction? Primary direction this connection points to when entity direction is north and the entity is not mirrored. When entity is rotated or mirrored, effective direction will be computed based on this value....
---@field position MapPosition? Position relative to entity's center where pipes can connect to this fluidbox regardless the directions of entity. Only loaded if `connection_type` is `"normal"` or `"underground"`.
---@field positions (MapPosition, MapPosition, MapPosition, MapPosition) The 4 separate positions corresponding to the 4 main directions of entity. Positions must correspond to directions going one after another. This is used for example by "pumpjack" where connections are...
---@field connection_category (string|table<number, string>)? Fluidboxes' pipe connections are only allowed to connect with each other if they share a connection category. For example a mod could have a "steam pipes" and "cryogenic pipes" category that should no...
---@field max_underground_distance number? Only loaded if `connection_type` is `"underground"`.
---@field max_distance_tint Color? Only loaded if `connection_type` is `"underground"`.
---@field underground_collision_mask CollisionMaskConnector? An underground connection may be defined as colliding with tiles in which case if any tile is placed between underground ends the connection will not be established. In order to connect, both ends mus...
---@field linked_connection_id FluidBoxLinkedConnectionID? Expected to be unique inside of a single entity. Used to uniquely identify where a linked connection should connect to. Only loaded, and mandatory if `connection_type` is `"linked"`.

---@class PipeConnectionType

---@class PipePictures
---@field straight_vertical_single Sprite? 
---@field straight_vertical Sprite? 
---@field straight_vertical_window Sprite? 
---@field straight_horizontal Sprite? 
---@field straight_horizontal_window Sprite? 
---@field corner_up_right Sprite? 
---@field corner_up_left Sprite? 
---@field corner_down_right Sprite? 
---@field corner_down_left Sprite? 
---@field t_up Sprite? 
---@field t_down Sprite? 
---@field t_right Sprite? 
---@field t_left Sprite? 
---@field cross Sprite? 
---@field ending_up Sprite? 
---@field ending_down Sprite? 
---@field ending_right Sprite? 
---@field ending_left Sprite? 
---@field straight_vertical_single_frozen Sprite? 
---@field straight_vertical_frozen Sprite? 
---@field straight_vertical_window_frozen Sprite? 
---@field straight_horizontal_frozen Sprite? 
---@field straight_horizontal_window_frozen Sprite? 
---@field corner_up_right_frozen Sprite? 
---@field corner_up_left_frozen Sprite? 
---@field corner_down_right_frozen Sprite? 
---@field corner_down_left_frozen Sprite? 
---@field t_up_frozen Sprite? 
---@field t_down_frozen Sprite? 
---@field t_right_frozen Sprite? 
---@field t_left_frozen Sprite? 
---@field cross_frozen Sprite? 
---@field ending_up_frozen Sprite? 
---@field ending_down_frozen Sprite? 
---@field ending_right_frozen Sprite? 
---@field ending_left_frozen Sprite? 
---@field straight_vertical_single_visualization Sprite? 
---@field straight_vertical_visualization Sprite? 
---@field straight_vertical_window_visualization Sprite? 
---@field straight_horizontal_visualization Sprite? 
---@field straight_horizontal_window_visualization Sprite? 
---@field corner_up_right_visualization Sprite? 
---@field corner_up_left_visualization Sprite? 
---@field corner_down_right_visualization Sprite? 
---@field corner_down_left_visualization Sprite? 
---@field t_up_visualization Sprite? 
---@field t_down_visualization Sprite? 
---@field t_right_visualization Sprite? 
---@field t_left_visualization Sprite? 
---@field cross_visualization Sprite? 
---@field ending_up_visualization Sprite? 
---@field ending_down_visualization Sprite? 
---@field ending_right_visualization Sprite? 
---@field ending_left_visualization Sprite? 
---@field straight_vertical_single_disabled_visualization Sprite? 
---@field straight_vertical_disabled_visualization Sprite? 
---@field straight_vertical_window_disabled_visualization Sprite? 
---@field straight_horizontal_disabled_visualization Sprite? 
---@field straight_horizontal_window_disabled_visualization Sprite? 
---@field corner_up_right_disabled_visualization Sprite? 
---@field corner_up_left_disabled_visualization Sprite? 
---@field corner_down_right_disabled_visualization Sprite? 
---@field corner_down_left_disabled_visualization Sprite? 
---@field t_up_disabled_visualization Sprite? 
---@field t_down_disabled_visualization Sprite? 
---@field t_right_disabled_visualization Sprite? 
---@field t_left_disabled_visualization Sprite? 
---@field cross_disabled_visualization Sprite? 
---@field ending_up_disabled_visualization Sprite? 
---@field ending_down_disabled_visualization Sprite? 
---@field ending_right_disabled_visualization Sprite? 
---@field ending_left_disabled_visualization Sprite? 
---@field horizontal_window_background Sprite? 
---@field vertical_window_background Sprite? 
---@field fluid_background Sprite? 
---@field low_temperature_flow Sprite? Visualizes the flow of the fluid in the pipe. Drawn when `(fluid_temp - fluid_min_temp) / (fluid_max_temp - fluid_min_temp)` is less than or equal to `1/3` and the fluid's temperature is below [FluidP...
---@field middle_temperature_flow Sprite? Visualizes the flow of the fluid in the pipe. Drawn when `(fluid_temp - fluid_min_temp) / (fluid_max_temp - fluid_min_temp)` is larger than `1/3` and less than or equal to `2/3` and the fluid's temper...
---@field high_temperature_flow Sprite? Visualizes the flow of the fluid in the pipe. Drawn when `(fluid_temp - fluid_min_temp) / (fluid_max_temp - fluid_min_temp)` is larger than `2/3` and the fluid's temperature is below [FluidPrototype::...
---@field gas_flow Animation? Visualizes the flow of the fluid in the pipe. Drawn when the fluid's temperature is above [FluidPrototype::gas_temperature](prototype:FluidPrototype::gas_temperature).

---@class PlaceAsTile
---@field result TileID 
---@field condition CollisionMaskConnector 
---@field invert boolean? 
---@field condition_size number 
---@field tile_condition table<number, TileID> 

---@class PlaceEquipmentTipTrigger : CountBasedTipTrigger
---@field type "place-equipment" 
---@field equipment EquipmentID? 

---@class PlanTrainPathTipTrigger
---@field type "plan-train-path" 
---@field distance number 

---@class PlanetPrototypeMapGenSettings
---@field cliff_settings CliffPlacementSettings? 
---@field territory_settings TerritorySettings? 
---@field autoplace_controls table<AutoplaceControlID, FrequencySizeRichness> 
---@field autoplace_settings table<"entity"|"tile"|"decorative", AutoplaceSettings> Each setting in this table maps the string type to the settings for that type.
---@field property_expression_names table<string, string|boolean|number> Map of property name (e.g. "elevation") to name of noise expression that will provide it. Entries may be omitted. A notable usage is changing autoplace behavior of an entity based on the preset, which...
---@field moisture_climate_control boolean? Used for showing the planet icon in map generator GUI next to moisture climate control.
---@field aux_climate_control boolean? Used for showing the planet icon in map generator GUI next to aux climate control.

---@class PlayFor
--- Defines when controller vibrations should be played.

---@class PlaySoundTriggerEffectItem : TriggerEffectItem
---@field type "play-sound" 
---@field sound Sound 
---@field min_distance number? Negative values are silently clamped to 0.
---@field max_distance number? Negative values are silently clamped to 0.
---@field play_on_target_position boolean? 

---@class PlayerColorData
---@field name string 
---@field player_color Color 
---@field chat_color Color 

---@class PlayerInputMethodFilter

---@class PlumeEffect : StatelessVisualisation
---@field age_discrimination number? 

---@class PlumesSpecification
---@field render_box BoundingBox? If given, the plumes will only render if this area is on screen (relative to the thruster)
---@field min_probability number? 
---@field max_probability number? 
---@field min_y_offset number? 
---@field max_y_offset number? 
---@field stateless_visualisations (PlumeEffect|table<number, PlumeEffect>)? Array may not be empty and may at most have 255 elements. Non-zero `period` needs to be provided. May not have `positions` or `particle_tick_offset`.

---@class PodAnimationProcessionBezierControlPoint
--- One frame in time for a Bezier interpolation.
---@field timestamp MapTick 
---@field frame number the frame of the pod animation played.

---@class PodAnimationProcessionLayer
---@field type "pod-animation" 
---@field graphic ProcessionGraphic? 
---@field frames table<number, PodAnimationProcessionBezierControlPoint> 

---@class PodDistanceTraveledProcessionBezierControlPoint
--- One frame in time for a Bezier interpolation.
---@field timestamp MapTick? Mandatory if `distance` is defined.
---@field distance number? `distance` and `distance_t` interpolate a double smoothly over time.
---@field distance_t number? Bidirectional tangent at the given timestamp.

---@class PodDistanceTraveledProcessionLayer
---@field type "pod-distance-traveled" 
---@field reference_group ProcessionLayerInheritanceGroupID? The group this layer belongs to, for inheritance.
---@field contribute_to_distance_traveled boolean? 
---@field distance_traveled_contribution number? 
---@field frames table<number, PodDistanceTraveledProcessionBezierControlPoint> 

---@class PodMovementProcessionBezierControlPoint
--- One frame in time for a Bezier interpolation.
---@field timestamp MapTick? Mandatory if `tilt` is defined.
---@field tilt number? `tilt` and `tilt_t` interpolate a double smoothly over time.
---@field tilt_t number? Bidirectional tangent at the given timestamp.
---@field offset Vector? `offset` and `offset_t` interpolate a vector smoothly over time using `offset_rate` and `offset_rate_t` for a 0-1 rate curve. Vector value.
---@field offset_t Vector? Vector tangent.
---@field offset_rate number? Rate 0-1 value.
---@field offset_rate_t number? Rate tangent.

---@class PodMovementProcessionLayer
---@field type "pod-movement" 
---@field reference_group ProcessionLayerInheritanceGroupID? The group this layer belongs to, for inheritance.
---@field inherit_from ProcessionLayerInheritanceGroupID? Adds the final position value from given layer to this one.
---@field contribute_to_distance_traveled boolean? 
---@field distance_traveled_contribution number? 
---@field frames table<number, PodMovementProcessionBezierControlPoint> 

---@class PodOpacityProcessionBezierControlPoint
--- One frame in time for a Bezier interpolation.
---@field timestamp MapTick? Mandatory if `cutscene_opacity` or `outside_opacity` is defined.
---@field cutscene_opacity number? `cutscene_opacity` and `cutscene_opacity_t` interpolate a double smoothly over time.
---@field cutscene_opacity_t number? Bidirectional tangent at the given timestamp.
---@field outside_opacity number? `outside_opacity` and `outside_opacity_t` interpolate a double smoothly over time.
---@field outside_opacity_t number? Bidirectional tangent at the given timestamp.
---@field lut_blend number? `lut_blend` and `lut_blend_t` interpolate a double smoothly over time. LUT won't be overridden however, until the pod is drawn above the game via `draw_switch_tick`.
---@field lut_blend_t number? Bidirectional tangent at the given timestamp.

---@class PodOpacityProcessionLayer
---@field type "pod-opacity" 
---@field lut ColorLookupTable 
---@field frames table<number, PodOpacityProcessionBezierControlPoint> Default values if unspecified: - cutscene_opacity : 1.0 - outside_opacity : 1.0 - lut_blend : 0.0 - environment_volume : 1.0 - environment_muffle_intensity : 0.0

---@class PollutionSettings
--- The pollution settings, the values are for 60 ticks (1 second).
---@field enabled boolean 
---@field diffusion_ratio number Amount that is diffused to neighboring chunks.
---@field min_to_diffuse number This much pollution units must be on the chunk to start diffusing.
---@field ageing number Constant modifier a percentage of 1; the pollution eaten by a chunks tiles. Also known as absorption modifier.
---@field expected_max_per_chunk number Anything bigger than this is visualized as this value.
---@field min_to_show_per_chunk number Anything lower than this (but > 0) is visualized as this value.
---@field min_pollution_to_damage_trees number 
---@field pollution_with_max_forest_damage number 
---@field pollution_restored_per_tree_damage number 
---@field pollution_per_tree_damage number 
---@field max_pollution_to_restore_trees number 
---@field enemy_attack_pollution_consumption_modifier number 

---@class ProbabilityTable
--- Probabilities of all items must add up to 100.

---@class ProbabilityTableItem
--- The first number is the value. The second number is the probability in percents. It must be in the `(0, 100]` interval.

---@class ProcessionAudio
---@field type ProcessionAudioType 
---@field sound Sound? Mandatory if `type` is `"sound"`.
---@field looped_sound InterruptibleSound? Mandatory if `type` is `"looped-sound"`.
---@field catalogue_id number? Mandatory if `type` is `"pod_catalogue"` or `type` is `"location_catalogue"`.

---@class ProcessionAudioCatalogue
--- Allows a prototype to load variable amount of sounds which may be referenced by index.

---@class ProcessionAudioCatalogueItem
---@field index number 
---@field sound Sound? One or the other.
---@field looped_sound InterruptibleSound? One or the other.

---@class ProcessionAudioEvent
--- Controls sounds during procession.
---@field type ProcessionAudioEventType 
---@field usage ProcessionAudioUsage? Has to be defined unless the type is "stop-looped-sound".
---@field audio ProcessionAudio? Has to be defined unless the type is "stop-looped-sound".
---@field loop_id number? Has to be defined unless the type is "play-sound".

---@class ProcessionAudioEventType
--- Type of [ProcessionAudioEvent](prototype:ProcessionAudioEvent).

---@class ProcessionAudioType
--- Types of [ProcessionAudio](prototype:ProcessionAudio).

---@class ProcessionAudioUsage
--- Who will hear [ProcessionAudioEvent](prototype:ProcessionAudioEvent).

---@class ProcessionGraphic
---@field type ProcessionGraphicType 
---@field sprite Sprite? Mandatory if `type` is `"sprite"`.
---@field animation Animation? Mandatory if `type` is `"animation"`.
---@field catalogue_id number? Mandatory if `type` is `"pod-catalogue"` or `type` is `"location-catalogue"`.

---@class ProcessionGraphicCatalogue
--- Allows a prototype to load variable amount of sprites which may be referenced by index.

---@class ProcessionGraphicCatalogueItem
--- Either animation or sprite must be provided.
---@field index number 
---@field animation Animation? 
---@field sprite Sprite? 

---@class ProcessionGraphicType
--- Types of [ProcessionGraphic](prototype:ProcessionGraphic).

---@alias ProcessionID string
--- The name of a [ProcessionPrototype](prototype:ProcessionPrototype).

---@class ProcessionLayer
--- Describes one aspect of a procession. Animation and picture are interchangeable for types that require it. Loaded as one of the procession layers, based on the value of the `type` key.

---@alias ProcessionLayerInheritanceGroupID string
--- The name of an [ProcessionLayerInheritanceGroup](prototype:ProcessionLayerInheritanceGroup).

---@class ProcessionSet
--- Lists arrivals and departures available for travel to a given surface.
---@field arrival table<number, ProcessionID> 
---@field departure table<number, ProcessionID> 

---@class ProcessionTimeline
--- A wrapper for a collection of [ProcessionLayers](prototype:ProcessionLayer).
---@field duration MapTick The time to play this cutscene regardless of individual layer durations.
---@field special_action_tick MapTick? Time to initiate usage specific actions: - Ascending animation will detach from rocket on this tick. - Descending animation will request hatch to be opened.
---@field draw_switch_tick MapTick? During procession, the pod will at some point start being drawn above the rest of the game: - When ascending this tick will go from world to above. - When descending this tick will go from above to wo...
---@field intermezzo_min_duration MapTick? The real duration of the intermezzo playing will be above this value.
---@field intermezzo_max_duration MapTick? The real duration of the intermezzo playing will be below this value.
---@field layers table<number, ProcessionLayer> 
---@field audio_events table<number, ProcessionAudioEvent> 

---@class ProductPrototype

---@class ProductionHealthEffect
---@field producing number? 
---@field not_producing number? 

---@class ProductionType
--- Specifies how the entity will utilize this fluidbox. `input-output` should only be used for boilers in fluid heating mode.

---@class ProgrammableSpeakerInstrument
---@field name string 
---@field notes table<number, ProgrammableSpeakerNote> Cannot be an empty array.

---@class ProgrammableSpeakerNote
---@field name string 
---@field sound Sound? Cannot contain aggregation. One of `sound` or `cyclic_sound` must be defined. Both cannot be defined together.
---@field cyclic_sound CyclicSound? Cannot contain aggregations. One of `sound` or `cyclic_sound` must be defined. Both cannot be defined together.

---@class ProgressBarStyleSpecification : BaseStyleSpecification
---@field type "progressbar_style" 
---@field bar_width number? 
---@field color Color? 
---@field other_colors table<number, OtherColors> 
---@field bar ElementImageSet? 
---@field bar_background ElementImageSet? 
---@field font string? Name of a [FontPrototype](prototype:FontPrototype).
---@field font_color Color? 
---@field filled_font_color Color? 
---@field embed_text_in_bar boolean? 
---@field side_text_padding number? 

---@class ProjectileAttackParameters : BaseAttackParameters
---@field type "projectile" 
---@field apply_projection_to_projectile_creation_position boolean? 
---@field projectile_center Vector? When used with `projectile_creation_parameters`, this offsets what the turret's sprite looks at. Setting to `{0,1}` will cause the turret to aim one tile up from the target but the projectile will sti...
---@field projectile_creation_distance number? 
---@field shell_particle CircularParticleCreationSpecification? Used to show bullet shells/casings being ejected from the gun, see [artillery shell casings](https://factorio.com/blog/post/fff-345).
---@field projectile_creation_parameters CircularProjectileCreationSpecification? Used to shoot projectiles from arbitrary points. Used by worms. If not set then the launch positions are calculated using `projectile_center` and `projectile_creation_distance`.
---@field projectile_orientation_offset RealOrientation? Used to shoot from different sides of the turret. Setting to `0.25` shoots from the right side, `0.5` shoots from the back, and `0.75` shoots from the left. The turret will look at the enemy as normal...
---@field projectile_creation_offsets table<number, Vector> Used to shoot from multiple points. The turret will look at the enemy as normal but the bullet will spawn from a random offset position. Can be used to create multi-barreled weapons.

---@class ProjectileTriggerDelivery : TriggerDeliveryItem
---@field type "projectile" 
---@field projectile EntityID Name of a [ProjectilePrototype](prototype:ProjectilePrototype).
---@field starting_speed number Starting speed in tiles per tick.
---@field starting_speed_deviation number? 
---@field direction_deviation number? Maximum deviation of the projectile from source orientation, in +/- (`x radians / 2`). Example: `3.14 radians -> +/- (180° / 2)`, meaning up to 90° deviation in either direction of rotation.
---@field range_deviation number? The maximum deviation of the projectile maximum range from `max_range` is `max_range × range_deviation ÷ 2`. This means a deviation of `0.5` will appear as a maximum of `0.25` (25%) deviation of an in...
---@field max_range number? 
---@field min_range number? 

---@class PrototypeStrafeSettings
--- Used by [UnitPrototype](prototype:UnitPrototype).
---@field max_distance number? Must be >= `0`.
---@field ideal_distance number? Must be between 0 and max_distance inclusive.
---@field ideal_distance_tolerance number? Must be >= `0`.
---@field ideal_distance_variance number? Must be >= `0`.
---@field ideal_distance_importance number? Must be between between 0 and 1 inclusive.
---@field ideal_distance_importance_variance number? Must be between 0 and ideal_distance_importance inclusive.
---@field clockwise_chance number? Must be between 0 and 1 inclusive.
---@field face_target boolean? 

---@class PuddleTileEffectParameters
---@field puddle_noise_texture EffectTexture 
---@field water_effect_parameters WaterTileEffectParameters? 
---@field water_effect TileEffectDefinitionID? Only loaded, and mandatory if `water_effect_parameters` is not defined. Must be name of a [TileEffectDefinition](prototype:TileEffectDefinition) which has `shader` set to `"water"`.

---@class PumpConnectorGraphics
--- A mapping of arrays of [PumpConnectorGraphicsAnimations](prototype:PumpConnectorGraphicsAnimation) to all 4 directions of the pump connection (to a fluid wagon).
---@field north table<number, PumpConnectorGraphicsAnimation> Size of the array must be 6 or more.
---@field east table<number, PumpConnectorGraphicsAnimation> Size of the array must be 6 or more.
---@field south table<number, PumpConnectorGraphicsAnimation> Size of the array must be 6 or more.
---@field west table<number, PumpConnectorGraphicsAnimation> Size of the array must be 6 or more.

---@class PumpConnectorGraphicsAnimation
---@field standup_base Animation? 
---@field standup_top Animation? 
---@field standup_shadow Animation? 
---@field connector Animation? 
---@field connector_shadow Animation? 

---@class PushBackTriggerEffectItem : TriggerEffectItem
--- The push back effect used by the [discharge defense](https://wiki.factorio.com/Discharge_defense). Aims to push the target entity away from the source entity by the `distance` from the target entity's...
---@field type "push-back" 
---@field distance number 

---@alias QualityID string
--- The name of a [QualityPrototype](prototype:QualityPrototype).

---@class RadioButtonStyleSpecification : StyleWithClickableGraphicalSetSpecification
---@field type "radiobutton_style" 
---@field font string? Name of a [FontPrototype](prototype:FontPrototype).
---@field font_color Color? 
---@field disabled_font_color Color? 
---@field text_padding number? 

---@class RadiusVisualisationSpecification
--- Sprite to be shown around the entity when it is selected/held in the cursor.
---@field sprite Sprite? 
---@field distance number? Must be greater than or equal to 0.
---@field offset Vector? 
---@field draw_in_cursor boolean? 
---@field draw_on_selection boolean? 

---@class RailFenceDirectionSet
---@field north SpriteVariations? 
---@field northeast SpriteVariations? 
---@field east SpriteVariations? 
---@field southeast SpriteVariations? 
---@field south SpriteVariations? 
---@field southwest SpriteVariations? 
---@field west SpriteVariations? 
---@field northwest SpriteVariations? 

---@class RailFenceGraphicsSet
--- Used for graphics by [RailPrototype](prototype:RailPrototype).
---@field segment_count number Must be 2 or 4.
---@field back_fence_render_layer RenderLayer? 
---@field front_fence_render_layer RenderLayer? 
---@field back_fence_render_layer_secondary RenderLayer? 
---@field front_fence_render_layer_secondary RenderLayer? 
---@field side_A RailFencePictureSet 
---@field side_B RailFencePictureSet 

---@class RailFencePictureSet
---@field ends (RailFenceDirectionSet, RailFenceDirectionSet, RailFenceDirectionSet, RailFenceDirectionSet) 
---@field fence RailFenceDirectionSet 
---@field ends_upper (RailFenceDirectionSet, RailFenceDirectionSet, RailFenceDirectionSet, RailFenceDirectionSet) 
---@field fence_upper RailFenceDirectionSet? 

---@class RailPictureSet
---@field north RailPieceLayers 
---@field northeast RailPieceLayers 
---@field east RailPieceLayers 
---@field southeast RailPieceLayers 
---@field south RailPieceLayers 
---@field southwest RailPieceLayers 
---@field west RailPieceLayers 
---@field northwest RailPieceLayers 
---@field front_rail_endings Sprite16Way? 
---@field back_rail_endings Sprite16Way? 
---@field rail_endings Sprite16Way? Can be used to load rail endings instead of the front and back variants. Only loaded if `front_rail_endings` or `back_rail_endings` are not defined.
---@field segment_visualisation_endings RotatedAnimation? Must contain exactly 16 directions and 6 frames.
---@field render_layers RailRenderLayers 
---@field secondary_render_layers RailRenderLayers? 
---@field slice_origin RailsSliceOffsets? 
---@field fog_mask RailsFogMaskDefinitions? 

---@class RailPieceLayers
--- Used for graphics by [RailPrototype](prototype:RailPrototype) and [RailRemnantsPrototype](prototype:RailRemnantsPrototype).
---@field metals SpriteVariations? May not have more than 16 variations.
---@field backplates SpriteVariations? Must have same number of variations as `metals` or be empty.
---@field ties SpriteVariations? May not have more than 16 variations.
---@field stone_path SpriteVariations? May not have more than 16 variations.
---@field stone_path_background SpriteVariations? May not have more than 16 variations.
---@field segment_visualisation_middle Sprite? 
---@field water_reflection Sprite? 
---@field underwater_structure Sprite? 
---@field shadow_subtract_mask Sprite? 
---@field shadow_mask Sprite? 

---@class RailPlannerAllowElevatedRailsModifier : BoolModifier
---@field type "rail-planner-allow-elevated-rails" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class RailRenderLayers
---@field stone_path_lower RenderLayer? 
---@field stone_path RenderLayer? 
---@field tie RenderLayer? 
---@field screw RenderLayer? 
---@field metal RenderLayer? 
---@field front_end RenderLayer? 
---@field back_end RenderLayer? 
---@field underwater_layer_offset number? 

---@class RailSignalColorToFrameIndex
---@field none number? 
---@field red number? 
---@field green number? 
---@field blue number? 
---@field yellow number? 

---@class RailSignalLightDefinition
---@field light LightDefinition 
---@field shift Vector? 

---@class RailSignalLights
---@field red RailSignalLightDefinition? 
---@field green RailSignalLightDefinition? 
---@field blue RailSignalLightDefinition? 
---@field yellow RailSignalLightDefinition? 

---@class RailSignalPictureSet
---@field structure RotatedAnimation 
---@field structure_render_layer RenderLayer? 
---@field signal_color_to_structure_frame_index RailSignalColorToFrameIndex 
---@field rail_piece RailSignalStaticSpriteLayer? 
---@field upper_rail_piece RailSignalStaticSpriteLayer? 
---@field lights RailSignalLights 
---@field circuit_connector table<number, CircuitConnectorDefinition> 
---@field circuit_connector_render_layer RenderLayer? 
---@field structure_align_to_animation_index table<number, number> 
---@field selection_box_shift table<number, Vector> 

---@class RailSignalStaticSpriteLayer
---@field sprites Animation 
---@field render_layer RenderLayer? 
---@field hide_if_simulation boolean? 
---@field hide_if_not_connected_to_rails boolean? 
---@field shifts table<number, MapPosition> Must be an empty array or contain exactly 16 values.
---@field align_to_frame_index table<number, number> 

---@class RailSupportGraphicsSet
---@field underwater_structure RotatedSprite? 
---@field structure RotatedSprite 
---@field render_layer RenderLayer? 
---@field underwater_layer_offset number? 
---@field water_reflection WaterReflectionDefinition? Refer to [EntityPrototype::water_reflection](prototype:EntityPrototype::water_reflection).

---@class RailSupportOnDeepOilOceanModifier : BoolModifier
---@field type "rail-support-on-deep-oil-ocean" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class RailsFogMaskDefinitions
---@field north FogMaskShapeDefinition? 
---@field east FogMaskShapeDefinition? 
---@field south FogMaskShapeDefinition? 
---@field west FogMaskShapeDefinition? 

---@class RailsSliceOffsets
---@field north Vector? 
---@field east Vector? 
---@field south Vector? 
---@field west Vector? 

---@class RandomRange
--- Define a numerical property in terms of minimum and maximum to be used as a randomly chosen value in that range (inclusively). The maximum cannot be less than the minimum.

---@class RangeMode

---@class RangedValue

---@alias RealOrientation float
--- The smooth orientation. It is a `float` in the range `[0, 1)` that covers a full circle, starting at the top and going clockwise. This means a value of `0` indicates "north", a value of `0.5` indicate...

---@alias RecipeCategoryID string
--- The name of a [RecipeCategory](prototype:RecipeCategory).

---@alias RecipeID string
--- The name of a [RecipePrototype](prototype:RecipePrototype).

---@class RecipeTints
--- If no tint is specified, the machine falls back to [WorkingVisualisations::default_recipe_tint](prototype:WorkingVisualisations::default_recipe_tint).
---@field primary Color? 
---@field secondary Color? 
---@field tertiary Color? 
---@field quaternary Color? 

---@class RenderLayer
--- The render layer specifies the order of the sprite when rendering, most of the objects have it hardcoded in the source, but some are configurable. The union contains valid values from lowest to highes...

---@class ResearchIngredient
--- Defines the amount of an item required to research one unit of a [technology](prototype:TechnologyPrototype). The first member of the tuple is the name of a [ToolPrototype](prototype:ToolPrototype) an...

---@class ResearchTechnologyTipTrigger
---@field type "research" 
---@field technology TechnologyID 

---@class ResearchWithSciencePackTipTrigger
---@field type "research-with-science-pack" 
---@field science_pack ItemID 

---@class Resistance
--- Resistances to certain types of attacks from enemy, and physical damage. See [Damage](https://wiki.factorio.com/Damage).
---@field type DamageTypeID 
---@field decrease number? The [flat resistance](https://wiki.factorio.com/Damage#Decrease.2C_or_.22flat.22_resistance) to the given damage type. (Higher is better)
---@field percent number? The [percentage resistance](https://wiki.factorio.com/Damage#Percentage_resistance) to the given damage type. (Higher is better)

---@alias ResourceCategoryID string
--- The name of a [ResourceCategory](prototype:ResourceCategory).

---@class RichTextSetting

---@class RollingStockRotatedSlopedGraphics
---@field rotated RotatedSprite 
---@field sloped RotatedSprite? 
---@field slope_back_equals_front boolean? 
---@field slope_angle_between_frames number? 

---@class RotateEntityTipTrigger : CountBasedTipTrigger
---@field type "rotate-entity" 

---@class RotatedAnimation : AnimationParameters
---@field layers table<number, RotatedAnimation> If this property is present, all RotatedAnimation definitions have to be placed as entries in the array, and they will all be loaded from there. `layers` may not be an empty table. Each definition in ...
---@field direction_count number? Only loaded if `layers` is not defined. The sequential animation instance is loaded equal to the entities direction within the `direction_count` setting. Direction count to [defines.direction](runtime...
---@field filename FileName? Only loaded, and mandatory if `layers`, `stripes`, and `filenames` are not defined. The path to the sprite file to use.
---@field filenames table<number, FileName> Only loaded if both `layers` and `stripes` are not defined.
---@field lines_per_file number? Only loaded if `layers` is not defined. Mandatory if `filenames` is defined.
---@field slice number? Only loaded if `layers` is not defined. Mandatory if `filenames` is defined.
---@field still_frame number? Only loaded if `layers` is not defined.
---@field counterclockwise boolean? Only loaded if `layers` is not defined.
---@field middle_orientation RealOrientation? Only loaded if `layers` is not defined.
---@field orientation_range number? Only loaded if `layers` is not defined. Automatically clamped to be between `0` and `1`.
---@field apply_projection boolean? Used to fix the inconsistency of direction of the entity in 3d when rendered and direction on the screen (where the 45 degree angle for projection is used). Only loaded if `layers` is not defined.
---@field stripes table<number, Stripe> Only loaded if `layers` is not defined.

---@class RotatedAnimation8Way
--- A map of rotated animations for all 8 directions of the entity. If this is loaded as a single RotatedAnimation, it applies to all directions. Any direction that is not defined defaults to the rotated ...
---@field north RotatedAnimation 
---@field north_east RotatedAnimation? 
---@field east RotatedAnimation? 
---@field south_east RotatedAnimation? 
---@field south RotatedAnimation? 
---@field south_west RotatedAnimation? 
---@field west RotatedAnimation? 
---@field north_west RotatedAnimation? 

---@class RotatedAnimationVariations

---@class RotatedSprite : SpriteParameters
--- Specifies series of sprites used to visualize different rotations of the object.
---@field layers table<number, RotatedSprite> If this property is present, all RotatedSprite definitions have to be placed as entries in the array, and they will all be loaded from there. `layers` may not be an empty table. Each definition in the...
---@field direction_count number? Only loaded, and mandatory if `layers` is not defined. Count of direction (frames) specified.
---@field filename FileName? Only loaded if `layers` is not defined. The path to the sprite file to use.
---@field filenames table<number, FileName> Only loaded, and mandatory if both `layers` and `filename` are not defined.
---@field lines_per_file number? Only loaded if `layers` is not defined. Mandatory if `filenames` is defined.
---@field dice SpriteSizeType? Only loaded if `layers` is not defined. Number of slices this is sliced into when using the "optimized atlas packing" option. If you are a modder, you can just ignore this property. Example: If this i...
---@field dice_x SpriteSizeType? Only loaded if `layers` is not defined. Same as `dice` above, but this specifies only how many slices there are on the x axis.
---@field dice_y SpriteSizeType? Only loaded if `layers` is not defined. Same as `dice` above, but this specifies only how many slices there are on the y axis.
---@field generate_sdf boolean? Only loaded if `layers` is not defined. Unused.
---@field back_equals_front boolean? Only loaded if `layers` is not defined.
---@field apply_projection boolean? Only loaded if `layers` is not defined. Used to fix the inconsistency of direction of the entity in 3d when rendered and direction on the screen (where the 45 degree angle for projection is used).
---@field counterclockwise boolean? Only loaded if `layers` is not defined. Set to `true` to indicate sprites in the spritesheet are in counterclockwise order.
---@field line_length number? Only loaded if `layers` is not defined. Once the specified number of pictures is loaded, other pictures are loaded on other line. This is to allow having more sprites in matrix, to input files with to...
---@field allow_low_quality_rotation boolean? Only loaded if `layers` is not defined.
---@field frames table<number, RotatedSpriteFrame> A list of overrides and customizations for each specific frame within the rotated sprite. This can be used to adjust each individual frame's width, height, and other properties. If this property is pr...

---@class RotatedSpriteFrame
--- Specifies frame-specific properties of an individual sprite within a RotatedSprite set. Some properties are absolute values, and some are relative and inherited from the parent RotatedSprite prototype...
---@field width SpriteSizeType? Width of the sprite in pixels, from 0-4096. If not defined, inherits the width of the parent RotatedSprite.
---@field height SpriteSizeType? Height of the sprite in pixels, from 0-4096. If not defined, inherits the height of the parent RotatedSprite.
---@field x SpriteSizeType? The horizontal offset of the sprite relative to its specific frame within the parent RotatedSprite.
---@field y SpriteSizeType? The vertical offset of the sprite relative to its specific frame within the parent RotatedSprite.
---@field shift Vector? The shift in tiles of this specific frame, relative to the shift of the parent RotatedSprite. `util.by_pixel()` can be used to divide the shift by 32 which is the usual pixel height/width of 1 tile in...

---@class ScriptTriggerEffectItem : TriggerEffectItem
---@field type "script" 
---@field effect_id string The effect ID that will be provided in [on_script_trigger_effect](runtime:on_script_trigger_effect).

---@class ScriptedTechnologyTrigger
--- Triggered only by calling [LuaForce::script_trigger_research](runtime:LuaForce::script_trigger_research). Can be used to show custom scripted triggers in the technology GUI.
---@field type "scripted" 
---@field trigger_description LocalisedString? 
---@field icons table<number, IconData> Can't be an empty array.
---@field icon FileName? Path to the icon file. Only loaded if `icons` is not defined.
---@field icon_size SpriteSizeType? The size of the square icon, in pixels. E.g. `32` for a 32px by 32px icon. Must be larger than `0`. Only loaded if `icons` is not defined.

---@class ScrollBarStyleSpecification : BaseStyleSpecification
---@field background_graphical_set ElementImageSet? 
---@field thumb_button_style ButtonStyleSpecification? 

---@class ScrollPaneStyleSpecification : BaseStyleSpecification
---@field type "scroll_pane_style" 
---@field vertical_flow_style VerticalFlowStyleSpecification? 
---@field horizontal_scrollbar_style HorizontalScrollBarStyleSpecification? 
---@field vertical_scrollbar_style VerticalScrollBarStyleSpecification? 
---@field graphical_set ElementImageSet? 
---@field background_graphical_set ElementImageSet? 
---@field extra_padding_when_activated number? Sets `extra_top_padding_when_activated`, `extra_bottom_padding_when_activated`, `extra_left_padding_when_activated` and `extra_right_padding_when_activated`.
---@field extra_top_padding_when_activated number? 
---@field extra_bottom_padding_when_activated number? 
---@field extra_left_padding_when_activated number? 
---@field extra_right_padding_when_activated number? 
---@field extra_margin_when_activated number? Sets `extra_top_margin_when_activated`, `extra_bottom_margin_when_activated`, `extra_left_margin_when_activated` and `extra_right_margin_when_activated`.
---@field extra_top_margin_when_activated number? 
---@field extra_bottom_margin_when_activated number? 
---@field extra_left_margin_when_activated number? 
---@field extra_right_margin_when_activated number? 
---@field dont_force_clipping_rect_for_contents boolean? 
---@field always_draw_borders boolean? 
---@field scrollbars_go_outside boolean? 

---@class SegmentEngineSpecification
--- Used by [SegmentedUnitPrototype](prototype:SegmentedUnitPrototype) to define and manage the segments that make up the body of the entity.
---@field segments table<number, SegmentSpecification> The segments that compose the entity's body. Must contain no more than 63 entries.

---@class SegmentSpecification
--- A container for a single reference to a [SegmentPrototype](prototype:SegmentPrototype) within a [SegmentEngineSpecification](prototype:SegmentEngineSpecification).
---@field segment EntityID Name of the [SegmentPrototype](prototype:SegmentPrototype) to use in this position.

---@class SelectionModeData
---@field border_color Color 
---@field count_button_color Color? 
---@field chart_color Color? 
---@field cursor_box_type CursorBoxType 
---@field mode SelectionModeFlags 
---@field entity_filters table<number, EntityID> 
---@field entity_type_filters table<number, string> 
---@field tile_filters table<number, TileID> 
---@field started_sound Sound? 
---@field ended_sound Sound? 
---@field play_ended_sound_when_nothing_selected boolean? 
---@field entity_filter_mode ("whitelist"|"blacklist")? 
---@field tile_filter_mode ("whitelist"|"blacklist")? 

---@class SelectionModeFlags
--- An array containing the following values. Some flags only exclude objects from the selection, meaning they need to be combined with another flag to select anything.

---@class SemiPersistentWorldAmbientSoundDefinition
---@field sound Sound 
---@field delay_mean_seconds number? 
---@field delay_variance_seconds number? 

---@class SendItemToOrbitTechnologyTrigger
---@field type "send-item-to-orbit" 
---@field item ItemIDFilter 

---@class SendSpidertronTipTrigger : CountBasedTipTrigger
---@field type "send-spidertron" 
---@field append boolean? 

---@class SendToOrbitMode

---@class SequenceTipTrigger
---@field type "sequence" 
---@field triggers table<number, TipTrigger> List of triggers to fulfill.

---@class SetFilterTipTrigger : CountBasedTipTrigger
---@field type "set-filter" 
---@field entity EntityID? 
---@field match_type_only boolean? 
---@field consecutive boolean? 

---@class SetLogisticRequestTipTrigger : CountBasedTipTrigger
---@field type "set-logistic-request" 
---@field logistic_chest_only boolean? 
---@field entity EntityID? 

---@class SetRecipeTipTrigger : CountBasedTipTrigger
---@field type "set-recipe" 
---@field recipe RecipeID? 
---@field machine EntityID? 
---@field consecutive boolean? 
---@field any_quality boolean? 
---@field uses_fluid boolean? 

---@class SetTileTriggerEffectItem : TriggerEffectItem
---@field type "set-tile" 
---@field tile_name TileID 
---@field radius number 
---@field apply_projection boolean? 
---@field apply_on_space_platform boolean? 
---@field tile_collision_mask CollisionMaskConnector? 

---@class Settings
--- A struct that provides access to the user-set values of startup [mod settings](https://wiki.factorio.com/Tutorial:Mod_settings). It is accessible through the global object named `settings`.
---@field startup table<string, ModSetting> All startup mod settings, indexed by the name of the setting.

---@class ShiftAnimationWaypoints
---@field north table<number, Vector> 
---@field east table<number, Vector> 
---@field south table<number, Vector> 
---@field west table<number, Vector> 

---@class ShootTipTrigger : CountBasedTipTrigger
---@field type "shoot" 
---@field target ("enemy"|"entity")? 

---@class ShowExplosionOnChartTriggerEffectItem : TriggerEffectItem
---@field type "show-explosion-on-chart" 
---@field scale number 

---@class SignalColorMapping : SignalIDConnector
---@field color Color 

---@class SignalIDConnector
---@field type "virtual"|"item"|"fluid"|"recipe"|"entity"|"space-location"|"asteroid-chunk"|"quality" 
---@field name VirtualSignalID|ItemID|FluidID|RecipeID|EntityID|SpaceLocationID|AsteroidChunkID|QualityID Name of the signal.

---@class SimpleBoundingBox
--- An axis aligned bounding box. SimpleBoundingBoxes are usually specified with the short-hand notation of passing an array of exactly 2 numbers. The first position is left_top, the second position is ri...
---@field left_top MapPosition 
---@field right_bottom MapPosition 

---@class SimpleModifier : BaseModifier
---@field modifier number Modification value, which will be added to the variable it modifies.

---@class SimulationDefinition
--- Used by tips and tricks and main menu simulations. Simulations can be controlled at runtime via [LuaSimulation](runtime:LuaSimulation).
---@field planet SpaceLocationID? 
---@field game_view_settings GameViewSettings? 
---@field save FileName? The save file that is used for this simulation. If not given and `generate_map` is `true`, a map is generated by the game.
---@field init_file FileName? This code is run as a (silent) console command inside the simulation when it is first initialized. Since this is run as a console command, the restrictions of console commands apply, e.g. `require` is...
---@field init string? Only loaded if `init_file` is not defined. This code is run as a (silent) console command inside the simulation when it is first initialized. Since this is run as a console command, the restrictions o...
---@field update_file FileName? This code is run as a (silent) console command inside the simulation every time the simulation is updated. Since this is run as a console command, the restrictions of console commands apply, e.g. `req...
---@field update string? Only loaded if `update_file` is not defined. This code is run as a (silent) console command inside the simulation every time the simulation is updated. Since this is run as a console command, the rest...
---@field mods table<number, string> An array of mods whose runtime scripts will be loaded for this simulation, if they are present and enabled.
---@field init_update_count number? Amount of ticks that this simulation should run for before the simulation is shown to the player. These updates happen after init/init_file has been run and at the highest possible rate (> 60 UPS).
---@field length number? How long this simulation takes. In the main menu simulations, another simulation will start after this simulation ends.
---@field generate_map boolean? If `save` is not given and this is true, a map gets generated by the game for use in the simulation.
---@field checkboard boolean? If this is true, the map of the simulation is set to be a lab-tile checkerboard in the area of `{{-20, -15},{20, 15}}` when the scenario is first initialized (before init/init_file run).
---@field hide_health_bars boolean? 
---@field mute_technology_finished_sound boolean? 
---@field mute_alert_sounds boolean? 
---@field volume_modifier number? Multiplier for the simulation volume set by the player in the sound settings.
---@field override_volume boolean? If true, overrides the simulation volume set by the player in the sound settings, simply setting the volume modifier to `1`.
---@field mute_wind_sounds boolean? Overrides whether a simulation has its wind sounds muted. Tips and Tricks simulations and Factoriopedia simulations have their wind sounds muted by default, other simulations don't.
---@field hide_factoriopedia_gradient boolean? 

---@class SingleGraphicLayerProcessionBezierControlPoint
--- One frame in time for a Bezier interpolation.
---@field timestamp MapTick? Mandatory if `opacity` or `tint` is defined.
---@field opacity number? `opacity` and `opacity_t` interpolate a double smoothly over time.
---@field opacity_t number? Bidirectional tangent at the given timestamp.
---@field tint Color? `tint` and `tint_t` interpolate a color smoothly over time.
---@field tint_t Color? Bidirectional tangent at the given timestamp.
---@field rotation number? `rotation` and `rotation_t` interpolate a double smoothly over time.
---@field rotation_t number? Bidirectional tangent at the given timestamp.
---@field scale number? `scale` and `scale_t` interpolate a double smoothly over time.
---@field scale_t number? Bidirectional tangent at the given timestamp.
---@field shift Vector? `shift` and `shift_t` interpolate a vector smoothly over time using `shift_rate` and `shift_rate_t` for a 0-1 rate curve. Vector value.
---@field shift_t Vector? Vector tangent.
---@field shift_rate number? Rate 0-1 value.
---@field shift_rate_t number? Rate tangent.
---@field frame number? the frame of the pod animation played. Used only when 'animation_driven_by_curve' is enabled.

---@class SingleGraphicProcessionLayer
---@field type "single-graphic" 
---@field graphic ProcessionGraphic 
---@field render_layer RenderLayer? 
---@field secondary_draw_order number? 
---@field relative_to EffectRelativeTo? Where the sprite is centered.
---@field compensated_pivot boolean? Swaps the order of sprite shift and rotation.
---@field rotates_with_pod boolean? 
---@field shift_rotates_with_pod boolean? Only applied when the `relative_to` is `pod`.
---@field is_passenger_only boolean? 
---@field clip_with_hatches boolean? 
---@field animation_driven_by_curve boolean? 
---@field frames table<number, SingleGraphicLayerProcessionBezierControlPoint> 

---@class SliderStyleSpecification : BaseStyleSpecification
---@field type "slider_style" 
---@field full_bar ElementImageSet? 
---@field full_bar_disabled ElementImageSet? 
---@field empty_bar ElementImageSet? 
---@field empty_bar_disabled ElementImageSet? 
---@field draw_notches boolean? 
---@field notch ElementImageSet? 
---@field button ButtonStyleSpecification? 
---@field high_button ButtonStyleSpecification? 

---@class SmokeSource
--- Definition of the smoke of an entity.
---@field name TrivialSmokeID 
---@field frequency number Number of smokes generated per entity animation cycle (or per tick for some entities). Can't be negative or infinite.
---@field offset number? Offsets animation cycle, to move at which points of the cycle the smoke gets emitted.
---@field position Vector? Positional offset of smoke source relative to owner entity position. The vector is rotated by orientation of the entity. If any of `north_position`, `north_east_position`, `east_position`, `south_east...
---@field has_8_directions boolean? 
---@field north_position Vector? 
---@field north_east_position Vector? Only loaded if `has_8_directions` is `true`.
---@field east_position Vector? 
---@field south_east_position Vector? Only loaded if `has_8_directions` is `true`.
---@field south_position Vector? 
---@field south_west_position Vector? Only loaded if `has_8_directions` is `true`.
---@field west_position Vector? 
---@field north_west_position Vector? Only loaded if `has_8_directions` is `true`.
---@field deviation Vector? 
---@field starting_frame number? 
---@field starting_frame_deviation number? 
---@field height number? 
---@field height_deviation number? 
---@field starting_vertical_speed number? 
---@field starting_vertical_speed_deviation number? 
---@field vertical_speed_slowdown number? A value between `0` and `1`.

---@class Sound
---@field category SoundType? 
---@field priority number? Sounds with higher priority will replace a sound with lower priority if the maximum sounds limit is reached. 0 is the highest priority, 255 is the lowest priority.
---@field aggregation AggregationSpecification? 
---@field allow_random_repeat boolean? 
---@field audible_distance_modifier number? Modifies how far a sound can be heard. Cannot be less than zero.
---@field game_controller_vibration_data GameControllerVibrationData? 
---@field advanced_volume_control AdvancedVolumeControl? 
---@field speed_smoothing_window_size number? 
---@field variations (SoundDefinition|table<number, SoundDefinition>)? 
---@field filename FileName? Supported sound file formats are `.ogg` (Vorbis and Opus) and `.wav`. Only loaded, and mandatory if `variations` is not defined.
---@field volume number? Only loaded if `variations` is not defined. This sets both min and max volumes. Must be `>= 0`.
---@field min_volume number? Only loaded if `variations` and `volume` are not defined. Must be `>= 0`.
---@field max_volume number? Only loaded if `variations` is not defined. Only loaded if `min_volume` is defined. Must be `>= min_volume`.
---@field preload boolean? Only loaded if `variations` is not defined.
---@field speed number? Speed must be `>= 1 / 64`. This sets both min and max speeds. Only loaded if `variations` is not defined.
---@field min_speed number? Must be `>= 1 / 64`. Only loaded if both `variations` and `speed` are not defined.
---@field max_speed number? Must be `>= min_speed`. Only loaded if `variations` is not defined. Only loaded, and mandatory if `min_speed` is defined.
---@field modifiers (SoundModifier|table<number, SoundModifier>)? Only loaded if `variations` is not defined.

---@class SoundAccent
---@field sound Sound? 
---@field frame number? 
---@field play_for_working_visualisation string? Play the `sound` for a working visualisation of a given [WorkingVisualisation::name](prototype:WorkingVisualisation::name). The name cannot be empty.

---@class SoundDefinition
---@field filename FileName Supported sound file formats are `.ogg` (Vorbis and Opus) and `.wav`.
---@field volume number? This sets both min and max volumes. Must be `>= 0`.
---@field min_volume number? Only loaded if `volume` is not defined. Must be `>= 0`.
---@field max_volume number? Only loaded if `min_volume` is defined. Must be `>= min_volume`.
---@field preload boolean? 
---@field speed number? Speed must be `>= 1 / 64`. This sets both min and max speeds.
---@field min_speed number? Only loaded if `speed` is not defined. Must be `>= 1 / 64`.
---@field max_speed number? Only loaded, and mandatory, if `min_speed` is defined. Must be `>= min_speed`.
---@field modifiers (SoundModifier|table<number, SoundModifier>)? 

---@class SoundModifier
---@field type SoundModifierType 
---@field volume_multiplier number 

---@class SoundModifierType

---@class SoundType
--- This defines which slider in the sound settings affects the volume of this sound. Furthermore, some sound types are mixed differently than others, e.g. zoom level effects are applied.

---@class SpaceConnectionAsteroidSpawnDefinition
---@field type ("entity"|"asteroid-chunk")? 
---@field asteroid EntityID|AsteroidChunkID The type this is loaded as depends on `type`.
---@field spawn_points table<number, SpaceConnectionAsteroidSpawnPoint> 

---@class SpaceConnectionAsteroidSpawnPoint : AsteroidSpawnPoint
---@field distance number 

---@alias SpaceConnectionID string
--- The name of a [SpaceConnectionPrototype](prototype:SpaceConnectionPrototype).

---@class SpaceDustEffectProperties
---@field noise_texture EffectTexture 
---@field asteroid_texture EffectTexture 
---@field asteroid_normal_texture EffectTexture 
---@field animation_speed number? 

---@class SpaceLocationAsteroidSpawnDefinition : AsteroidSpawnPoint
---@field type ("entity"|"asteroid-chunk")? 
---@field asteroid EntityID|AsteroidChunkID The type this is loaded as depends on `type`.

---@alias SpaceLocationID string
--- The name of a [SpaceLocationPrototype](prototype:SpaceLocationPrototype).

---@class SpacePlatformTileDefinition
---@field tile TileID 
---@field position TilePosition 

---@class SpacePlatformsModifier : BoolModifier
---@field type "unlock-space-platforms" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class SpaceTileEffectParameters
--- Nebulae are rendered only behind tiles with the effect, but stars are rendered behind entire terrain. For that reason using two or more tile types with different space effect on one surface is not sup...
---@field scroll_factor number? 
---@field zoom_base_factor number? 
---@field zoom_base_offset number? 
---@field zoom_exponent number? 
---@field zoom_factor number? 
---@field zoom_offset number? 
---@field nebula_scale number? 
---@field nebula_brightness number? 
---@field nebula_saturation number? 
---@field star_density number? 
---@field star_scale number? 
---@field star_parallax number? 
---@field star_shape number? 
---@field star_brightness number? 
---@field star_saturations number? 

---@class SpacingItem
---@field index number The index of the row or column after which to insert `spacing`.
---@field spacing number The spacing in scaled pixels between columns `column` and `column + 1`.

---@class SpawnPoint
--- The definition of a evolution and probability weights for a [spawnable unit](prototype:UnitSpawnDefinition) for a [EnemySpawnerPrototype](prototype:EnemySpawnerPrototype). It can be specified as a tab...
---@field evolution_factor number 
---@field spawn_weight number Must be `>= 0`.

---@class SpeechBubbleStyleSpecification : BaseStyleSpecification
---@field type "speech_bubble_style" 
---@field frame_style FrameStyleSpecification? 
---@field label_style LabelStyleSpecification? 
---@field arrow_graphical_set ElementImageSet? 
---@field close_color Color? 
---@field arrow_indent number? 
---@field pass_through_mouse boolean? 

---@class SpiderEngineSpecification
--- Used by [SpiderVehiclePrototype](prototype:SpiderVehiclePrototype).
---@field legs SpiderLegSpecification|table<number, SpiderLegSpecification> 
---@field walking_group_overlap number? The amount of overlap allowed between spider leg walking groups. Valid values are between 0.0 and 1.0. Default is 0.0 (no overlap); all legs in the current walking group must complete their step befor...

---@class SpiderLegGraphicsSet
---@field joint_turn_offset number? 
---@field joint_render_layer RenderLayer? 
---@field joint RotatedSprite? 
---@field joint_shadow RotatedSprite? 
---@field upper_part SpiderLegPart? 
---@field lower_part SpiderLegPart? 
---@field upper_part_shadow SpiderLegPart? 
---@field lower_part_shadow SpiderLegPart? 
---@field upper_part_water_reflection SpiderLegPart? 
---@field lower_part_water_reflection SpiderLegPart? 
---@field foot RotatedSprite? 
---@field foot_shadow RotatedSprite? 
---@field water_reflection WaterReflectionDefinition? Refer to [EntityPrototype::water_reflection](prototype:EntityPrototype::water_reflection).

---@class SpiderLegPart
---@field top_end RotatedSprite? 
---@field middle RotatedSprite? 
---@field bottom_end RotatedSprite? 
---@field middle_offset_from_top number? 
---@field middle_offset_from_bottom number? 
---@field top_end_length number? 
---@field bottom_end_length number? 
---@field top_end_offset number? The number of tiles in screen space to shift the top end of the leg part AWAY from the top joint.
---@field bottom_end_offset number? The number of tiles in screen space to shift the bottom end of the leg part AWAY from the bottom joint.
---@field render_layer RenderLayer? The sprite layer in which to draw this leg part.

---@class SpiderLegSpecification
--- Used by [SpiderEngineSpecification](prototype:SpiderEngineSpecification) for [SpiderVehiclePrototype](prototype:SpiderVehiclePrototype).
---@field leg EntityID Name of a [SpiderLegPrototype](prototype:SpiderLegPrototype).
---@field mount_position Vector Projected offset from the center of the spider's elevated torso to the point where the leg connects to the body of the spider when the spider is facing due north. This offset should already be project...
---@field ground_position Vector The unprojected offset from the center of the spider's non-elevated torso to the position where the leg touches the ground when the spider is facing due north. This value rotates with the spider's ori...
---@field leg_hit_the_ground_trigger TriggerEffect? Triggers to activate whenever the leg hits the ground, even if the owning spider is actively attacking an entity. For triggers, the source is the leg entity and the target is the leg's current positio...
---@field leg_hit_the_ground_when_attacking_trigger TriggerEffect? Triggers to activate whenever the leg hits the ground and the owning spider is actively attacking an entity. These effects will trigger after `leg_hit_the_ground_trigger` have triggered. For triggers,...
---@field walking_group number The walking group this leg belongs to. Legs in the same walking group move or stay still at the same time, according to the engine that drives them. Walking groups must start at 1 and increment upward...

---@class SpiderLegTriggerEffect
---@field position number A number between 0 and 1 (inclusive) representing the distance from the upper end of the leg (0) to the lower end of the leg (1) where the effects will be triggered. For the upper leg, position 0 repr...
---@field effect TriggerEffect 

---@class SpiderTorsoGraphicsSet
---@field base_animation RotatedAnimation? 
---@field shadow_base_animation RotatedAnimation? 
---@field animation RotatedAnimation? 
---@field shadow_animation RotatedAnimation? 
---@field base_render_layer RenderLayer? 
---@field render_layer RenderLayer? 
---@field water_reflection WaterReflectionDefinition? Refer to [EntityPrototype::water_reflection](prototype:EntityPrototype::water_reflection).

---@class SpiderVehicleGraphicsSet : SpiderTorsoGraphicsSet
--- Used to specify the graphics for [SpiderVehiclePrototype](prototype:SpiderVehiclePrototype).
---@field autopilot_destination_visualisation_render_layer RenderLayer? 
---@field light LightDefinition? 
---@field eye_light LightDefinition? Placed in multiple positions, as determined by `light_positions`.
---@field autopilot_destination_on_map_visualisation Animation? 
---@field autopilot_destination_queue_on_map_visualisation Animation? 
---@field autopilot_destination_visualisation Animation? 
---@field autopilot_destination_queue_visualisation Animation? 
---@field autopilot_path_visualisation_line_width number? 
---@field autopilot_path_visualisation_on_map_line_width number? 
---@field light_positions table<number, table<number, Vector>> Defines where each `eye_light` is placed. One array per eye and each of those arrays should contain one position per body direction.
---@field default_color number? The default mask color for the spider vehicle. Defaults to orange.

---@class SpoilToTriggerResult
---@field trigger Trigger 
---@field items_per_trigger ItemCountType Must be positive (larger than 0).

---@class Sprite : SpriteParameters
--- Specifies one picture that can be used in the game. When there is more than one sprite or [Animation](prototype:Animation) frame with the same source file and dimensions/position in the game, they all...
---@field layers table<number, Sprite> If this property is present, all Sprite definitions have to be placed as entries in the array, and they will all be loaded from there. `layers` may not be an empty table. Each definition in the array ...
---@field filename FileName? Only loaded, and mandatory if `layers` is not defined. The path to the sprite file to use.
---@field dice SpriteSizeType? Only loaded if `layers` is not defined. Number of slices this is sliced into when using the "optimized atlas packing" option. If you are a modder, you can just ignore this property. Example: If this i...
---@field dice_x SpriteSizeType? Only loaded if `layers` is not defined. Same as `dice` above, but this specifies only how many slices there are on the x axis.
---@field dice_y SpriteSizeType? Only loaded if `layers` is not defined. Same as `dice` above, but this specifies only how many slices there are on the y axis.

---@class Sprite16Way
--- A map of sprites for all 16 directions of the entity.
---@field sheets table<number, SpriteNWaySheet> 
---@field sheet SpriteNWaySheet? Only loaded if `sheets` is not defined.
---@field north Sprite? Only loaded, and mandatory if both `sheets` and `sheet` are not defined.
---@field north_north_east Sprite? Only loaded, and mandatory if both `sheets` and `sheet` are not defined.
---@field north_east Sprite? Only loaded, and mandatory if both `sheets` and `sheet` are not defined.
---@field east_north_east Sprite? Only loaded, and mandatory if both `sheets` and `sheet` are not defined.
---@field east Sprite? Only loaded, and mandatory if both `sheets` and `sheet` are not defined.
---@field east_south_east Sprite? Only loaded, and mandatory if both `sheets` and `sheet` are not defined.
---@field south_east Sprite? Only loaded, and mandatory if both `sheets` and `sheet` are not defined.
---@field south_south_east Sprite? Only loaded, and mandatory if both `sheets` and `sheet` are not defined.
---@field south Sprite? Only loaded, and mandatory if both `sheets` and `sheet` are not defined.
---@field south_south_west Sprite? Only loaded, and mandatory if both `sheets` and `sheet` are not defined.
---@field south_west Sprite? Only loaded, and mandatory if both `sheets` and `sheet` are not defined.
---@field west_south_west Sprite? Only loaded, and mandatory if both `sheets` and `sheet` are not defined.
---@field west Sprite? Only loaded, and mandatory if both `sheets` and `sheet` are not defined.
---@field west_north_west Sprite? Only loaded, and mandatory if both `sheets` and `sheet` are not defined.
---@field north_west Sprite? Only loaded, and mandatory if both `sheets` and `sheet` are not defined.
---@field north_north_west Sprite? Only loaded, and mandatory if both `sheets` and `sheet` are not defined.

---@class Sprite4Way
--- Sprites for the 4 major directions of the entity. If this is loaded as a single Sprite, it applies to all directions. This struct is either loaded as `sheets` or `sheet` or a map of one sprite per dir...
---@field sheets table<number, SpriteNWaySheet> 
---@field sheet SpriteNWaySheet? Only loaded if `sheets` is not defined.
---@field north Sprite? Only loaded if both `sheets` and `sheet` are not defined.
---@field east Sprite? Only loaded, and mandatory if both `sheets` and `sheet` are not defined. Only loaded if `north` is defined.
---@field south Sprite? Only loaded, and mandatory if both `sheets` and `sheet` are not defined. Only loaded if `north` is defined.
---@field west Sprite? Only loaded, and mandatory if both `sheets` and `sheet` are not defined. Only loaded if `north` is defined.

---@class SpriteFlags
--- An array containing the following values.

---@class SpriteNWaySheet : SpriteParameters
---@field frames number? Specifies how many of the directions of the SpriteNWay are filled up with this sheet.
---@field generate_sdf boolean? Unused.

---@class SpriteParameters : SpriteSource
---@field priority SpritePriority? 
---@field flags SpriteFlags? 
---@field shift Vector? The shift in tiles. `util.by_pixel()` can be used to divide the shift by 32 which is the usual pixel height/width of 1 tile in normal resolution. Note that 32 pixel tile height/width is not enforced a...
---@field rotate_shift boolean? Whether to rotate the `shift` alongside the sprite's rotation. This only applies to sprites which are procedurally rotated by the game engine (like projectiles, wires, inserter hands, etc).
---@field apply_special_effect boolean? 
---@field scale number? Values other than `1` specify the scale of the sprite on default zoom. A scale of `2` means that the picture will be two times bigger on screen (and thus more pixelated).
---@field draw_as_shadow boolean? Only one of `draw_as_shadow`, `draw_as_glow` and `draw_as_light` can be true. This takes precedence over `draw_as_glow` and `draw_as_light`.
---@field draw_as_glow boolean? Only one of `draw_as_shadow`, `draw_as_glow` and `draw_as_light` can be true. This takes precedence over `draw_as_light`. Draws first as a normal sprite, then again as a light layer. See [https://foru...
---@field draw_as_light boolean? Only one of `draw_as_shadow`, `draw_as_glow` and `draw_as_light` can be true.
---@field occludes_light boolean? Loaded only if `draw_as_shadow`, `draw_as_glow` and `draw_as_light` are `false`, and only by sprites used by tile renderer (decals and underwater patches). The purpose of setting this to `false` is to...
---@field mipmap_count number? Only loaded if this is an icon, that is it has the flag `"group=icon"` or `"group=gui"`. Will be clamped to range `[0, 5]`.
---@field apply_runtime_tint boolean? 
---@field tint_as_overlay boolean? 
---@field invert_colors boolean? 
---@field tint Color? 
---@field blend_mode BlendMode? 
---@field generate_sdf boolean? This property is only used by sprites used in [UtilitySprites](prototype:UtilitySprites) that have the `"icon"` flag set. If this is set to `true`, the game will generate an icon shadow (using signed ...
---@field surface SpriteUsageSurfaceHint? Provides hint to sprite atlas system, so it can try to put sprites that are intended to be used at the same locations to the same sprite atlas.
---@field usage SpriteUsageHint? Provides hint to sprite atlas system, so it can pack sprites that are related to each other to the same sprite atlas.

---@class SpritePriority
--- This sets the "caching priority" of a sprite, so deciding priority of it being included in VRAM instead of streaming it and is therefore a purely technical value. See [here](https://forums.factorio.co...

---@class SpriteSheet : SpriteParameters
---@field layers table<number, SpriteSheet> If this property is present, all SpriteSheet definitions have to be placed as entries in the array, and they will all be loaded from there. `layers` may not be an empty table. Each definition in the a...
---@field variation_count number? 
---@field repeat_count number? 
---@field line_length number? 
---@field filenames table<number, FileName> 
---@field lines_per_file number? Mandatory if `filenames` is defined.
---@field dice SpriteSizeType? Number of slices this is sliced into when using the "optimized atlas packing" option. If you are a modder, you can just ignore this property. Example: If this is 4, the sprite will be sliced into a 4x...
---@field dice_x SpriteSizeType? Same as `dice` above, but this specifies only how many slices there are on the x axis.
---@field dice_y SpriteSizeType? Same as `dice` above, but this specifies only how many slices there are on the y axis.
---@field filename FileName? Only loaded, and mandatory if `layers` and `filenames` are not defined. The path to the sprite file to use.

---@alias SpriteSizeType int16

---@class SpriteSource
---@field filename FileName The path to the sprite file to use.
---@field size (SpriteSizeType|(SpriteSizeType, SpriteSizeType))? The width and height of the sprite. If this is a tuple, the first member of the tuple is the width and the second is the height. Otherwise the size is both width and height. Width and height may only ...
---@field width SpriteSizeType? Mandatory if `size` is not defined. Width of the picture in pixels, from 0-4096.
---@field height SpriteSizeType? Mandatory if `size` is not defined. Height of the picture in pixels, from 0-4096.
---@field x SpriteSizeType? Horizontal position of the sprite in the source file in pixels.
---@field y SpriteSizeType? Vertical position of the sprite in the source file in pixels.
---@field position (SpriteSizeType, SpriteSizeType) Loaded only when `x` and `y` are both `0`. The first member of the tuple is `x` and the second is `y`.
---@field load_in_minimal_mode boolean? Minimal mode is entered when mod loading fails. You are in it when you see the gray box after (part of) the loading screen that tells you a mod error. Modders can ignore this property.
---@field premul_alpha boolean? Whether alpha should be pre-multiplied.
---@field allow_forced_downscale boolean? If `true`, the sprite may be downsampled to half its size on load even when 'Sprite quality' graphics setting is set to 'High'. Whether downsampling happens depends on detected hardware and other grap...

---@class SpriteUsageHint
--- Provides hint to sprite atlas system, so it can pack sprites that are related to each other to the same sprite atlas.

---@class SpriteUsageSurfaceHint
--- Provides hint to sprite atlas system, so it can try to put sprites that are intended to be used at the same locations to the same sprite atlas.

---@class SpriteVariations
---@field sheet SpriteSheet 

---@class StackTransferTipTrigger : CountBasedTipTrigger
---@field type "stack-transfer" 
---@field transfer ("stack"|"inventory"|"whole-inventory")? 

---@class StateSteeringSettings
---@field radius number Not including the radius of the unit.
---@field separation_factor number 
---@field separation_force number 
---@field force_unit_fuzzy_goto_behavior boolean Used only for special "to look good" purposes (like in trailer).

---@class StatelessVisualisation
---@field animation AnimationVariations? One of `nested_visualisations`, `animation` and `light` needs to be defined.
---@field shadow AnimationVariations? Shadow variation count must be equal to animation variation count. Only loaded if `animation` is defined.
---@field light LightDefinition? One of `nested_visualisations`, `animation` and `light` needs to be defined.
---@field count number? 
---@field min_count number? Only loaded if `count` is not defined.
---@field max_count number? Only loaded if `count` is not defined.
---@field period number? 
---@field particle_tick_offset number? 
---@field probability number? Silently clamped to be between 0 and 1.
---@field offset_x RangedValue? 
---@field offset_y RangedValue? 
---@field offset_z RangedValue? 
---@field speed_x RangedValue? 
---@field speed_y RangedValue? 
---@field speed_z RangedValue? 
---@field acceleration_x number? 
---@field acceleration_y number? 
---@field acceleration_z number? 
---@field movement_slowdown_factor_x number? Silently clamped to be between 0 and 1.
---@field movement_slowdown_factor_y number? Silently clamped to be between 0 and 1.
---@field movement_slowdown_factor_z number? Silently clamped to be between 0 and 1.
---@field scale RangedValue? 
---@field begin_scale number? 
---@field end_scale number? 
---@field fade_in_progress_duration number? 
---@field fade_out_progress_duration number? 
---@field spread_progress_duration number? 
---@field adjust_animation_speed_by_base_scale boolean? 
---@field affected_by_wind boolean? 
---@field render_layer RenderLayer? 
---@field positions table<number, Vector> Array may be at most 32 elements.
---@field nested_visualisations (StatelessVisualisation|table<number, StatelessVisualisation>)? One of `nested_visualisations`, `animation` and `light` needs to be defined.
---@field can_lay_on_the_ground boolean? 

---@class StatusColors
---@field idle Color? 
---@field no_minable_resources Color? 
---@field full_output Color? 
---@field insufficient_input Color? 
---@field disabled Color? 
---@field no_power Color? 
---@field working Color? 
---@field low_power Color? 

---@class SteeringSettings
---@field default StateSteeringSettings 
---@field moving StateSteeringSettings 

---@class StorageTankPictures
---@field picture Sprite4Way? 
---@field frozen_patch Sprite4Way? 
---@field window_background Sprite? 
---@field fluid_background Sprite? 
---@field flow_sprite Sprite? 
---@field gas_flow Animation? 

---@class StreamAttackParameters : BaseAttackParameters
---@field type "stream" 
---@field fluid_consumption FluidAmount? 
---@field gun_barrel_length number? 
---@field projectile_creation_parameters CircularProjectileCreationSpecification? 
---@field gun_center_shift (Vector|GunShift4Way)? 
---@field fluids table<number, StreamFluidProperties> Controls which fluids can fuel this stream attack and their potential damage bonuses.

---@class StreamFluidProperties
---@field type FluidID 
---@field damage_modifier number? 

---@class StreamTriggerDelivery : TriggerDeliveryItem
---@field type "stream" 
---@field stream EntityID Name of a [FluidStreamPrototype](prototype:FluidStreamPrototype).
---@field source_offset Vector? 

---@class StretchRule
--- Sets whether a GUI element can be stretched or squashed.

---@class Stripe
--- Used as an alternative way to specify animations.
---@field width_in_frames number 
---@field height_in_frames number Mandatory when Stripe is used in [Animation](prototype:Animation). Optional when it is used in [RotatedAnimation](prototype:RotatedAnimation), where it defaults to [RotatedAnimation::direction_count](...
---@field filename FileName 
---@field x number? 
---@field y number? 

---@class StyleSpecification
--- Loaded as one of the [BaseStyleSpecification](prototype:BaseStyleSpecification) extensions, based on the value of the `type` key.

---@class StyleWithClickableGraphicalSetSpecification : BaseStyleSpecification
---@field default_graphical_set ElementImageSet? 
---@field hovered_graphical_set ElementImageSet? 
---@field clicked_graphical_set ElementImageSet? 
---@field disabled_graphical_set ElementImageSet? 
---@field selected_graphical_set ElementImageSet? 
---@field selected_hovered_graphical_set ElementImageSet? 
---@field game_controller_selected_hovered_graphical_set ElementImageSet? 
---@field selected_clicked_graphical_set ElementImageSet? 
---@field left_click_sound Sound? 

---@class SurfaceCondition
--- Requires Space Age to use.
---@field property SurfacePropertyID 
---@field min number? 
---@field max number? 

---@alias SurfaceID string
--- The name of a [SurfacePrototype](prototype:SurfacePrototype).

---@alias SurfacePropertyID string
--- The name of a [SurfacePropertyPrototype](prototype:SurfacePropertyPrototype).

---@class SurfaceRenderParameters
---@field day_night_cycle_color_lookup DaytimeColorLookupTable? 
---@field shadow_opacity number? 
---@field draw_sprite_clouds boolean? When set to `true` and `clouds` property is not set, the legacy sprite clouds will be rendered on the surface.
---@field clouds CloudsEffectProperties? 
---@field fog FogEffectProperties? 
---@field terrain_tint_effect GlobalTintEffectProperties? 
---@field space_dust_background SpaceDustEffectProperties? 
---@field space_dust_foreground SpaceDustEffectProperties? 

---@class SwitchStyleSpecification : BaseStyleSpecification
---@field type "switch_style" 
---@field left_button_position number? 
---@field middle_button_position number? 
---@field right_button_position number? 
---@field default_background Sprite? 
---@field hover_background Sprite? 
---@field disabled_background Sprite? 
---@field button ButtonStyleSpecification? 
---@field active_label LabelStyleSpecification? 
---@field inactive_label LabelStyleSpecification? 

---@class TabStyleSpecification : StyleWithClickableGraphicalSetSpecification
---@field type "tab_style" 
---@field font string? Name of a [FontPrototype](prototype:FontPrototype).
---@field badge_font string? Name of a [FontPrototype](prototype:FontPrototype).
---@field badge_horizontal_spacing number? 
---@field default_font_color Color? 
---@field selected_font_color Color? 
---@field disabled_font_color Color? 
---@field default_badge_font_color Color? 
---@field selected_badge_font_color Color? 
---@field disabled_badge_font_color Color? 
---@field override_graphics_on_edges boolean? 
---@field increase_height_when_selected boolean? 
---@field left_edge_selected_graphical_set ElementImageSet? 
---@field right_edge_selected_graphical_set ElementImageSet? 
---@field default_badge_graphical_set ElementImageSet? 
---@field selected_badge_graphical_set ElementImageSet? 
---@field hover_badge_graphical_set ElementImageSet? 
---@field press_badge_graphical_set ElementImageSet? 
---@field disabled_badge_graphical_set ElementImageSet? 
---@field draw_grayscale_picture boolean? 

---@class TabbedPaneStyleSpecification : BaseStyleSpecification
---@field type "tabbed_pane_style" 
---@field vertical_spacing number? 
---@field tab_content_frame FrameStyleSpecification? 
---@field tab_container TableStyleSpecification? 

---@class TableStyleSpecification : BaseStyleSpecification
---@field type "table_style" 
---@field horizontal_spacing (number|table<number, SpacingItem>)? 
---@field vertical_spacing (number|table<number, SpacingItem>)? 
---@field cell_padding number? Sets `top_cell_padding`, `right_cell_padding`, `bottom_cell_padding` and `left_cell_padding` to the same value.
---@field top_cell_padding number? 
---@field right_cell_padding number? 
---@field bottom_cell_padding number? 
---@field left_cell_padding number? 
---@field apply_row_graphical_set_per_column boolean? 
---@field wide_as_column_count boolean? 
---@field column_graphical_set ElementImageSet? 
---@field default_row_graphical_set ElementImageSet? 
---@field even_row_graphical_set ElementImageSet? 
---@field odd_row_graphical_set ElementImageSet? 
---@field hovered_graphical_set ElementImageSet? 
---@field clicked_graphical_set ElementImageSet? 
---@field selected_graphical_set ElementImageSet? 
---@field selected_hovered_graphical_set ElementImageSet? 
---@field selected_clicked_graphical_set ElementImageSet? 
---@field background_graphical_set ElementImageSet? 
---@field column_alignments table<number, ColumnAlignment> 
---@field column_widths (ColumnWidthItem|table<number, ColumnWidth>)? 
---@field hovered_row_color Color? 
---@field selected_row_color Color? 
---@field vertical_line_color Color? 
---@field horizontal_line_color Color? 
---@field column_ordering_ascending_button_style ButtonStyleSpecification? 
---@field column_ordering_descending_button_style ButtonStyleSpecification? 
---@field inactive_column_ordering_ascending_button_style ButtonStyleSpecification? 
---@field inactive_column_ordering_descending_button_style ButtonStyleSpecification? 
---@field border BorderImageSet? 

---@alias TechnologyID string
--- The name of a [TechnologyPrototype](prototype:TechnologyPrototype).

---@class TechnologySlotStyleSpecification : ButtonStyleSpecification
---@field type "technology_slot_style" 
---@field highlighted_graphical_set ElementImageSet? 
---@field default_background_shadow ElementImageSet? 
---@field level_band ElementImageSet? 
---@field hovered_level_band ElementImageSet? 
---@field level_offset_x number? 
---@field level_offset_y number? 
---@field level_band_width number? 
---@field level_band_height number? 
---@field level_font string? Name of a [FontPrototype](prototype:FontPrototype).
---@field level_range_font string? Name of a [FontPrototype](prototype:FontPrototype).
---@field level_font_color Color? 
---@field hovered_level_font_color Color? 
---@field level_range_font_color Color? 
---@field hovered_level_range_font_color Color? 
---@field level_range_band ElementImageSet? 
---@field hovered_level_range_band ElementImageSet? 
---@field level_range_offset_x number? 
---@field level_range_offset_y number? 
---@field ingredients_height number? 
---@field default_ingredients_background ElementImageSet? 
---@field hovered_ingredients_background ElementImageSet? 
---@field clicked_ingredients_background ElementImageSet? 
---@field disabled_ingredients_background ElementImageSet? 
---@field highlighted_ingredients_background ElementImageSet? 
---@field ingredients_padding number? 
---@field ingredient_icon_size number? 
---@field ingredient_icon_overlap number? 
---@field clicked_overlay ElementImageSet? 
---@field progress_bar_background ElementImageSet? 
---@field progress_bar ElementImageSet? 
---@field progress_bar_shadow ElementImageSet? 
---@field progress_bar_height number? 
---@field progress_bar_color Color? 
---@field drag_handle_style EmptyWidgetStyleSpecification? 

---@class TechnologyTrigger
--- Loaded as one of the technology triggers, based on the value of the `type` key.

---@class TechnologyUnit
--- Either `count` or `count_formula` must be defined, never both.
---@field count number? How many units are needed. Must be `> 0`.
---@field count_formula MathExpression? Formula that specifies how many units are needed per level of the technology. If the last characters of the prototype name are `-<number>`, the level is taken to be the number, e.g. `physical-projecti...
---@field time number How much time one unit takes to research. In a lab with a crafting speed of `1`, it corresponds to the number of seconds.
---@field ingredients table<number, ResearchIngredient> List of ingredients needed for one unit of research. The items must all be [ToolPrototypes](prototype:ToolPrototype).

---@class TerritorySettings
---@field units table<number, EntityID> Names of the [SegmentedUnitPrototype](prototype:SegmentedUnitPrototype).
---@field territory_index_expression string? Mandatory if `units` is not empty.
---@field territory_variation_expression string? The result will be converted to integer, clamped and used as an index for `units` array. Negative values will result in empty spawn location.
---@field minimum_territory_size number? Minimum number of chunks a territory must have. Below this, it will get deleted.

---@class TextBoxStyleSpecification : BaseStyleSpecification
---@field type "textbox_style" 
---@field font string? Name of a [FontPrototype](prototype:FontPrototype).
---@field font_color Color? 
---@field disabled_font_color Color? 
---@field selection_background_color Color? 
---@field default_background ElementImageSet? 
---@field active_background ElementImageSet? 
---@field game_controller_hovered_background ElementImageSet? 
---@field disabled_background ElementImageSet? 
---@field rich_text_setting RichTextSetting? 
---@field rich_text_highlight_error_color Color? 
---@field rich_text_highlight_warning_color Color? 
---@field rich_text_highlight_ok_color Color? 
---@field selected_rich_text_highlight_error_color Color? 
---@field selected_rich_text_highlight_warning_color Color? 
---@field selected_rich_text_highlight_ok_color Color? 

---@class ThrowCapsuleAction
---@field type "throw" 
---@field attack_parameters AttackParameters 
---@field uses_stack boolean? Whether using the capsule consumes an item from the stack.

---@class ThrusterGraphicsSet : WorkingVisualisations
---@field flame Sprite? 
---@field flame_effect EffectTexture? 
---@field flame_position Vector? 
---@field flame_effect_height number? 
---@field flame_effect_width number? 
---@field flame_half_height number? 
---@field flame_effect_offset number? 
---@field water_reflection WaterReflectionDefinition? Refer to [EntityPrototype::water_reflection](prototype:EntityPrototype::water_reflection).

---@class ThrusterPerformancePoint
---@field fluid_volume number 
---@field fluid_usage FluidAmount 
---@field effectivity number 

---@class TileAndAlpha
---@field tile TileID 
---@field alpha number 

---@class TileBasedParticleTints
--- Used for particles created with [apply_tile_tint](prototype:CreateParticleTriggerEffectItem::apply_tile_tint) defined.
---@field primary Color? 
---@field secondary Color? 

---@class TileBuildSound
---@field small Sound? 
---@field medium Sound? 
---@field large Sound? 
---@field animated Sound? 

---@class TileBuildabilityRule
--- Defines restrictions on what tiles an entity can or must be built on. Note that once the entity has been placed, placing new tiles is not always restricted by these rules for performance reasons. In p...
---@field area SimpleBoundingBox 
---@field required_tiles CollisionMaskConnector? 
---@field colliding_tiles CollisionMaskConnector? 
---@field remove_on_collision boolean? 

---@alias TileEffectDefinitionID string
--- The name of an [TileEffectDefinition](prototype:TileEffectDefinition).

---@alias TileID string
--- The name of a [TilePrototype](prototype:TilePrototype).

---@class TileIDRestriction
--- Name of an allowed tile, or a list of two tile names for entities allowed on transitions.

---@class TileLightPictures : TileSpriteLayout
---@field size number Only powers of 2 from 1 to 128 can be used. Square size of the tile arrangement this sprite is used for. Used to calculate the `width` and `height` of the sprite which cannot be set directly. (width o...

---@class TileMainPictures : TileSpriteLayout
---@field size number Only powers of 2 from 1 to 128 can be used. Square size of the tile arrangement this sprite is used for. Used to calculate the `width` and `height` of the sprite which cannot be set directly. (width o...
---@field probability number? Probability of 1x1 (size = 1) version of tile must be 1.
---@field weights table<number, number> 

---@class TilePosition
--- Coordinates of a tile on a map where each integer `x`/`y` represents a different tile. This uses the same format as [MapPosition](prototype:MapPosition), except it rounds any non-integer `x`/`y` down ...
---@field x number 
---@field y number 

---@class TileRenderLayer

---@class TileSpriteLayout
---@field picture FileName 
---@field scale number? 
---@field x SpriteSizeType? Horizontal position of the sprite in the source file in pixels.
---@field y SpriteSizeType? Vertical position of the sprite in the source file in pixels.
---@field line_length number? Once the specified number of pictures is loaded, other pictures are loaded on other line. This is to allow having longer animations in matrix, to input files with too high width. The game engine limit...
---@field count number? Frame count.

---@class TileSpriteLayoutVariant
---@field spritesheet FileName? 
---@field scale number? 
---@field x SpriteSizeType? Horizontal position of the sprite in the source file in pixels.
---@field y SpriteSizeType? Vertical position of the sprite in the source file in pixels.
---@field tile_height number? Height of the transition sprite in tiles. May be 1 or 2. It is forced to 1 for mask layers and for o_transition. A tile is considered 32px with scale 1 (so 64px with scale 0.5). Shift of the sprite wi...
---@field line_length number? Once the specified number of pictures is loaded, other pictures are loaded on other line. This is to allow having longer animations in matrix, to input files with too high width. The game engine limit...
---@field count number? Frame count.

---@class TileTransitionSpritesheetLayout : TileSpriteLayoutVariant
--- The properties from the parent TileSpriteLayoutVariant provide defaults for the TileTransitionVariantLayouts. The `{inner_corner | outer_corner | side | double_side | u_transition | o_transition}_*` p...
---@field overlay TileTransitionVariantLayout? Only loaded if [TileTransitions::overlay_layout](prototype:TileTransitions::overlay_layout) is not defined in the TileTransitions that load this.
---@field mask TileTransitionVariantLayout? Only loaded if [TileTransitions::mask_layout](prototype:TileTransitions::mask_layout) is not defined in the TileTransitions that load this.
---@field background TileTransitionVariantLayout? Only loaded if [TileTransitions::background_layout](prototype:TileTransitions::background_layout) is not defined in the TileTransitions that load this.
---@field background_mask TileTransitionVariantLayout? Only loaded if [TileTransitions::background_mask_layout](prototype:TileTransitions::background_mask_layout) is not defined in the TileTransitions that load this.
---@field effect_map TileTransitionVariantLayout? Only loaded if [TileTransitions::effect_map_layout](prototype:TileTransitions::effect_map_layout) is not defined in the TileTransitions that load this.
---@field lightmap TileTransitionVariantLayout? Only loaded if [TileTransitions::lightmap_layout](prototype:TileTransitions::lightmap_layout) is not defined in the TileTransitions that load this.
---@field auxiliary_effect_mask TileTransitionVariantLayout? Only loaded if [TileTransitions::auxiliary_effect_mask_layout](prototype:TileTransitions::auxiliary_effect_mask_layout) is not defined in the TileTransitions that load this.
---@field inner_corner_scale number? 
---@field inner_corner_x SpriteSizeType? Horizontal position of the sprite in the source file in pixels.
---@field inner_corner_y SpriteSizeType? Vertical position of the sprite in the source file in pixels.
---@field inner_corner_tile_height number? 
---@field inner_corner_line_length number? 
---@field inner_corner_count number? 
---@field outer_corner_scale number? 
---@field outer_corner_x SpriteSizeType? Horizontal position of the sprite in the source file in pixels.
---@field outer_corner_y SpriteSizeType? Vertical position of the sprite in the source file in pixels.
---@field outer_corner_tile_height number? 
---@field outer_corner_line_length number? 
---@field outer_corner_count number? 
---@field side_scale number? 
---@field side_x SpriteSizeType? Horizontal position of the sprite in the source file in pixels.
---@field side_y SpriteSizeType? Vertical position of the sprite in the source file in pixels.
---@field side_tile_height number? 
---@field side_line_length number? 
---@field side_count number? 
---@field double_side_scale number? 
---@field double_side_x SpriteSizeType? Horizontal position of the sprite in the source file in pixels.
---@field double_side_y SpriteSizeType? Vertical position of the sprite in the source file in pixels.
---@field double_side_tile_height number? 
---@field double_side_line_length number? 
---@field double_side_count number? 
---@field u_transition_scale number? 
---@field u_transition_x SpriteSizeType? Horizontal position of the sprite in the source file in pixels.
---@field u_transition_y SpriteSizeType? Vertical position of the sprite in the source file in pixels.
---@field u_transition_tile_height number? 
---@field u_transition_line_length number? 
---@field u_transition_count number? 
---@field o_transition_scale number? 
---@field o_transition_x SpriteSizeType? Horizontal position of the sprite in the source file in pixels.
---@field o_transition_y SpriteSizeType? Vertical position of the sprite in the source file in pixels.
---@field o_transition_tile_height number? 
---@field o_transition_line_length number? 
---@field o_transition_count number? 

---@class TileTransitionVariantLayout : TileSpriteLayoutVariant
--- The properties from the parent TileSpriteLayoutVariant provide defaults for the properties defined here. The `{inner_corner | outer_corner | side | double_side | u_transition | o_transition}_*` proper...
---@field x_offset SpriteSizeType? 
---@field y_offset SpriteSizeType? 
---@field inner_corner TileSpriteLayoutVariant? Defaults to the values set in the `inner_corner_*` properties.
---@field outer_corner TileSpriteLayoutVariant? Defaults to the values set in the `outer_corner_*` properties.
---@field side TileSpriteLayoutVariant? Defaults to the values set in the `side_*` properties.
---@field double_side TileSpriteLayoutVariant? Defaults to the values set in the `double_side_*` properties.
---@field u_transition TileSpriteLayoutVariant? Defaults to the values set in the `u_transition_*` properties.
---@field o_transition TileSpriteLayoutVariant? Defaults to the values set in the `o_transition_*` properties.
---@field inner_corner_scale number? 
---@field inner_corner_x SpriteSizeType? Horizontal position of the sprite in the source file in pixels.
---@field inner_corner_y SpriteSizeType? Vertical position of the sprite in the source file in pixels.
---@field inner_corner_tile_height number? 
---@field inner_corner_line_length number? 
---@field inner_corner_count number? 
---@field outer_corner_scale number? 
---@field outer_corner_x SpriteSizeType? Horizontal position of the sprite in the source file in pixels.
---@field outer_corner_y SpriteSizeType? Vertical position of the sprite in the source file in pixels.
---@field outer_corner_tile_height number? 
---@field outer_corner_line_length number? 
---@field outer_corner_count number? 
---@field side_scale number? 
---@field side_x SpriteSizeType? Horizontal position of the sprite in the source file in pixels.
---@field side_y SpriteSizeType? Vertical position of the sprite in the source file in pixels.
---@field side_tile_height number? 
---@field side_line_length number? 
---@field side_count number? 
---@field double_side_scale number? 
---@field double_side_x SpriteSizeType? Horizontal position of the sprite in the source file in pixels.
---@field double_side_y SpriteSizeType? Vertical position of the sprite in the source file in pixels.
---@field double_side_tile_height number? 
---@field double_side_line_length number? 
---@field double_side_count number? 
---@field u_transition_scale number? 
---@field u_transition_x SpriteSizeType? Horizontal position of the sprite in the source file in pixels.
---@field u_transition_y SpriteSizeType? Vertical position of the sprite in the source file in pixels.
---@field u_transition_tile_height number? 
---@field u_transition_line_length number? 
---@field u_transition_count number? 
---@field o_transition_scale number? 
---@field o_transition_x SpriteSizeType? Horizontal position of the sprite in the source file in pixels.
---@field o_transition_y SpriteSizeType? Vertical position of the sprite in the source file in pixels.
---@field o_transition_tile_height number? 
---@field o_transition_line_length number? 
---@field o_transition_count number? 

---@class TileTransitions
--- Used for [TilePrototype](prototype:TilePrototype) graphics. Use `layout` with `spritesheet` to define all the tile layers inside the `layout` property. The `*_enabled`, `*_layout` and `*_spritesheet` ...
---@field layout TileTransitionSpritesheetLayout? 
---@field spritesheet FileName? Default spritesheet for all TileSpriteLayouts.
---@field overlay_enabled boolean? 
---@field mask_enabled boolean? 
---@field background_enabled boolean? 
---@field background_mask_enabled boolean? 
---@field effect_map_enabled boolean? 
---@field lightmap_enabled boolean? 
---@field auxiliary_effect_mask_enabled boolean? 
---@field overlay_layout TileTransitionVariantLayout? Overrides the `overlay` definition inside `layout`.
---@field mask_layout TileTransitionVariantLayout? Overrides the `mask` definition inside `layout`.
---@field background_layout TileTransitionVariantLayout? Overrides the `background` definition inside `layout`.
---@field background_mask_layout TileTransitionVariantLayout? Overrides the `background_mask` definition inside `layout`.
---@field effect_map_layout TileTransitionVariantLayout? Overrides the `effect_map` definition inside `layout`.
---@field lightmap_layout TileTransitionVariantLayout? Overrides the `lightmap` definition inside `layout`.
---@field auxiliary_effect_mask_layout TileTransitionVariantLayout? Overrides the `auxiliary_effect_mask` definition inside `layout`.
---@field mask_spritesheet FileName? Only loaded if `layout` or `mask_layout` is defined. Default spritesheet for `mask_layout` and `layout.mask`.
---@field background_spritesheet FileName? Only loaded if `layout` or `background_layout` is defined. Default spritesheet for `background_layout` and `layout.background`.
---@field background_mask_spritesheet FileName? Only loaded if `layout` or `background_mask_layout` is defined. Default spritesheet for `background_mask_layout` and `layout.background_mask`.
---@field effect_map_spritesheet FileName? Only loaded if `layout` or `effect_map_layout` is defined. Default spritesheet for `effect_map_layout` and `layout.effect_map`.
---@field lightmap_spritesheet FileName? Only loaded if `layout` or `lightmap_layout` is defined. Default spritesheet for `lightmap_layout` and `layout.lightmap`.
---@field auxiliary_effect_mask_spritesheet FileName? Only loaded if `layout` or `auxiliary_effect_mask_layout` is defined. Default spritesheet for `auxiliary_effect_mask_layout` and `layout.auxiliary_effect_mask`.
---@field water_patch Sprite? 
---@field overlay_layer_group TileRenderLayer? 
---@field background_layer_group TileRenderLayer? 
---@field waving_effect_time_scale number? 
---@field overlay_layer_offset number? 
---@field masked_overlay_layer_offset number? 
---@field background_layer_offset number? 
---@field masked_background_layer_offset number? 
---@field draw_background_layer_under_tiles boolean? 
---@field background_layer_occludes_light boolean? If drawing under water which is supposed to yield water mask, set this to `false` to not mess up the water mask.
---@field apply_effect_color_to_overlay boolean? 
---@field apply_waving_effect_on_masks boolean? 
---@field apply_waving_effect_on_background_mask boolean? 
---@field draw_simple_outer_corner_over_diagonal boolean? 
---@field offset_background_layer_by_tile_layer boolean? 
---@field inner_corner_weights table<number, number> 
---@field outer_corner_weights table<number, number> 
---@field side_weights table<number, number> 
---@field side_variations_in_group number? 
---@field double_side_weights table<number, number> 
---@field double_side_variations_in_group number? 
---@field u_transition_weights table<number, number> 

---@class TileTransitionsBetweenTransitions : TileTransitions
---@field transition_group1 number 
---@field transition_group2 number 

---@class TileTransitionsToTiles : TileTransitions
---@field to_tiles table<number, TileID> 
---@field transition_group number 

---@class TileTransitionsVariants
---@field main table<number, TileMainPictures> 
---@field material_texture_width_in_tiles number? 
---@field material_texture_height_in_tiles number? 
---@field material_background MaterialTextureParameters? 
---@field light table<number, TileLightPictures> 
---@field material_light MaterialTextureParameters? Must have the same `count` as material_background.
---@field empty_transitions boolean? 
---@field transition TileTransitions? Only loaded, and mandatory if `empty_transitions` is `false`.

---@class TimeElapsedTipTrigger
---@field type "time-elapsed" 
---@field ticks number 

---@class TimeSinceLastTipActivationTipTrigger
---@field type "time-since-last-tip-activation" 
---@field ticks MapTick 

---@class TintProcessionBezierControlPoint
--- One frame in time for a Bezier interpolation.
---@field timestamp MapTick? Mandatory if `opacity` or `tint_upper` or `tint_lower` is defined.
---@field opacity number? `opacity` and `opacity_t` interpolate a double smoothly over time.
---@field opacity_t number? Bidirectional tangent at the given timestamp.
---@field tint_upper Color? `tint_upper` and `tint_upper_t` interpolate a color smoothly over time.
---@field tint_upper_t Color? Bidirectional tangent at the given timestamp.
---@field tint_lower Color? `tint_lower` and `tint_lower_t` interpolate a color smoothly over time.
---@field tint_lower_t Color? Bidirectional tangent at the given timestamp.

---@class TintProcessionLayer
--- Fullscreen overlay which blends gradient from top to bottom edge of the screen using [pre-multiplied alpha blending](prototype:BlendMode::normal).
---@field type "tint" 
---@field render_layer RenderLayer? 
---@field frames table<number, TintProcessionBezierControlPoint> 

---@class TipStatus
--- This is used by [TipsAndTricksItem](prototype:TipsAndTricksItem) for the initial starting status. One of the following values:

---@class TipTrigger
--- Loaded as one of the tip triggers, based on the value of the `type` key.

---@class ToggleRailLayerTipTrigger : CountBasedTipTrigger
---@field type "toggle-rail-layer" 

---@class ToggleShowEntityInfoTipTrigger : CountBasedTipTrigger
---@field type "toggle-show-entity-info" 

---@class TrainBrakingForceBonusModifier : SimpleModifier
---@field type "train-braking-force-bonus" 
---@field infer_icon boolean? If set to `false`, use the icon from [UtilitySprites](prototype:UtilitySprites) for this technology effect icon.
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class TrainPathFinderConstants
---@field train_stop_penalty number 
---@field stopped_manually_controlled_train_penalty number 
---@field stopped_manually_controlled_train_without_passenger_penalty number 
---@field signal_reserved_by_circuit_network_penalty number 
---@field train_in_station_penalty number 
---@field train_in_station_with_no_other_valid_stops_in_schedule number 
---@field train_arriving_to_station_penalty number 
---@field train_arriving_to_signal_penalty number 
---@field train_waiting_at_signal_penalty number 
---@field train_waiting_at_signal_tick_multiplier_penalty number Must be >= 0.
---@field train_with_no_path_penalty number 
---@field train_auto_without_schedule_penalty number 

---@class TrainStopDrawingBoxes
---@field north BoundingBox 
---@field east BoundingBox 
---@field south BoundingBox 
---@field west BoundingBox 

---@class TrainStopLight
---@field picture Sprite4Way 
---@field red_picture Sprite4Way 
---@field light LightDefinition 

---@class TrainVisualizationConstants
---@field not_last_box_color Color 
---@field last_box_color Color 
---@field reverse_box_color Color 
---@field last_reverse_box_color Color 
---@field box_width number 
---@field box_length number 
---@field joint_distance number 
---@field connection_distance number 
---@field final_margin number 
---@field stock_number_scale number 

---@class TransitionApplication
---@field offset boolean? 
---@field pod_offset boolean? 
---@field rotation boolean? 

---@class TransportBeltAnimationSet
---@field animation_set RotatedAnimation 
---@field east_index number? 
---@field west_index number? 
---@field north_index number? 
---@field south_index number? 
---@field starting_south_index number? 
---@field ending_south_index number? 
---@field starting_west_index number? 
---@field ending_west_index number? 
---@field starting_north_index number? 
---@field ending_north_index number? 
---@field starting_east_index number? 
---@field ending_east_index number? 
---@field frozen_patch RotatedSprite? 
---@field east_index_frozen number? Only loaded if `frozen_patch` is defined.
---@field west_index_frozen number? Only loaded if `frozen_patch` is defined.
---@field north_index_frozen number? Only loaded if `frozen_patch` is defined.
---@field south_index_frozen number? Only loaded if `frozen_patch` is defined.
---@field starting_south_index_frozen number? Only loaded if `frozen_patch` is defined.
---@field ending_south_index_frozen number? Only loaded if `frozen_patch` is defined.
---@field starting_west_index_frozen number? Only loaded if `frozen_patch` is defined.
---@field ending_west_index_frozen number? Only loaded if `frozen_patch` is defined.
---@field starting_north_index_frozen number? Only loaded if `frozen_patch` is defined.
---@field ending_north_index_frozen number? Only loaded if `frozen_patch` is defined.
---@field starting_east_index_frozen number? Only loaded if `frozen_patch` is defined.
---@field ending_east_index_frozen number? Only loaded if `frozen_patch` is defined.
---@field alternate boolean? 
---@field belt_reader table<number, BeltReaderLayer> 

---@class TransportBeltAnimationSetWithCorners : TransportBeltAnimationSet
---@field east_to_north_index number? 
---@field north_to_east_index number? 
---@field west_to_north_index number? 
---@field north_to_west_index number? 
---@field south_to_east_index number? 
---@field east_to_south_index number? 
---@field south_to_west_index number? 
---@field west_to_south_index number? 
---@field east_to_north_index_frozen number? Only loaded if `frozen_patch` is defined.
---@field north_to_east_index_frozen number? Only loaded if `frozen_patch` is defined.
---@field west_to_north_index_frozen number? Only loaded if `frozen_patch` is defined.
---@field north_to_west_index_frozen number? Only loaded if `frozen_patch` is defined.
---@field south_to_east_index_frozen number? Only loaded if `frozen_patch` is defined.
---@field east_to_south_index_frozen number? Only loaded if `frozen_patch` is defined.
---@field south_to_west_index_frozen number? Only loaded if `frozen_patch` is defined.
---@field west_to_south_index_frozen number? Only loaded if `frozen_patch` is defined.

---@class TransportBeltConnectorFrame
--- Used to define the graphics for the (in vanilla) yellow frame that is used when a [TransportBeltPrototype](prototype:TransportBeltPrototype) is connected to the circuit network.
---@field frame_main AnimationVariations 
---@field frame_shadow AnimationVariations 
---@field frame_main_scanner Animation 
---@field frame_main_scanner_movement_speed number 
---@field frame_main_scanner_horizontal_start_shift Vector 
---@field frame_main_scanner_horizontal_end_shift Vector 
---@field frame_main_scanner_horizontal_y_scale number 
---@field frame_main_scanner_horizontal_rotation RealOrientation 
---@field frame_main_scanner_vertical_start_shift Vector 
---@field frame_main_scanner_vertical_end_shift Vector 
---@field frame_main_scanner_vertical_y_scale number 
---@field frame_main_scanner_vertical_rotation RealOrientation 
---@field frame_main_scanner_cross_horizontal_start_shift Vector 
---@field frame_main_scanner_cross_horizontal_end_shift Vector 
---@field frame_main_scanner_cross_horizontal_y_scale number 
---@field frame_main_scanner_cross_horizontal_rotation RealOrientation 
---@field frame_main_scanner_cross_vertical_start_shift Vector 
---@field frame_main_scanner_cross_vertical_end_shift Vector 
---@field frame_main_scanner_cross_vertical_y_scale number 
---@field frame_main_scanner_cross_vertical_rotation RealOrientation 
---@field frame_main_scanner_nw_ne Animation 
---@field frame_main_scanner_sw_se Animation 
---@field frame_back_patch SpriteVariations? 
---@field frame_front_patch SpriteVariations? 

---@class TreeVariation
--- Tree has number of "dying" stages, which is deduced from frame count of `shadow` if shadow is defined, otherwise from frame count of `trunk`. Frame count of `leaves` has to be one less than deduced nu...
---@field trunk Animation If `shadow` is not specified, this has to have one more frame than `leaves`.
---@field leaves Animation 
---@field leaf_generation CreateParticleTriggerEffectItem 
---@field branch_generation CreateParticleTriggerEffectItem 
---@field shadow Animation? Shadow must have 1 more `frame_count` than `leaves`.
---@field disable_shadow_distortion_beginning_at_frame number? Only loaded if `shadow` is present. Defaults to `shadow.frame_count - 1`.
---@field normal Animation? Normal must have the same frame_count as `leaves`.
---@field overlay Animation? Overlay must have the same frame_count as `leaves`. Won't be tinted by the tree color unless `apply_runtime_tint` is set to `true` in the sprite definition. See [here](https://forums.factorio.com/view...
---@field underwater Animation? 
---@field underwater_layer_offset number? 
---@field leaves_when_mined_manually number? 
---@field leaves_when_mined_automatically number? 
---@field leaves_when_damaged number? This value is multiplied with the percent of health lost.
---@field leaves_when_destroyed number? 
---@field branches_when_mined_manually number? 
---@field branches_when_mined_automatically number? 
---@field branches_when_damaged number? This value is multiplied with the percent of health lost.
---@field branches_when_destroyed number? 
---@field water_reflection WaterReflectionDefinition? 

---@class Trigger
--- Loaded as one of the [TriggerItem](prototype:TriggerItem) extensions, based on the value of the `type` key.

---@class TriggerDelivery
--- Loaded as one of the [TriggerDeliveryItem](prototype:TriggerDeliveryItem) extensions, based on the value of the `type` key.

---@class TriggerDeliveryItem
--- The abstract base of all [TriggerDeliveries](prototype:TriggerDelivery).
---@field source_effects TriggerEffect? Provides the source of the TriggerDelivery as as both the source and target of the effect.
---@field target_effects TriggerEffect? 

---@class TriggerEffect
--- Loaded as one of the [TriggerEffectItem](prototype:TriggerEffectItem) extensions, based on the value of the `type` key.

---@class TriggerEffectItem
--- The abstract base of all [TriggerEffects](prototype:TriggerEffect).
---@field repeat_count number? 
---@field repeat_count_deviation number? 
---@field probability number? Must be greater than `0` and less than or equal to `1`.
---@field affects_target boolean? 
---@field show_in_tooltip boolean? 
---@field damage_type_filters DamageTypeFilters? Guaranteed to work with [EntityWithHealthPrototype::damaged_trigger_effect](prototype:EntityWithHealthPrototype::damaged_trigger_effect) and [EntityWithHealthPrototype::dying_trigger_effect](prototype...

---@class TriggerEffectWithCooldown
--- A [TriggerEffect](prototype:TriggerEffect) with cooldown conditions, used to limit the frequency of trigger effects that would otherwise fire every single tick. If multiple cooldown conditions are def...
---@field distance_cooldown number? The travel distance between triggers that the triggerer must travel between effects. Negative values will mean there is no cooldown.
---@field initial_distance_cooldown number? The initial state of the distance cooldown. In other words, the distance the triggerer must travel before the first effect can be triggered. Useful for staggering multiple effects.
---@field time_cooldown MapTick? The number of ticks that elapse between triggers.
---@field initial_time_cooldown MapTick? The initial amount of time to wait before triggering the effect for the first time.
---@field effect TriggerEffect 

---@class TriggerItem
--- The abstract base of all [Triggers](prototype:Trigger).
---@field entity_flags EntityPrototypeFlags? Only prototypes with these flags are affected by the trigger item.
---@field collision_mask CollisionMaskConnector? Only prototypes with these collision masks are affected by the trigger item.
---@field ignore_collision_condition boolean? 
---@field trigger_target_mask TriggerTargetMask? The trigger affects only prototypes with these masks.
---@field repeat_count number? 
---@field probability number? Must be greater than 0 and less than or equal to 1.
---@field action_delivery (TriggerDelivery|table<number, TriggerDelivery>)? 
---@field force ForceCondition? Only entities meeting the force condition are affected by the trigger item.

---@class TriggerTargetMask
--- An array of names of [TriggerTargetType](prototype:TriggerTargetType). See [Design discussion: Trigger target type](https://forums.factorio.com/71657) and [Blacklist for prototypes turrets shouldn't a...

---@alias TrivialSmokeID string
--- The name of a [TrivialSmokePrototype](prototype:TrivialSmokePrototype).

---@class TurretAttackModifier : BaseModifier
---@field type "turret-attack" 
---@field infer_icon boolean? If set to `false`, use the icon from [UtilitySprites](prototype:UtilitySprites) for this technology effect icon.
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.
---@field turret_id EntityID Name of the [EntityPrototype](prototype:EntityPrototype) that is affected. This also works for non-turrets such as tanks, however, the bonus does not appear in the entity's tooltips.
---@field modifier number Modification value, which will be added to the current turret attack modifier upon researching.

---@class TurretBaseVisualisation
---@field render_layer RenderLayer? 
---@field secondary_draw_order number? 
---@field enabled_states table<number, TurretState> If not defined, visualisation will be drawn in all states.
---@field draw_when_has_energy boolean? 
---@field draw_when_no_energy boolean? 
---@field draw_when_has_ammo boolean? 
---@field draw_when_no_ammo boolean? 
---@field draw_when_frozen boolean? 
---@field draw_when_not_frozen boolean? 
---@field animation Animation4Way 

---@class TurretGraphicsSet
---@field base_visualisation (TurretBaseVisualisation|table<number, TurretBaseVisualisation>)? 
---@field water_reflection WaterReflectionDefinition? Refer to [EntityPrototype::water_reflection](prototype:EntityPrototype::water_reflection).

---@class TurretSpecialEffect
---@field type "mask-by-circle" 
---@field center TurretSpecialEffectCenter? 
---@field min_radius number? Only loaded if `type` is `"mask-by-circle"`.
---@field max_radius number? Only loaded, and mandatory if `type` is `"mask-by-circle"`.
---@field falloff number? Only loaded if `type` is `"mask-by-circle"`.
---@field attacking_min_radius number? Only loaded if `type` is `"mask-by-circle"`.
---@field attacking_max_radius number? Only loaded if `type` is `"mask-by-circle"`.
---@field attacking_falloff number? Only loaded if `type` is `"mask-by-circle"`.

---@class TurretSpecialEffectCenter
--- If this is loaded as a single Vector, it is used for all directions.
---@field default Vector? 
---@field north Vector? 
---@field north_east Vector? 
---@field east Vector? 
---@field south_east Vector? 
---@field south Vector? 
---@field south_west Vector? 
---@field west Vector? 
---@field north_west Vector? 

---@class TurretState

---@class UndergroundBeltStructure
---@field direction_in Sprite4Way? 
---@field direction_out Sprite4Way? 
---@field back_patch Sprite4Way? 
---@field front_patch Sprite4Way? 
---@field direction_in_side_loading Sprite4Way? 
---@field direction_out_side_loading Sprite4Way? 
---@field frozen_patch_in Sprite4Way? 
---@field frozen_patch_out Sprite4Way? 

---@class UnitAISettings
--- Used by [UnitPrototype](prototype:UnitPrototype) and [SpiderUnitPrototype](prototype:SpiderUnitPrototype).
---@field destroy_when_commands_fail boolean? If enabled, units that repeatedly fail to succeed at commands will be destroyed.
---@field allow_try_return_to_spawner boolean? If enabled, units that have nothing else to do will attempt to return to a spawner.
---@field do_separation boolean? If enabled, units will try to separate themselves from nearby friendly units.
---@field path_resolution_modifier number? Must be between -8 and 8.
---@field strafe_settings PrototypeStrafeSettings? 
---@field size_in_group number? The amount of slots in a unit group this unit takes up. For example, a unit with `groupingSize` of 2 will count as 2 normal-sized units when filling up a unit group. Must be greater than 0.
---@field join_attacks boolean? If enabled, the unit is permitted to join attack groups.

---@class UnitAlternativeFrameSequence
---@field warmup_frame_sequence table<number, number> Indices of frames from the attack parameter animation.
---@field warmup2_frame_sequence table<number, number> Indices of frames from the attack parameter animation.
---@field attacking_frame_sequence table<number, number> Indices of frames from the attack parameter animation.
---@field cooldown_frame_sequence table<number, number> Indices of frames from the attack parameter animation.
---@field prepared_frame_sequence table<number, number> Indices of frames from the attack parameter animation.
---@field back_to_walk_frame_sequence table<number, number> Indices of frames from the attack parameter animation.
---@field warmup_animation_speed number 
---@field attacking_animation_speed number 
---@field cooldown_animation_speed number 
---@field prepared_animation_speed number 
---@field back_to_walk_animation_speed number 

---@class UnitGroupSettings
---@field min_group_gathering_time number Pollution triggered group waiting time is a random time between min and max gathering time
---@field max_group_gathering_time number 
---@field max_wait_time_for_late_members number After the gathering is finished the group can still wait for late members, but it doesn't accept new ones anymore.
---@field max_group_radius number Limits for group radius (calculated by number of numbers).
---@field min_group_radius number 
---@field max_member_speedup_when_behind number When a member falls behind the group he can speedup up till this much of his regular speed.
---@field max_member_slowdown_when_ahead number When a member gets ahead of its group, it will slow down to at most this factor of its speed.
---@field max_group_slowdown_factor number When members of a group are behind, the entire group will slow down to at most this factor of its max speed.
---@field max_group_member_fallback_factor number If a member falls behind more than this times the group radius, the group will slow down to max_group_slowdown_factor.
---@field member_disown_distance number If a member falls behind more than this time the group radius, it will be removed from the group.
---@field tick_tolerance_when_member_arrives number 
---@field max_gathering_unit_groups number Maximum number of automatically created unit groups gathering for attack at any time.
---@field max_unit_group_size number Maximum size of an attack unit group. This only affects automatically-created unit groups; manual groups created through the API are unaffected.

---@class UnitSpawnDefinition
--- It can be specified as a table with named or numbered keys, but not a mix of both. If this is specified as a table with numbered keys then the first value is the unit and the second is the spawn point...
---@field unit EntityID 
---@field spawn_points table<number, SpawnPoint> Array of evolution and probability info, with the following conditions: - The `evolution_factor` must be ascending from entry to entry. - The last entry's weight will be used when the `evolution_facto...

---@class UnlockQualityModifier : BaseModifier
---@field type "unlock-quality" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.
---@field quality QualityID 

---@class UnlockRecipeModifier : BaseModifier
---@field type "unlock-recipe" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.
---@field recipe RecipeID Prototype name of the [RecipePrototype](prototype:RecipePrototype) that is unlocked upon researching.

---@class UnlockRecipeTipTrigger
---@field type "unlock-recipe" 
---@field recipe RecipeID 

---@class UnlockSpaceLocationModifier : BaseModifier
---@field type "unlock-space-location" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.
---@field space_location SpaceLocationID 

---@class UseConfirmTipTrigger : CountBasedTipTrigger
---@field type "use-confirm" 

---@class UseOnSelfCapsuleAction
---@field type "use-on-self" 
---@field attack_parameters AttackParameters 
---@field uses_stack boolean? Whether using the capsule consumes an item from the stack.

---@class UsePipetteTipTrigger : CountBasedTipTrigger
---@field type "use-pipette" 

---@class UseRailPlannerTipTrigger : CountBasedTipTrigger
---@field type "use-rail-planner" 
---@field build_mode BuildMode 

---@class ValveMode
--- Defines the mode of operation for a [ValvePrototype](prototype:ValvePrototype).

---@class VariableAmbientSoundCompositionMode
--- Defines how are individual samples selected and played after each other.

---@class VariableAmbientSoundLayer
---@field name string Name has to be unique across all layers.
---@field variants table<number, Sound> Cannot be empty. Samples within a layer are the [Sound::variations](prototype:Sound::variations). Number of samples must be the same across all variants. Samples cannot have variable volume and all sa...
---@field composition_mode VariableAmbientSoundCompositionMode 
---@field control_layer string? Name of a layer which controls this layer, a layer cannot control itself. Only loaded, and mandatory if `composition_mode` is `"layer-controlled"`.
---@field control_layer_sample_mapping table<number, table<number, number>> Defines a mapping between controlling layer's samples and this (controlled) layer's samples. The number of items in the mapping must be the same as the number of samples in the controlling layer. Item...
---@field has_start_sample boolean? If `true`, the first of [Sound::variations](prototype:Sound::variations) is played at the start of a sequence. The start sample counts towards the [VariableAmbientSoundLayerStateProperties::sequence_l...
---@field has_end_sample boolean? If `true`, the last of [Sound::variations](prototype:Sound::variations) is played at the end of a sequence (if the sequence is long enough). The end sample counts towards the [VariableAmbientSoundLaye...
---@field number_of_sublayers number? If greater than one, samples are composed in overlapping sub-layers, offset from each other. If greater than one, one of `sublayer_starting_offset` or `sublayer_offset` must be defined. Both cannot be...
---@field sublayer_starting_offset (RandomRange|ProbabilityTable)? Specifies starting offset of the second sub-layer. Only loaded if `number_of_sublayers` is greater than one. Cannot be defined together with `sublayer_offset`. The minimum of [RandomRange](prototype:R...
---@field sublayer_offset (RandomRange|ProbabilityTable)? Specifies offset between two sub-layers' samples. This implicitly dictates the sample lengths as two sub-layer offsets. Only loaded if `number_of_sublayers` is greater than one. Cannot be defined toge...
---@field sample_length RandomRange? Explicitly defines sample lengths. The whole sample is played when this is not specified. Cannot be defined together with `sublayer_offset`. The minimum cannot be zero.

---@class VariableAmbientSoundLayerSample
--- First property is the name of a layer. Second property is the sample index.

---@class VariableAmbientSoundLayerStateProperties
---@field enabled boolean? 
---@field variant number? Index of a layer's variant. Cannot be zero.
---@field sequence_length RandomRange? Number of samples in a sequence. The minimum cannot be zero. Mandatory for layers with `"semi-randomized"` [VariableAmbientSoundCompositionMode](prototype:VariableAmbientSoundCompositionMode). Applica...
---@field number_of_repetitions (RandomRange|ProbabilityTable)? The number of times a layer repeats itself until it's considered finished. If it's not defined, the layer never finishes on its own. What counts as repetition depends on the [VariableAmbientSoundCompo...
---@field start_pause RandomRange? Pause before a layer starts playing.
---@field pause_between_samples RandomRange? Pause between individual samples within a sequence. Cannot be defined for `"randomized"` layers without defining `sequence_length` as well. Alternatively, use `pause_between_repetitions` instead. Cann...
---@field pause_between_repetitions RandomRange? Pause between each repetition of a layer. The repetition is not counted until the pause finishes.
---@field end_pause RandomRange? Pause before a layer finishes playing. The last repetition and consequently the layer being finished is not counted until the pause finishes.
---@field silence_instead_of_sample_probability number? A sample replaced by silence still counts as played for the purposes of sequence count, repetition count, pauses, etc. Must be in the `[0.0, 1.0]` interval.

---@class VariableAmbientSoundNextStateConditions
---@field weight number Cannot be zero.
---@field layer_sample VariableAmbientSoundLayerSample? Specified sample must be playing in the specified layer.
---@field previous_state string? 

---@class VariableAmbientSoundNextStateItem
---@field state string Name of the state.
---@field conditions VariableAmbientSoundNextStateConditions Transition to `state` is possible only if all conditions are met.

---@class VariableAmbientSoundNextStateTrigger
--- Defines how a transition to next state is triggered.

---@class VariableAmbientSoundState
---@field name string Name has to be unique across all states.
---@field type VariableAmbientSoundStateType? 
---@field next_state string? Cannot be defined if `next_states` is defined. Doesn't need to be defined if there is only one state.
---@field next_states table<number, VariableAmbientSoundNextStateItem> Cannot be defined if `next_state` is defined. Cannot be defined if there is only one state. Cannot be empty.
---@field next_state_trigger VariableAmbientSoundNextStateTrigger? Mandatory if there is more than one state or if the only state transitions to itself. Can be defined for `regular` states only.
---@field next_state_layers_finished_layers table<number, string> List of name of layers used to trigger state transition. Only loaded, and mandatory if `next_state_trigger` is `"layers-finished"`.
---@field state_duration_seconds number? Defines for how long this state will be active. Mandatory if `next_state_trigger` is `"duration"`. Optionally loaded for `intermezzo` states.
---@field layers_properties table<number, VariableAmbientSoundLayerStateProperties> Must contain as many items as there is layers in the variable track. The items themselves can be empty. The order of items corresponds to the order of layers as they appear in the prototype definition...
---@field start_pause RandomRange? Pause before a layer starts playing. Optionally loaded for `intermezzo` states.
---@field end_pause RandomRange? Pause before a layer finishes playing. The layer being finished is not counted until the pause finishes. Optionally loaded for `intermezzo` states.
---@field number_of_enabled_layers RandomRange? Defines how many layers will be playing. Which layers will be playing is selected randomly. The minimum cannot be zero, the maximum cannot be greater than the number of layers. Cannot be defined if an...

---@class VariableAmbientSoundStateType

---@class VariableAmbientSoundVariableSound
---@field layers table<number, VariableAmbientSoundLayer> Cannot be empty.
---@field intermezzo Sound? 
---@field states table<number, VariableAmbientSoundState> The first state is used as the starting state and cannot be an intermezzo state. Cannot be empty.
---@field length_seconds number Cannot be zero.
---@field alignment_samples number? Number of audio signal samples (default sampling frequency is 44.1kHz) defining a time grid. Music samples are aligned with this grid when queued.

---@class Vector
--- A vector is a two-element array or dictionary containing the x and y components. Positive x goes east, positive y goes south.
---@field x number 
---@field y number 

---@class Vector3D
--- If this is specified as a three-element array then the array items are x, y and z, in that order.
---@field x number 
---@field y number 
---@field z number 

---@class Vector4f
---@field x number 
---@field y number 
---@field z number 
---@field w number 

---@class VectorRotation
---@field frames table<number, Vector> The size of all `frames` must be the same.
---@field render_layer RenderLayer? 

---@class VehicleLogisticsModifier : BoolModifier
---@field type "vehicle-logistics" 
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class VerticalAlign

---@class VerticalFlowStyleSpecification : BaseStyleSpecification
---@field type "vertical_flow_style" 
---@field vertical_spacing number? 

---@class VerticalScrollBarStyleSpecification : ScrollBarStyleSpecification
---@field type "vertical_scrollbar_style" 

---@alias VirtualSignalID string
--- The name of a [VirtualSignalPrototype](prototype:VirtualSignalPrototype).

---@class VisualState
---@field name string 
---@field next_active string 
---@field next_inactive string 
---@field duration number 
---@field color Color? 

---@class VoidEnergySource : BaseEnergySource
--- Void energy sources provide unlimited free energy.
---@field type "void" 

---@class WallPictures
---@field single SpriteVariations? 
---@field straight_vertical SpriteVariations? 
---@field straight_horizontal SpriteVariations? 
---@field corner_right_down SpriteVariations? 
---@field corner_left_down SpriteVariations? 
---@field t_up SpriteVariations? 
---@field ending_right SpriteVariations? 
---@field ending_left SpriteVariations? 
---@field filling SpriteVariations? 
---@field water_connection_patch Sprite4Way? 
---@field gate_connection_patch Sprite4Way? 

---@class WaterReflectionDefinition
--- Entity water reflection. [Currently only renders](https://forums.factorio.com/100703) for [EntityWithHealthPrototype](prototype:EntityWithHealthPrototype).
---@field pictures SpriteVariations? 
---@field orientation_to_variation boolean? 
---@field rotate boolean? 

---@class WaterTileEffectParameters
---@field specular_lightness Color 
---@field foam_color Color 
---@field foam_color_multiplier number 
---@field tick_scale number 
---@field animation_speed number 
---@field animation_scale number|(number, number) 
---@field dark_threshold number|(number, number) 
---@field reflection_threshold number|(number, number) 
---@field specular_threshold number|(number, number) 
---@field textures table<number, EffectTexture> Texture size must be 512x512. Shader variant `"water"` must have 1 texture, `"lava"` and `"wetland-water"` must have 2 textures and `"oil"` must have 4 textures.
---@field near_zoom number? 
---@field far_zoom number? 
---@field lightmap_alpha number? Value 0 makes water appear as water in water mask, but does not occlude lights, and doesn't overwrite lightmap alpha drawn to pixel previously (by background layer of tile transition, or underwater sp...
---@field shader_variation EffectVariation? 
---@field texture_variations_rows number? 
---@field texture_variations_columns number? 
---@field secondary_texture_variations_rows number? 
---@field secondary_texture_variations_columns number? 

---@alias Weight double
--- Weight of an object. The weight is stored as a fixed-size 64 bit integer, with 16 bits reserved for decimal precision, meaning the smallest value step is `1/2^16`.

---@class WireConnectionPoint
--- Definition of a point where circuit network wires can be connected to an entity.
---@field wire WirePosition 
---@field shadow WirePosition 

---@class WirePosition
--- Used by [WireConnectionPoint](prototype:WireConnectionPoint).
---@field copper Vector? 
---@field red Vector? 
---@field green Vector? 

---@class WorkerRobotBatteryModifier : SimpleModifier
---@field type "worker-robot-battery" 
---@field infer_icon boolean? If set to `false`, use the icon from [UtilitySprites](prototype:UtilitySprites) for this technology effect icon.
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class WorkerRobotSpeedModifier : SimpleModifier
---@field type "worker-robot-speed" 
---@field infer_icon boolean? If set to `false`, use the icon from [UtilitySprites](prototype:UtilitySprites) for this technology effect icon.
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class WorkerRobotStorageModifier : SimpleModifier
---@field type "worker-robot-storage" 
---@field infer_icon boolean? If set to `false`, use the icon from [UtilitySprites](prototype:UtilitySprites) for this technology effect icon.
---@field use_icon_overlay_constant boolean? If `false`, do not draw the small "constant" icon over the technology effect icon.

---@class WorkingSound : MainSound
--- This type is used to produce sound from in-game entities when they are working/idle.
---@field main_sounds (MainSound|table<number, MainSound>)? If this property is defined, all properties inherited from MainSound (and not overridden here) are ignored.
---@field max_sounds_per_prototype number? Sets a maximum limit on how many entities of the same prototype will play their working sound. Inactive entities without an `idle_sound` don't count towards this limit. Entities with their working sou...
---@field extra_sounds_ignore_limit boolean? If `true`, entities playing their extra sound don't count towards `max_sounds_per_prototype` limit. 'extra sound' refers to `idle_sound`, `activate_sound` or `deactivate_sound`. Unused when `persisten...
---@field persistent boolean? When `true`, working sounds for all entities of the same prototype are combined into one.
---@field use_doppler_shift boolean? 
---@field idle_sound Sound? The sound to be played when the entity is idle. Might not work with all entities that use working_sound. Unused when `persistent` is `true`.
---@field activate_sound Sound? Might not work with all entities that use working_sound. Unused when `persistent` is `true`.
---@field deactivate_sound Sound? Might not work with all entities that use working_sound. Unused when `persistent` is `true`.
---@field sound_accents (SoundAccent|table<number, SoundAccent>)? Unused when `persistent` is `true`.

---@class WorkingVisualisation
--- Used by crafting machines to display different graphics when the machine is running.
---@field render_layer RenderLayer? 
---@field fadeout boolean? 
---@field synced_fadeout boolean? 
---@field constant_speed boolean? Whether the animations are always played at the same speed, not adjusted to the machine speed.
---@field always_draw boolean? 
---@field animated_shift boolean? 
---@field align_to_waypoint boolean? 
---@field mining_drill_scorch_mark boolean? 
---@field secondary_draw_order number? Used to determine render order for sprites with the same `render_layer` in the same position. Sprites with a higher `secondary_draw_order` are drawn on top.
---@field light LightDefinition? 
---@field effect ("flicker"|"uranium-glow"|"none")? 
---@field apply_recipe_tint ("primary"|"secondary"|"tertiary"|"quaternary"|"none")? Used by [CraftingMachinePrototype](prototype:CraftingMachinePrototype). Has precedence over `apply_tint`.
---@field apply_tint ("resource-color"|"input-fluid-base-color"|"input-fluid-flow-color"|"status"|"none"|"visual-state-color")? Used by [CraftingMachinePrototype](prototype:CraftingMachinePrototype) ("status" and "visual-state-color" only) and [MiningDrillPrototype](prototype:MiningDrillPrototype). For "status" on CraftingMach...
---@field north_animation Animation? 
---@field east_animation Animation? 
---@field south_animation Animation? 
---@field west_animation Animation? 
---@field north_position Vector? 
---@field east_position Vector? 
---@field south_position Vector? 
---@field west_position Vector? 
---@field north_secondary_draw_order number? 
---@field east_secondary_draw_order number? 
---@field south_secondary_draw_order number? 
---@field west_secondary_draw_order number? 
---@field north_fog_mask FogMaskShapeDefinition? If defined, animation in this visualisation layer will be used only as mask for fog effect and will not render in world.
---@field east_fog_mask FogMaskShapeDefinition? If defined, animation in this visualisation layer will be used only as mask for fog effect and will not render in world.
---@field south_fog_mask FogMaskShapeDefinition? If defined, animation in this visualisation layer will be used only as mask for fog effect and will not render in world.
---@field west_fog_mask FogMaskShapeDefinition? If defined, animation in this visualisation layer will be used only as mask for fog effect and will not render in world.
---@field fog_mask FogMaskShapeDefinition? Loaded only if at least one of north_fog_mask, east_fog_mask, south_fog_mask, west_fog_mask is not specified. If defined, animation in this visualisation layer will be used only as mask for fog effect...
---@field animation Animation? 
---@field draw_in_states table<number, string> Only loaded if [WorkingVisualisations::states](prototype:WorkingVisualisations::states) is defined in the WorkingVisualisations that loads this.
---@field draw_when_state_filter_matches boolean? Only loaded if [WorkingVisualisations::states](prototype:WorkingVisualisations::states) is defined in the WorkingVisualisations that loads this.
---@field enabled_by_name boolean? 
---@field name string? 
---@field enabled_in_animated_shift_during_waypoint_stop boolean? 
---@field enabled_in_animated_shift_during_transition boolean? 
---@field frame_based_on_shift_animation_progress boolean? 
---@field scorch_mark_fade_out_duration number? Only loaded, and mandatory if `mining_drill_scorch_mark` is `true`. Cannot be larger than `scorch_mark_lifetime`.
---@field scorch_mark_lifetime number? Only loaded, and mandatory if `mining_drill_scorch_mark` is `true`.
---@field scorch_mark_fade_in_frames number? Only loaded, and mandatory if `mining_drill_scorch_mark` is `true`.

---@class WorkingVisualisations
---@field animation Animation4Way? 
---@field idle_animation Animation4Way? Idle animation must have the same frame count as animation.
---@field always_draw_idle_animation boolean? Only loaded if `idle_animation` is defined.
---@field default_recipe_tint GlobalRecipeTints? 
---@field recipe_not_set_tint GlobalRecipeTints? 
---@field states table<number, VisualState> At least 2 visual states must be defined or no states at all. At most 32 states may be defined.
---@field working_visualisations table<number, WorkingVisualisation> Used to display different animations when the machine is running, for example tinted based on the current recipe.
---@field shift_animation_waypoints ShiftAnimationWaypoints? Only loaded if one of `shift_animation_waypoint_stop_duration` or `shift_animation_transition_duration` is not 0.
---@field shift_animation_waypoint_stop_duration number? Only loaded if `shift_animation_waypoints` is defined.
---@field shift_animation_transition_duration number? Only loaded if `shift_animation_waypoints` is defined.
---@field status_colors StatusColors? Used by [WorkingVisualisation::apply_tint](prototype:WorkingVisualisation::apply_tint).

---@class WorldAmbientSoundDefinition
---@field sound Sound? 
---@field radius number? 
---@field min_entity_count number? Has to be less than or equal to `max_entity_count`.
---@field max_entity_count number? 
---@field entity_to_sound_ratio number? 
---@field average_pause_seconds number? 

---@alias boolean any
--- A variable type which can have one of two values: `true` or `false`. Wikipedia has a [comprehensive article](https://en.wikipedia.org/wiki/Boolean) on Booleans.

---@alias double any
--- Format uses a dot as its decimal delimiter. Doubles are stored in the [double precision](http://en.wikipedia.org/wiki/Double-precision_floating-point_format) floating point format. May not be [NaN](ht...

---@alias float any
--- Format uses a dot as its decimal delimiter. Floats are stored in the [single precision](https://en.wikipedia.org/wiki/Single-precision_floating-point_format) floating point format. May not be [NaN](ht...

---@alias int16 any
--- 16 bit signed integer. Ranges from `-32 768` to `32 767`, or `[-2^15, 2^15-1]`. Decimal numbers are automatically truncated when used in place of `int16`.

---@alias int32 any
--- 32 bit signed integer. Ranges from `-2 147 483 648` to `2 147 483 647`, or `[-2^31, 2^31-1]`. Decimal numbers are automatically truncated when used in place of `int32`.

---@alias int8 any
--- 8 bit signed integer. Ranges from `-128` to `127`, or `[-2^7, 2^7-1]`. Decimal numbers are automatically truncated when used in place of `int8`.

---@alias number any
--- Any kind of integer or floating point number.

---@alias string any
--- Strings are enclosed in double-quotes.

---@alias table any
--- A simple [Lua table](http://www.lua.org/pil/2.5.html). An array is a table that uses continuous integer keys starting at `1`, while a dictionary can use numeric or string keys in any order or combinat...

---@alias uint16 any
--- 16 bit unsigned integer. Ranges from `0` to `65 535`, or `[0, 2^16-1]`. Decimal numbers are automatically truncated when used in place of `uint16`.

---@alias uint32 any
--- 32 bit unsigned integer. Ranges from `0` to `4 294 967 295`, or `[0, 2^32-1]`. Decimal numbers are automatically truncated when used in place of `uint32`.

---@alias uint64 any
--- 64 bit unsigned integer. Ranges from `0` to `18 446 744 073 709 551 615`, or `[0, 2^64-1]`. Decimal numbers are automatically truncated when used in place of `uint64`.

---@alias uint8 any
--- 8 bit unsigned integer. Ranges from `0` to `255`, or `[0, 2^8-1]`. Decimal numbers are automatically truncated when used in place of `uint8`.

