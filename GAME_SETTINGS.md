# Factorio Game Settings Explained

This document explains the various Factorio configuration files and what each controls.

## Configuration Files

Factorio uses three main configuration files for server and map settings:

### 1. `factorio-server-settings.json`
**What it controls:** Multiplayer server behavior
- Max players, passwords, authentication
- Autosave intervals
- Admin controls
- Network settings (upload limits, latency)
- Visibility (public/LAN/private)

**Does NOT control:** Map generation, enemies, resources, gameplay

---

### 2. `factorio-map-gen-settings.json`
**What it controls:** How the map is generated (when creating new save)
- **Resource settings** (frequency, size, richness)
  - Coal, iron, copper, stone, uranium, oil
- **Terrain** (water, cliffs, trees)
- **Enemy bases** (frequency, size - set to 0 for no enemies)
- Starting area size
- Map dimensions

**Important:** Only applies when **creating a NEW save file**. Changing this won't affect existing saves.

---

### 3. `factorio-map-settings.json`
**What it controls:** Gameplay mechanics (applies to existing saves)
- **Enemy behavior** (evolution, expansion, attacks)
- **Pollution** (spread, damage to trees)
- **Difficulty** (recipe/tech costs)
- Pathfinding and AI behavior

**Important:** Can be updated for existing saves, but some settings only apply to new games.

---

## Current Configuration

### No Enemies Setup ✅

We've configured **NO ENEMIES** in two ways:

**1. In `factorio-map-gen-settings.json`:**
```json
"enemy-base": {
  "frequency": 0,
  "size": 0,
  "richness": 0
}
```
This prevents enemy bases from spawning when creating a new map.

**2. In `factorio-map-settings.json`:**
```json
"enemy_evolution": {
  "enabled": false
}
"enemy_expansion": {
  "enabled": false
}
```
This disables enemy evolution and expansion entirely.

**3. Peaceful mode:**
```json
"peaceful_mode": true
```
Enemies won't attack unless you attack them first.

---

### Rich Resources Setup ✅

We've increased resource richness to **3x** (very rich):

```json
"coal": {
  "frequency": 1,      // Normal number of patches
  "size": 2,           // 2x larger patches
  "richness": 3        // 3x more ore per tile
}
```

**What each parameter means:**

| Parameter | Value | Effect |
|-----------|-------|--------|
| `frequency` | 0-6 | How often patches appear (1 = normal, 0 = none, 6 = very frequent) |
| `size` | 0-6 | How large each patch is (1 = normal, 6 = very large) |
| `richness` | 0-6 | How much ore per tile (1 = normal, 6 = very rich) |

**Current settings:**
- **Frequency:** 1 (normal) - Patches appear at normal intervals
- **Size:** 2 (big) - Each patch is 2x larger than normal
- **Richness:** 3 (very rich) - Each tile has 3x more ore

**Why this combination?**
- Normal frequency keeps exploration interesting
- Larger patches mean less walking between mining spots
- Higher richness means each patch lasts longer (less need to relocate)
- Perfect for AI development (less time mining, more time building!)

---

## Customizing Settings

### Want Even Richer Resources?

Edit `factorio-map-gen-settings.json`:

```json
"iron-ore": {
  "frequency": 1,
  "size": 3,        // Change to 3-6 for bigger patches
  "richness": 6     // Change to 6 for maximum richness
}
```

**Recommended for AI development:**
- Richness: 3-6 (AI doesn't need to worry about running out)
- Size: 2-3 (larger patches = less relocation)
- Frequency: 1-2 (easy to find resources)

---

### Want Enemies Back?

Edit `factorio-map-gen-settings.json`:

```json
"enemy-base": {
  "frequency": 1,   // Normal spawning
  "size": 1,        // Normal base size
  "richness": 1     // Normal enemies
}
```

And `factorio-map-settings.json`:

```json
"peaceful_mode": false,
"enemy_evolution": {
  "enabled": true,
  "time_factor": 0.000004,
  "destroy_factor": 0.002,
  "pollution_factor": 0.0000015
}
```

---

### Starting Area Size

Edit `factorio-map-gen-settings.json`:

```json
"starting_area": "big"
```

Options: `"none"`, `"very-low"`, `"low"`, `"normal"`, `"high"`, `"very-high"`, `"big"`, `"very-big"`

**Current:** `"big"` - Large clear area around spawn with no enemies (good for AI to set up initial base).

---

## Applying Settings

### For NEW Saves

Settings apply automatically when creating a new save:

```bash
# With Docker
docker-compose exec factorio /bin/bash -c "factorio --create ./saves/ai-test-world.zip --map-gen-settings /factorio/config/map-gen-settings.json --map-settings /factorio/config/map-settings.json"
```

### For EXISTING Saves

**Map generation settings:** Cannot be changed (terrain/resources already generated).

**Map settings:** Some can be changed via console commands:

```
/c game.map_settings.enemy_evolution.enabled = false
/c game.map_settings.peaceful_mode = true
/c game.map_settings.pollution.enabled = false
```

Or by editing the save file's map settings (advanced).

---

## Complete Resource Settings Reference

All available resources and their current settings:

| Resource | Frequency | Size | Richness | Notes |
|----------|-----------|------|----------|-------|
| **Iron ore** | 1 | 2 | 3 | Most important for AI |
| **Copper ore** | 1 | 2 | 3 | Essential for circuits |
| **Coal** | 1 | 2 | 3 | Power and smelting |
| **Stone** | 1 | 2 | 3 | Furnaces, rails, walls |
| **Uranium ore** | 1 | 1.5 | 2 | Late game, less critical |
| **Crude oil** | 1 | 1.5 | 2 | Mid-late game |
| **Trees** | 1 | 1 | 1 | Normal (wood source) |
| **Enemy bases** | 0 | 0 | 0 | **DISABLED** |

---

## Server Settings Reference

Key settings in `factorio-server-settings.json`:

```json
{
  "name": "Server name in browser",
  "description": "Description",
  "max_players": 5,

  "visibility": {
    "public": false,   // Not listed publicly
    "lan": true        // Visible on LAN
  },

  "game_password": "",  // No password required

  "autosave_interval": 10,  // Save every 10 minutes
  "autosave_slots": 5,      // Keep 5 autosaves

  "auto_pause": false       // Don't pause when no players
}
```

---

## Recommended Settings for AI Development

### Maximum Resources (for quick development)
```json
"iron-ore": { "frequency": 2, "size": 6, "richness": 6 }
```

### Peaceful Mode (no enemy distractions)
```json
"peaceful_mode": true,
"enemy-base": { "frequency": 0, "size": 0, "richness": 0 }
```

### Large Starting Area
```json
"starting_area": "very-big"
```

### Disable Pollution (less complexity)
```json
"pollution": { "enabled": false }
```

---

## Testing Your Settings

After changing settings:

1. **Create new save with new settings:**
   ```bash
   docker-compose exec factorio /bin/bash -c "factorio --create ./saves/test.zip"
   ```

2. **Check resource richness in-game:**
   - Hover over ore patch
   - Look at the number (should be 3x normal)

3. **Verify no enemies:**
   - Use map view (M key)
   - No red areas (enemy bases)

---

## Troubleshooting

**Q: Changed settings but still see old resources?**
A: Map generation settings only apply to NEW saves. Create a fresh save.

**Q: How do I know what's "normal"?**
A: Value of `1` is normal/default for all settings.

**Q: Can I make resources infinite?**
A: Not directly, but richness of 6 makes patches last a VERY long time.

**Q: What if I want enemies but no pollution?**
A: Keep enemies enabled, but disable pollution in map-settings.json.

---

## Quick Reference: Setting Scales

All settings use similar scales:

| Value | Effect |
|-------|--------|
| **0** | None/Disabled |
| **0.5** | Very low/rare |
| **1** | Normal (default) |
| **2** | Double |
| **3** | Triple |
| **6** | Maximum |

---

For more details, see:
- [Factorio Wiki: Map Generator](https://wiki.factorio.com/Map_generator)
- [Factorio Wiki: Map Settings](https://wiki.factorio.com/Map_settings)
