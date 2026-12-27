# BiggestHits

Tracks your highest normal hits and critical strikes for every damage and healing spell across all characters, for the TBC 2.5.3 client.
It looks and works like [CrusaderRaidTools](https://github.com/pvent/CrusaderRaidTools), and needs no other addon.

## What it does

- **Five categories per character:** Direct Damage, DoT Damage, Pet & Totem Damage, Direct Healing and HoT Healing, sorted biggest first.
- **Search bar:** filter spells or pets by name directly in the window.
- **Where to record:** track anywhere, only in raids and dungeons, only inside raids, or bosses only.
- **Effective healing:** optionally ignore overhealing (estimated from missing health before the heal).
- **Record details:** stores the target, zone and date for each new hit or crit record. Hover a spell to see them.
- **Alerts:** optional on-screen toast banner, sound, and chat announcements (off / self / group) with a minimum threshold.
- **Rank grouping:** optionally merges multiple ranks of the same spell into one row in the window without deleting saved data.
- **Share or prune:** Shift-click any record to post it to the group; Shift-right-click to remove a single record.
- **Look:** font (including LibSharedMedia fonts when available), sizes, scale, backgrounds and text outline.
- **Safe filtering:** self-inflicted damage (such as Shadow Word: Death or Hellfire) is ignored.

## Commands

| Command | Does |
|---|---|
| `/bh`, `/biggesthits` | Show or hide the records window |
| `/bh options` | Options (`config` and `settings` work too) |
| `/bh lock` | Lock or unlock position and size |
| `/bh test` | Sample records, to set up the look |
| `/bh clear`, `/bh clear all` | Clear records for the current character, or all characters |
| `/bh reset` | Reset settings and window position, and reload |
| `/bh help` | List the commands |

The minimap button shows or hides the records window; right-click opens the options.

## Saved data

Records are saved per character in `BiggestHitsDB`, and settings/layout in `BiggestHitsUIState`. Existing version 1 records and window dimensions are preserved.

## Install

Copy the `BiggestHits` subfolder to `Interface/AddOns/BiggestHits` in the folder of your client.
Delete the old folder first when updating from version 1.
