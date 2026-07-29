# Changelog

All notable Kagari changes are recorded here.

## [Unreleased]

## [0.3.0] - 2026-07-29

### Added

- Incident Replay sheets for Watch Log incidents, covering the 15 minutes before
  an event, the complete incident, and up to 15 minutes of recovery context.
- Context-aware replay metrics for thermal pressure, memory, fan activity, battery,
  and Recovery incidents.
- Private plain-text summaries with explicit unavailable values and bounded process
  context.
- Optional per-minute thermal-pressure peaks that remain compatible with v0.2
  Watch Log archives.

### Changed

- Watch Log incident rows now open an accessible native detail sheet.
- Ongoing replays rebuild from the latest local Watch Log state as new samples arrive.

### Fixed

- Thermal escalation is persisted without waiting for the next minute bucket.
- Replay samples are sorted before start, peak, and recovery values are calculated.
- Incident rows and replay headings expose the correct VoiceOver roles.

## [0.2.0] - 2026-07-29

### Added

- Private one-minute Watch Log history with 1-hour and 24-hour trend views.
- Bounded status incidents and optional local Smart Alerts.
- Notification actions to open Watch Log or mute alerts for one hour.

## [0.1.0] - 2026-07-24

### Added

- Initial native SwiftUI dashboard, menu bar HUD, local system sampling, and Kagari
  status reactions.

[Unreleased]: https://github.com/Ray0907/Kagari/compare/v0.3.0...HEAD
[0.3.0]: https://github.com/Ray0907/Kagari/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/Ray0907/Kagari/releases/tag/v0.2.0
[0.1.0]: https://github.com/Ray0907/Kagari/releases/tag/v0.1.0
