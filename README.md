# ItemTray

ItemTray is a free, open-source macOS menu bar app launcher and switcher with Dock badges.

Launch and switch between apps directly from the menu bar, and view unread counts without showing the Dock. Choose which apps appear, arrange them in your preferred order, and collapse the ones you rarely need, then show them with a click or by holding ⌘ while hovering over the menu bar.

![ItemTray shows app icons and an unread count in the macOS menu bar alongside its settings window.](docs/itemtray-hero.png)

## Features

- Choose which apps appear in the menu bar and when: always, only when running, or only when they have a Dock badge.
- Drag to reorder app icons.
- Click an icon to open or switch to an app.
- View Dock badges without showing the Dock.
- Collapse the icons you rarely need, and click the arrow or hold ⌘ while hovering over the menu bar to show them.
- Optionally launch at login.
- Check for updates manually, or let ItemTray check or install them automatically.

## Requirements

- macOS 14 or later. Apple silicon only.
- Accessibility access, to read Dock badges and arrange icons. ItemTray asks for it at launch.

## Install

Download the latest `ItemTray-<version>.dmg` from the [Releases](https://github.com/campfirium/itemtray/releases) page, open it, and drag ItemTray to Applications. Releases are signed with a Developer ID and notarized by Apple.

## Build from source

```sh
sh scripts/build-app.sh
```

This builds, tests and packages `ItemTray.app` under `.build/`. Set `SIGN_IDENTITY` to sign with your own certificate; the default is an ad hoc signature. To build without built-in updates, set `SPARKLE_PUBLIC_KEY` to an empty string.

Maintainers publish a release by pushing a `v*` tag; see `.github/workflows/release.yml` and `scripts/release.sh`.

## Contributing

Bug reports and ideas are welcome as issues. Pull requests are not accepted for now.

## License

ItemTray is licensed under the [GNU General Public License v3.0 only](LICENSE). Third-party components are listed in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

Made by [Campfirium](https://campfirium.com/).
