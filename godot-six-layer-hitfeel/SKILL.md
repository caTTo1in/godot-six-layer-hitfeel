---
name: godot-six-layer-hitfeel
description: >
  Implements crisp, zero-asset 6-layer 2D combat hit-feel ("juice") in Godot 4.3–4.7:
  overlapping-safe global hit-stop, trauma-squared camera shake with directional kick and
  zoom punch, 100% pure-white hit flash shader, exponential knockback with elastic squash
  & stretch (plus optional return-to-home), dual-ring shockwave + spark + bouncy crit
  damage popups, and 3-layer procedural WAV hit SFX (thump + crack + swish). Use when 2D
  melee or action combat in Godot feels flat, floaty, silent, or "like hitting air".
---

# Godot 4 Six-Layer Hit-Feel (6 层打击感技能)

Turn flat, weightless 2D combat ("like hitting air") into punchy, responsive arcade/Metroidvania impact by stacking **six orthogonal feedback layers** onto a single confirmed-hit event.

Every module in `scripts/` is **pure Godot 4 GDScript + `.gdshader`**, requires **zero external plugins, textures, or `.wav` files**, and ships with a first-class `reduced_motion` accessibility toggle.

---

## The Six Layers

| # | Layer | What It Does | Drop-In File |
|---|---|---|---|
| **01** | **Global Hit-Stop (顿帧)** | Drops `Engine.time_scale` to `0.03` for `0.04–0.105s` using a real-time timer (`ignore_time_scale = true`) guarded by a monotonic `_hit_stop_id` so overlapping hits never restore time early. | `scripts/hit_feel_controller.gd` |
| **02** | **Trauma² Shake + Kick + Zoom Punch (震屏)** | Writes `Camera2D.offset` (never moves gameplay bodies!) using `trauma^2` decaying in real time (`Time.get_ticks_usec()`), plus directional camera kick and subtle `zoom` punch. | `scripts/hit_feel_controller.gd` |
| **03** | **100% Pure-White Hit Flash (受击闪白)** | Sets a `canvas_item` shader uniform `flash_amount = 1.0` on impact so the struck target holds solid pure white through hit-stop, then tweens cleanly back to `0.0` in `0.12–0.16s`. | `scripts/hit_flash.gdshader` |
| **04** | **Knockback + Elastic Squash & Return (击退 + 弹性形变)** | Applies a strong initial impulse with exponential ground damping (`lerpf(vx, 0, 9.5 * dt)`), squashes the visual node (`1.38x0.66`), tilts away from the hit, and springs back via `Tween.TRANS_ELASTIC`. Optional smooth return-to-home for training dummies. | `scripts/knockback_squash_component.gd` |
| **05** | **Shockwave + Sparks + Bouncy Numbers (冲击波 + 粒子 + 跳字)** | Spawns a dual-tone chromatic shockwave ring, multi-ray white impact star, two-layer directional sparks, and parabolic `TRANS_BACK` floating damage numbers (with oversized golden `CRIT!` / `BREAK!` callouts). | `scripts/hit_impact_vfx.gd` |
| **06** | **3-Layer Procedural SFX (低中高频三层叠加音效)** | Synthesizes cached 16-bit `AudioStreamWAV` streams in memory at runtime and fires **Thump** (sub-bass kick) + **Crack** (mid transient snap) + **Swish** (high air slice) simultaneously with independent `±12%` pitch jitter (+ bell chime on crits). | `scripts/layered_hit_sfx.gd` |

---

## Tier Presets (Proportional Scaling)

Keep light pokes crisp and finishers explosive by mapping every hit to one of three tiers:

| Tier | Hit-Stop | Trauma | Shake Max | Kick | Zoom Punch | Shockwave Radius | Use Case |
|---|---:|---:|---:|---:|---:|---:|---|
| `small` | `0.040s` | `+0.36` | `34×24px` | `5px` | `+1.8%` | `115px` | Combo starter, fast jab |
| `medium` | `0.068s` | `+0.62` | `34×24px` | `9px` | `+3.5%` | `165px` | Mid combo, aerial sweep, pogo |
| `large` | `0.105s` | `+0.95` | `34×24px` | `16px` | `+6.2%` | `245px` | Combo finisher, critical hit, poise break, parry |

---

## Integration Workflow

1. **Hook into a single confirmed-hit signal** (never poll per frame):
   ```gdscript
   # Inside your combat/player controller on confirmed hit:
   func _on_hit_confirmed(target: Node2D, hit_pos: Vector2, hit_dir: int, damage: int, tier: String, is_crit: bool) -> void:
       hit_feel.impact(tier, hit_dir)                                              # Layers 01 & 02
       target.get_node("KnockbackSquash").apply_hit(hit_dir, knockback_vec, is_crit) # Layers 03 & 04
       HitImpactVfx.spawn(get_parent(), hit_pos, hit_dir, tier, damage, is_crit)   # Layer 05
       LayeredHitSfx.play_hit(self, tier, is_crit)                                 # Layer 06
   ```
2. **Attach `HitFeelController`** as a child of the player or level, and wire its `@export var camera: Camera2D`.
3. **Attach `KnockbackSquashComponent`** to any `CharacterBody2D` enemy/dummy, wire `visual_node`, and assign `hit_flash.gdshader` (as a unique `ShaderMaterial` per instance).
4. **Preserve input responsiveness during hit-stop**: buffer attack, jump, and dash inputs in `_unhandled_input` (which still runs while `Engine.time_scale` is slowed) so player follow-ups fire on frame 1 after freeze ends.
5. **Respect accessibility**: wire your game's "Reduce Motion / Flash" setting into `HitFeelController.reduced_motion`, `KnockbackSquashComponent.reduced_motion`, and `HitImpactVfx.reduced_motion`.
6. **Reset `Engine.time_scale = 1.0`** in `_exit_tree()` whenever changing scenes or pausing.

---

## Reference & Templates

- Deep-dive tuning & pitfalls: [references/tuning-and-gotchas.md](references/tuning-and-gotchas.md)
- Ready-to-use Godot 4 scripts: `scripts/`
- Standalone interactive 6-layer sandbox: `demo/` (press `X`/`Space` to strike, `C` for crit finisher, `1–6` to toggle each layer live!)

---

## Verification Checklist

- [ ] Rapid double-hits 30ms apart always restore `Engine.time_scale` cleanly back to `1.0` after the latest hit-stop finishes.
- [ ] Camera shake decays smoothly during hit-stop and snaps back to `_rest_offset` and `_base_zoom` when trauma reaches `0`.
- [ ] `Camera2D.offset` moves visually only; player/enemy `global_position` and hitboxes are unaffected by shake.
- [ ] Enemy flashes solid `1.0` white during hit-stop and returns to `0.0` cleanly without getting stuck white on rapid hits.
- [ ] `KnockbackSquashComponent` kills any prior squash tween before starting a new one so `scale` never drifts from `Vector2.ONE`.
- [ ] `reduced_motion = true` disables shake, zoom punch, heavy flashes, and elastic distortion while preserving gameplay timing and SFX.
