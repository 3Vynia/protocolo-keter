# Languages

The game uses Godot's translation system (`TranslationServer`). Each language is
a JSON file in `game/locale/`, and the game picks up whichever files are there.

Current languages: English (`en`, the reference) and Spanish (`es`).

## Adding a language

1. Copy `game/locale/en.json` to `game/locale/<code>.json`, using the language's
   ISO 639-1 code (`fr`, `pt`, `ko`…).
2. Translate every text and leave the keys unchanged. Keep:
   - the numbers in braces, such as `{damage}` or `{count}`;
   - the `\n` line breaks in the stories;
   - SCP names (SCP-173, Keter, Euclid, Safe) as they appear on that language's wiki.
3. Fill in the language's own two keys:
   - `language.name`: its name in its own language (`Français`, `한국어`…). This is
     what Options shows.
   - `language.direction`: `ltr`, or `rtl` if it is written right to left (Arabic,
     Hebrew, Persian).
4. If its script is not Latin, add a font that covers it to `game/assets/fonts/`
   (TTF or OTF with a free licence), with its licence next to it, and add that
   licence file to `include_filter` in `game/export_presets.cfg`. The game uses it
   as a fallback on its own. To keep it small, subset it to the characters the
   language uses (`pyftsubset` from fontTools). Credit it in CREDITS.md.
5. Run `./tools/test.sh`. The tests check that no key is missing or extra, that
   the numbers match English and that every character has a font.

The new language shows up in Options without touching any code: the selector
wraps to a second line if they do not all fit.

## Right to left

Godot lays out right-to-left text in its direction. The screen layout is not
mirrored: the menu stays on the left and bars grow to the right.
