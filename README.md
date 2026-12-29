# LUMIA Hub

Base repo connected. Modules will be added on operator spec.

## Run (paste in executor)

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/jaygoswami7014/Lumia-Hub/main/LUMIAHub"))()
```

## Files

| file | role |
|---|---|
| `LUMIAHub` | tiny loader — fetches and runs `LUMIA.lua` |
| `LUMIA.lua` | hub base (connection check only, no modules yet) |

## What the base does

- Prints `[LUMIA] connected · v0.1.0 · executor: <name> · place: <PlaceId>`
- Stores `getgenv().LUMIA` (version, executor, userId, placeId, gameId, jobId, loadedAt)
