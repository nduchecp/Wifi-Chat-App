# copy&paste: Requirements

Status: draft, updated after the ideation sessions. Items under "Open decisions" are still undecided.

App name: **copy&paste**. Tagline: "Basic chatting with no internet bills".

## 1. Purpose

A chat app for people in the same room, connected over WiFi with no internet needed. It is for chatting and sending files, links, and text between devices you own, like a messaging app. The WiFi link is the point of the app, not a fallback for when the internet is down.

**No internet is required, ever.** The app works fully offline: no cloud, no accounts, no servers, no downloads at run time. Everything it needs (fonts, icons, notifications) is built into the app or the device.

## 2. Platforms and scale

- Built with **Flutter**.
- Targets: **Android** and **Windows PC**.
- Typical group: 2 to about 5 devices, for example one Android phone and one PC, or four Android phones and one PC.

## 3. Core concepts

**Room.** One room per WiFi network. The first device to create the room gets the PIN and acts as the owner. Every other device joins that room with the PIN.

**PIN.** A shared secret of 4 to 6 digits. Only one PIN exists per WiFi network. Only the creating device sees itself as owner.

**Room lifetime.** When the device that created the room leaves, the room ends. There is no host takeover. The next device to open the app can create a new room with a new PIN.

## 4. Functional requirements

### 4.1 Getting into a room
- On first launch, the user sets a display name.
- If no room exists on the network, the app offers **Create room** and shows the PIN.
- If a room already exists, the app offers only **Join room** and asks for the PIN. There is no create option, which keeps to one PIN per WiFi.
- If two devices try to create a room at the same moment, the first one wins and the second is told to join instead.
- Devices find the room automatically, so nobody has to type an IP address. Discovery uses UDP broadcast.
- Wrong PINs are rejected. Repeated wrong attempts lock that device out for a short time. The PIN is proven with a challenge and response, so it is never sent as plain text.

### 4.2 Users
- A **Users tab** lists every device currently in the room, with name, device type (phone or PC), and an online indicator.
- The list updates live as devices join and leave.
- Tapping a user opens a private chat with that device.

### 4.3 Chats
- **Everyone room:** one shared chat, pinned at the top, where messages reach every device.
- **Individual chats:** private one-to-one chats opened from the Users tab.
- Private messages go only to the chosen device. They are relayed through the room owner's device.

### 4.4 Messages
- Text messages.
- Links, shown as tappable.
- Files, shown as messages with a name, size, and a tap to open.
- Messages that cannot be delivered yet are marked as pending and sent when the device is reachable again.
- **Delivery ticks** show whether a message is pending, sent, or delivered.
- **Replies:** a message can be replied to, and the reply shows the message it answers.
- **Deleting:** a message can be deleted. Deleting removes it on the deleter's device and for everyone in the chat, and a "message deleted" notice is shown in its place. If a device is offline at the time, the deletion is applied when it reconnects.
- **File transfers** show progress and can be cancelled. Any file over 1 MB is a big file and goes in the folder (see 4.6). The maximum file size is **5 MB**. Larger files are refused with a clear message.
- **Received files:** each user chooses in Settings whether received files save automatically or only when tapped.

### 4.5 Notifications
- Local notifications when a message arrives while the app is not in front. Real push notifications are not used, because they need internet and Google's servers.
- On Android, a foreground service keeps the connection alive in the background.
- No option to mute the Everyone room (decided against).

### 4.6 History and storage
- Each device keeps its own history of past rooms after a room ends.
- Storage split:
  - **Local database** (Android and Windows): all message text and small files, **1 MB or less**.
  - **Folder on the device:** big files, **over 1 MB**. The database keeps a record of each file's name, size, and location.
- Past rooms are shown in the app as Room, then Everyone or a person's name, like folders, with the database behind it.

## 5. Screens

1. **Start screen:** name, Create room, Join room (with PIN).
2. **Main screen:** bottom tabs, *Chats* (Everyone plus any private chats), *Users*, and *Settings*.
3. **Chat screen:** used for both the Everyone room and private chats. Message bubbles, links, file messages, attach button, send button.
4. **Past rooms:** history of ended rooms on this device, opening into their chats and files.
5. **Settings:** display name, color theme, and whether received files save automatically.

The bottom tabs are only **Chats, Users, and Settings**. There is no Calls tab and no calls feature.

Two supporting screens:

- **Splash screen:** logo mark, app name, and tagline. While it shows, the app loads settings, checks WiFi, and looks for an existing room, then goes to the Start screen or the No WiFi screen.
- **No WiFi screen:** shown when the device is not on WiFi, with a button to open the WiFi settings. It continues by itself when WiFi becomes available, and does not block a phone that is running its own hotspot.

On Windows, a wide window can show the chat list and the open conversation side by side.

## 6. Design

- **Icons:** `phosphor_flutter`. Thin or regular weight for inactive items, fill or bold for the selected one.
- **Fonts:** **Plus Jakarta Sans** for titles, tab labels, user names, and the PIN. **Nunito** for message text, links, file names, and timestamps.
- Fonts must be **bundled in the app**, because the app cannot download them without internet.
- **Visual style:** inspired by the screenshots the user supplied: white background, soft grey search bars and received bubbles, a single royal blue accent for own messages, unread badges and selected states, green dots for online users, rounded shapes, and a bottom tab bar with icons and labels.
- **Theme:** users choose the color theme themselves in Settings. The inspiration screenshots are a light theme with a blue accent.
- Layout ideas taken from the inspiration: a chat list with last message, time, and unread badge; an "Active now" users list; a chat screen with grey received bubbles and a small avatar, blue sent bubbles, side timestamps, and a rounded input bar with a plus button for attachments; multi-select with check circles.

## 7. Technical notes

### Dependencies (verify versions and Windows support on pub.dev)

| Need | Package |
|---|---|
| Room server and connections | `dart:io` (`HttpServer`, `WebSocket`), built in |
| Finding the room | `dart:io` UDP broadcast, built in |
| Local database | `drift`, `sqlite3_flutter_libs` (dev: `drift_dev`, `build_runner`) |
| Folders for big files | `path_provider`, `path` |
| Picking files and photos | `file_picker`, `image_picker` |
| Opening links and files | `url_launcher`, `open_filex` |
| Tappable links | `flutter_linkify` |
| PIN check | `crypto` |
| State management | `flutter_riverpod` |
| IDs and dates | `uuid`, `intl` |
| Android permissions and WiFi info | `permission_handler`, `network_info_plus` |
| Background connection on Android | `flutter_foreground_task` |
| Device names | `device_info_plus` |
| Notifications | `flutter_local_notifications` |
| Sharing files to other apps | `share_plus` |
| Icons | `phosphor_flutter` |
| App icon | `flutter_launcher_icons` (dev) |
| Splash screen (Android) | `flutter_native_splash` (dev) |
| Detecting WiFi | `connectivity_plus` |
| Opening WiFi settings | `app_settings` |

### Platform points
- **Android:** needs the INTERNET permission (Android requires it for any network socket, even a local one; the app does not need an actual internet connection), plus WiFi state, network state, and nearby-devices permissions. A foreground service is needed to keep the connection alive when the screen is off.
- **Windows:** Windows Firewall must allow the app's port. The PC can show several network adapters, so the app should pick the WiFi or hotspot address carefully, for example the hotspot address is usually `192.168.137.1`.
- **Security:** the PIN protects against casual joiners, but a short PIN can be guessed by a determined attacker, and messages travel unencrypted. Encrypting messages with a key derived from the PIN is a possible later upgrade.

## 8. Open decisions

1. **Stories and voice messages** (seen in the inspiration screenshots): not planned unless you want them.

## 9. To test during the build

- **Windows notifications:** confirm that `flutter_local_notifications` works well on Windows, or use a desktop package there.
