# BiggestHits

Tracks your highest normal hits and critical strikes for every damage and healing spell across all characters, for the TBC 2.5.3 client.
It looks and works like [CrusaderRaidTools](https://github.com/pvent/CrusaderRaidTools), and needs no other addon.

## What it does

- **Sections per character:** Class Spells, Pets & Totems, Other (trinkets, weapon procs, engineering, racials) and Low-level Targets.
- **Class spells** are recognised from your spellbook and grouped by talent tree, or by damage and healing if you prefer.
  Spells lost to a respec stay class spells. Melee, Auto Shot and wand Shoot are listed under Weapon Attacks.
  Other characters are sorted the next time you log in to them.
- **Spell ranks:** one row per spell showing the rank of your best result. Click a row marked `+1` or more to see each rank.
- **Top 5:** hover a spell for its five best hits and crits, with rank, target, zone and date.
- **Low-level targets** (9 or more levels below you, adjustable) are kept apart and give no alerts. A target's level is only known
  once it was your target, focus, mouseover or had a visible nameplate; otherwise the hit counts as a normal one.
- **Search bar:** filter spells or pets by name directly in the window.
- **Where to record:** track anywhere, only in raids and dungeons, only inside raids, or bosses only.
- **Effective healing:** optionally ignore overhealing (estimated from missing health before the heal).
- **Alerts:** optional on-screen toast banner, sound, and chat announcements (off / self / group) with a minimum threshold. They show how much you beat the old record by.
- **Share or prune:** Shift-click any record to post it to the group; Shift-right-click to remove a single record (expand the spell first if it has several ranks).
- **Look:** font (including LibSharedMedia fonts when available), sizes, scale, backgrounds and text outline.
- **Safe filtering:** self-inflicted damage (such as Shadow Word: Death or Hellfire) is ignored.

## Commands

| Command | Does |
|---|---|
| `/bh`, `/biggesthits` | Show or hide the records window |
| `/bh options` | Options (`config` and `settings` work too) |
| `/bh lock` | Lock or unlock position and size |
| `/bh test` | Sample records, to set up the look |
| `/bh clear`, `/bh clear all` | Clear records for the current character, or all characters. Type it twice to confirm |
| `/bh reset` | Reset settings and window position, and reload |
| `/bh help` | List the commands |

The minimap button shows or hides the records window; right-click opens the options.

## Saved data

Records are saved per character in `BiggestHitsDB`, and settings/layout in `BiggestHitsUIState`. Records from older versions are kept and get their rank and section automatically.

## Install

Copy the `BiggestHits` subfolder to `Interface/AddOns/BiggestHits` in the folder of your client.
Delete the old folder first when updating from version 1.
