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

Tests cover status priority, sustained thermal pressure, recovery cooldown, SMC
decoding, metric formatting, and live system-sampling behavior.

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
