<div align="center">

# Keter Protocol

**A horror roguelike deckbuilder set in the SCP Foundation.**
Go down through a Site in full containment breach and close the last door by hand.

[![Tests](https://github.com/3Vynia/protocolo-keter/actions/workflows/tests.yml/badge.svg)](https://github.com/3Vynia/protocolo-keter/actions/workflows/tests.yml)
![Godot 4.8](https://img.shields.io/badge/Godot-4.8-478cbf?logo=godotengine&logoColor=white)
[![Code: MIT](https://img.shields.io/badge/code-MIT-green)](LICENSE)
[![Content: CC BY-SA 3.0](https://img.shields.io/badge/content-CC%20BY--SA%203.0-lightgrey)](LICENSE-CONTENT)

![Title screen](docs/media/title.jpg)

</div>

> [!WARNING]
> **Adult content.** Body horror, loss of sanity and cruel moral choices, told through text and stylised art. No sexual content.

Keter Protocol is free and open source. It has no gacha, no microtransactions and no paid loot boxes.

## Features

- **Three zones:** Safe, Euclid and Keter, with branching maps, elites and a boss at the end of each one.
- **Four playable characters,** each with their own deck and mechanic:
  - Field Agent: a balanced deck of weapons and cover.
  - Researcher: pays Sanity for power and contains anomalies more easily.
  - Class-D: has little health and hits harder the more it bleeds.
  - Technician: deploys turrets and feeds on the Breach.
- **Content:** 169 cards, 31 enemies, 42 events with moral dilemmas and 30 relics.
- **SCP anomalies whose mechanics come from their articles:**
  - SCP-173 cannot move while you keep your eyes open.
  - SCP-096 stays docile until you look at its face.
  - SCP-106 is only hurt by light.
  - SCP-682 adapts to the card that last wounded it.
  - SCP-966 can only be seen in infrared, and SCP-457 feeds and splits in two.
  - SCP-131 helps you watch SCP-173.
  - SCP-610 infects you on contact and grows new infected out of its flesh.
  - SCP-372 hides in your blind spot and knows where you will look.
  - SCP-076-2 draws black blades out of a hole in space, and dying only sends him back to his box.
  - SCP-1048-A's shriek covers you in ear-like growths.
  - SCP-049, SCP-939, SCP-005, SCP-012, SCP-035, SCP-079, SCP-178, SCP-261, SCP-294, SCP-330, SCP-427, SCP-500, SCP-914, SCP-999, SCP-1025, SCP-1048 and SCP-1499 also appear.
- **Sanity:** as it drops, Madness cards enter your deck and enemy intents start to lie.
- **Breach:** a meter that rises every round. Drag a fight on and something breaks.
- **Containment:** some anomalies can be contained instead of killed, and then they fight for you.
- **Progress between runs:** runs save automatically, and the clearance you earn unlocks characters, cards and relics. It never makes you stronger directly.
- **Card and relic archives:** every card in the game, by character, with its upgraded version, and every relic by rarity.
- **Daily descent:** one seed per day, the same for every player, to compare runs.
- **Threat levels:** each win opens the next of five threat levels, which add up: tougher elites and bosses, then tougher enemies, less healing at rest, Guilt from the start and, at the top, enemies with Strength.
- **Updates and news:** the game checks GitHub for a newer release when it opens and, if there is one, shows what is new and a button to the right download. Options > Info lists every version's changes. The check only asks GitHub for the latest release and sends nothing about you; it can be turned off in Options, and the web build never checks.
- **Languages:** English and Spanish. Adding a language only takes a new file (see [docs/languages.md](docs/languages.md)).
- **Accessibility:**
  - text size and colour-blind colours;
  - reduced motion and flashes;
  - animation speed and separate volume controls;
  - full keyboard control in combat.

| | |
|---|---|
| ![Character select](docs/media/chars.jpg) | ![Combat](docs/media/combat.jpg) |
| ![Map](docs/media/map.jpg) | |

## Play

Download a build for Windows, Linux, macOS, Android or the web from the [releases page](https://github.com/3Vynia/protocolo-keter/releases), or run it from source:

1. Install [Godot 4.8](https://godotengine.org/download), the standard version without .NET.
2. Run the game:

```sh
git clone https://github.com/3Vynia/protocolo-keter.git
cd protocolo-keter
godot --path game --import      # first time only
godot --path game
```

Optional arguments go after `--`, for example `godot --path game -- --lang=es --seed=MY-SEED`. `--data=NAME` uses a separate save folder, handy for testing without touching your own progress.

### Controls

| Action | Mouse | Keyboard |
|---|---|---|
| Play a card | Drag it onto an enemy, or click the card and then its target | `1`–`9` for the card, then `1`–`9` for the target |
| End turn | **End turn** button | `Enter` or `E` |
| Cancel / options | | `Esc` |

## Development

```sh
./tools/test.sh                    # import the project and run every test
./tools/balance.sh 1000 technician # simulate 1000 runs and report deaths per encounter
./tools/export.sh                  # build web, Windows, Linux, macOS and Android into build/
```

If Godot is not on your `PATH`, use `GODOT=/path/to/godot ./tools/test.sh`.

| Path | Contents |
|---|---|
| `game/core/` | Game rules with no nodes or UI: combat, runs, saving, profile |
| `game/ui/` | Scenes, screens and effects |
| `game/data/` | Cards, enemies, encounters, events, relics and characters, as JSON |
| `game/locale/` | One JSON file of texts per language |
| `game/assets/` | Art and sounds |
| `game/tests/` | Unit tests and full runs played with the mouse |
| `tools/art/` | Python generators for every illustration and sound |
| `docs/` | Design decisions, publishing guide and language guide |

Most content is data: a new card or enemy is a JSON entry plus its texts in every language. The effect vocabulary is in `game/core/combat/effect_spec.gd`. See [CONTRIBUTING.md](CONTRIBUTING.md) before opening a pull request.

### Art and sound

The art and sounds are generated by the scripts in `tools/art/`, which only need Python 3 and `rsvg-convert`:

```sh
python3 tools/art/make_art.py          # every illustration
python3 tools/art/make_art.py scp_173  # only names that contain this text
python3 tools/art/make_sounds.py
```

To try your own images locally, put them in `game/assets/external/<folder>/<id>.png`. That folder is ignored by git and is never published.

## Lore accuracy

Everything about the SCPs (their appearance, their containment and the mechanics drawn from them) comes from their articles on the SCP Wiki. [CREDITS.md](CREDITS.md) cites each article and its authors, and says which details are faithful and which are adapted for play.

## License

- **Code:** [MIT](LICENSE).
- **Content** (`game/data/`, `game/locale/` and `game/assets/`): [CC BY-SA 3.0](LICENSE-CONTENT), because it derives from the SCP Wiki.
- **Typeface:** Google Sans Flex, by Google, under the [SIL Open Font License 1.1](game/assets/typeface/OFL.txt).

Keter Protocol is a fan project. It is not affiliated with the SCP Wiki or the SCP Foundation.
