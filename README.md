# Skill Helper

A World of Warcraft addon that tracks your professions in one small window. Each profession gets a skill bar showing your rank, and buttons that open the profession or cast its extra spell, so you don't need them on your action bars.

Built for Midnight (retail, interface 12.1.7).

## Status

This update comes with no promise of more. LownIgnitus is retired from WoW, and JerichoHM, the original author, made this update during a return to the game that may be brief. Bug reports are welcome in [GitHub issues](https://github.com/lownignitus/SkillHelper/issues), the one place they are tracked, and will be looked at when time allows, but further releases are not guaranteed.

## What it shows

One bar for each profession you have: both primary professions, Archaeology, Fishing and Cooking. Each bar reads `Name: rank+bonus/max`.

Every profession except Archaeology has a separate skill for each expansion, such as Dragon Isles Alchemy or Classic Alchemy. These are its tiers. A bar shows the highest tier you have learned, unless you pin another.

| On the bar | Meaning |
|---|---|
| Green | Normal progress. |
| Blue | Your rank has reached the tier's maximum. |
| Red **!** at the left | The newest expansion's tier isn't trained yet. It stays until you train it, whichever tier the bar shows. |
| Pin at the right | You pinned this bar to a tier. |

Hover over a bar to see its tier, your level in it, whether it is pinned, and which tier is untrained.

### Choosing a tier

Right-click a bar to choose the tier it shows. The menu lists **Auto** first, then every tier from the newest expansion down to Classic, with your level in each. Untrained tiers have a red **!**.

- **Auto** shows the highest tier you have learned, and moves up when you learn a newer one.
- **Pick a tier** to pin the bar to it, trained or not, for example to level an older expansion's tier. Your choice is saved per character.

Beside each bar:

- **Profession button:** opens or closes the profession's window, on the bar's tier. A bar pinned to an untrained tier opens on the highest tier you have learned, since the window only lists learned tiers. For Herbalism, Mining, Skinning and Fishing it shows the profession's journal.
- **Spell button**, where the profession has one: Disenchant, Prospecting, Milling, Survey, Cooking Fire, or the gathering profession's own spell.

The window hides itself during pet battles and comes back when the battle ends.

## Layouts

Pick the layout in the options page. It switches right away.

- **Legacy** (the default): a title bar with buttons to open your professions book and the options page. Characters that used the old compact layout before 7.0 now use Legacy.
- **Reverse** (Legacy only): puts the buttons on the left of the bars instead of the right. It applies right away.
- **Modern** (in progress): a row of round profession icons with no window around them. Each icon sits in a ring that fills with your skill in the bar's tier. Click an icon to open or close the profession, right-click it for the tier menu, and hover it for the levels. A profession with an extra spell, such as Cooking Fire, Disenchant, Survey or Fishing, has a small icon that casts it, tucked between its ring and the next: above the row, or right of the column. Herbalism, Mining, Skinning and Fishing show their journal on the ring, which opens it, and their gathering or fishing spell on the small icon. Open the options from the addon list beside the minimap or with `/shelper options`.
- **Orientation** (Modern only): a row of icons (Horizontal, the default) or a column (Vertical). It applies right away.
- **Spell icons** (Modern only): where the small spell icons sit. A row puts them above or below, shifted right or left; a column puts them right or left, shifted down or up. The default is above and right in a row, right and down in a column.

To move the window, open Edit Mode (Esc, then Edit Mode) and drag it. It is highlighted like Blizzard's frames, and shows even when you have hidden it. Outside Edit Mode the window stays where you put it.

## Options

Open **Options > AddOns > Skill Helper**, right-click Skill Helper in the addon list beside the minimap, or type `/shelper options`.

- **Show the window**, the same as left-clicking Skill Helper in the addon list.
- **Scale:** the window's size, from 50% to 150%.
- **Fade when the mouse is away:** fades the window when your mouse isn't over it. Legacy fades the whole window down to the **Minimum alpha** slider's value. Modern fades the rings to that value and the icons only part of the way, never below half.
- **Orientation**, **Spell icons** and **Reverse**, as above.
- **Show** each bar: first primary, second primary, Archaeology, Fishing, Cooking.

Every change applies right away. The page's **Defaults** button puts every setting on it back to its default. **Reset position and tiers**, at the bottom of the page, centers the window and sets every bar back to Auto, after asking.

Left-click Skill Helper in the addon list beside the minimap to show or hide the window.

| Command | Does |
|---|---|
| `/shelper toggle` | Shows or hides the window |
| `/shelper options` | Opens the options page |
| `/shelper info` | Prints the version and authors |
| `/shelper` | Lists these commands |

`/skillhelper` works the same as `/shelper`. Settings are saved per character.

## Install

Install Skill Helper from CurseForge with the CurseForge app, or copy the addon folder into `World of Warcraft/_retail_/Interface/AddOns/SkillHelper/`.

## Authors

JerichoHM and LownIgnitus.

## For contributors

The addon is plain Lua, with no libraries. Files load in the order listed in `SkillHelper.toc` and share one namespace (`local addonName, ns = ...`):

| File | Holds |
|---|---|
| `Data.lua` | Profession data, second-button spells, Cooking and Fishing tier IDs, and backdrop styles |
| `Tiers.lua` | Reads each profession's expansion tiers and picks the one a bar shows |
| `Settings.lua` | Saved settings defaults, slash commands and the toggles behind them |
| `Options.lua`, `Options.xml` | The options page and the addon list entry |
| `Bars.lua` | Reads the professions shown and hands them to the layout; the tooltip, tier menu and profession opening every layout shares |
| `Legacy.lua` | The Legacy layout: a skill bar per profession, with its buttons |
| `Modern.lua` | The Modern layout: a row of round profession icons in progress rings |
| `Display.lua` | The main window, its layout, mouseover, and pet battle hiding |
| `Core.lua` | Events and startup |

The bars carry secure action buttons, which the game won't let addons create or change in combat. Updates during combat wait until it ends.

Tier levels come from `C_SkillInfo`, which is ready at login; `C_TradeSkillUI` reads every tier as 0/0 until a profession window has opened. The game's list of tiers leaves out Cooking and Fishing, so their tier IDs are kept in `Data.lua`: add each new expansion's tier ID at the top of both lists.

Commits follow [Conventional Commits](https://www.conventionalcommits.org/). `release.sh` cuts a release from `master`: it sets the version and date in `SkillHelper.toc`, regenerates `CHANGELOG.md` with [git-cliff](https://git-cliff.org/), then tags and pushes. Run `./release.sh` to let git-cliff pick the next version from the commits, or `./release.sh 6.0.0` to set it.
