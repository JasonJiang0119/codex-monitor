# Codex Monitor for macOS

<p align="center">
  <img src="Resources/AppIcon-1024.png" width="180" alt="Codex Monitor icon">
</p>

<p align="center">
  A private, native macOS menu bar dashboard for local Codex usage.
</p>

<p align="center">
  <a href="README.md">简体中文</a> · <strong>English</strong>
</p>

> [!IMPORTANT]
> Codex Monitor is an independent, unofficial project. It is not affiliated with or endorsed by OpenAI. Codex local file formats are not a stable public API and may change between releases.

## Preview

<p align="center">
  <img src="docs/screenshots/dashboard-en.png" width="680" alt="Codex Monitor English dashboard preview">
</p>

<p align="center"><sub>The preview uses synthetic demo data and contains no real account or log information.</sub></p>

## Features

- Weekly quota remaining and reset time
- Plan type and masked account email
- Today and rolling 30-day token totals
- Seven-day usage chart and most-used model
- Configurable API-equivalent cost estimate
- Extra-credit status, automatic refresh, and log-folder shortcut
- Native SwiftUI menu bar experience with no network client

The cost estimate is not a ChatGPT or Codex subscription bill. It multiplies local token counts by the editable API prices configured in Settings.

## How it works

Codex Monitor reads local Codex data from `~/.codex`:

- Session JSONL files provide model names, token counts, and rate-limit windows.
- `auth.json` provides the account display email and plan type.
- Session message bodies, prompts, responses, access tokens, and refresh tokens are not collected or displayed.

Parsing happens entirely on the Mac. The application contains no networking code and does not upload telemetry.

## Requirements

- macOS 14 or later
- Xcode 16 or a compatible Swift 6 toolchain
- Codex with local session data under `~/.codex`

## Build and run

```bash
chmod +x scripts/build-app.sh
./scripts/build-app.sh
open "dist/Codex Monitor.app"
```

The build script selects `/Applications/Xcode.app` when available and ad-hoc signs the application for local use.

## Build the DMG

```bash
chmod +x scripts/build-dmg.sh
./scripts/build-dmg.sh
```

The installer is written to `dist/Codex-Monitor-0.2.0.dmg`. Open it and drag Codex Monitor into Applications.

Ad-hoc signing is suitable for local builds. Public distribution requires an Apple Developer ID signature and notarization.

## Privacy and security

- All data processing stays on the local machine.
- The account email is masked before display.
- Only the fields required for usage statistics are decoded.
- Real Codex files must never be attached to issues or committed as fixtures.
- `.gitignore` excludes common secrets, logs, databases, certificates, build products, and disk images.

This repository contains no bundled credentials, private keys, account identifiers, session logs, email addresses, or machine-specific absolute paths.

## Limitations

Codex local storage is an implementation detail. A future Codex release may require updates to `CodexLogReader.swift`. Usage and cost figures are local estimates, not official billing records.

## Project layout

```text
Sources/CodexMonitorApp/       SwiftUI menu bar interface
Sources/CodexMonitorCore/      Local log parsing and usage models
Tests/CodexMonitorCoreTests/   Parser and pricing tests
Resources/                     Application icon and Info.plist
scripts/                       App and DMG packaging
```

## Contributing

Issues and pull requests are welcome. Run `swift test` before submitting changes, use synthetic fixtures, and redact diagnostic output.

## License

This project is available under the [MIT License](LICENSE). You may use, modify, distribute, and use it commercially as long as the original copyright and license notice are preserved.
