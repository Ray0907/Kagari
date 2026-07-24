# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

## Users

Kagari is for everyday Mac users who want to understand their computer's current
health without interpreting raw diagnostics. The product page serves people deciding
whether to download and try the native macOS app.

## Product Purpose

Kagari is a local-first, open-source macOS status monitor. It turns live system
metrics and sustained health conditions into a native dashboard, menu bar HUD, and
six readable character reactions. Success means a user can quickly understand what
their Mac is doing, see when a metric is unavailable, and act without surrendering
private system data.

## Positioning

Kagari combines one shared health-status engine with an expressive watchfire
companion: the dashboard and menu bar report the same measured state, while Kagari's
reaction makes meaningful changes recognizable at a glance. It never fabricates
model-specific sensor data.

## Operating Context

- The product is a native SwiftUI app for macOS 14 or later.
- Users can keep the compact menu bar HUD nearby or open the standalone dashboard
  for Overview, Performance, Processes, and Sensors.
- Sampling happens locally every two seconds with a 48-sample in-memory history.
- The public product page is in English and its primary action leads to GitHub
  Releases. Source code and contribution guidance remain secondary actions.

## Capabilities and Constraints

- Monitors CPU, GPU, memory, disk, network, battery, thermal pressure, fans,
  temperature, and processes when the current Mac exposes those counters.
- Reactions cover Healthy, Overheated, Fan Boost, Memory Pressure, Low Battery,
  and Recovery.
- GPU and AppleSMC counters are best-effort and may be unavailable by model.
- Public CPU, memory, disk, network, battery, thermal-pressure, and process metrics
  remain available according to the hardware contract documented in `README.md`.
- Version `0.1.0` is an early build whose sensor coverage still needs broader Mac
  model testing.
- Current public DMGs are ad-hoc signed and not notarized. The product page must
  explain the safe Gatekeeper opening path and must not imply notarization.
- Universal DMG builds target Apple silicon and Intel Macs.

## Brand Commitments

- The product name is Kagari.
- Product language is precise, calm, candid, and lightly personable.
- The Kagari watchfire character, graphite body, mint rim, amber core, and native
  macOS material language are recognizable product assets to preserve.
- Product claims must distinguish reliable public metrics from best-effort sensors.

## Evidence on Hand

- Real dashboard screenshot: `Docs/dashboard.jpg`.
- Product icon and character construction: `Resources/AppIcon.svg` and
  `Sources/Kagari/Views/Components/KagariView.swift`.
- Functional and technical claims: `README.md`, source code, and tests.
- Release workflow: `.github/workflows/release.yml`.
- No testimonials, customer logos, press quotes, pricing, download counts, or
  notarized public release are available; the page must not fabricate them.

## Product Principles

1. Tell the truth about what the Mac exposes; unavailable data stays unavailable.
2. Keep monitoring private, local, and account-free.
3. Translate system pressure into a state a person can recognize quickly.
4. Preserve native macOS accessibility and interaction expectations.
5. Pair a friendly companion with technically precise diagnostics.

## Accessibility & Inclusion

The app supports Reduce Motion and Reduce Transparency through native macOS
accessibility environment values. The product page must also preserve meaningful
focus states, semantic structure, sufficient contrast, reduced-motion behavior,
and a non-transparent fallback.
