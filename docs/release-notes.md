Klappbar tidies up your Mac's menu bar: icons you rarely need move into a small folder in the bar.

**New in 1.7.0:**

- **Choose your own folder color:** **Color…** next to the **Hidden** folder in the app selection opens macOS's color picker. Text and switches adapt, so they stay readable on every color. **Reset** brings back the light blue.

New in 1.6.0: **Check for Updates…** in the options menu (right-click the folder) tells you whether there is a newer version. Klappbar contacts GitHub only when you choose it, never on its own.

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
