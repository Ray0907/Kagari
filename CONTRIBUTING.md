# Contributing to Kagari

Thanks for helping Kagari watch over more Macs.

## Development

1. Use macOS 14 or later with Swift 6.
2. Run `swift test` before opening a pull request.
3. Run `./Scripts/build-app.sh debug` for a local app bundle.
4. Verify Dashboard and Menu Bar HUD changes in both light and dark appearances.

## Code style

- Keep system APIs behind the `SystemSampler` seam.
- Test observable behavior through module-level seams. Because Kagari is an
  executable target, tests may use `@testable` to reach those seams, but should not
  assert private storage or implementation order.
- Use tabs with a four-space display width.
- Keep lines at or below 100 characters.
- Keep user-facing status text direct, calm, and specific.
- Never substitute estimated values for unavailable hardware counters.

## UI changes

- Use native controls and semantic colors.
- Keep live values stable with monospaced digits and numeric transitions.
- Keep Kagari in a reserved layout slot and never use the character as the only
  status indicator.
- Make gesture-driven motion interruptible.
- Provide static or cross-fade behavior when Reduce Motion is enabled.
- Verify Reduce Transparency and Increase Contrast behavior.

## Sensor contributions

Sensor changes should include:

- The source interface and whether it is public, private, or undocumented.
- Supported Mac models and macOS versions.
- Failure behavior and an explicit unavailable state.
- A measurement of sampling cost.
- Tests for parsing or state logic where hardware-independent testing is possible.

Do not add a privileged helper, administrator prompt, private data collection, or
network transmission without prior design discussion.
