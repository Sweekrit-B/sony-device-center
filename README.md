<img src="docs/app-icon.png" width="88" align="right" alt="">

# Sony Device Center (Linux fork)

**Control Sony headphones and earbuds from a Linux desktop: noise control,
equalizer, DSEE, battery and device settings, without the phone app.**

This is a fork of [marconvcm/sony-device-center](https://github.com/marconvcm/sony-device-center).
It supports and documents **Linux only**. The upstream code still contains
macOS and Windows connectors and packaging, but this fork has not built or
tested them. Use the upstream repository for those platforms.

What this fork changes:

- **One page.** Every control sits on a single scrolling page, with no tabs or
  sidebar. Settings open from a gear icon.
- **One capability check.** The GUI and `sonyctl` both refuse features the
  device profile does not list, so nothing is sent to hardware the app does not
  know.
- **Stricter `sonyctl`.** Arguments that do not parse are errors, not defaults.
- **Less code.** The legacy ImGui client, unused adapters, the language picker
  and the code that probed unknown devices are gone.

None of these changes have been tested on physical headphones yet. See
[How this was built](#how-this-was-built).

---

## Screenshots

The device picker and status line are at the top, followed by noise control,
the equalizer and the other features.

| Noise Cancelling | Ambient | Settings |
| :---: | :---: | :---: |
| ![Noise Cancelling](docs/screenshots/app-anc.png) | ![Ambient](docs/screenshots/app-ambient.png) | ![Settings](docs/screenshots/app-settings.png) |

<sub>Captured against `sonyd --simulated`, the daemon's built-in device
simulator, not against real headphones.</sub>

---

## Quick start

There are no release packages for this fork yet. Upstream's packages do not
include the changes above, so build from source.

### 1. Install the build dependencies

You need a C++20 compiler (`gcc` 11+ or `clang` 14+), CMake 3.16+, Qt 6, and
the BlueZ and D-Bus development headers.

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

### 2. Get the code

```bash
git clone https://github.com/Sweekrit-B/sony-device-center.git
```

```bash
cd sony-device-center
```

Run every command below from this folder.

### 3. Build and test

```bash
cmake -B build -S . -DCMAKE_BUILD_TYPE=Release -DSONY_REQUIRE_QT=ON
```

```bash
cmake --build build --parallel
```

```bash
ctest --test-dir build --output-on-failure
```

`SONY_REQUIRE_QT=ON` makes the configure step fail if Qt is missing, instead of
quietly skipping the GUI. The first configure downloads Catch2 3.8.1 for the
tests if it is not installed. All 110 tests run without Bluetooth hardware.

If you change compilers or options, use a new build folder rather than reusing
an old one.

### 4. Try it without headphones

Start the daemon with a simulated WH-1000XM5:

```bash
./build/apps/sonyd/sonyd --simulated
```

Then, in a second terminal in the same folder, open the app:

```bash
./build/apps/device-center/sony-device-center
```

Every control works against the simulator. Stop the daemon with `Ctrl+C` when
you are done.

### 5. Use your headphones

1. Pair the headphones in your system's Bluetooth settings.
2. Make sure no simulated `sonyd` is still running.
3. Open the app: `./build/apps/device-center/sony-device-center`.
4. Pick the headphones from the drop-down at the top.

### 6. Install (optional)

Install into your home folder, with no `sudo`:

```bash
cmake --install build --prefix ~/.local
```

This puts `sony-device-center`, `sonyd` and `sonyctl` in `~/.local/bin`, and
adds a menu entry and icon, so the app shows up in your launcher and can be
pinned. Log out and back in if the launcher does not find it at once. Run the
install again after each rebuild, so the pinned app is not left on an old
version.

---

## Features

- **Noise control**: Noise Cancelling, Ambient Sound (levels 1–20) and Off. The
  app remembers your ambient level when you switch modes.
- **Focus on Voice** in Ambient mode, on models that support it.
- **Equalizer**: presets, or custom 5-band EQ plus Clear Bass. WH-1000XM6 uses
  10 bands (raw levels 0–12) and has no separate Clear Bass.
- **Adaptive equalizer**: nudges the bands to suit what this computer is
  playing. See [Adaptive equalizer](#adaptive-equalizer).
- **DSEE**, **Speak-to-Chat**, **Adaptive Volume** and **Auto Power-Off**.
- **Battery and charging state**, including left, right and case levels for
  true-wireless earbuds.
- **Protocol V1 and V2**, chosen from the device profile on every connection.
- **Daemon or direct mode**: the app uses a running `sonyd` over a local socket,
  or opens its own Bluetooth session when no daemon is running.

A section appears only when the device profile lists that feature.

---

## Supported devices

A device is **Verified** only after someone reports it working on real hardware.
Everything else is inferred from protocol similarity. All reports below are
from upstream, and the linked issues are in the upstream repository.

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
equivalents) is then refused with "not supported by this device".

If your device is missing or listed as untested, please report the model,
firmware and what worked. `sonyctl -v info` output is the most useful thing to
include.

---

## Usage

### Desktop app

The status line under the device picker shows the battery level, the protocol,
and whether the app is using the daemon (`IPC`) or its own Bluetooth session
(`Direct`). To switch headphones, pick another paired device from the same
drop-down.

Discovery lists only Sony devices: a paired device appears when its Bluetooth
address starts with a Sony prefix (OUI), or its name contains "Sony" or a model
prefix such as `WH-`. If your device does not appear, start
`sonyd --device <address>` to connect to that address without discovery.

### Command line (`sonyctl`)

The examples assume `sonyctl` is installed. From the build folder, use
`./build/apps/sonyctl/sonyctl` instead.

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
features the device does not support. For example, `sonyctl apo foo` and
`sonyctl eq custom 3` both fail with an error.

`sonyctl` talks to `sonyd`. To use it without the daemon, stop `sonyd` first,
because only one process can own the Bluetooth link:

```bash
sonyctl --direct battery
```

### Adaptive equalizer

`sonyctl autoeq` listens to the sound this computer sends to its default
PipeWire output (not the microphone; nothing is recorded or stored). It
compares the balance of bass, mids and treble with that of typical music, and
moves each band of your current curve one step at a time, at most once every
5 seconds and at most 1, 2 or 3 steps in total (default 2).

```bash
sonyctl autoeq          # strength 2; Ctrl+C stops it and restores your equalizer
```

```bash
sonyctl autoeq 3        # allow up to 3 steps per band
```

In the app, turn on **Adapt to what's playing** in the Equalizer section. This
runs `sonyctl autoeq` as the systemd user service `sony-autoeq.service`, so it
keeps working with the window closed and starts again at login. Turning the
switch off restores the equalizer you had.

- It needs `sonyd` and PipeWire's `pw-record`. The switch appears only when the
  app is connected through `sonyd`.
- Changing the equalizer yourself, in the app, `sonyctl` or the phone app,
  turns it off and keeps your change.
- It only hears audio played on this computer, and only when the headphones are
  the default output.
- It writes to the device's custom equalizer slot, so the preset name shows as
  Manual (or Custom) while it runs.
- The typical-music balance is a heuristic in
  `libs/sony-core/src/AutoEq.cpp` (`referenceLevel`); tune it there if the
  result sounds too bright or too dull.

### Daemon (`sonyd`)

`sonyd` owns the Bluetooth link and serves the app and `sonyctl` over a Unix
socket, so they never compete for the connection. The app and the daemon share
a versioned message format, so update them together.

To run it at login as a systemd user service after installing to `~/.local`
(step 6), write the unit with the installed path:

```bash
mkdir -p ~/.config/systemd/user
```

```bash
sed "s#/usr/bin/sonyd#$HOME/.local/bin/sonyd#" packaging/linux/sonyd.service > ~/.config/systemd/user/sonyd.service
```

```bash
systemctl --user daemon-reload
```

```bash
systemctl --user enable --now sonyd.service
```

---

## Architecture

| Path | Purpose |
| --- | --- |
| `libs/sony-transport/` | Transport interface, discovery and Sony device filter; native BlueZ connector in `src/native/linux/` |
| `libs/sony-protocol/` | Frames, protocol sessions, V1/V2 commands, device profiles |
| `libs/sony-core/` | Device service, reconnect policy, JSON and text IPC, Unix socket server |
| `apps/sonyd/`, `apps/sonyctl/` | Daemon and CLI; `sonyctl autoeq` lives in `apps/sonyctl/AutoEqCommand.cpp` |
| `apps/device-center/` | Qt 6 app; `qml/Main.qml` is the single page, the other `qml/` files are shared controls |
| `tests/` | Catch2 protocol, transport and core tests; Qt worker and app smoke tests |
| `docs/` | Project website and screenshots |
| `tools/` | Scripts that refresh the Sony OUI table and the device artwork |

`SonyDevice` checks device capabilities in every setter. The app's JSON requests
and `sonyctl`'s text commands both end up there, so the two follow the same
rules.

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

`ctest` runs 110 cases with no Bluetooth hardware: framing, escaping,
checksums, fragmentation, V1/V2 command bytes, the V1/V2 safety boundary,
capability gating for unknown devices, IPC round trips over a real Unix socket,
the Qt worker, and a smoke test that starts the daemon, the CLI and the app.

The [Linux test container](tests/container/README.md) runs the same build and
tests in Docker or Podman, without installing the dependencies on your machine.
It also supports ASan/UBSan builds.

---

## How this was built

The upstream project was written with heavy AI assistance. The changes in this
fork (the audit, the shared capability check, stricter `sonyctl` parsing, the
removal of dead and legacy code, the one-page layout, the website and the
adaptive equalizer) were also made with an AI coding assistant.

Every change in this fork was built and tested on Linux, and the layout was
checked against the simulated daemon. The changes have **not** been run against
physical headphones. Read the support table literally: breadth has outrun
hardware verification before. Judge the project by its tests and its issue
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
