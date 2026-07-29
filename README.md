# Kagari

Kagari is a local-first, open-source macOS status monitor with a standalone
dashboard, a compact menu bar HUD, and an optional watchfire companion that reacts
to meaningful system changes.

![Kagari dashboard](Docs/dashboard.jpg)

## What works

- Native SwiftUI dashboard with Overview, Performance, Processes, and Sensors views.
- `MenuBarExtra` HUD using the same metrics, status rules, and visual language.
- Live CPU, GPU, memory, disk, network, battery, thermal-pressure, fan,
  temperature, and process monitoring when the current Mac exposes those counters.
- Six Kagari reactions: Healthy, Overheated, Fan Boost, Memory Pressure,
  Low Battery, and Recovery.
- Sustained hardware thermal-pressure detection with recovery timing and cooldown
  so short state changes do not produce repeated alerts.
- A private Watch Log with one-minute summaries, bounded status incidents, and
  1-hour or 24-hour trend views.
- Incident Replay sheets with 15 minutes of before-and-after context, a
  status-specific primary metric, and a private plain-text summary.
- Optional Smart Alerts for meaningful incident entries, with a 15-minute
  per-status cooldown and actions to open Watch Log or mute alerts for one hour.
- Pointer-following eyes and an interruptible crown flick on press.
- Reduce Motion and Reduce Transparency support through native accessibility
  environment values.
- No telemetry, accounts, or cloud storage. Watch Log stays on device and can be
  paused or cleared at any time.

The latest tagged release is `0.2.0`. The `main` branch also contains unreleased
Incident Replay work tracked in [CHANGELOG.md](CHANGELOG.md). Sensor coverage still
needs testing across more Mac models.

## Requirements

- macOS 14 or later
- Xcode 16 or later with Swift 6
- ImageMagick for generating the app icon when packaging:
  `brew install imagemagick`

## Run from source

```sh
swift run Kagari
```

For a normal macOS app bundle:

```sh
./Scripts/build-app.sh
open .build/Kagari.app
```

The build script creates an ad-hoc signed local app. Distribution builds will need
the maintainer's Developer ID signing and notarization configuration.

## Build a DMG

Build a universal DMG for Apple silicon and Intel Macs:

```sh
./Scripts/build-dmg.sh
```

The output is written to `dist/Kagari-<version>.dmg`. Without a signing identity,
the app is ad-hoc signed and the DMG is intended only for local testing.

For a public build, import a `Developer ID Application` certificate into Keychain
Access and save notarization credentials with `notarytool`:

```sh
xcrun notarytool store-credentials kagari-notary

KAGARI_CODE_SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" \
KAGARI_NOTARY_PROFILE="kagari-notary" \
./Scripts/build-dmg.sh
```

This signs the app with Hardened Runtime and a secure timestamp, signs the DMG,
submits it to Apple's notary service, and staples the accepted ticket.

## Publish an ad-hoc release

The `Release Ad Hoc DMG` GitHub Actions workflow runs for tags in
`vMAJOR.MINOR.PATCH` format. It does not require an Apple Developer Program
membership or any repository secrets. Push a version tag:

```sh
git tag v0.2.0
git push origin v0.2.0
```

The workflow tests the project, creates an ad-hoc signed universal DMG, verifies
its contents and both architectures, generates a SHA-256 checksum, and publishes
both files to the matching GitHub Release. The tag version is written into the
app's bundle metadata, and the workflow run number is used as the build number.

Because this build is not signed with a Developer ID or notarized by Apple,
Gatekeeper warns users when they first open it. After copying Kagari to
`Applications`, Control-click or right-click the app and choose `Open`. If macOS
still blocks it, open `System Settings > Privacy & Security` and choose
`Open Anyway`. Only bypass Gatekeeper for a DMG downloaded from this repository;
do not disable Gatekeeper globally.

## Test

```sh
swift test
```

Tests cover status priority, sustained thermal pressure, recovery cooldown, Smart
Alert policy and actions, Watch Log persistence, Incident Replay intervals and
summaries, SMC decoding, metric formatting, and live system-sampling behavior.

## Smart Alerts

Smart Alerts are off until enabled in Settings. Kagari requests notification
permission only when they are enabled, then delivers notifications locally through
macOS. Overheated and Memory Pressure alerts are on by default; Fan Boost and Low
Battery alerts are opt-in. Critical thermal pressure remains enabled whenever Smart
Alerts are on.

An alert is sent only when Kagari enters a meaningful incident, with a 15-minute
cooldown for the same status. Each notification can open Watch Log or mute all Smart
Alerts for one hour. Memory alerts identify the largest process Kagari can see for
context without claiming that process caused the pressure.

## Sensor availability

Kagari never invents unavailable data.

| Metric | Source | Contract | Availability |
| --- | --- | --- | --- |
| CPU | Mach processor statistics | Public | All supported Macs |
| Memory | Mach VM statistics | Public | All supported Macs |
| Disk | File-system attributes | Public | All supported Macs |
| Network | `getifaddrs` counters | Public | All supported Macs |
| Battery | IOPowerSources | Public | Portable Macs |
| Thermal pressure | `ProcessInfo.thermalState` | Public | All supported Macs |
| Processes | libproc task information | Public | User-visible processes |
| GPU | IOAccelerator registry statistics | Undocumented | Best effort |
| Temperature | AppleSMC keys | Undocumented | Best effort by model |
| Fans | AppleSMC keys | Undocumented | Best effort; fanless Macs omit it |

GPU and SMC counters are not stable public contracts across every Mac model. The UI
shows `Unavailable` when a value cannot be read and still reports public
thermal-pressure state.

The hardware-aware `ProcessInfo.thermalState` signal is the sole trigger for the
Overheated character reaction. A sustained `serious` state triggers it after 20
seconds; recovery uses the operating system's model-specific state transition and
a 60-second cooldown. Raw SMC temperatures remain visible as data but never pretend
to define the thermal limit of every Mac. A `critical` state suppresses Kagari
entirely so the explicit alert remains authoritative.

### Tested hardware

| Model | macOS | Public metrics | GPU | Temperature | Fans |
| --- | --- | --- | --- | --- | --- |
| Mac16,1 | 26.5 | Verified | Verified | Unavailable | Unavailable |
| Other Apple silicon | 14+ | Expected | Unverified | Unverified | Unverified |
| Intel Mac | 14+ | Expected | Unverified | Unverified | Unverified |

Unsupported or unreadable counters return `Unavailable`; they never block the rest
of a sample. `SMCValueDecoderTests` covers fixed-point parsing without requiring
specific hardware. The sampling-cost test reports the average time for 12 complete
samples and enforces a one-second upper safety bound. A reference debug run on the
Mac16,1 above averaged 4.70 ms per complete sample.

## Architecture

`SystemSampler` is the central seam between macOS system APIs and the interface. It
returns one `SystemSnapshot`; the SwiftUI layer never needs to know about Mach,
IOKit, AppleSMC, network interfaces, or libproc.

```text
Mach / IOKit / libproc / getifaddrs
                  |
             SystemSampler
                  |
            SystemSnapshot
             /          \
      Dashboard        Menu Bar HUD
```

`KagariStatusEngine` owns reaction priority, sustained conditions, recovery timing,
and cooldown. Both UI surfaces consume its single `KagariReaction` result.

## Privacy and resource use

- Sampling happens locally every two seconds.
- Live cards use an in-memory 48-sample rolling buffer.
- Watch Log stores one-minute summaries and status incidents for up to 24 hours.
- Incident Replay reads that same bounded history and creates no second archive.
- Process names are persisted only as part of a meaningful status incident.
- Copied Incident Replay summaries omit file paths and unrelated process details.
- Smart Alerts use local macOS notifications and do not use remote push services.
- No telemetry is collected or transmitted.
- No administrator permission is requested.
- Missing privileged or model-specific sensors remain unavailable.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Hardware reports are especially useful:
include the Mac model, macOS version, and which counters are unavailable, but do not
include serial numbers or other device identifiers.

## License

MIT. See [LICENSE](LICENSE).
