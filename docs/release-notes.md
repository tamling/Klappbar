Klappbar tidies up your Mac's menu bar: icons you rarely need move into a small folder in the bar.

**New in 1.3.0:**

- The app selection lists only apps that have a menu bar icon. This needs the Accessibility permission, which Klappbar now asks for on launch. Without it, the list is a guess.
- macOS's own icons can be hidden too: battery, Bluetooth, clock, display, keyboard brightness, sound, Wi-Fi / LAN, screen mirroring, Control Center, Spotlight, input menu, and Time Machine together with VPN.
- A traffic light in the app selection shows whether the permission and requirements are in place.
- The interface is now in English.

**Requires macOS 27.** Apple blocks hiding menu bar icons in the macOS 27.4 beta, so Klappbar is not expected to work there.

## Install

1. Quit other menu bar managers such as Thaw or Hidden Bar.
2. Download `Klappbar.zip` below, unzip it and move `Klappbar.app` to the **Applications** folder. It only works from there.
3. Open Klappbar. macOS will block it the first time, because the app is not notarized by Apple.
4. Go to **System Settings > Privacy & Security**, scroll down and click **Open Anyway**.

On first launch, macOS asks for the Accessibility permission. Once you allow it, the app selection opens; you can also open it by clicking the folder. Switch off the apps you want to move into the folder.

You may have to grant the permission again after each update. If Klappbar is already switched on in System Settings but still reports it as missing, remove it from the list there and add it again.

## License

Klappbar is free software under the [GPL-3.0](https://github.com/tamling/Klappbar/blob/main/LICENSE). The source code is in [this repository](https://github.com/tamling/Klappbar).

The connection to macOS's visibility feature comes from [Hidden Bar](https://github.com/consolelabs/hidden) (MIT, see [LICENSE-HiddenBar.txt](https://github.com/tamling/Klappbar/blob/main/LICENSE-HiddenBar.txt)).
