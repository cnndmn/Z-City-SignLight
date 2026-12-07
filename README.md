# Z-City Sign Light

Three handheld CQB marker lights for the **Z-City** gamemode for Garry's Mod: **Safe light** (green), **Special hazard light** (yellow) and **Danger light** (red).

> **English** | [中文](#中文)

---

## English

### What is this?

A small utility weapon addon for Z-City. Instead of painting the world with one more gun, it gives players a way to mark cleared rooms, routes, hazards and danger zones with a coloured light that stays where it lands.

### Features

- **Three colours, one slot group** — Safe light (green), Special hazard light (yellow), Danger light (red). Each colour has its own stack count.
- **Hold to aim, release to throw** — LMB for a high throw, RMB for a low throw, `R` to lower the light without throwing.
- **Ignition flash** — two seconds after landing the lamp flashes bright, then settles into a steady glow with a soft breathing pulse.
- **Sticky / non-sticky** — default is non-sticky; toggle `Marklight: Sticky / Non-stick` in the Z-City action radial to attach lamps to walls, vehicles and movable props. Sticky lamps follow the object they are attached to.
- **Carry limit** — up to 12 lamps in total, 0.5 weight each. Thrown lamps cannot be retrieved; lamps dropped as weapons can be picked up with `+use` (default `E`).
- **Durability** — a single 9mm Parabellum round destroys a lamp; buckshot, melee and explosions also damage it.
- **Client-side quality setting** — `hg_marklight_quality` (`0` low, `1` medium, `2` high) for weaker PCs. This only affects the local client.

### Requirements

- Garry's Mod
- **Z-City** base gamemode and content (the arm model `models/weapons/zcity/c_m84.mdl` and the Z-City weapon framework are used at runtime)
- The lamp model `models/props_lab/lab_flourescentlight002b.mdl` is built into HL2, so no extra assets are shipped for it

This addon **does not redistribute any Z-City assets**. It contains Lua code and three weapon icon images only.

### Installation

**Steam Workshop:** subscribe to the item and enable it in Z-City.

**Manual:** copy the **contents of the `addon/` folder** into:

```
garrysmod/addons/z-city-sign-light/
├─ lua/
└─ materials/
```

The `lua` and `materials` folders must sit directly inside the addon folder.

### Controls

| Input | Action |
|---|---|
| Hold LMB / RMB | Raise and aim the light |
| Release LMB / RMB | Throw (high / low) |
| `R` while aiming | Lower the light without throwing |
| `+use` (default `E`) | Pick up a dropped light |
| Z-City action radial | Toggle `Marklight: Sticky / Non-stick` |
| `hg_marklight_quality 0-2` | Client-side visual quality |

### Quality presets

| Value | Name | Effect |
|---|---|---|
| `2` | High / 高 | Full emissive pass, 7 glow sprites, up to 5 dynamic lights |
| `1` | Medium / 中 | 4 glow sprites, 3 dynamic lights |
| `0` | Low / 低 | No emissive pass, 2 glow sprites, 2 dynamic lights |

### Repository layout

```
.
├─ addon/                 # the actual addon (point gmpublisher here)
│  ├─ lua/
│  └─ materials/
├─ README.md
├─ LICENSE
├─ CHANGELOG.md
├─ CONTRIBUTING.md
├─ .editorconfig
├─ .gitignore
└─ .github/workflows/lua.yml
```

### Building / publishing

For **gmpublisher**, select the **`addon/`** folder — not the repository root. gmpublisher's whitelist validates the addon root and only allows `lua/*.lua`, `materials/*.png|vmt|vtf|jpg`, etc. The repository root intentionally contains README, LICENSE and CI files, which are **not** part of the addon.

### Credits

- **Z-City** team — base gamemode, weapon framework, arm model and content.
- **Valve** — HL2 `lab_flourescentlight002b` lamp model.
- Everyone who tested the addon and reported bugs.

### License

MIT — see [LICENSE](LICENSE).

---

## 中文

### 这是什么？

一个给 Z-City 用的小型标记灯武器插件。三种颜色：**Safe light（绿）**、**Special hazard light（黄）**、**Danger light（红）**，用来标记已清空的房间、路线、危险区域。

### 特性

- **三色独立计数**，同属一个武器栏区；
- **按住左键/右键瞄准，松开投出**，`R` 可以放下灯不扔；
- 落地约 2 秒后先爆亮一下，然后稳定常亮并带轻微呼吸感；
- **粘住 / 不粘**：默认不粘，在 Z-City 行动轮盘里切换 `Marklight: Sticky / Non-stick`；粘住后会跟着载具/箱子一起移动；
- 三色合计最多 **12 盏**，每盏 **0.5 负重**；投出的灯不能收回，作为武器丢弃的灯可以按 `+use`（默认 `E`）捡起；
- 一发 **9mm 帕拉贝姆弹**打碎，霰弹/冷兵器/爆炸也会掉耐久；
- 客户端画质档 `hg_marklight_quality`（`0` 低 / `1` 中 / `2` 高），只影响本机渲染。

### 前置

- Garry's Mod
- **Z-City** 本体与 content（运行时会用到 `models/weapons/zcity/c_m84.mdl` 和 Z-City 武器框架）
- 灯模型 `models/props_lab/lab_flourescentlight002b.mdl` 是 HL2 自带的，不需要额外素材

本仓库**不包含任何 Z-City 素材**，只有 Lua 代码和三张武器图标。

### 安装

**创意工坊**：订阅并在 Z-City 中启用。

**手动**：把 **`addon/` 里的内容**复制到：

```
garrysmod/addons/z-city-sign-light/
├─ lua/
└─ materials/
```

### 操作

| 按键 | 功能 |
|---|---|
| 按住左键/右键 | 举灯瞄准 |
| 松开左键/右键 | 投出（高手抛 / 低手抛） |
| 瞄准时按 `R` | 放下灯，不投出 |
| `+use`（默认 `E`） | 拾取地上的灯 |
| Z-City 行动轮盘 | 切换粘住 / 不粘 |
| `hg_marklight_quality 0-2` | 客户端画质 |

### 画质档

| 值 | 名称 | 效果 |
|---|---|---|
| `2` | 高 | 完整自发光叠加、7 个辉光 sprite、最多 5 个动态光 |
| `1` | 中 | 4 个 sprite、3 个动态光 |
| `0` | 低 | 关闭自发光叠加、2 个 sprite、2 个动态光 |

### 仓库结构

```
.
├─ addon/                 # 真正的插件目录（gmpublisher 选这里）
│  ├─ lua/
│  └─ materials/
├─ README.md
├─ LICENSE
├─ CHANGELOG.md
├─ CONTRIBUTING.md
├─ .editorconfig
├─ .gitignore
└─ .github/workflows/lua.yml
```

### 打包 / 发布

用 **gmpublisher** 时请选择 **`addon/`** 文件夹，不要选仓库根目录。gmpublisher 的白名单只认 `lua/*.lua`、`materials/*.png|vmt|vtf|jpg` 等；根目录的 README、LICENSE 和 CI 文件不属于插件内容。

### 致谢

- **Z-City** 团队：本体、武器框架、手臂模型与 content；
- **Valve**：HL2 的 `lab_flourescentlight002b` 灯模型；
- 所有帮忙测试和反馈 bug 的人。

### 许可证

MIT，见 [LICENSE](LICENSE)。
