# copy&paste: UI Design Spec (build brief)

Use this file as the brief for building the **UI only**. No networking, no database yet. The UI is driven by real state: Riverpod providers backed by in-memory repositories that start empty. **Do not add fake or sample data.** The in-memory repositories sit behind interfaces, so the real service and database can be swapped in later. Colors are estimated by eye from the inspiration screenshots, so adjust them if they look off.

## 1. Rules for the build

- App name: **copy&paste**. Tagline: **"Basic chatting with no internet bills"**. The display name is `copy&paste` (Android app label, Windows window title, Start screen). The Dart package name must be plain: `copy_and_paste`. In Android XML files (such as `strings.xml`) write the ampersand as `&amp;`.
- Flutter, targets **Android and Windows**. Must work with **no internet**: bundle fonts as assets, never use runtime font downloading, no network images.
- State management: `flutter_riverpod`. Icons: `phosphor_flutter`.
- Fonts: **Plus Jakarta Sans** (titles, tab labels, names, PIN) and **Nunito** (message text, links, file names, timestamps). Bundle the `.ttf` files in `assets/fonts/` and declare them in `pubspec.yaml`.
- Theme is chosen by the user: **System / Light / Dark**, set in Settings. Build both palettes below.
- Every screen is responsive. On Windows with a wide window (about 900 px and up), show the chat list and the open conversation side by side.
- Avatars are **initials on a colored circle** (no photos). In the Users list, also show a small device icon (phone or PC).
- Keep widgets small and reusable. Providers hold real state that starts empty. No fake or sample data anywhere.

## 2. Design tokens

| Token | Light | Dark |
|---|---|---|
| background | `#FFFFFF` | `#0F1115` |
| surface (search bar, input bar) | `#F3F4F6` | `#1A1D24` |
| received bubble | `#F0F1F4` | `#232730` |
| sent bubble | `#4F6EF0` | `#5B78F5` |
| sent bubble text | `#FFFFFF` | `#FFFFFF` |
| text primary | `#111318` | `#F2F3F5` |
| text secondary | `#8A8F9A` | `#9AA0AB` |
| divider | `#ECEDF0` | `#262A33` |
| accent (selected tab, links, badges) | `#4F6EF0` | `#5B78F5` |
| online dot | `#4CD964` | `#4CD964` |
| danger (delete, errors) | `#E5484D` | `#F0666B` |

Shapes and sizes:

- Avatar 48 px circle. Online dot 12 px with a 2 px border in the background color, at the bottom right.
- Search bar: height 44, radius 14, search icon on the left.
- Message bubble: radius 18, with a smaller 4 px radius on the corner nearest the sender. Max width 75% of the screen.
- Unread badge: accent color, white text, radius 6, minimum width 24, height 22.
- Input bar: rounded pill, surface color, plus button (attach) on the left, send button on the right.
- List rows: 72 px tall, divider under each row starting after the avatar.

Text styles:

| Style | Font | Size / weight |
|---|---|---|
| Screen title | Plus Jakarta Sans | 18 / 700 |
| Row name | Plus Jakarta Sans | 15 / 600 |
| Tab label | Plus Jakarta Sans | 11 / 600 |
| Message text | Nunito | 15 / 400 |
| Row preview, file names | Nunito | 14 / 400 |
| Timestamp, meta | Nunito | 12 / 400 |

Icons (Phosphor): chat, users, gear for the tabs; paperclip or plus for attach; paper-plane for send; check and checks for ticks; clock for pending; file for files; link for links; device-mobile and desktop for device type. Use the **regular** weight for inactive items and **fill** for the selected tab.

## 3. Screens

### 3.0 Splash screen
- Centered on the background color: a **logo mark** (two overlapping rounded speech bubbles, one in the received-bubble grey and one in the accent blue), then the app name **copy&paste** in Plus Jakarta Sans, then the tagline "Basic chatting with no internet bills" in Nunito, secondary text color.
- Draw the logo mark as a small Flutter widget (`logo_mark.dart`), so no image package is needed.
- While it shows, it does three checks: load saved settings (theme, display name); check whether the device is connected to WiFi; look for an existing room through the `RoomService` interface (until networking exists, this simply reports "no room found").
- Where it goes next:
  - no saved name: Start screen, beginning with the name field
  - WiFi is on: Start screen, with Create or Join enabled depending on what it found
  - WiFi is off: the No WiFi screen
- Timing: it stays only as long as the checks take, with a minimum of about 1 second so it does not flash. Do not hold it artificially.
- **Native splash:** use `flutter_native_splash` to set the Android system splash to the same background color and logo, so the two splash screens blend. Android 12 and later show a centered icon on a solid color that the app cannot fully customize. Check the package's platform list for Windows support. If Windows is not covered, only the Flutter splash shows on the PC.

### 3.1 Start screen
- App name **copy&paste** and the tagline "Basic chatting with no internet bills" at the top.
- Field: **Your name**.
- Two large buttons: **Create room** and **Join room**.
- Create room leads to a small screen that shows the **PIN** (4 to 6 digits, large, Plus Jakarta Sans), a Copy button, and "Waiting for devices" with a live count. A **Continue** button opens the main screen.
- Join room: a PIN input (numeric, 4 to 6 digits) and a **Join** button. Show an inline error state ("Wrong PIN") in danger color.
- A room state provider decides which button is enabled: no room found means only Create, room found means only Join. Only one of the two buttons is ever enabled.

### 3.1a No WiFi screen
- Centered Phosphor `wifiSlash` icon, title "You're not connected to WiFi", and the text "copy&paste needs a WiFi network or a hotspot. Connect, then come back."
- Button: **Open WiFi settings**.
- The screen listens for connectivity and continues to the Start screen by itself as soon as WiFi is available.
- Edge case to test: a phone that is itself running a hotspot has no WiFi connection of its own, but it can still host a room. Do not block it. If connectivity detection reports "no WiFi" while the device is hosting a hotspot, allow it through.
- Dependencies for this: `connectivity_plus` (detect WiFi) and `app_settings` (open the WiFi settings). Verify both on pub.dev, including Windows support.

### 3.2 Main shell
- Bottom tab bar with three tabs: **Chats**, **Users**, **Settings**. Icon over label, accent color when selected.
- On wide Windows windows: the left pane (about 340 px) holds the tabs and lists, and the right pane shows the open chat, or an empty state ("Select a chat") when none is open.

### 3.3 Chats tab
- Header: title "Chats", small avatar of yourself on the left, room info (PIN and device count) on the right.
- Search bar.
- The **Everyone** room is pinned at the top, with a group icon, last message, time, and unread badge.
- Below it: private chats, each with avatar, name, last message preview, time, and blue unread badge. Show a check or clock icon before the preview for your own last message.
- Empty state when there are no private chats yet.

### 3.4 Users tab
- Header "Users" with a count, for example "Active (4)".
- Search bar.
- Section label "ACTIVE NOW" in small secondary text.
- Rows: avatar with green online dot, name, device icon (phone or PC). Offline devices appear greyed out at the bottom of the list.
- Tapping a row opens a private chat with that device.
- Empty state: "No other devices yet" with a hint to share the PIN.

### 3.5 Chat screen (used for Everyone and private chats)
- App bar: back arrow, name, subtitle (online status, or "4 devices" for Everyone), avatar on the right.
- Messages: received bubbles on the left with a small avatar (sender name above the bubble in the Everyone room only), sent bubbles on the right in the accent color. Timestamp at the side or under the bubble.
- Bubble variants:
  - **Text** message.
  - **Link:** underlined, accent colored, tappable.
  - **File (small, up to 1 MB):** file icon, name, size, and a tap to open.
  - **File (big, over 1 MB):** same, plus a **progress ring or bar** while sending or receiving, and a **cancel (X)** button. After it finishes, show "Open".
  - **Deleted:** greyed, italic "Message deleted".
  - **Reply:** a small quoted block above the message text showing the original sender and text.
- Ticks on your own messages: clock (pending), single check (sent), double check (delivered).
- Long press on a message opens a small menu: **Reply**, **Copy**, **Delete**. Delete asks for confirmation, and says it removes the message for everyone.
- Reply mode: a preview strip above the input bar with the quoted message and an X to cancel.
- Input bar: plus button (opens a sheet: Photo, File), text field, send button. The file size rule is **5 MB maximum**: if a picked file is larger, show an error message in danger color.
- Date separators ("Today", "Yesterday") between groups of messages.

### 3.6 Settings tab
- Profile block: initials avatar and display name (editable).
- **Theme:** System / Light / Dark selector (segmented control).
- **Received files:** toggle "Save received files automatically".
- **Past rooms:** opens the past rooms screen.
- **Room:** PIN and device count, and a **Leave room** button (or **End room** if this device created it, with a confirmation that says the room will end for everyone).

### 3.7 Past rooms
- List of ended rooms, named by date and time, each with the number of devices and messages.
- Tapping a room opens a list: Everyone, then each person's private chat.
- Tapping a chat opens the chat screen in read-only mode (no input bar).

## 4. Empty states instead of fake data

Every list and screen must look good when it is empty, because that is how it will look until real devices connect:

- **Chats tab:** the Everyone room is always there (empty, "No messages yet"), and the private chats area shows a short hint to open the Users tab.
- **Users tab:** "No other devices yet" with a hint to share the PIN.
- **Chat screen:** "No messages yet. Say hello."
- **Past rooms:** "No past rooms yet."

The chat screen can still be tried without networking, because sending a message works locally: it adds a real sent bubble with a pending clock icon, and links, replies, and deleting all work on your own messages. Received messages, other users, and file transfers only appear once the networking layer exists.

## 5. Suggested folder structure

```
lib/
  main.dart
  app/            theme.dart, colors.dart, router.dart
  data/           models.dart (User, Room, Chat, Message), in-memory repositories (start empty)
  providers/      connectivity_provider.dart, theme_provider.dart, chats_provider.dart, users_provider.dart
  widgets/        logo_mark.dart, avatar.dart, online_dot.dart, unread_badge.dart, search_field.dart,
                  message_bubble.dart, file_bubble.dart, input_bar.dart, tick_icon.dart
  screens/        start_screen.dart, create_room_screen.dart, join_room_screen.dart,
                  splash_screen.dart, no_wifi_screen.dart, main_shell.dart, chats_tab.dart, users_tab.dart, chat_screen.dart,
                  settings_tab.dart, past_rooms_screen.dart
assets/fonts/     PlusJakartaSans-*.ttf, Nunito-*.ttf
```

## 6. Build order

1. Project setup, fonts, colors, and light and dark `ThemeData` with a theme mode provider. Set up the native splash and the Flutter splash screen with the logo mark.
2. Shared widgets: avatar, online dot, unread badge, search field, ticks.
3. Message bubbles (text, link, file, big file with progress, deleted, reply) and the input bar.
4. Chat screen, where sending a message adds it locally.
5. Main shell with the three tabs, then Chats tab and Users tab.
6. Start screen with Create and Join flows, and the No WiFi screen.
7. Settings tab and Past rooms.
8. Responsive two-pane layout for wide Windows windows.
9. Polish: empty states, error states, long-press menu, reply mode, and confirmations.

## 7. Out of scope for this phase

Networking, the database, notifications, file picking, and real discovery. Leave clear interfaces (a `ChatRepository` and a `RoomService`) so the real versions can be plugged in later.
