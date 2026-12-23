# KeyFloat

English · [繁體中文](README.zh-TW.md)

A real-time 3D keyboard overlay for macOS. Record coding sessions with your Mac’s built-in screen recorder and a microphone, even when you don’t have a camera pointed at your hands.

![High-profile keyboard with a translucent case and a pressed F key](preview.png)

## A tribute to NuPhy

I use a Kick75 High Profile when I code. I made KeyFloat to bring its clear case, yellow space bar and red dial into my ASMR videos on days when I can't set up a keyboard camera.

KeyFloat is an independent project. It is not affiliated with, sponsored by or endorsed by NuPhy or Apple. The models are drawn in code from visual references. They contain no manufacturer logos, photographs, CAD files or firmware. The names identify the products that inspired the designs.

| [Air75 V3](https://pay.nuphy.com/products/nuphy-air75-v3) · Black | [Kick75](https://nuphy.com/products/nuphy-kick75) · High Profile | Mac Style |
|---|---|---|
| ![Black low-profile keyboard](Assets/model-1.png) | ![Clear case](Assets/model-0.png) | ![Silver deck and black keys](Assets/model-2.png) |

## Install on Apple silicon

[Download the v0.5 DMG](https://github.com/yenslife/keyfloat/releases/tag/v0.5) for macOS 14 or later. The app is development-signed and has not been notarized by Apple.

1. Check the download source and SHA-256 against the entry for your filename on the release page. Open the DMG, drag KeyFloat to **Applications**, then open it from there.
2. If macOS says Apple cannot verify KeyFloat, dismiss the alert. **Only if you trust this copy**, go to **System Settings → Privacy & Security**, scroll down to KeyFloat and click **Open Anyway**. Confirm when prompted.
3. If the hash differs, macOS reports damage or malware, or the exception is unavailable, stop. Do not disable Gatekeeper. See [Apple’s guidance](https://support.apple.com/en-us/102445).

**Play Demo** works without Input Monitoring. Enable live keys only if you want the overlay to react while you type in other apps.

## Build from source

Requires macOS 14 or later. To build locally, install Xcode Command Line Tools. Run these commands from the project root.

```sh
sh build.sh
open dist/KeyFloat.app
```

The default build is ad hoc signed. If you have exactly one valid Apple Development signing identity, use `sh build.sh --development` instead. Quit the running app before replacing it. Keep the signing identity consistent across updates to reduce permission prompts.

## Record a session

1. Click **Play Demo** to preview the animation without monitoring input. Choose a keyboard and language. System mode uses Traditional Chinese for Chinese preferences and English otherwise.
2. Drag to move. Right-drag to rotate. Move the pointer across the keyboard to nudge the whole model. Lock the overlay to pass clicks through and pause the breeze.
3. Click **Enable Keys** and grant Input Monitoring if you want live input. If the signing identity has changed, check the app entry in System Settings → Privacy & Security → Input Monitoring, then quit and reopen KeyFloat.
4. Press Shift–Command–5, select the entire screen or an area containing the overlay, and choose a microphone. Capturing only the editor window can leave out the overlay.

Closing the controls keeps your current input state. The Dock badge shows ON during live input. Click the Dock icon to reopen controls. Hiding the keyboard stops monitoring. Command–Q quits.

## Privacy and limits

Live input is off at launch. The app uses key codes and modifier state to animate the keys locally. It does not keep a typing history or send keystrokes over the network. Viewers can infer what you type. Disable live input and pause recording before entering sensitive information.

Both interface languages use US ANSI physical key positions. Firmware-controlled keys and media keys may not generate matching events. The dials and fingerprint-style key are decorative. Model dimensions and materials are approximations.

## Test and package

Run `dist/KeyFloat.app/Contents/MacOS/KeyFloat --check` in a signed-in graphical session after building. It checks simulated key motion, window placement, language changes and all three models without requesting input access. It writes previews under `.build/`.

The app has no third-party runtime dependencies. Building a DMG requires uv and the packaging dependencies locked in `Packaging/uv.lock`. Run `sh package.sh` after compiling. To regenerate the icon and background from the checked-in previews, run `sh Packaging/art.sh` before building.

## License

[MIT](LICENSE) covers the project contributors’ code. Third-party trademarks and product designs remain subject to their respective rights.
