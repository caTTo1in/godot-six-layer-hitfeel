# Godot 4 Six-Layer Hit-Feel Skill (`godot-six-layer-hitfeel`)

> **6 层细节，叠出爽快一击** — 一个零外部资源依赖的 **Godot 4 (4.3–4.7) 2D 打击感 AI 技能包 + 即插即用脚本 + 独立可运行演示工程**。
>
> A zero-asset **Agent Skill + drop-in Godot 4 GDScript/Shader pack** that upgrades flat, weightless 2D melee combat ("like hitting air") into crisp, punchy arcade/Metroidvania impact by stacking **6 orthogonal feedback layers**.

![Six-Layer Hit-Feel Before vs After Demo](assets/demo-hitfeel.gif)

---

## Why This Skill? / 为什么做这个技能包？

很多 2D 动作游戏原型「砍中了、血也扣了，但手感像砍空气」，问题往往不是缺某一个炫酷特效，而是缺少 **6 层短促反馈在同一帧叠在一起的协同**：

| # | Layer / 层级 | Effect / 作用 | Included File / 文件 |
|---|---|---|---|
| **01** | **Global Hit-Stop (全局顿帧)** | 命中瞬间 `Engine.time_scale = 0.03` 停顿 `0.04–0.105s`，使用实时间计时器 + 递增 ID 防重叠错乱 | [`scripts/hit_feel_controller.gd`](scripts/hit_feel_controller.gd) |
| **02** | **Trauma² Shake + Kick + Zoom (震屏与微推镜)** | 写入 `Camera2D.offset`（不移动碰撞体），实时间衰减，叠加方向踢动与暴击微缩放 | [`scripts/hit_feel_controller.gd`](scripts/hit_feel_controller.gd) |
| **03** | **100% Pure-White Flash (受击闪白)** | 受击瞬间整尊纯白 `1.0` 贯穿顿帧，解除顿帧后 `0.12s` 干净褪去 | [`scripts/hit_flash.gdshader`](scripts/hit_flash.gdshader) |
| **04** | **Knockback + Elastic Squash & Return (击退 + 弹性压扁 + 自动归位)** | 高初速 + 指数地面刹停 + `TRANS_ELASTIC` 压扁回弹，可选木桩平滑归位 | [`scripts/knockback_squash_component.gd`](scripts/knockback_squash_component.gd) |
| **05** | **Shockwave + Sparks + Bouncy Numbers (冲击波 + 火花 + 跳字)** | 青金色差双环冲击波 + 十字星芒 + 双层飞溅火花 + 抛物线弹性暴击跳字 | [`scripts/hit_impact_vfx.gd`](scripts/hit_impact_vfx.gd) |
| **06** | **3-Layer Procedural SFX (低中高频三层叠加音效)** | 纯内存合成 16-bit WAV：**低频 Thump + 中频 Crack + 高频 Swish**（独立随机音高 ±12%，暴击追加玉鸣） | [`scripts/layered_hit_sfx.gd`](scripts/layered_hit_sfx.gd) |

- **Zero External Assets**：不需要下载任何 `.wav`、贴图或第三方 Godot 插件，拖进工程就能直接响、直接炸！
- **Accessibility Ready**：全组件内置 `reduced_motion` 减闪/减震开关。
- **Godot 4.3 – 4.7 Compatible**：完整兼容 GL Compatibility 与 Forward+。

---

## Repository Structure / 目录结构

```text
godot-six-layer-hitfeel/
├── SKILL.md                              # Agent Skill 主说明书（给 AI 编程助手读取）
├── references/
│   └── tuning-and-gotchas.md             # 参数调校手册与 Godot 4 常见避坑清单
├── scripts/                              # 即插即用的 5 个零依赖 Godot 4 模块
│   ├── hit_feel_controller.gd            # Layer 01 + 02
│   ├── hit_flash.gdshader                # Layer 03
│   ├── knockback_squash_component.gd     # Layer 04（含自动归位）
│   ├── hit_impact_vfx.gd                 # Layer 05
│   └── layered_hit_sfx.gd                # Layer 06
├── demo/                                 # 独立可运行 Godot 4 交互演示沙盒（按 1-6 实时开关每一层）
│   ├── project.godot
│   ├── demo_arena.tscn
│   └── demo_arena.gd
├── assets/
│   ├── demo-hitfeel.gif                  # Before vs After 动图演示
│   └── preview-comparison.png            # 静态高光对比图
└── LICENSE                               # MIT
```

---

## Quick Start / 快速使用

### Option A: Use as an AI Agent Skill (Claude Code / Codex / Antigravity / Cursor)

将整个 `godot-six-layer-hitfeel/` 文件夹放进你的 Agent skills 目录（例如 `.agents/skills/godot-six-layer-hitfeel/` 或项目内 `skills/` 目录），然后直接对 AI 说：

> *"Read `godot-six-layer-hitfeel/SKILL.md` and wire all 6 hit-feel layers into my Godot 4 combat system."*

### Option B: Run the Standalone Godot 4 Sandbox

1. 在 Godot 4.3 – 4.7 中导入 [`demo/project.godot`](demo/project.godot) 并按 **F5**。
2. 操作按键：
   - **`Space` / `X` / 鼠标左键**：普攻三连（第 3 刀自动触发 `CRITICAL` 暴击终结）
   - **`C` / 鼠标右键**：直接释放重击暴击
   - **`1` – `6`**：实时单独开关 6 层打击感，直观感受每一层的差异
   - **`0`**：一键切换「全关（0 层）」vs「全开（6 层）」对比

### Option C: Drop Directly Into Your Own Godot 4 Game

把 `scripts/` 下的 5 个文件复制到你的 Godot 工程中，在命中确认回调里只需 4 行调用：

```gdscript
func _on_hit_confirmed(target: Node2D, hit_pos: Vector2, hit_dir: int, dmg: int, tier: String, is_crit: bool) -> void:
    hit_feel.impact(tier, hit_dir)                                              # 01 顿帧 + 02 震屏微缩放
    target.get_node("KnockbackSquash").apply_hit(hit_dir, knockback, is_crit)   # 03 闪白 + 04 击退压扁归位
    HitImpactVfx.spawn(get_parent(), hit_pos, hit_dir, tier, dmg, is_crit)      # 05 冲击波 + 火花 + 跳字
    LayeredHitSfx.play_hit(self, tier, is_crit)                                 # 06 三层叠加音效
```

---

## License

MIT License — free to use, modify, and bundle in commercial or open-source projects.
