# Arck Training

*[Version française](README.fr.md)*

*Version 1.1.1, for X4: Foundations 9.00 or later*

**Arck Training** adds a new station module where one of your experienced
employees can teach up to ten others. Pick a teacher, send students, choose how
long the session lasts, and get back better pilots, engineers, marines and
managers.

- **A new station module**, unlocked by a research at your Headquarters. It
  is a "welfare" module, with a maximum of one per station.
- **One teacher, up to ten students** (by default) per station, assigned with
  the game's usual menus.
- **Paid training sessions** from 30 minutes to 24 hours (by default), started
  from the station's Crew tab.
- **Four skills taught**: piloting, engineering, boarding and management.
  Morale improves too.
- **A limit to keep it balanced**: students never surpass their teacher, so
  your best people matter.
- **Available in the 16 languages of the game.** No DLC or other mod required.
- **Two optional settings**, if you also use SirNukes' *Mod Support APIs*.

## Why this mod?

This mod lets you train your personnel quickly, without taking away the value
of training through terraforming, which trains people in large numbers and
does not require an already qualified member of staff.

There are other ways to train personnel quickly, such as mods that let you
buy training seminars from traders on stations. Arck Training is simply
another approach, one that I find in keeping with the way the X4 universe
works.

---

# User guide

## Quick start

1. Research **Training Module** at your Headquarters.
2. Build the **Training Module** on one of your stations (*Welfare Modules*
   category).
3. Assign a **teacher** and some **students** to that station.
4. Select the station on the map, open the **Crew** tab, choose a duration
   and click **Start session**.

## 1. Installation

1. Extract the archive into the `extensions` folder of the game. You should
   get `X4 Foundations\extensions\arck_training\content.xml`.
2. Start the game and check that **Arck Training** is enabled in the
   *Extensions* menu.

To update, delete the old `arck_training` folder first, then extract the new
version.

The mod can be added to a game in progress. You need access to the research
of your Headquarters to unlock the module.

## 2. Research

The **Training Module** research takes 10 minutes and requires:

| Ware | Amount |
|------|-------:|
| Advanced Electronics | 80 |
| Microchips | 60 |
| Scanning Arrays | 40 |
| Medical Supplies | 500 |
| Food Rations | 1,000 |
| Hull Parts | 75 |

This is about 250,000 Cr at average prices. When the research is done, you
receive the blueprint of the module.

## 3. Building the module

The module is in the **Welfare Modules** category of the station planner. It
requires 75 Hull Parts, 41 Energy Cells and 21 Claytronics, and can be built
on any of your stations, including the Headquarters.

Each station can have only **one** training module: once it is placed, it is
greyed out in the list, and a plan that contains several cannot be confirmed.
To train more people, equip other stations.

## 4. Assigning the teacher

1. Find the employee you want as a teacher, and right-click them.
2. Choose **Work somewhere else for me**, then select the equipped station.
3. Choose the **Teacher** position.

A teacher can only teach what they know: see
[Choosing a good teacher](#choosing-a-good-teacher).

## 5. Assigning the students

**As a group, from a ship:** use the game's crew transfer between the ship
and the equipped station. The station column is named **Students**. Service
crew, marines and unassigned crew can all become students.

**One by one:** right-click a person, choose **Work somewhere else for me**,
select the station, then **Students**.

People need time to travel. They are greyed out and marked *en route* until
they arrive, and only students **on board** take part in a session: wait for
everyone before you start.

## 6. Running a session

Select the station on the map and open the **Crew** tab of its information
panel. The mod adds these sections:

- **Training**: sort the students, and choose the skill to display.
- **Teacher** and **Students**: click **+** to see all the skills of a
  person. *max* means that a student can no longer progress in the displayed
  skill.
- **Session**: choose the duration, check the cost and click **Start
  session**. During a session, this section shows the time remaining and the
  completed cycles.

While a session is running:

- the teacher and the students are **locked**: they cannot be moved or
  fired, and nobody can join them;
- you are free to do anything else, anywhere in the universe;
- you can click **Cancel session** at any time. Progress already made is
  kept, but **the cost is not refunded**.

A notification tells you when the session ends.

### Cost

The whole session is paid when it starts. Each cycle (30 minutes by default)
costs **200 Cr
for the teacher** and **100 Cr per student**.

With the default settings:

| Duration | 1 student | 5 students | 10 students |
|----------|----------:|-----------:|------------:|
| 30 minutes | 300 Cr | 700 Cr | 1,200 Cr |
| 2 hours | 1,200 Cr | 2,800 Cr | 4,800 Cr |
| 8 hours | 4,800 Cr | 11,200 Cr | 19,200 Cr |
| 24 hours | 14,400 Cr | 33,600 Cr | 57,600 Cr |

## 7. How students progress

Skills are measured in points: 3 points make one star, up to 15 points (5
stars). At the end of each cycle (30 minutes by default):

- **Skills**: each student has a 50% chance to gain 1 point in one skill,
  picked at random among those where they are **below the teacher**.
- **Morale**: each student, and the teacher, has a 50% chance to gain 1
  point. Morale is not limited by the teacher's level.

On average, with the default settings, a student gains one skill point per hour, or one star every three
hours. Durations are in game time, so SETA speeds them up.

### Choosing a good teacher

- **A specialist gives targeted training.** If the teacher is better than the
  student in piloting only, every point gained goes to piloting.
- **An all-rounder gives broad training**, but the points are spread over four
  skills, so each one rises more slowly.
- **Today's students are tomorrow's teachers**, once they have caught up with
  the current one.

## 8. After the training

Students stay on the station until you move them:

- **to a ship, as a group**: use the crew transfer again. Each student is
  listed under service crew, marines and unassigned: pick them in the row of
  the role you want them to have on the ship;
- **to any other job**, such as captain or station manager: right-click them
  and choose **Work somewhere else for me**.

## 9. Settings (optional)

With SirNukes' [Mod Support APIs](https://www.nexusmods.com/x4foundations/mods/503)
installed, the game's options menu has an **Extension Options** page, where the
**Training Module** section offers two settings:

| Setting | Default | Range |
|---------|--------:|------:|
| Training cycle duration | 30 min | 10 to 60 min |
| Maximum number of students per station | 10 | 1 to 30 |

- A session lasts from 1 to 48 cycles, so its duration follows the first
  setting: up to 8 hours with 10-minute cycles, up to 48 hours with 60-minute
  cycles.
- The cost and the chances of progress are **per cycle**: shorter cycles train
  faster, for the same price per cycle.
- A running session keeps the cycle duration it was started with.
- If a station already has more students than the new maximum, they stay, but
  nobody can join them.
- The settings are shared by all your saved games.

Without that mod, Arck Training works with the default values.

## Troubleshooting

**The "Start session" button is greyed out.**
Move the mouse over it to see why: no teacher, teacher still on the way, no
student on board, or not enough money.

**The Teacher or Students option is missing.**
The selected station has no training module, or its construction is not
finished.

**I cannot move or fire someone.**
They are taking part in a session. Wait for it to end, or cancel it.

**A student is no longer progressing.**
They have reached the level of the teacher (*max*). Find a better teacher, or
give the student a new job.

**The session stopped by itself.**
A session needs a teacher and at least one student on board, and a working
training module. It stops if one of them is missing at the end of a cycle.

## Good to know

- **If the station is destroyed**, its teacher, its students and the session
  are lost.
- **Compatibility**: the mod does not replace any game file, but it extends
  the crew menus of the map and the station planner. Another mod that changes
  the same menus may conflict with it.

## Uninstalling

Before you remove the mod from a game in progress:

1. Cancel any running session, or wait for it to end.
2. Give every teacher and student a regular job of the game again (ship crew,
   captain, manager...), and wait until nobody is left in the **Teacher** and
   **Students** sections of your stations.
3. Remove the training module from all your stations, with the station
   planner, and wait until it is gone.
4. Save your game and quit.
5. Delete the `extensions\arck_training` folder.

## Feedback and translations

Bug reports and suggestions are welcome on the page where you downloaded the
mod. For a bug, please describe what you were doing and give your game
version.

Translations other than English and French have not been proofread by native
speakers: corrections are welcome.

## Credits and license

Created by **Arckame**. The mod's own work is released under the BSD 2-Clause
license (see `LICENSE`). The 3D model and the icon of the module are derived
from X4: Foundations game files, which remain the property of Egosoft.

This mod was made with the help of **Claude Opus**, Anthropic's AI.

*X4: Foundations* is a trademark of Egosoft. This mod is neither affiliated
with nor endorsed by Egosoft.
