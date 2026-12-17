# Arck Training

*[Version française](README.fr.md)*

A mod for **X4: Foundations** (Egosoft): a station module to **train the
player's personnel**.

> **Status: prototype.** The mod is still in development; its balance and
> behaviour may change from one version to the next.

## Features

- **HQ research**: "Training Module" (10 minutes, about 250,000 credits of
  common resources: advanced electronics, microchips, scanning arrays,
  medical supplies, food rations, hull parts). It unlocks the module's
  construction blueprint.
- **Training module**: a connection module to build on the player's
  stations, derived from the game's Argon connection structure, with large
  windows on its slanted panels.
- **Personnel**: each module hosts **1 teacher** and up to **10 students**,
  assigned with the game's usual tools (crew transfer, "Work somewhere else
  for me").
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

## Installation

1. Download the repository (or a release archive).
2. Copy the contents of the [`mod/`](mod/) directory into the game's
   `extensions\arck_training\` directory, so that the file
   `extensions\arck_training\content.xml` exists.
3. Start the game and check that **Arck Training** is enabled in the
   *Extensions* menu.

## Languages

- English
- French

## Repository layout

| Path | Contents |
|------|----------|
| [`mod/`](mod/) | The mod itself (extension contents): `content.xml`, Mission Director scripts (`md/`), data (`libraries/`), Lua UI (`ui/`), texts (`t/`), 3D model and icon (`assets/`, `index/`). |
| [`tools/`](tools/) | Python generation scripts: the module mesh (`generate_module_mesh.py`, with `xmf.py` to read and write the game's `.xmf` files) and its icon (`generate_module_icon.py`). Their output is committed in `mod/`; do not edit it by hand. |
| [`docs/plans/`](docs/plans/) | Design and implementation plans (in French). |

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
