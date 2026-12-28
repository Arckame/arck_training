# Arck Training

*[Version française](README.fr.md)*

A mod for **X4: Foundations** (Egosoft): a station module to **train the
player's personnel**.

**Version 1.1.1.** Player's guide: [`mod/README.md`](mod/README.md).

## Features

- **HQ research**: "Training Module" (10 minutes, about 250,000 credits of
  common resources: advanced electronics, microchips, scanning arrays,
  medical supplies, food rations, hull parts). It unlocks the module's
  construction blueprint.
- **Training module**: a welfare module to build on the player's stations,
  **one per station at most**. Its model is derived from the game's Argon
  connection structure, with large windows on its slanted panels.
- **Personnel**: each equipped station hosts **1 teacher** and up to **10
  students**, assigned with the game's usual tools (crew transfer, "Work
  somewhere else for me").
- **Training sessions**, started from the station's **Crew** tab (map,
  information panel):
  - duration of your choice, from **30 minutes to 24 hours** (in 30-minute
    steps);
  - cost paid upfront: per 30-minute cycle, **100 credits per student** and
    **200 credits for the teacher**;
  - the teacher and students are **locked** in place during the session,
    which can be cancelled at any time (progress already made is kept);
  - a notification announces the end of the session.
- **Progression**, every 30-minute cycle:
  - each student has a 50% chance to gain 1 point (1/3 of a star) in one of
    the skills where they are **below the teacher** (piloting, engineering,
    boarding, management): a student never surpasses their teacher;
  - the morale of the students and the teacher has a 50% chance to rise by
    one point.

## Requirements

- X4: Foundations **9.00** or later.
- A **Headquarters** (for the research).
- No DLC or other mod required.
- Optional: SirNukes' *Mod Support APIs*, to change the duration of a cycle
  (10 to 60 minutes) and the number of students per station (1 to 30).
  Without it, the default values described above apply.

## Installation

1. Download the release archive `arck_training_<version>.zip`.
2. Extract it into the game's `extensions\` directory, so that the files
   `extensions\arck_training\content.xml`, `ext_01.cat` and `ext_01.dat`
   exist. When updating, delete the old `arck_training` directory first.
3. Start the game and check that **Arck Training** is enabled in the
   *Extensions* menu.

Development version: copy the contents of the [`mod/`](mod/) directory
(loose files) into `extensions\arck_training\` instead.

## Languages

The 16 languages of the game: English, French, German, Spanish, Italian,
Portuguese (Brazil), Polish, Czech, Russian, Ukrainian, Bulgarian, Turkish,
Japanese, Korean, Chinese (simplified and traditional). Translations other
than English and French were not proofread by native speakers: corrections
are welcome (files [`mod/t/`](mod/t/)).

## Repository layout

| Path | Contents |
|------|----------|
| [`mod/`](mod/) | The mod itself (extension contents): `content.xml`, Mission Director scripts (`md/`), data (`libraries/`), Lua UI (`ui/`), texts (`t/`), 3D model and icon (`assets/`, `index/`). |
| [`tools/`](tools/) | Python generation scripts: the module mesh (`generate_module_mesh.py`, with `xmf.py` to read and write the game's `.xmf` files) and its icon (`generate_module_icon.py`). Their output is committed in `mod/`; do not edit it by hand. |

## Development

Tools used during development:

- `luacheck mod/ui`: static analysis of the Lua code (configuration in
  [`.luacheckrc`](.luacheckrc));
- `xmllint`: XML file checks;
- `python3` with `lxml`, `numpy` and `Pillow`: scripts in [`tools/`](tools/).

The scripts in `tools/` read the game's unpacked files (`.cat`/`.dat`
catalogs extracted, for instance with Egosoft's *X Catalog Tool*). Their
location is set by the `GAME` constant at the top of each script; adapt it
to your setup.

## License

[BSD 2-Clause](LICENSE), for the mod's own work (scripts, Lua code, texts,
tools). The module's mesh and icon are generated from X4: Foundations game
files, which remain the property of Egosoft.

## Author

Arckame.

*X4: Foundations* is a trademark of Egosoft. This mod is neither affiliated
with nor endorsed by Egosoft.
