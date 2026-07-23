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
- Sustained-temperature detection with hysteresis so short spikes do not produce
  repeated alerts.
- Pointer-following eyes and an interruptible crown flick on press.
- Reduce Motion and Reduce Transparency support through native accessibility
  environment values.
- No telemetry, accounts, cloud storage, or persisted metric history.

Kagari is currently an early `0.1.0` build. The interface is functional, but sensor
coverage still needs testing across more Mac models.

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

## Test

```sh
swift test
```

Tests cover status priority, sustained overheating, temperature hysteresis, metric
formatting, and a live system-sampling smoke test.

## Sensor availability

Kagari never invents unavailable data.

| Metric | Source | Availability |
| --- | --- | --- |
| CPU | Mach processor statistics | All supported Macs |
| Memory | Mach VM statistics | All supported Macs |
| Disk | File-system attributes | All supported Macs |
| Network | `getifaddrs` counters | All supported Macs |
| Battery | IOPowerSources | Portable Macs |
| Thermal pressure | `ProcessInfo.thermalState` | All supported Macs |
| Processes | libproc task information | Processes visible to the current user |
| GPU | IOAccelerator performance statistics | Best effort by GPU and macOS version |
| Temperature | AppleSMC keys | Best effort by Mac model |
| Fans | AppleSMC keys | Best effort; fanless Macs report unavailable |

GPU and SMC counters are not stable public contracts across every Mac model. The UI
shows `Unavailable` when a value cannot be read and still reports public
thermal-pressure state.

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

`KagariStatusEngine` owns reaction priority, sustained conditions, hysteresis, and
recovery timing. Both UI surfaces consume its single `KagariReaction` result.

## Privacy and resource use

- Sampling happens locally every two seconds.
- History is an in-memory 48-sample rolling buffer.
- No telemetry is collected or transmitted.
- No administrator permission is requested.
- Missing privileged or model-specific sensors remain unavailable.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Hardware reports are especially useful:
include the Mac model, macOS version, and which counters are unavailable, but do not
include serial numbers or other device identifiers.

## License

MIT. See [LICENSE](LICENSE).
