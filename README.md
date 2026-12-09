# Forever Better Chat

A chat quality-of-life addon for World of Warcraft Forever (client interface 16001).

## Features

- Move the chat edit box above the chat frame.
- Shorten common channel labels.
- Alert when your character is mentioned with an `@Name` token in party, instance, raid, or guild chat.
- Use Blizzard's native autocomplete popup for mention selection.
- Configure mention alert channels, sound, and tab flashing.

## Installation

Copy the `ForeverBetterChat` folder into your game's `Interface/AddOns` directory.

## Configuration

Use `/fbc` to open the options panel.

## Mention behavior

Type `@Mihail` in the chat edit box to display matching names. Selecting a result inserts `@CharacterName` and does not send the message. Matching is case-insensitive and requires a token boundary after the name.

Alerts listen to party, instance, raid, raid-warning, guild, and officer chat events. Each group can be enabled or disabled separately.

## Development

CI runs Lua 5.1 syntax validation, Luacheck, TOC validation, and ZIP packaging. Tagged releases attach `ForeverBetterChat.zip` to GitHub Releases.

CurseForge publishing is intentionally disabled and no CurseForge upload step or credentials are configured.
