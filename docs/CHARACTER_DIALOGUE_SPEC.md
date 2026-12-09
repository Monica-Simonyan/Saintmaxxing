# Character Dialogue Spec

How a character conversation is built, generalised from Rose (the Harlot, `brothel_worker`).
Follow this for every new character so they all behave and look alike.

## 1. Inputs per character

| Input | Rose example |
|---|---|
| Dialogue chart (HTML/graph, player vs NPC lines, endings) | `~/Downloads/harlot_chart.html` |
| Map position of their house | `map_pos` |
| Stat effects per outcome (from the design doc) | converting: -25 love, -15 justice; not converting: +25 love |
| Scene art: one background plus optional layers | `harlot_pure/failed/couple.png`; expression swaps `harlot_smirk/failed/laugh.png` (laugh on `n35`) |

## 2. Data (`scripts/data/character_data.gd`, `ALL[id]`)

```gdscript
"brothel_worker": {
	"id": "brothel_worker",
	"map_pos": Vector2(0.47, 0.77),      # tag centre, fraction of the map image
	"name": "Brothel",                     # shown on the map tag
	"effects": {                         # applied once, when the conversation ends
		"converted": {"love": -25, "justice": -15},
		"spared":    {"love": 25},
	},
	"start_node": "start",
	"start_scene": "res://assets/characters/harlot/harlot_pure.png",    # illustrated layout: background
	"start_layers": ["res://assets/characters/harlot/harlot_failed.png"],  # optional transparent layers over it
	"persistent_layers": [],  # optional: start_layers that stay visible in the ending scenes (e.g. the priest)
	"shadow_layers": [],  # optional: start_layer paths drawn dark during the start node, fading to normal on the first choice
	"music": "res://assets/audio/vampire_organ.ogg",  # optional: background track used instead of the exploration music during this conversation (the vampire's organ, the priest's chant, the witch's loop)
	"pulse_layers": [],  # optional: start layers that shimmer and swell with sparkles when clicked (the witch's cat)
	"pulse_sound": "res://assets/audio/cat_purr.ogg",  # optional: sound played on each pulse click (the purr, trimmed to 2 s)
	"blink_layers": {},  # optional: start_layer path -> closed-eyes art drawn over it at random intervals (the witch's cat)
	"bubble_texture": "res://assets/characters/priest/priest_bubble.png",  # optional: own cloud art; default is GameState.SPEECH_BUBBLE_TEXTURE
	"expression_layer": "res://assets/characters/priest/priest.png",  # optional: start layer whose art nodes may swap via a node "expression" path (reverts on nodes without one)
	"sparkles": true,  # optional: yellow motes spiral across the scene behind the characters (the priest)
	"hearts": true,  # optional: tiny hearts drift slowly in every direction over the whole screen, like the gold dust (Rose)
	"outcome_overlays": {"converted": "res://assets/map/church_good.png", "spared": "res://assets/map/church_bad.png"},  # optional: full-map art painted once the conversation ends
	"bubble_rect": Rect2(270, 20, 480, 190),   # optional: NPC cloud position
	"choices_rect": Rect2(770, 40, 360, 270),  # optional: choices cloud position
	"outcome_on_top": false,             # true to show the outcome text at the top of the screen instead of the bottom
	"hint_game": "coins",                # optional: "coins", "cards", "dress", "maze" or "placeholder"; the starred hint opens that mini-game
	"hint_levels": 4,                    # optional: levels of a multi-level game; the hint icon opens the next one until all are cleared
	"quest_intro": "priest.quest-intro", # locale key shown in the popup before the game starts
	"quest_scroll": "priest.quest-scroll", # locale key of the scroll shown when the game is won
	"dialogue": { ...nodes... },
}
```

A choice may carry `"helps": true`; a line with such a choice shows the starred hint (and, for characters with a `hint_game`, locks the choices) until the quest is won.

Stats: `love`, `faith`, `justice`, `magic`. Outcome keys used so far: `converted`, `spared`.

## 3. Dialogue nodes

All displayed text is a key into `locales/en.json` and `locales/ru.json` (looked up with `Localization.t`). Add a new line to both files; the English one is the fallback.

```gdscript
"n11": {
	"text": "harlot.n11",                    # translation key, not display text
	"choices": [ {"label": "harlot.n11.choice-1", "next": "n13"} ],
},
"n25": {                                  # ending: empty choices
	"text": "harlot.n25",                    # narrated outcome shown over the full-screen scene
	"scene": "res://assets/characters/harlot/harlot_failed.png",        # optional full-screen art
	"scene_back": "res://assets/characters/harlot/harlot_pure.png",     # optional layer under `scene`
	"scene_vanish_from": "res://assets/characters/witch/witch_angry.png",  # optional: art shown first over `scene_back` (required), then faded out into `scene`
	"effect": "res://assets/audio/chain_rattle.mp3",                   # optional, on a line with choices: effect played for 1.5 s when the line appears
	"scene_sound": "res://assets/audio/chain_rattle.mp3",              # optional: effect played as `scene` is revealed; it stops when the conversation is left
	"converted": true,                                  # marks the converting outcome
	"choices": [],
},
```

Rules (taken from the chart):

1. Node ids are the chart ids (`n2`, `n11`, ...). The first NPC line is `start`.
2. Each chart edge from an NPC node becomes a `choices` entry; wording is verbatim.
3. NPC text is verbatim too.
4. An ending is a node with `"choices": []`; its `text` is the outcome text.
5. Endings that convert the character carry `"converted": true`; all others count as `spared`.
6. A choice with `next: ""` leaves immediately and counts as `spared`.
7. Design choice labels to fit the choices cloud (Rose's longest set is the benchmark).

## 4. Runtime flow

1. Player clicks the character's tag on the map (`map.gd`).
2. `GameState.select_character(id)` then `SceneTransition.change_scene(GameState.DIALOGUE_SCENE)`.
3. Choices are clicked or picked with keys `1`-`9`.
4. On an ending, `GameState.finish_conversation(outcome)` runs once: it locks the
   conversation and applies `effects[outcome]` via `GameState.change_stat`
   (clamped 0-100, emits `stat_changed`).
5. The ending shows `scene` full screen with the outcome text; click or Esc returns to
   the map. The stats bar is hidden meanwhile and shows `+N`/`-N` popups on return.
6. Finished characters' tags are dimmed and disabled. Progress is saved to `user://save.cfg` (stats, finished conversations, quests, coins); the node reached mid-conversation (`dialogue_progress`) is kept in memory only.
7. Mid-conversation, the Back corner button and Esc (pause menu) leave to the map; the conversation resumes at the saved node.

## 5. Illustrated layout (`dialogue.tscn/.gd`)

- Background room, plus start layers on top (Rose, then the couple). Endings hide the
  layers and show `scene` over `scene_back`.
- NPC speech cloud top-centre (`BUBBLE_RECT`); text auto-shrinks via `_fit_text`.
- Hairless, flipped unicorn pinned bottom-right (`UNICORN_HEIGHT`, `UNICORN_BLEED`).
- Player choices in a separate flipped cloud (`CHOICES_RECT`).
- Outcome text: Eleanora 28px in a dark panel.

The scene is fully data-driven: `start_scene`, `start_layers`, `outcome_on_top` and the
dialogue come from the character data. Used by every character (Rose, priest, witch, vampire).

## 6. Style rules

- Font: Eleanora for names, monologue and outcome text.
- Every `BaseButton` click plays a sound automatically (`Audio`).
- `StatsHud` (top-centre) is hidden on the menu, monologue and in every dialogue scene, including endings; it shows on the map and over the mini-games' end screens only when a stat changes.
- An `outcome_overlays` image is a transparent 1920x1080 PNG; the map draws it over the background once the conversation ends. Pick `converted`/`spared` by what the art shows (the vampire's `converted` is the bad ending).
- No stat numbers outside a character's `effects`.

## 6b. Voice and carried state

- Voice clips: `assets/audio/narration/<lang>/<character_id>/<clip>.ogg`, where `<clip>` is the suffix of the node's text key (`harlot.n19` -> `n19`), plus `quest_intro` and `quest_scroll`. A missing file stays silent. Convert source audio with ffmpeg (trim silence at both ends) to wav, then `oggenc -q 5`. English is fully voiced for all four characters; Russian has no clips.
- Rose's quest (`dress`) reads and spends `GameState.coins`, earned in the priest's coin-catch quest and shown in the top-right `CoinPurse`: a full purse (45, no misses) dropped on her makes her bare with gold dust and lets the player press Finish for the `naked` outfit; a smaller purse only triggers "You are too broke to see my twin sisters". Coins are always spent.

## 7. Checklist for a new character

1. Read the chart: list nodes, edges, endings; mark which endings convert.
2. Add the data block with `map_pos` and `effects`.
3. Transcribe nodes verbatim; every `next` must exist.
4. Add art to `assets/`, run `Godot --headless --import`.
5. Set `start_scene`, `start_layers`, `outcome_overlays` and cloud rects. Optionally set `expression_layer` plus per-node `expression` art.
6. Validate: headless run with no script errors; walk every branch to an ending; check
   text fit, stat changes and the lock.
7. Screenshot each ending and the map tag.

## 9. Open questions

None outstanding: all four characters have final charts, layouts and effects.
