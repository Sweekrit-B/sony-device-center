<img src="docs/app-icon.png" width="88" align="right" alt="">

# Sony Device Center (Linux fork)

**A Linux desktop app, CLI and C++20 SDK for Sony headphones and earbuds: noise
control, equalizer, DSEE, battery and device settings, without a phone.**

This is a fork of [marconvcm/sony-device-center](https://github.com/marconvcm/sony-device-center).
It documents and supports **Linux only**. The upstream code still contains
macOS and Windows connectors and packaging, but this fork has not built or
tested them, so it makes no claims about them. See the upstream repository for
those platforms.

---

## Overview

Sony keeps headphone settings inside its mobile apps (*Headphones Connect* /
*Sound Connect*). Sony Device Center talks to the headphones directly over
Bluetooth RFCOMM, using Sony's reverse-engineered protocol. It provides:

- **`sony-device-center`**: a Qt 6 / QML desktop app.
- **`sonyctl`**: a scriptable command-line tool.
- **`sonyd`**: a background daemon that owns the Bluetooth link and serves a
  local Unix socket.
- **`sony-protocol`, `sony-transport`, `sony-core`**: the C++20 libraries the
  three programs are built on.

---

## Screenshots

All controls are on one page: the device picker and status at the top, then
noise control, equalizer and other features. Settings open from the gear icon.

| Noise Cancelling | Ambient | Settings |
| :---: | :---: | :---: |
| ![Noise Cancelling](docs/screenshots/app-anc.png) | ![Ambient](docs/screenshots/app-ambient.png) | ![Settings](docs/screenshots/app-settings.png) |

<sub>Captured on Linux against `sonyd --simulated`, the daemon's built-in device
simulator, not against real headphones.</sub>

---

## Features

- **Noise control**: Noise Cancelling, Ambient Sound (levels 1–20) and Off.
- **Focus on Voice** in Ambient mode, on models that support it.
- **Equalizer**: presets, or custom 5-band EQ plus Clear Bass. WH-1000XM6 uses
  10 bands (raw levels 0–12) and has no separate Clear Bass.
- **DSEE**, **Speak-to-Chat**, **Adaptive Volume** and **Auto Power-Off**, shown
  only when the device profile lists them.
- **Battery and charging state**, including left, right and case levels for
  true-wireless earbuds.
- **Protocol V1 and V2**, chosen from the device profile on every connection.
- **Daemon or direct mode**: the GUI uses a running `sonyd` over IPC, or opens
  its own Bluetooth session when no daemon is running.

---

## Supported devices

A device is **Verified** only after someone reports it working on real hardware.
Everything else is inferred from protocol similarity. Linked issues are in the
upstream repository.

| Device | Protocol | Status | Notes |
| :--- | :---: | :--- | :--- |
| **WH-1000XM5** | V2 | ✅ Verified | Upstream maintainer's device |
| **WH-1000XM3** | V1 | ✅ Verified | Upstream maintainer's device |
| **WH-1000XM4** | V1 | ✅ Verified | Community report, firmware 3.0.1: battery, noise control, EQ + Clear Bass, firmware, codec, Speak-to-Chat on/off |
| **WF-1000XM6** | V2 | ✅ Verified | Community report |
| **WH-1000XM6** | V2 | ⚠️ Partial | 10-band EQ verified on firmware 3.1.5 ([#44](https://github.com/marconvcm/sony-device-center/pull/44)); battery readings intermittent ([#11](https://github.com/marconvcm/sony-device-center/issues/11)) |
| **MDR-1000X** | V1 | ❌ Known broken | Shows as disconnected ([#12](https://github.com/marconvcm/sony-device-center/issues/12)) |
| WF-1000XM5, WF-1000XM4 | V2 | 🟡 Untested | TWS battery reporting unverified |
| WH-CH720N, ULT WEAR, LinkBuds S, WF-C700N | V2 | 🟡 Untested | |
| WH-XB910N, WH-CH520 | V2 | 🟡 Untested | No dedicated profile ([#58](https://github.com/marconvcm/sony-device-center/issues/58), [#65](https://github.com/marconvcm/sony-device-center/issues/65)) |
| WH-XB900N, MDR-XB950BT, WI-1000X, WH-1000XM2 | V1 | 🟡 Untested | The V1 path is far less exercised than V2 |

An unrecognised device name falls back to Protocol V1 with **no** capabilities.
Every write command (`anc`, `ambient`, `eq`, `dsee`, `apo`, and the GUI
equivalents) is then refused with "not supported by this device", so nothing is
sent to hardware the app does not know.

If your device is missing or listed as untested, please report the model,
firmware and what worked. `sonyctl -v info` output is the most useful thing to
include.

---

## Building on Linux

### Dependencies

- C++20 compiler (`gcc` 11+ or `clang` 14+), CMake 3.16+, Make or Ninja
- Qt 6 (`Core`, `Gui`, `Qml`, `Quick`, `QuickControls2`)
- BlueZ and D-Bus development headers

```bash
# Ubuntu / Debian
sudo apt update && sudo apt install -y \
    build-essential cmake git \
    libbluetooth-dev libdbus-1-dev \
    qt6-base-dev qt6-declarative-dev qml6-module-qtquick-controls
```

```bash
# Fedora
sudo dnf install -y \
    gcc-c++ cmake git \
    bluez-libs-devel dbus-devel \
    qt6-qtbase-devel qt6-qtdeclarative-devel
```

There are no git submodules. The first configure downloads Catch2 3.8.1 for the
tests if it is not installed.

### Build and test

```bash
cmake -B build -S . -DCMAKE_BUILD_TYPE=Release -DSONY_REQUIRE_QT=ON
```

```bash
cmake --build build --parallel
```

```bash
ctest --test-dir build --output-on-failure
```

`SONY_REQUIRE_QT=ON` makes the configure fail if Qt is missing, instead of
quietly skipping the GUI.

### Tests in Docker or Podman

The [Linux test container](tests/container/README.md) builds every target and
runs the tests, including the Qt app smoke test, without installing build
dependencies on your machine. It also supports ASan/UBSan builds.

---

## Usage

### Desktop app

```bash
./build/apps/device-center/sony-device-center
```

If `sonyd` is running, the app talks to it over the local socket. Otherwise it
opens its own Bluetooth session. The status line under the device picker shows
which one is in use (`IPC` or `Direct`), the battery level and the protocol of
the connected device. Pick another paired device from the same drop-down to
switch to it. Sections appear only for features the device profile lists. Update the app and the daemon together: they share a versioned IPC
format.

Discovery lists only Sony devices: a paired device appears when its Bluetooth
address starts with a Sony prefix (OUI), or its name contains "Sony" or a model
prefix such as `WH-`. If your device does not appear, start
`sonyd --device <address>` to connect to that address without discovery.

### Command line (`sonyctl`)

```bash
sonyctl status                  # Connection status and model
sonyctl info                    # Model, firmware, codec and capabilities
sonyctl battery                 # Battery level and charging state
sonyctl devices                 # Discovered Sony devices

sonyctl anc on                  # Noise Cancelling on
sonyctl anc off                 # Noise control off
sonyctl ambient 10              # Ambient Sound, level 1-20
sonyctl ambient off             # Ambient Sound off

sonyctl eq get                  # Current preset and bands
sonyctl eq bass-boost           # Preset (bright, excited, vocal, bass-boost, ...)
sonyctl eq custom 5 0 1 2 1 0   # Clear Bass then 5 bands, each -10..10
sonyctl dsee on                 # DSEE on (on, off or auto)
sonyctl apo 3                   # Auto Power-Off preset index 0-5
```

On WH-1000XM6, `eq custom` takes exactly 10 raw values, 0–12 each, with no Clear
Bass value.

`sonyctl` rejects arguments it cannot parse or that are out of range, and
features the device does not support. It does not guess a default. For
example, `sonyctl apo foo` and `sonyctl eq custom 3` both fail with an error.

To use the headphones without the daemon, stop `sonyd` first. Only one process
can own the Bluetooth link:

```bash
sonyctl --direct battery
```

### Daemon (`sonyd`)

```bash
./build/apps/sonyd/sonyd
```

Run it as a systemd user service:

```bash
cp packaging/linux/sonyd.service ~/.config/systemd/user/
```

```bash
systemctl --user daemon-reload
```

```bash
systemctl --user enable --now sonyd.service
```

`sonyd --simulated` runs the daemon against a simulated WH-1000XM5, with no
Bluetooth hardware.

---

## Architecture

| Path | Purpose |
| --- | --- |
| `libs/sony-transport/` | Transport interface, discovery and Sony device filter; native BlueZ connector in `src/native/linux/` |
| `libs/sony-protocol/` | Frames, protocol sessions, V1/V2 commands, device profiles |
| `libs/sony-core/` | Device service, reconnect policy, JSON and text IPC, Unix socket server |
| `apps/sonyd/`, `apps/sonyctl/` | Daemon and CLI |
| `apps/device-center/` | Qt 6 app; `qml/Main.qml` is the single page, the other `qml/` files are shared controls |
| `tests/` | Catch2 protocol, transport and core tests; Qt worker and app smoke tests |
| `tools/` | Scripts that refresh the Sony OUI table and the device artwork |

`SonyDevice` checks device capabilities in every setter. The GUI's JSON requests
and `sonyctl`'s text commands both end up there, so the two front ends follow
the same rules.

### Framing

Packets over RFCOMM use Sony's MDR frame format:

```
[START 0x3E] ESCAPE( [TYPE 1B] [SEQ 1B] [LENGTH 4B big-endian] [PAYLOAD ...] [CHECKSUM 1B] ) [END 0x3C]
```

- **Escaping:** `0x3C`, `0x3D` and `0x3E` are sent as `0x3D` followed by the byte
  minus `0x10`.
- **Acknowledgement:** a 1-bit sequence number alternates between 0 and 1; each
  ACK names the sequence number expected next.
- **Service UUIDs:**
  - Protocol V1: `96CC203E-5068-46AD-B32D-E316F5E069BA`
  - Protocol V2: `956C7B26-D49A-4BA8-B03F-B17D393CB6E2`

Opcode `0x22` is a battery inquiry on V2 but **POWER OFF on V1**. The service
picks the protocol from the device profile before sending anything, and
regression tests check that a V1 device never receives `0x22`.

### Tests

On Linux, `ctest` runs 107 cases with no Bluetooth hardware: framing, escaping,
checksums, fragmentation, V1/V2 command bytes, the V1/V2 safety boundary,
capability gating for unknown devices, IPC round trips over a real Unix socket,
the Qt worker, and a smoke test that starts the daemon, the CLI and the GUI.

---

## How this was built

The upstream project was written with heavy AI assistance. The changes in this
fork (an audit, the shared capability check, stricter `sonyctl` parsing, and
removal of dead and legacy code) were also made with an AI coding assistant.

That does not mean the behaviour is unchecked: the automated tests above run
without hardware, and every change in this fork was built and tested on Linux.
It does mean you should read the support table literally. Breadth has outrun
hardware verification before, and the changes in this fork have **not** been
run against physical headphones. Judge the project by its tests and its issue
list, not by who or what wrote it. Hardware reports are the most valuable
contribution.

---

## Prior art

- **[SonyHeadphonesClient](https://github.com/Plutoberth/SonyHeadphonesClient)**
  by Plutoberth, Mr-M33533K5 and contributors: the original client that decoded
  Sony's first-generation protocol.
- **[Gadgetbridge](https://codeberg.org/Freeyourgadget/Gadgetbridge)**: protocol
  details for newer Sony devices.
- **[SonyBridge](https://github.com/AmitRajput-Dev/SonyBridge)** by Amit Rajput:
  early work on the second-generation (V2) command layouts.
- **[marconvcm/sony-device-center](https://github.com/marconvcm/sony-device-center)**:
  the upstream project this fork is based on.

---

## Disclaimer

Sony Device Center is an independent open-source project, free for anyone to
use, study and modify. It is **not affiliated with, endorsed by, or connected to
Sony Corporation**. Sony and all product names are trademarks of their
respective owners. It talks to the headphones over a reverse-engineered protocol
for interoperability.

---

## License

Distributed under the [MIT License](LICENSE).
