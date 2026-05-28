# SN2PropulsionTweaks

**Get around faster in Subnautica 2** — a deliberately conservative UE4SS Lua mod that boosts your swim speed and the Tadpole's speed, configured in-game via SN2ModSettings. Built with clipping safety in mind: speeds are capped where the game (and physics) stay happy.

---

## What it does

| Slider | Range | Default | Effect |
|---|---|---|---|
| **Swim Speed** | 1–2× | 2× | Swim at the game's natural max-swim speed *without needing fins equipped*. Fins and the Wakemaker still stack on top. |
| **Vehicle Speed (Tadpole)** | 1–2× | 2× | Increases the Tadpole's acceleration → higher cruising speed. |

Each has its own toggle. Set anything to `1×` for vanilla.

### Why only 2×?
This is intentional, not a limitation. Subnautica 2 **soft-caps swim speed** at roughly 2× base (the ceiling you'd hit with Improved Fins + Wakemaker) — push past it and the game just clamps you. Beyond that, higher speeds start **clipping through terrain and outrunning world streaming** (you fall through unloaded seafloor). So the mod stops where it stays safe and useful. The Tadpole is capped at 2× for the same reason — fast vehicles punch through geometry far more easily than a swimming player.

---

## ⚠️ Single-player / host only

Movement is server-authoritative, so this works in single-player and for the **host** of a co-op session. Joining players won't see the effect on their own movement.

---

## Requirements

1. **UE4SS for Subnautica 2** — [Nexus](https://www.nexusmods.com/subnautica2/mods/36) / [GitHub](https://github.com/Subnautica2Modding/Subnautica2-UE4SS)
2. **SN2ModSettings** — [Nexus](https://www.nexusmods.com/subnautica2/mods/20) — the in-game slider UI.

---

## Installation

1. Make sure UE4SS is installed (`dwmapi.dll` next to `Subnautica2-Win64-Shipping.exe`, `ue4ss/` folder beside it).
2. Extract this archive so the `SN2PropulsionTweaks/` folder lands in:
   ```
   <game>\Subnautica2\Binaries\Win64\ue4ss\Mods\
   ```
3. Add this line to `ue4ss\Mods\mods.txt`:
   ```
   SN2PropulsionTweaks : 1
   ```
   (loads it before SN2ModSettings so it appears in the settings UI; otherwise just restart once).
4. Launch → **Settings → Mods → Propulsion Tweaks**.

---

## How it works (technical)

| Aspect | Target | Method |
|---|---|---|
| Swim speed | `UWEMovementSetComponent:SetBaseSwimSpeed()` | Proper setter UFunction, applied **only to the local player pawn's** component (matched by owner, so creatures aren't sped up). |
| Tadpole speed | `UWESubmersibleMovementComponent.MaxSwimAcceleration` | Direct write (× multiplier). Higher acceleration → higher thrust-vs-drag top speed. |

Vanilla base values are snapshotted once so changing a slider always recomputes from the true baseline. Deliberately **not** touched: creatures, swimming friction, turn rate, water currents.

---

## Credits

- **UE4SS** — ported for Subnautica 2 by the [Subnautica2Modding](https://github.com/Subnautica2Modding/Subnautica2-UE4SS) group.
- **SN2ModSettings** by [Just-Chaldea](https://github.com/Just-Chaldea/SN2-ModSettings) — the in-game slider UI.
- ConfigManager pattern adapted from **Capacity & QuickBar Tweaks** by [iTestor](https://www.nexusmods.com/subnautica2/mods/252).

---

## License

MIT — see [LICENSE](./LICENSE).

---

## Changelog

### 1.0.0
- Initial release: player swim speed (1–2×) and Tadpole speed (1–2×), with SN2ModSettings sliders and per-aspect toggles. Conservative caps for clipping safety.
