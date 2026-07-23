## Design Context

### Users

- This is an open-source macOS desktop status monitor designed for public release
  and community maintenance.
- Its primary users are people who want to understand the health of their Mac at a
  glance, including general users, developers, and power users.
- The product provides both a real-time menu bar summary and a standalone window
  for comprehensive monitoring and deeper inspection.
- Users should be able to spot anomalies immediately and inspect CPU, GPU, memory,
  storage, network, battery, temperature, fans, processes, and any other available
  system metrics.
- Monitoring must be local-first and privacy-conscious. Permission requirements,
  data usage, and the resource cost of sampling must always be transparent.

### Brand Personality

- The product name is Kagari. In Japanese, the name refers to a watchfire used for
  nighttime guard and illumination. It frames the product as a quiet watchfire for
  the Mac: calm under normal conditions and visibly attentive when action is needed.
- Three core traits: native, calm, and precise.
- The experience should feel simple, comfortable, and trustworthy, like a natural
  extension of the built-in macOS utilities.
- Beauty should come from clear information hierarchy, dependable feedback, and
  refined details rather than decoration or spectacle.
- The voice should be direct, specific, and friendly. Avoid unnecessary jargon,
  excessive warnings, and visual treatments that create anxiety.

### Aesthetic Direction

- Follow Apple platform conventions and familiar macOS interaction patterns.
  Prefer the system font, native control behavior, standard window chrome,
  SF Symbols-style iconography, and semantic system colors.
- Support light mode, dark mode, and the system appearance. Use color for status and
  recognition, but never as the only source of meaning. Keep normal states neutral
  and increase visual intensity only for warning and critical states.
- Use an Apple Liquid Glass-inspired native material language. Translucent surfaces
  should respond to their background through vibrancy, soft blur, subtle highlight
  edges, and shadows appropriate to the size and depth of the surface.
- Apply glass to functional layers such as window chrome, sidebars, menu bar
  popovers, toolbars, sheets, and floating controls. Do not turn every data card into
  a separate glass surface or stack multiple light translucent surfaces.
- Materials must adapt their contrast to light and dark appearances and to the
  content behind them. Text and live metrics must remain crisp and stable. Use
  near-solid surfaces when Reduce Transparency is enabled and add defined boundaries
  when Increase Contrast is enabled.
- Avoid excessive gradients, neon cyberpunk treatments, heavy dashboard chrome,
  skeuomorphic gauges, and motion without a functional purpose.
- The menu bar should show the most important customizable live metrics. The
  standalone window should use a clear overview, category navigation, trend charts,
  and progressive disclosure instead of exposing every metric at once.
- Treat [Mole](https://mole.fit/tw/) as a high-level reference for layout rhythm,
  density, and the relationship between the desktop dashboard and menu bar HUD.
  Borrow from its Status view and HUD, not its cleanup, app management, optimization,
  or disk-analysis product scope.
- The standalone window should use a spacious dark material shell, a compact
  capsule-style top navigation area, a responsive grid of rounded metric modules,
  and a detailed process table below the overview. Use warm neutral charcoal rather
  than flat black, low-contrast borders, disciplined spacing, and restrained
  semantic accents.
- The menu bar HUD should compress the same system into a narrow two-column metric
  grid: an overall health header, compact device metadata, primary hardware cards,
  a full-width battery section, a high-usage process list, and optional quick
  actions. It should feel complete without resembling a shrunken desktop window.
- Do not copy Mole's brand assets, copywriting, mascots, planets, exact composition,
  or trade dress. Establish an original identity through a distinct semantic color
  system, custom icon treatment, an original optional character, and a
  monitoring-first information architecture.
- Charts must prioritize legible scales, units, time ranges, trends, and anomalies.
  Decoration must never compete with the data or reduce scanability.
- Motion should be immediate, continuous, interruptible, and spatially consistent.
  Use a critically damped spring without overshoot for standard transitions
  (damping 1.0, response about 0.3 to 0.4 seconds). Add slight bounce only to direct
  manipulation that carries momentum.
- Kagari is also the product's optional status companion: an original abstract
  watchfire spirit made from smoky frosted glass with a warm amber inner light and a
  restrained mint edge glow in healthy states. Its compact droplet-and-flame
  silhouette must remain recognizable as a monochrome menu bar icon and at small HUD
  sizes. It should feel like a precise system instrument with personality, not a toy,
  game character, or familiar animal mascot.
- Kagari may peek, tilt, turn, or briefly flare in response to hover, press, refresh,
  or a meaningful system-state change. Reactions must be causal, interruptible, and
  infrequent rather than an endless idle loop. Give it a stable slot in the health
  header or menu bar HUD so animation never shifts the layout. It must never obstruct
  metrics or act as the only indicator of system status.
- Kagari has six core reaction states:
  - Healthy: a relaxed crown, steady amber core, and restrained mint rim light.
  - Overheated: a drooping crown, hot orange-red core, tired expression, and a small
    digital thermometer held in its mouth.
  - Fan Boost: the crown is briefly swept sideways while Kagari leans into the
    airflow.
  - Memory Pressure: the glass body compresses inward and the inner light narrows.
  - Low Battery: the core dims, the crown lowers, and the eyelids become heavy.
  - Recovery: the body returns to its neutral shape and releases one small warm puff.
- Show the Overheated reaction only after temperature remains beyond a meaningful
  hardware-aware threshold. Use hysteresis and a cooldown so brief sensor spikes do
  not repeatedly trigger character animation.
- When multiple conditions compete, the most actionable state wins. Critical alerts
  override character reactions entirely, followed by Overheated, Memory Pressure,
  Low Battery, and Fan Boost. The visible metric label and status color remain the
  authoritative explanation.
- Hover may let Kagari's eyes follow the pointer with limited travel. Press may
  trigger one short side-to-side crown flick. These interactions start immediately,
  remain interruptible, and settle from the current presentation state with a
  critically damped spring.

### Design Principles

1. **Understand at a glance, then explore by depth.** The menu bar shows only the
   most important summary. The standalone window presents overall health and
   anomalies first, then lets users inspect categories, charts, processes, and
   technical details.
2. **Use glass to express hierarchy, not decoration.** Respect platform conventions,
   system appearance, keyboard navigation, window behavior, and familiar
   interactions. Use Liquid Glass only for floating or structural functional
   layers. Material thickness, blur, and shadow must correspond to surface size and
   information hierarchy.
3. **Keep all live feedback stable and trustworthy.** Metric updates must not cause
   layout shifts or flicker. Interactions respond on press, motion starts from the
   current presentation state, animations remain interruptible, and entrance and
   exit paths stay symmetrical.
4. **Comprehensive does not mean crowded.** Support complete monitoring while using
   sorting, grouping, customization, progressive disclosure, and sensible defaults
   to manage information density. Put common information first and advanced data
   one level deeper.
5. **Accessibility is a default behavior.** Treat WCAG AA contrast as the minimum.
   Fully support VoiceOver, keyboard navigation, visible focus states, Dynamic Type
   and larger text, color-vision deficiencies, Reduce Motion, Reduce Transparency,
   and Increase Contrast.
6. **Respect resources and privacy.** The monitor itself must consume little energy,
   CPU, and memory. Send no telemetry by default, request permissions only when
   needed, and make every form of data collection understandable and controllable.
7. **Earn delight through Kagari.** Use the optional watchfire companion to make the
   monitor feel alive without weakening its calm, precise personality. Keep its
   silhouette, material, and status language consistent across the app icon, menu
   bar, HUD, and standalone dashboard. Let users disable character reactions. Under
   Reduce Motion, replace spatial reactions with a static pose or a short cross-fade.
8. **One system, two densities.** The standalone dashboard and menu bar HUD must use
   the same metric language, colors, status rules, and component logic. Adapt the
   hierarchy and interaction depth to each surface instead of scaling one layout.
