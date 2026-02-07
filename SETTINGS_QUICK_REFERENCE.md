# Quick Settings Reference

## Current Configuration ✅

### ✅ No Enemies
- Enemy bases won't spawn
- Evolution disabled
- Expansion disabled
- Peaceful mode enabled

### ✅ Rich Resources (3x)
- **Iron, Copper, Coal, Stone:** 3x richness, 2x size
- **Oil, Uranium:** 2x richness, 1.5x size
- Normal frequency (easy to find)
- Large starting area

### ✅ Server Settings
- RCON: Port 27015, password "factorio"
- Game Port: 34197
- Autosave: Every 10 minutes
- Max players: 5
- LAN visible, not public

## Files

| File | Purpose | When Applied |
|------|---------|--------------|
| `factorio-server-settings.json` | Server/multiplayer config | Always |
| `factorio-map-gen-settings.json` | Map generation (terrain, resources) | **New saves only** |
| `factorio-map-settings.json` | Gameplay (enemies, pollution) | Always |

## Creating a New Save with These Settings

```powershell
# Using the helper script (recommended)
.\docker-init-save.ps1
# Choose option 1 (Create new save)

# Or manually
docker-compose exec factorio /bin/bash -c "factorio --create ./saves/ai-test-world.zip --map-gen-settings /factorio/config/map-gen-settings.json --map-settings /factorio/config/map-settings.json"
docker-compose restart factorio
```

## Tweaking Settings

### Want MORE Resources?

Edit `factorio-map-gen-settings.json`:
```json
"iron-ore": {
  "frequency": 2,    // More patches (1-6)
  "size": 6,         // Bigger patches (1-6)
  "richness": 6      // More ore per tile (1-6)
}
```

Then create a **new save** for changes to take effect.

### Want Enemies?

Edit `factorio-map-gen-settings.json`:
```json
"enemy-base": {
  "frequency": 1,
  "size": 1,
  "richness": 1
}
```

Edit `factorio-map-settings.json`:
```json
"peaceful_mode": false,
"enemy_evolution": {
  "enabled": true
}
```

### Want Infinite Resources?

Can't make truly infinite, but you can make them last VERY long:
```json
"richness": 6  // Maximum richness
```

## See Also

- **[GAME_SETTINGS.md](GAME_SETTINGS.md)** - Detailed explanation of all settings
- **[DOCKER_SETUP.md](DOCKER_SETUP.md)** - Docker server documentation
