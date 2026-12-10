# Forever Better Chat

A chat quality-of-life addon for World of Warcraft Forever (client interface 16001).

## Features

- Move the chat edit box above the chat tabs, with an adjustable gap.
- Customize edit-box height (32–60 px, steps of 2) and font size (14–44 px, steps of 2) with sliders.
- Shorten built-in channel labels, including distinct party, instance, and raid leader labels.
- Shorten world-channel labels while preserving the zone or city name; choose abbreviations from dropdowns.
- Choose from a wider set of built-in mention alert sounds, select the output channel (Master, SFX, Music, Ambience, or Dialog), and preview the sound.
- Alert when your character is mentioned with an `@Name` token or by name alone in party, instance, raid, or guild chat.
- Use Blizzard's native autocomplete popup for mention selection, with an enable/disable option (enabled by default).
- Configure mention alert channels, sound, and tab flashing.

## Installation

Copy the `ForeverBetterChat` folder into your game's `Interface/AddOns` directory.

## Configuration

Use `/fbc` to open the options home page. Settings are grouped into **Chat Layout**, **Channel Labels**, and **Mentions** subcategories.

The default world-channel abbreviations are `Gen`, `Tr`, `LD`, `LFG`, and `WD`. For example, `General - Orgrimmar` is displayed as `Gen-Orgrimmar`, and `Trade - Orgrimmar` as `Tr-Orgrimmar`.

## Mention behavior

Type `@Mihail` in the chat edit box to display matching names. Selecting a result inserts `@CharacterName` and does not send the message. Matching is case-insensitive and requires a token boundary after the name.

Alerts listen to party, instance, raid, raid-warning, guild, and officer chat events. Each group can be enabled or disabled separately. A separate option controls whether a plain mention of your character name (without `@`) also triggers an alert.

## Development and releases

CI runs Lua 5.1 syntax validation, Luacheck, TOC validation, and ZIP packaging. Tagged releases attach `ForeverBetterChat.zip` to GitHub Releases and publish the same package to CurseForge.

To enable CurseForge publishing, add these repository Actions secrets:

- `CF_API_TOKEN`: CurseForge author API token.
- `CF_PROJECT_ID`: Numeric CurseForge project ID.

When either secret is not configured, the GitHub Release is still created and the CurseForge upload step is skipped with a warning.
