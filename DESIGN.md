---
name: Kagari
description: A native watchfire console for understanding Mac health at a glance.
colors:
  graphite-deep: "#0f1314"
  graphite: "#131618"
  graphite-raised: "#1d2325"
  graphite-soft: "#252c2e"
  text-primary: "#f4f7f5"
  text-secondary: "#a9b2ae"
  text-dimmed: "#7d8984"
  mint-rim: "#5cdba8"
  mint-soft: "#98f0ca"
  amber-core: "#ffad4d"
  coral-alert: "#ff593d"
  signal-blue: "#598fff"
typography:
  display:
    fontFamily: "-apple-system, BlinkMacSystemFont, 'SF Pro Rounded', 'SF Pro Display', sans-serif"
    fontSize: "clamp(3.5rem, 7vw, 6rem)"
    fontWeight: 700
    lineHeight: 0.9
    letterSpacing: "-0.04em"
  headline:
    fontFamily: "-apple-system, BlinkMacSystemFont, 'SF Pro Display', sans-serif"
    fontSize: "clamp(2.4rem, 5vw, 4.75rem)"
    fontWeight: 650
    lineHeight: 0.98
    letterSpacing: "-0.035em"
  body:
    fontFamily: "-apple-system, BlinkMacSystemFont, 'SF Pro Text', sans-serif"
    fontSize: "1.0625rem"
    fontWeight: 400
    lineHeight: 1.6
    letterSpacing: "-0.012em"
  label:
    fontFamily: "'SFMono-Regular', ui-monospace, Menlo, monospace"
    fontSize: "0.75rem"
    fontWeight: 600
    lineHeight: 1.4
    letterSpacing: "0.08em"
rounded:
  control: "12px"
  data-surface: "16px"
  glass-panel: "24px"
  app-window: "28px"
spacing:
  xs: "8px"
  sm: "12px"
  md: "20px"
  lg: "32px"
  xl: "56px"
  section: "clamp(96px, 14vw, 180px)"
components:
  button-primary:
    backgroundColor: "{colors.mint-rim}"
    textColor: "{colors.graphite-deep}"
    rounded: "{rounded.control}"
    padding: "14px 20px"
  button-secondary:
    backgroundColor: "{colors.graphite-raised}"
    textColor: "{colors.text-primary}"
    rounded: "{rounded.control}"
    padding: "14px 20px"
  data-card:
    backgroundColor: "{colors.graphite-raised}"
    textColor: "{colors.text-primary}"
    rounded: "{rounded.data-surface}"
    padding: "20px"
---

# Design System: Kagari

## Overview

**Creative North Star: "The Watchfire Console"**

Kagari feels like a precise native Mac instrument kept company by a living ember.
The interface is technically candid but never clinical: graphite materials hold the
diagnostics, mint traces measured health, amber gives the watchfire its warmth, and
coral appears only when the system truly needs attention.

The visual language is dense where evidence matters and spacious where a person
needs to understand it. Product imagery and live-feeling data are the principal
artwork; generic tech illustration is not.

**Key Characteristics:**

- Native macOS material translated into legible web surfaces.
- A graphite field with mint measurement lines and an amber living core.
- Rounded system typography, monospaced numbers, and compact instrument labels.
- Thin luminous boundaries rather than stacked decorative cards.
- One expressive watchfire character connected to real system signals.

## Colors

The palette begins in cool graphite, then uses mint, amber, coral, and blue as
measured states rather than decoration.

### Primary

- **Mint Rim** (`#5cdba8`): Healthy status, active signal paths, primary actions,
  and the character's living perimeter.

### Secondary

- **Amber Core** (`#ffad4d`): The watchfire glow, warmth, fan and memory caution,
  and brief emphasis.
- **Coral Alert** (`#ff593d`): Reserved for verified heat or critical warnings.
- **Signal Blue** (`#598fff`): Informational network, disk, and secondary chart
  traces.

### Neutral

- **Graphite Deep** (`#0f1314`): Page ground.
- **Graphite** (`#131618`): Dense visual fields and character body.
- **Graphite Raised** (`#1d2325`): Panels and controls.
- **Graphite Soft** (`#252c2e`): Hovered controls and stronger separation.
- **Primary Text** (`#f4f7f5`): Headlines and essential readings.
- **Secondary Text** (`#a9b2ae`): Explanations and metadata.
- **Dimmed Text** (`#7d8984`): Large-enough labels and secondary technical detail.
- **Mint Soft** (`#98f0ca`): Healthy labels that need a quieter voice than the
  primary action.

### Named Rules

**The Measured Color Rule.** Accent color must correspond to an action, a metric, or
a real status. Never distribute all four accents evenly for decoration.

**The Coral Authority Rule.** Coral is scarce because it means something. It never
appears on neutral marketing emphasis.

## Typography

**Display Font:** SF Pro Rounded / SF Pro Display with the native system stack

**Body Font:** SF Pro Text with the native system stack

**Label/Mono Font:** SF Mono with `ui-monospace` and Menlo fallbacks

**Character:** Large rounded headlines make the companion feel approachable, while
tabular monospaced readings preserve the credibility of an instrument.

### Hierarchy

- **Display** (700, `clamp(3.5rem, 7vw, 6rem)`, 0.9): One short product thesis.
- **Headline** (650, `clamp(2.4rem, 5vw, 5.25rem)`, 0.98): Major narrative shifts.
- **Title** (650, `clamp(1.4rem, 2.6vw, 2rem)`, 1.1): Feature and proof labels.
- **Body** (400, `1.0625rem`, 1.6): Explanations, capped near 65 characters.
- **Label** (600, `0.75rem`, 0.08em): Uppercase instrument labels and status tags.

### Named Rules

**The Reading Before Decoration Rule.** Metrics use tabular figures and never rely
on color alone. Display type stays short enough to scan in a single breath.

## Layout

Use a fluid 12-column field with a maximum readable width around 1,440px and a
minimum edge gutter of 20px. Compositions may overlap data lines and product
imagery, but text never loses its own clear column. Sections alternate between
dense diagnostic passages and large quiet fields.

Desktop layouts may feel like a wide instrument panel. Below 800px, signal maps
linearize into an ordered sequence, panels become full width, and the primary action
remains visible without horizontal scrolling. Spacing follows an 8px base rhythm.

## Elevation & Depth

Depth is atmospheric, not stack-like. Panels use translucent graphite, a thin light
boundary, and a restrained ambient shadow. Mint or amber glow belongs to an active
signal or the watchfire core; ordinary containers do not glow.

### Shadow Vocabulary

- **Window Lift** (`0 32px 100px rgba(0,0,0,.48)`): Main app window imagery only.
- **Watchfire Glow** (`0 0 72px rgba(255,173,77,.22)`): Character core.
- **Active Signal** (`0 0 24px rgba(92,219,168,.24)`): Selected paths and primary
  focus.

### Named Rules

**The One Lifted Object Rule.** One dominant object may lift from the page in a
viewport; supporting information remains anchored to the field.

## Shapes

Continuous macOS-style corners frame panels and controls. Data surfaces use 16px
radii, larger glass fields use 24px, and the main app-window image may use 28px.
Thin strokes define boundaries. The watchfire silhouette is the only organic form;
supporting geometry stays precise and orthogonal.

## Components

### Buttons

- **Shape:** Compact continuous rectangle (`12px`).
- **Primary:** Mint fill, graphite text, 14px by 20px padding.
- **Hover / Focus:** Small luminance shift and a visible mint focus ring; no bounce.
- **Secondary:** Raised graphite with a subtle light border.

### Status Chips

- **Style:** Compact monospaced label, status dot, and one-pixel boundary.
- **State:** Text and icon shape reinforce color; unavailable is explicit, never
  silently omitted.

### Cards / Containers

- **Corner Style:** Continuous 16px or 24px radius.
- **Background:** Translucent or opaque graphite depending on user transparency
  preference.
- **Shadow Strategy:** Anchored by default; lift only the principal app object.
- **Border:** White at 8–14% opacity, strengthened for high contrast.
- **Internal Padding:** 20–32px.

### Navigation

Navigation is compact, calm, and subordinate to the product. Links use body type;
the primary download control uses the mint button. Mobile navigation exposes the
same destinations without hiding the download action.

### Signal Map

Metric sources connect to the status engine through thin routed lines. Active paths
use mint; best-effort sensors use dashed boundaries and explicit availability copy.
The map always resolves into the real Kagari reaction or app interface.

## Do's and Don'ts

### Do:

- **Do** use real Kagari screenshots and product assets as primary imagery.
- **Do** tie colored traces to named metrics and verified status.
- **Do** keep early-build, sensor-availability, and signing limitations legible.
- **Do** provide reduced-motion and opaque-surface fallbacks.

### Don't:

- **Don't** fabricate benchmarks, testimonials, device coverage, or notarization.
- **Don't** use generic floating feature-icon grids as the main composition.
- **Don't** turn glass, gradients, or glow into decoration without signal meaning.
- **Don't** hide `Unavailable` states or imply every Mac exposes the same sensors.
