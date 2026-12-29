# LUMIA — Steal An Egg

Public loader:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/jaygoswami7014/Lumia-Hub/main/LUMIA.lua"))()
```

## v0.3.0
- Black GUI with crimson accent; draggable LH orb (click to open), draggable window header
- 2 clean centered-icon categories: **Steal An Egg** and **Player**
- Steal An Egg: Anti Guard, Remove Animation
- Player: Anti Trap, Anti Hit, Invisible
- Bottom-left hook indicator: `remote hook: active` / `remote hook: unavailable`

## Module notes
- **Anti Guard** — blocks outgoing guard strike/handoff remotes, freezes and disables guard contact, cancels ragdoll/limp.
- **Remove Animation** — sets every `CarryAreaEgg` prompt hold to 0, so eggs are picked up instantly.
- **Anti Trap** — disables placed enemy traps locally (`__DEBRIS` + `PlacedTrap` tag) and breaks you out if trapped.
- **Anti Hit** — cancels ragdoll joints, physics/falling states and the limp remote while active.
- **Invisible** — hides your character, tools, carried egg and trails on your screen and blocks guard hits. This is local only: other players' screens are driven by the server and cannot be changed from the client.

## Custom logo
Upload the LH png as a Roblox decal, then set `LOGO_ASSET_ID = 1234567890` in `CONFIG` at the top of `LUMIA.lua`.
`nil` draws the procedural LH orb.