# ItemTray

ItemTray is a free, open-source macOS menu bar app launcher and switcher with Dock badges.

Launch and switch between apps directly from the menu bar, and view unread counts without showing the Dock. Choose which apps appear, arrange them in your preferred order, and access icons that don't fit in the menu bar by holding ⌘ over it.

![ItemTray shows app icons and an unread count in the macOS menu bar alongside its settings window.](docs/itemtray-hero.png)

## Features

- Pick which apps appear in the menu bar and drag them into the order you want.
- Dock badges are mirrored onto each icon.
- Hold ⌘ over the menu bar to list the icons that do not fit.
- Optional launch at login.
- Updates through Sparkle: manual check, automatic check, or automatic install.

## Requirements

- macOS 14 or later.
- Accessibility permission, to read badges and arrange icons. ItemTray asks for it in its settings window and works without it, only without these features.

## Install

Download the latest `ItemTray-<version>.dmg` from the [Releases](https://github.com/campfirium/itemtray/releases) page, open it, and drag ItemTray to Applications. Releases are signed with a Developer ID and notarized by Apple.

## Build from source

```sh
sh scripts/build-app.sh
```

This builds, tests and packages `ItemTray.app` under `.build/`. Set `SIGN_IDENTITY` to sign with your own certificate; the default is an ad hoc signature. Builds without `SPARKLE_PUBLIC_KEY` do not update themselves.

Maintainers publish a release by pushing a `v*` tag; see `.github/workflows/release.yml` and `scripts/release.sh`.

## Contributing

Bug reports and ideas are welcome as issues. Pull requests are not accepted for now.

## License

ItemTray is licensed under the [GNU General Public License v3.0 only](LICENSE). Third-party components are listed in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

Made by [Campfirium](https://campfirium.com/).
