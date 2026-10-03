# Wifi-Chat-App (copy&paste)

Basic local chatting and communication with no internet bills. Built with Flutter, supporting zero-setup peer-to-peer room creation, hotspot hosting, direct Wi-Fi discovery, file sharing, and group messaging.

## Features

- **No Internet Required:** Works entirely over local Wi-Fi or phone hotspot.
- **Role Modes:** Host as **Copier** or join as **Paster** with an easy 4-6 digit room PIN.
- **WhatsApp Group-Style Chat:** Sender identification (`~ Name`), role badges (`[HOST]` / `[PASTER]`), and delivery checkmarks (`✓✓`).
- **Canonical Design System:** Crisp Light Mode (`#FFFFFF`) and dark graphite Dark Mode (`#0F1115`) with signature blue tokens (`#4F6EF0` / `#5B78F5`).
- **Cross-Platform:** Targets Android (split per-ABI builds available) and Windows.

## Getting Started

1. Ensure Flutter 3.x+ is installed.
2. Clone this repository:
   ```bash
   git clone https://github.com/nduchecp/Wifi-Chat-App.git
   ```
3. Install dependencies:
   ```bash
   flutter pub get
   ```
4. Run locally:
   ```bash
   flutter run
   ```
5. Build Android split APKs:
   ```bash
   flutter build apk --split-per-abi
   ```
