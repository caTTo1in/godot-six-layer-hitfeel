# Tuning & Gotchas — Godot 4 Six-Layer Hit-Feel

## 1. Why Every Layer Matters Individually

| Layer | Symptom When Missing | Core Rule |
|---|---|---|
| **01 Hit-Stop** | Weapon feels like it passes through paper | Must wait in **real time** (`create_timer(dur, true, false, true)`), never scaled time. |
| **02 Screen Shake** | Hits feel small and disconnected from the world | Write `Camera2D.offset` (not `position`), decay using real `dt` from `Time.get_ticks_usec()`. |
| **03 Hit Flash** | Hard to tell in peripheral vision whether the hit connected | Hold `1.0` pure white during hit-stop; tween to `0.0` in `0.12s` after release. |
| **04 Knockback + Squash** | Enemy looks like an immovable stone statue | High initial speed + fast exponential ground damping (`lerp(..., 9.5 * dt)`) feels weighty without sliding forever. |
| **05 Particles + Numbers** | Energy has nowhere to explode visually | Pair one **macro silhouette** (expanding shockwave ring) with **micro debris** (directional sparks) + bouncy `TRANS_BACK` numbers. |
| **06 Layered SFX** | Visuals look busy but feel hollow | Never rely on a single sine beep; stack sub-bass **Thump** + mid transient **Crack** + high **Swish**, each with independent pitch jitter (`0.88–1.14`). |

---

## 2. Critical Godot 4 Pitfalls

1. **Overlapping Hit-Stop Race Condition**
   - *Bug*: Hit A starts a 0.08s timer, Hit B lands 0.03s later and starts a 0.10s timer. When Hit A's timer finishes at 0.08s, it resets `Engine.time_scale = 1.0` right in the middle of Hit B's freeze!
   - *Fix*: Increment `_hit_stop_id += 1` before `await`, capture `var my_id := _hit_stop_id`, and only restore `Engine.time_scale = 1.0` if `my_id == _hit_stop_id`.
2. **Scene Transition While Frozen**
   - *Bug*: If the player dies or transitions rooms during a hit-stop, the node hosting the `await` is freed and `Engine.time_scale` stays stuck at `0.03` forever.
   - *Fix*: Always set `Engine.time_scale = 1.0` inside `_exit_tree()`.
3. **Shared `ShaderMaterial` Across Multiple Enemies**
   - *Bug*: Setting `flash_amount = 1.0` makes every enemy on screen flash white at once.
   - *Fix*: Duplicate or instantiate a fresh `ShaderMaterial.new()` per enemy in `_ready()`.
4. **Fighting Squash Tweens**
   - *Bug*: Two rapid hits start two `scale` tweens simultaneously, leaving the enemy permanently warped.
   - *Fix*: Always kill the active tween (`if _squash_tween and _squash_tween.is_valid(): _squash_tween.kill()`) before applying the new squash scale.
5. **Damage Numbers Frozen During Hit-Stop**
   - *Tip*: Call `tween.set_ignore_time_scale(true)` on damage popups so the numbers pop immediately on contact, while letting the hit flash hold pure white in scaled time until hit-stop ends!

---

## 3. Godot 4.3 – 4.7 Compatibility

- All five scripts in `scripts/` use standard Godot 4.x APIs (`SceneTree.create_timer(..., ignore_time_scale)`, `AudioStreamWAV.FORMAT_16_BITS`, `PackedByteArray.encode_s16`, `Tween.TRANS_ELASTIC`, `CPUParticles2D`, `Camera2D.offset`).
- Tested for compatibility across **Godot 4.3, 4.4, 4.5, 4.6, and 4.7** (`GL Compatibility` and `Forward+`).
- In **Godot 4.7+**, if your damage popups live inside a `Container`-managed HUD, you can optionally animate `Control.offset_transform_*` without disturbing layout sorting.
