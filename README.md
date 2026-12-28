# Forever Better Chat

A chat quality-of-life addon for World of Warcraft Forever (client interface 16001).

## Features

- Position the chat input below the chat frame, above the chat tabs, or independently at the center of the screen.
- Preview the most recent messages for the selected whisper, chat type, or explicitly enabled channel beneath the centered chat input.
- Adjust chat input offsets, height, message font size, and channel-header font size independently.
- Shorten built-in chat labels, including distinct party, instance, and raid leader labels.
- Customize world-channel abbreviations while preserving zone or city names.
- Display shortened world-channel names while retaining Blizzard's native channel-number format in incoming messages (for example, `[1. Gen-Orgrimmar]`).
- Format Trade channels compactly: `Trade - English 44` → `[Tr-EN44]`, `Trade (Services) - English 44` → `[TrS-EN44]`, and `Trade (Local)` → `[Tr-Local]`. The Trade abbreviation can be changed to `T`, producing `[T-Local]`.
- Configure whether Trade subtype and language/channel suffixes are included.
- Use Blizzard's native autocomplete popup to insert `@CharacterName` suggestions without sending the message.
- Alert when your character is mentioned by `@Name` or by name alone in Party, Instance, Raid, Raid Warning, Guild, or Officer chat.
- Configure chat-tab notifications independently for every chat window, including tab flashing and sound. Both options are off by default for all tabs.
- Configure mention alert channels, sounds, sound output (Master, SFX, Music, Ambience, or Dialog), and mention-triggered tab flashing independently.
- Preview the selected mention alert sound.
- Use a movable minimap button to toggle all notifications, open settings, or manage individual chat-window and mention alerts from a compact menu.

## Installation

Copy the `ForeverBetterChat` folder into your game's `Interface/AddOns` directory.

## Configuration

Use `/fbc` or open the addon through WoW's Interface Options / Settings. Settings are grouped into **Chat Layout**, **Channel Labels**, **Chat Notifications**, and **Mentions** subcategories. The movable minimap button provides quick notification controls.

### Center message preview

The recent-message preview appears below the input only when **Chat Layout → Position Anchor** is set to **Center of screen**. It follows the active chat destination, showing the most recent messages for the selected whisper recipient or chat type. Configure the number of messages (0–5) and choose which chat types are included. Joined channels are listed separately and are disabled by default; enable General, Trade, or other channels individually. Preview history is held in memory for the current session and is not saved to SavedVariables.

### Channel labels

Default world-channel abbreviations are `Gen`, `Tr`, `LD`, `LFG`, and `WD`. Chat-input headers can show the abbreviation without the channel number; incoming channel messages retain Blizzard's native channel-number prefix, for example `[1. Gen-Orgrimmar]`.

Trade language channels use the selected Trade abbreviation plus an optional subtype initial and language/channel suffix. The subtype and language/channel suffix options can be toggled under **Channel Labels → Trade Channel Formatting**.

### Chat tab notifications

Open **Chat Notifications** to see every chat window/tab. Each window has independent **Flash** and **Sound** options. Both are disabled by default. When sound is enabled, choose a per-tab alert from the sound list and preview it. Incoming messages are matched against each window's message subscriptions; public channels and dedicated whisper windows are filtered to their configured channel or player. The minimap menu can enable or disable a whole window without erasing its Flash/Sound preferences.

### Mention behavior

Type `@Mihail` in the chat edit box to display matching names. Selecting a result inserts `@CharacterName` and does not send the message. Matching is case-insensitive and requires a token boundary after the name.

Alerts listen to Party, Instance, Raid, Raid Warning, Guild, and Officer chat events. Each group can be enabled or disabled separately. A separate option controls whether a plain mention of your character name (without `@`) also triggers an alert. The minimap menu includes one switch for all mention alerts.

### Minimap button

The button sits around the minimap and can be dragged to a preferred position. **Left-click** toggles the global notification master switch for both chat-tab and mention alerts. **Alt + left-click** opens addon settings. **Right-click** opens a menu with independent switches for each active chat window and one switch for all mention alerts. Disabling a window preserves its Flash/Sound choices; enabling a window with no delivery mode configured turns on tab flashing by default.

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
