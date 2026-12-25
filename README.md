<img src="docs/images/app-icon.png" alt="Klappbar app icon" width="128">

# Klappbar

Klappbar tidies up your Mac's menu bar. Icons you rarely need move into a small folder in the bar. Click the folder to see them, much like a folder in the Dock.

Before, with all icons:

![Menu bar with the icons of eight apps and the Klappbar folder](docs/images/menu-bar-expanded.png)

After, with five of them in the folder:

![Menu bar with only the folder and the icons of three apps](docs/images/menu-bar-collapsed.png)

> **Status:** Klappbar is new. It is tested on macOS 27.0.1 on a GitHub build machine with sample apps: hiding, all views, the app selection, opening a running app's menu and ⌘-dragging work. The screenshots come from that test. Hiding the battery and keyboard brightness icons is untested, because that machine has neither. Real apps may still behave differently, so please [report](https://github.com/tamling/Klappbar/issues) what doesn't work.

## Requirements

- macOS 27. The app is configured to launch on macOS 14 and later, but it cannot hide anything on versions before 27.
- A Mac with Apple silicon. macOS 27 runs on nothing else.

In the macOS 27.4 beta, Apple blocks hiding ([report at Hidden Bar](https://github.com/consolelabs/hidden/issues/646)). Klappbar uses the same interface, so it probably won't work there either.

## Install

1. Quit other apps that manage the menu bar, such as Thaw or Hidden Bar.
2. Download `Klappbar.zip` from the [latest release](https://github.com/tamling/Klappbar/releases/latest) and unzip it.
3. Move `Klappbar.app` to the **Applications** folder. It has to stay there, otherwise macOS hides the folder itself too.
4. Open Klappbar. macOS blocks it the first time, because the app is not notarized by Apple. Go to **System Settings > Privacy & Security**, scroll down and click **Open Anyway**.

On first launch, macOS asks for the Accessibility permission. Allow it, and the app selection opens. If you'd rather not, click the folder to open the selection. Switch off the apps that should go into the folder.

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
| Click **Quit Klappbar** below the apps | quits Klappbar and brings all icons back |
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
- **About Klappbar** shows the version, the license and a link to the source code.
- **Repair Menu Bar** restarts macOS's own menu bar if icons are missing.
- **Check for Updates…** asks GitHub whether there is a newer version.
- **Quit Klappbar** quits the app and brings all icons back.

![About window with icon, version, license and links](docs/images/about.png)

### Choosing apps

![App selection with a folder for hidden apps, a folder for visible apps, and a switch for each app](docs/images/app-selection.png)

The colored folder **Hidden** holds the hidden apps, the grey folder **Visible** the visible ones. Switch on means visible, switch off means hidden, and the app moves to the other folder when you flip it. An orange exclamation mark means the app is not running from `/Applications`. macOS then always hides it while the bar is collapsed.

The grey tiles are macOS's own icons. You can hide these: battery, Bluetooth, clock, display, keyboard brightness, sound, Wi-Fi / LAN, screen mirroring, Control Center, Spotlight, the input menu, and Time Machine together with VPN.

**Color…** opens macOS's color picker, so you can give the folder a color of your own. Text and switches adapt to it. **Reset** brings back the light blue.

The three lines at the bottom show whether everything Klappbar needs is in place: the Accessibility permission, the right folder and a macOS version that supports hiding.

Tick **Open at Login** to launch Klappbar at login.

## Permissions

Klappbar needs no screen recording. It goes online only when you choose **Check for Updates…**, and then contacts only GitHub. Its only permission, Accessibility, is optional but recommended:

| Feature | Without permission | With Accessibility |
| --- | --- | --- |
| Hiding, switches, launching apps | yes | yes |
| Opening the menu of a running app | no | yes |
| Hiding by ⌘-dragging | no | yes |
| Apps listed in the selection | a guess: running apps without a Dock icon, plus all macOS icons | exactly the apps and macOS icons in your menu bar |
| Clicking the clock while collapsed | first click expands the bar, second click opens Notification Center | opens Notification Center |

macOS asks for it on first launch, with a dialog that speaks of controlling your Mac and accessing your data. macOS words it that way for every app. Klappbar uses the permission to read which icons are where, to open their menus and to pass on clicks on the clock. Later you can grant it with **Allow Accessibility…** in the app selection. After an update you may have to grant it again, because the app is not signed with an Apple developer certificate. If Klappbar is already switched on in System Settings but still reports the permission as missing, remove it from the list there and add it again.

## Known limitations

- Hiding relies on a private Apple interface. Any macOS update can change it.
- Time Machine and VPN can only be hidden together.
- While icons are hidden, macOS also hides some of its own that you cannot switch, including Focus and Now Playing ([details at Hidden Bar](https://github.com/consolelabs/hidden/blob/develop/docs/macos27-known-limits.md)).
- macOS can leave one desktop without any app icons, Klappbar's included, for example after you unplug an external display. Switch to a desktop where Klappbar is visible, right-click it and choose **Repair Menu Bar**. The menu bar disappears for a few seconds and then comes back complete; the order of the icons may change slightly.

## Updates

Right-click the folder and choose **Check for Updates…**. If there is a newer version, **Open Download Page** takes you to it.

![Message that a newer version is available, with buttons to open the download page or decide later](docs/images/update.png)

Klappbar never checks on its own and does not download or install anything itself. The check asks GitHub for the number of the latest [release](https://github.com/tamling/Klappbar/releases). As with any website, GitHub sees your IP address.

To update, download the new version. Quit Klappbar, replace `Klappbar.app` in the **Applications** folder and open it again. Your selection is kept. macOS may ask you to allow the new version under **Privacy & Security** once more.

## Uninstall

Click the folder and choose **Quit Klappbar**, then move `Klappbar.app` from Applications to the Trash. All icons reappear when Klappbar quits.

## Credits and license

The idea and the connection to macOS's visibility feature (`Sources/HBNativeVisibilityShim.h` and `.m`) come from [Hidden Bar](https://github.com/consolelabs/hidden). Those two files stay under the MIT license, see [LICENSE-HiddenBar.txt](LICENSE-HiddenBar.txt).

Everything else in Klappbar is Copyright © 2026 [tamling](https://github.com/tamling) and licensed under the GNU General Public License, version 3 (GPL-3.0), see [LICENSE](LICENSE). You may use, change and share Klappbar. If you pass on a version of it, changed or not, you have to do so under the same license and make the source code available. Klappbar comes without any warranty.
