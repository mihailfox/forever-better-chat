# Forever Better Chat

A chat quality-of-life addon for World of Warcraft Forever (client interface 16001).

## Features

- Move the chat edit box above the chat tabs, with an adjustable gap.
- Customize edit-box height (32–60 px), message font size (14–44 px), and channel-header font size (10–44 px) with independent sliders.
- Optionally show the joined channel number in the edit-box header as `[1]: `.
- Shorten built-in chat-input headers, including `Say` to `S` and distinct party, instance, and raid leader labels.
- Shorten world-channel labels while preserving zone/city names, display the shortened label in square brackets, optionally prefix it with the joined channel number, and format Trade channels such as `Trade - English 44` → `[Tr-EN44]`, `Trade (Services) - English 44` → `[TrS-EN44]`, and `Trade (Local)` → `[Tr-Local]`.
- Choose from a wider set of built-in mention alert sounds, select the output channel (Master, SFX, Music, Ambience, or Dialog), and preview the sound.
- Alert when your character is mentioned with an `@Name` token or by name alone in party, instance, raid, or guild chat.
- Use Blizzard's native autocomplete popup for mention selection, with an enable/disable option (enabled by default).
- Configure mention alert channels, sound, and tab flashing.

## Installation

Copy the `ForeverBetterChat` folder into your game's `Interface/AddOns` directory.

## Configuration

Use `/fbc` to open the options home page. Settings are grouped into **Chat Layout**, **Channel Labels**, and **Mentions** subcategories.

Incoming world-channel hyperlinks display the shortened channel name in square brackets (for example, `[Gen-Orgrimmar]`). The option to prefix the label with the joined channel number is separate: when enabled, the label appears as `[1]: [Gen-Orgrimmar]`. This is controlled under **Channel Labels → World Channels**. The formatter changes only the rendered hyperlink text and leaves Blizzard's channel metadata intact.

The default world-channel abbreviations are `Gen`, `Tr`, `LD`, `LFG`, and `WD`. For example, `General - Orgrimmar` is displayed as `[Gen-Orgrimmar]`, and `Trade - Orgrimmar` as `[Tr-Orgrimmar]`. Trade language channels use the selected Trade abbreviation plus an optional subtype initial and language/channel suffix: `Trade - English 44` becomes `[Tr-EN44]`, and `Trade (Services) - English 44` becomes `[TrS-EN44]`. The new `Trade (Local)` channel becomes `[Tr-Local]` (or `[T-Local]` when the Trade abbreviation is set to `T`). The subtype and language/channel suffix options can be toggled under **Channel Labels → Trade Channel Formatting**.

## Mention behavior

Type `@Mihail` in the chat edit box to display matching names. Selecting a result inserts `@CharacterName` and does not send the message. Matching is case-insensitive and requires a token boundary after the name.

Alerts listen to party, instance, raid, raid-warning, guild, and officer chat events. Each group can be enabled or disabled separately. A separate option controls whether a plain mention of your character name (without `@`) also triggers an alert.

## Development and releases

CI runs Lua 5.1 syntax validation, Luacheck, TOC validation, and ZIP packaging.

### Preparing a release

Use the **Prepare Release** GitHub Actions workflow to bump the addon version and start a release:

1. Push or merge the changes intended for release into `main`, and make sure CI passes.
2. Open the repository's **Actions** tab and select **Prepare Release**.
3. Select **Run workflow**, choose the `main` branch, and select the version bump:
   - **patch**: `0.1.0` → `0.1.1` for compatible bug fixes.
   - **minor**: `0.1.0` → `0.2.0` for new backward-compatible features.
   - **major**: `0.1.0` → `1.0.0` for breaking changes.
4. Run the workflow. It reads the current version from `ForeverBetterChat.toc`, increments it, updates the TOC, commits the change, and creates the matching Git tag.
5. The workflow then explicitly starts **GitHub Release**, which validates the tag against the TOC, builds `dist/ForeverBetterChat.zip`, attaches it to the GitHub Release, and publishes it to CurseForge.

The TOC version and Git tag are generated from the same calculated version. For example, TOC version `0.2.0` is tagged `v0.2.0`. The workflow pushes the TOC commit and tag atomically, and refuses to reuse an existing tag.

Do not manually edit the TOC version or create a tag for releases prepared through this workflow.

The workflow uses the repository's `GITHUB_TOKEN` with `contents: write` and `actions: write` permissions. The repository's Actions settings and branch protection rules must allow the workflow token to push to `main`. The workflow is intentionally restricted to runs against `main`.

### CurseForge publishing

Tagged releases attach `ForeverBetterChat.zip` to GitHub Releases and publish the same package to CurseForge.

To enable CurseForge publishing, add these repository Actions secrets:

- `CF_API_TOKEN`: CurseForge author API token.
- `CF_PROJECT_ID`: Numeric CurseForge project ID.

When either secret is not configured, the GitHub Release is still created and the CurseForge upload step is skipped with a warning.
