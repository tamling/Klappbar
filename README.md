<img src="docs/images/app-icon.png" alt="Klappbar app icon" width="128">

# Klappbar

Klappbar tidies up your Mac's menu bar. Icons you rarely need move into a small folder in the bar. Click the folder to see them, much like a folder in the Dock.

Before, with all icons:

![Menu bar with the icons of eight apps and the Klappbar folder](docs/images/menu-bar-expanded.png)

After, with five of them in the folder:

![Menu bar with only the folder and the icons of three apps](docs/images/menu-bar-collapsed.png)

> **Status:** Klappbar is new. It is tested on macOS 27.0.1 on a GitHub build machine with sample apps: hiding, all views, the app selection, opening a running app's menu and ⌘-dragging work. The screenshots come from that test. Real apps may still behave differently, so please [report](https://github.com/tamling/Klappbar/issues) what doesn't work.

## Requirements

- macOS 27. The app is configured to launch on macOS 14 and later, but it cannot hide anything on versions before 27.
- A Mac with Apple silicon. macOS 27 runs on nothing else.

In the macOS 27.4 beta, Apple blocks hiding ([report at Hidden Bar](https://github.com/consolelabs/hidden/issues/646)). Klappbar uses the same interface, so it probably won't work there either.

## Install

1. Quit other apps that manage the menu bar, such as Thaw or Hidden Bar.
2. Download `Klappbar.zip` from the [latest release](https://github.com/tamling/Klappbar/releases/latest) and unzip it.
3. Move `Klappbar.app` to the **Applications** folder. It has to stay there, otherwise macOS hides the folder itself too.
4. Open Klappbar. macOS blocks it the first time, because the app is not notarized by Apple. Go to **System Settings > Privacy & Security**, scroll down and click **Open Anyway**.

On first launch, the app selection opens by itself. Switch off the apps that should go into the folder.

### Compile it yourself

With Xcode installed, run this in Terminal:

```bash
git clone https://github.com/tamling/Klappbar.git
bash Klappbar/build.sh
```

The script compiles the app, puts it in `/Applications`, replaces any older version there and launches it. `bash build.sh --zip` only creates `dist/Klappbar.zip`.

## Usage

| Action | Result |
| --- | --- |
| Click the folder | shows the hidden apps |
| Click an app in the folder | opens the app's menu, or launches the app |
| Right-click or ⌃-click the folder | opens the options menu |
| Hold ⌘ and drag an icon | left of the folder it gets hidden, right of it stays visible |

### Opening apps

If the app is running, its icon appears briefly in the menu bar and its menu opens. Then the icon disappears again.

![Menu of the Notes sample app, opened from the folder](docs/images/app-menu.png)

If the app is not running, its icon is dimmed and a click launches it.

Opening the menu needs the Accessibility permission. Without it, a click simply opens the app. With apps that live only in the menu bar, you often won't see anything happen.

### Views

| Fan | Grid | List |
| --- | --- | --- |
| ![Folder opened as a fan](docs/images/view-fan.png) | ![Folder opened as a grid](docs/images/view-grid.png) | ![Folder opened as a list](docs/images/view-list.png) |

**Automatic** uses the fan for up to five apps and the grid for six or more.

### Options menu

![Menu after right-clicking the folder](docs/images/options-menu.png)

- **Display as**: **Folder** puts a folder icon in the menu bar, **Stack** shows the icons of the first three hidden apps.
- **View content as**: **Fan**, **Grid**, **List** or **Automatic**.
- **Choose Apps…** opens the selection with the switches.
- **Expand Icons** temporarily shows everything in the menu bar again, **Collapse Icons** tidies it up.

### Choosing apps

![App selection with a folder for hidden apps, a folder for visible apps, and a switch for each app](docs/images/app-selection.png)

The blue folder **Hidden** holds the hidden apps, the grey folder **Visible** the visible ones. Switch on means visible, switch off means hidden, and the app moves to the other folder when you flip it. An orange exclamation mark means the app is not running from `/Applications`. macOS then always hides it while the bar is collapsed.

Tick **Open at Login** to launch Klappbar at login.

## Permissions

Klappbar needs no screen recording and no network access. Its only permission is optional:

| Feature | Without permission | With Accessibility |
| --- | --- | --- |
| Hiding, switches, launching apps | yes | yes |
| Opening the menu of a running app | no | yes |
| Hiding by ⌘-dragging | no | yes |
| Apps listed in the selection | all running apps | only apps with a menu bar icon |
| Clicking the clock while collapsed | first click expands the bar, second click opens Notification Center | opens Notification Center |

To grant it, click **Allow ⌘-Dragging…** in the app selection. You may have to grant it again after each update, because the app is not signed with an Apple developer certificate.

## Known limitations

- Hiding relies on a private Apple interface. Any macOS update can change it.
- Icons that belong to macOS, such as Wi-Fi or the clock, cannot be hidden individually.
- While icons are hidden, macOS also hides some of its own, including Focus and Now Playing ([details at Hidden Bar](https://github.com/consolelabs/hidden/blob/develop/docs/macos27-known-limits.md)).

## Updates

Klappbar does not update itself. Each new version appears under [Releases](https://github.com/tamling/Klappbar/releases). Quit Klappbar, replace `Klappbar.app` in the **Applications** folder and open it again. Your selection is kept. macOS may ask you to allow the new version under **Privacy & Security** once more.

## Uninstall

Click **Quit** in the app selection, then move `Klappbar.app` from Applications to the Trash. All icons reappear when Klappbar quits.

## Credits and license

The idea and the connection to macOS's visibility feature (`Sources/HBNativeVisibilityShim.h` and `.m`) come from [Hidden Bar](https://github.com/consolelabs/hidden). Those two files stay under the MIT license, see [LICENSE-HiddenBar.txt](LICENSE-HiddenBar.txt).

Everything else in Klappbar is Copyright © 2026 [tamling](https://github.com/tamling) and licensed under the GNU General Public License, version 3 (GPL-3.0), see [LICENSE](LICENSE). You may use, change and share Klappbar. If you pass on a version of it, changed or not, you have to do so under the same license and make the source code available. Klappbar comes without any warranty.
