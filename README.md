# Card Game Test

A single-player card duel built in Godot 4. Both sides have a tower and a wall,
three resources (stone, mana, troops) and a hand of 6 cards. Win by building your
tower to 50, destroying the enemy tower, or stockpiling 60 of one resource.

## Layout

- `godot/` the Godot project (open `godot/project.godot`)
  - `data/config.json` starting values, win thresholds, hand size
  - `data/cards.json` all 36 cards (edit this to change or add cards)
  - `scripts/logic/` the rules, with no UI code
  - `scripts/ui/` the screen: fortress drawing, card icons, layout
  - `tests/smoke_test.gd` rule checks plus 1000 random AI-vs-AI games
- `index.html` (and the other exported files) the web build that Netlify serves

## Publish a new web build

1. Open `godot/project.godot` in Godot 4 (web export templates must be installed:
   Editor, Manage Export Templates).
2. Project, Export, preset **Web**, then Export Project. The preset writes to
   `../index.html`, which is the repo root. This replaces the placeholder page.
3. Commit and push the exported files. Netlify redeploys on every push to `main`.

If the Web preset is missing, add one (Project, Export, Add, Web) and set the export
path to `../index.html`. Leave thread support off so no special server headers are needed.

## Run the checks

From the `godot/` folder:

```
godot --headless --path . --script res://tests/smoke_test.gd
```
