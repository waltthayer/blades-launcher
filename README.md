# Blades Launcher (Bazzite / Linux)

A standalone Xbox 360 Blades-inspired game launcher built with **Godot 4** and **Python 3** for **Bazzite**.

## Features
- 10 curved, glowing Frutiger Aero blades (`PlayStation`, `Nintendo`, `Xbox`, `RetroArch`, `Steam`, `Epic Games`, `GOG`, `Ubisoft`, `EA`, `System`)
- Live floor reflection (`SubViewport`) and animated aurora shaders
- **OpenRGB SDK (`127.0.0.1:6742`)** color sync for blades, curved text glow, and background waves
- Direct Steam launches (`steam -applaunch`), RetroArch `.lpl` playlist + thumbnail scanning, `umu-run` isolated prefixes for Ubisoft/EA, and one-time Epic/GOG OAuth sync
- Built-in all-platform **Free Games RSS** feed + live CPU/GPU temp, RAM, and disk HUD

## Requirements
- **Godot 4** (native Linux binary recommended)
- **Python 3** (standard library only — no `pip` packages required)
- Optional: `umu-launcher` (`umu-run`), `legendary`, `RetroArch`, `OpenRGB` (SDK Server enabled)

## Run

    godot --path .

## Controls
- **`LB` / `RB`** or **`Left` / `Right`** (`Q` / `E`): Switch blades
- **`Up` / `Down`**: Navigate menus and game lists
- **`A` / `Enter`**: Open / Launch game
- **`B` / `Esc`**: Back
- **`X`**: Toggle Favorite / ScopeBuddy (`scb`)
- **`Y`**: Search all blades

## Support
If you enjoy Blades Launcher, you can buy me a coffee via PayPal:

[![Buy Me a Coffee via PayPal](https://img.shields.io/badge/Buy%20Me%20a%20Coffee%20(PayPal)-00457C?style=for-the-badge&logo=paypal&logoColor=white)](https://www.paypal.com/paypalme/WalterThayer72)
