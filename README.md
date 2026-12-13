<div align="center">

# MeshTalkie

### Talk beyond the internet.

**Offline peer-to-peer mesh chat for Android — no internet, no servers, no SIM required.**

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=flat-square&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?style=flat-square&logo=dart&logoColor=white)
![Android](https://img.shields.io/badge/Android-arm64-3DDC84?style=flat-square&logo=android&logoColor=white)
![Version](https://img.shields.io/badge/version-3.10.0-7C5CFF?style=flat-square)

</div>

---

## What is MeshTalkie?

MeshTalkie turns nearby phones into a **mesh network**. Messages hop from phone to phone over Bluetooth and Wi-Fi using Google's **Nearby Connections** API, so a group can keep chatting even with zero internet — in a classroom, on a trip, during a network outage, or anywhere coverage dies.

Every phone is both a sender and a relay: the more phones join, the wider the mesh reaches.

## Features

- **Public mesh** — anyone nearby with the app joins automatically
- **Private mesh** — host or join a room protected by a Mesh ID + password
- **Multi-hop relaying** — messages are forwarded through intermediate phones, extending range beyond a single Bluetooth link
- **Encrypted private traffic** — private mesh payloads are encrypted with a key derived from the room password
- **Node discovery** — see who is on the mesh and how the network is connected
- **Crystal-glass dark UI** — deep-space aurora background, frosted glass surfaces, violet-to-coral gradients
- **Liquid-glass sheen** — CRYSTAL-style dome specular highlights on glass bars, QUARTZ goo spring dock, and a slow shine sweep on the main button, all without real-time blur so it stays smooth
- **Customizable themes** — 6 colour presets (Aurora Violet, Ocean Blue, Emerald Mint, Sunset Coral, Rose Pink, Mono Silver) plus a custom colour slider; applies instantly and is remembered
- **Jelly + iOS-style spring animations** — squash-and-wobble press feedback, spring pop entrances, slide-in transitions, bouncing scroll
- **Optimized release build** — arm64-only, minified, resource-shrunk (~18 MB APK)

## How it works

```
   Phone A ──────► Phone B ──────► Phone C
   (sender)        (relay)         (receiver)
        Bluetooth / Wi-Fi · Nearby Connections P2P_CLUSTER
```

1. Each phone **advertises** and **discovers** at the same time (`Strategy.P2P_CLUSTER`).
2. When two phones meet, they form a link and exchange node tables, so every phone learns the shape of the mesh.
3. A message is sent to direct neighbours and **relayed onward** until it reaches everyone — duplicates are dropped by message ID.
4. In private mode, payloads are encrypted with a password-derived key, so only phones with the same Mesh ID + password can read them.

## Permissions

MeshTalkie needs these to find and connect to nearby phones:

| Permission | Why |
|---|---|
| Location (while using) | Android requires it for nearby Bluetooth/Wi-Fi scanning. The app does not track your location. |
| Nearby devices | Bluetooth scan, advertise and connect |
| Nearby Wi-Fi devices | Wi-Fi based peer discovery |

Also keep **Bluetooth**, **Wi-Fi** and **Location (GPS)** switched ON. Internet is **not** required.

## Getting started

### Run from source

```bash
git clone https://github.com/abin41/MeshTalkie.git
cd MeshTalkie
flutter pub get
flutter run
```

### Build a release APK

```bash
flutter build apk --release --target-platform android-arm64
```

### Try it

1. Install the app on two (or more) Android phones.
2. Allow the permissions above and turn on Bluetooth, Wi-Fi and Location.
3. Pick **Public**, enter a name, tap **Enter Public Mesh**, then **START** on both phones.
4. Keep the phones near each other — they connect automatically and you can chat.

For a private room, one phone chooses **Host** and the others choose **Join**, all with the same Mesh ID and password.

## Tech stack

- **Flutter / Dart** — single codebase UI
- **nearby_connections** — Bluetooth + Wi-Fi peer-to-peer transport
- **permission_handler** — runtime permission flow
- **crypto / encrypt** — payload encryption for private meshes
- **google_fonts** — Oxanium + Share Tech Mono typography

## Project structure

```
lib/
├── main.dart          # Crystal-glass UI: setup, chat, nodes, dock navigation
└── mesh_service.dart  # Mesh engine: discovery, relaying, encryption, permissions
android/               # Android project (label: MeshTalkie)
assets/                # App icon
test/                  # Widget smoke test
```

## Roadmap

- [ ] Voice notes over the mesh
- [ ] Image / file sharing between nodes
- [ ] Mesh map visualisation
- [ ] iOS support

---

<div align="center">

Made by **Abin Abraham**

</div>
