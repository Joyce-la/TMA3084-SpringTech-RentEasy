---
name: "RentEasy Design System"
description: "Airy, high-clarity mobile fintech & fleet invoicing design system inspired by modern iOS receipt and invoice interfaces."
---

## Overview

FleetPay is a calm, precise, and trustworthy mobile invoicing and fleet payment interface for car rental operators. Inspired by modern iOS financial tools, it replaces heavy borders and drop shadows with an airy off-white canvas, pure white elevated cards, dashed hairline receipt dividers, tabular numerals, and soft pastel status pills.

## Colors

The palette pairs a crisp Cobalt Blue primary accent with a cool, neutral off-white canvas (`#F6F7F9`) and pure white cards (`#FFFFFF`). Status colors use soft pastel containers with high-contrast foreground text so invoice states (`Paid`, `Partial`, `Pending`, `Unpaid`) scan at a glance without visual noise. A deep charcoal (`#18181B`) is reserved for the floating bottom navigation dock.

- **Primary (`#004AC6`):** Used for active filter pills, primary CTAs (`Add payment`, `Share`), and the floating `+` action button.
- **Surfaces:** Cool off-white (`#F6F7F9`) page ground with pure white (`#FFFFFF`) cards and subtle `#E2E5EB` hairline strokes.
- **Status Pills:** Soft pastel tints (`success-container`, `warning-container`, `info-container`, `error-container`) paired with deep, legible foreground hues.

```yaml
colors:
  success: "#15803D"
  on-success: "#FFFFFF"
  success-container: "#DCFCE7"
  on-success-container: "#166534"
  warning: "#B45309"
  on-warning: "#FFFFFF"
  warning-container: "#FEF3C7"
  on-warning-container: "#92400E"
  info: "#1D4ED8"
  on-info: "#FFFFFF"
  info-container: "#DBEAFE"
  on-info-container: "#1E40AF"
  dock: "#18181B"
  on-dock: "#FAFAFA"
  light:
    primary: "#004AC6"
    on-primary: "#FFFFFF"
    primary-container: "#2563EB"
    on-primary-container: "#FFFFFF"
    secondary: "#495C95"
    on-secondary: "#FFFFFF"
    secondary-container: "#ECEEF2"
    on-secondary-container: "#374151"
    error: "#BA1A1A"
    on-error: "#FFFFFF"
    error-container: "#FEE2E2"
    on-error-container: "#991B1B"
    background: "#F6F7F9"
    on-background: "#111827"
    surface: "#F6F7F9"
    surface-dim: "#E5E7EB"
    surface-bright: "#FFFFFF"
    surface-container-lowest: "#FFFFFF"
    surface-container-low: "#F1F3F5"
    surface-container: "#ECEEF2"
    surface-container-high: "#E2E5EB"
    surface-container-highest: "#D8DCE3"
    on-surface: "#111827"
    surface-variant: "#ECEEF2"
    on-surface-variant: "#666C7A"
    outline: "#9CA3AF"
    outline-variant: "#E2E5EB"
    inverse-surface: "#18181B"
    inverse-on-surface: "#FAFAFA"
    inverse-primary: "#B4C5FF"
  dark:
    primary: "#B4C5FF"
    on-primary: "#002A78"
    primary-container: "#2563EB"
    on-primary-container: "#EEEFFF"
    secondary: "#B4C5FF"
    on-secondary: "#182D63"
    secondary-container: "#272A34"
    on-secondary-container: "#D1D5DB"
    error: "#FFB4AB"
    on-error: "#690005"
    error-container: "#93000A"
    on-error-container: "#FFDAD6"
    background: "#11131B"
    on-background: "#E1E2ED"
    surface: "#11131B"
    surface-dim: "#11131B"
    surface-bright: "#373942"
    surface-container-lowest: "#0C0E16"
    surface-container-low: "#191B23"
    surface-container: "#1D1F27"
    surface-container-high: "#282A32"
    surface-container-highest: "#32343D"
    on-surface: "#E1E2ED"
    surface-variant: "#282A32"
    on-surface-variant: "#9CA3AF"
    outline: "#6B7280"
    outline-variant: "#2E323D"
    inverse-surface: "#E1E2ED"
    inverse-on-surface: "#191B23"
    inverse-primary: "#0053DB"
```

## Typography

**Plus Jakarta Sans** provides crisp geometric clarity for page titles and hero financial totals, paired with **Instrument Sans** for highly legible body copy, metadata, and table rows, and **Source Code Pro** for invoice codes (`INV-20261110-001`) and vehicle plates when monospace emphasis is needed. All financial amounts, quantities, and dates must use `tabular-nums` so columns align cleanly.

```yaml
typography:
  display-lg:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 36px
    fontWeight: 700
    lineHeight: 42px
    letterSpacing: -0.75px
  display-lg-mobile:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 32px
    fontWeight: 700
    lineHeight: 38px
    letterSpacing: -0.5px
  headline-lg:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 24px
    fontWeight: 700
    lineHeight: 30px
    letterSpacing: -0.4px
  headline-md:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 18px
    fontWeight: 700
    lineHeight: 24px
    letterSpacing: -0.2px
  title-md:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 15px
    fontWeight: 600
    lineHeight: 20px
    letterSpacing: -0.1px
  body-md:
    fontFamily: "Instrument Sans"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 20px
    letterSpacing: 0px
  body-sm:
    fontFamily: "Instrument Sans"
    fontSize: 13px
    fontWeight: 400
    lineHeight: 18px
    letterSpacing: 0px
  label-lg:
    fontFamily: "Instrument Sans"
    fontSize: 14px
    fontWeight: 600
    lineHeight: 18px
    letterSpacing: 0px
  label-md:
    fontFamily: "Instrument Sans"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
    letterSpacing: 0.1px
  label-sm:
    fontFamily: "Instrument Sans"
    fontSize: 11px
    fontWeight: 500
    lineHeight: 14px
    letterSpacing: 0.2px
  mono-sm:
    fontFamily: "Source Code Pro"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
    letterSpacing: 0px
```

## Layout & Spacing

Mobile-first fluid single-column layout (`390px` viewport) built on a strict `4px` / `8px` grid. Page horizontal margins are `16px` (`page-margin`), card internal padding is `16px` (`gutter-md`), and vertical gaps between cards are `12px` (`gutter-sm-md`) to `16px`. Bottom content includes generous clearance (`96px`) for the floating navigation dock or sticky action bar.

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 16px
  gutter-lg: 20px
  gutter-xl: 24px
  section: 32px
  page-margin: 16px
```

## Elevation & Depth

Flat-first hierarchy with **1px hairline strokes** (`border-light-outline-variant`) and ultra-soft ambient elevation on white cards (`#FFFFFF`) over the `#F6F7F9` canvas.

- **No thick left-border accent stripes** (`border-l-4`) on cards.
- **Dashed hairline dividers** (`border-b border-dashed border-light-outline-variant`) separate card metadata rows and hero summary sections, echoing physical paper receipts.
- **Floating Dock & FAB:** The dark charcoal pill navigation dock (`bg-dock`) spans full width and sits centered at the bottom of the viewport, while the circular primary `+` FAB is anchored directly above the dock's top-right corner. Both have generous bottom clearance (`144px` / `pb-36`) on scrollable lists.
- **Form Inputs & Option Toggles:** Text fields, currency inputs, and textareas sit on pure white (`#FFFFFF`) or soft neutral (`#F1F3F5` when read-only) fills with `1px` hairline strokes (`border-light-outline-variant`) and focus rings in `light-primary`. Binary form choices (such as `Cash` / `Bank transfer` or `Refund all` / `Partial refund`) use full-pill (`rounded-full`) toggle buttons.

## Shapes

Generous, friendly pill geometry for interactive controls paired with soft `16px` (`lg`) rounded cards.

```yaml
rounded:
  sm: 6px
  DEFAULT: 12px
  md: 14px
  lg: 16px
  xl: 24px
  full: 9999px
```

## Motion & Micro-interaction

Interactions feel crisp and immediate, matching native iOS sheet and pill transitions. Button presses and chip selections respond within `120ms`, while sheets and cards settle smoothly over `220ms`.

```yaml
motion:
  state-change:
    duration: 120ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 220ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
```

## Voice & Content Strategy

Copy is concise, scannable, and domain-accurate for Malaysian car rental operations (`RM` currency, plate numbers like `QAA 1234`, `INV-YYYYMMDD-NNN` invoice IDs).

- **Capitalisation:** Sentence case for headings, labels, and buttons (`Add payment`, `Download PDF`, `Invoice Detail`).
- **Numbers & Dates:** Always use `tabular-nums` and consistent `RM 0.00` formatting and `DD MMM YYYY` dates (`10 Nov 2026`).

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Badge** → `@components/badge.html` — `badge-success`, `badge-info`, `badge-warning`, `badge-error`
- **Button** → `@components/button.html` — `button-primary`, `button-secondary`, `button-primary-disabled`, `button-icon`, `button-fab`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`
- **Chip** → `@components/chip.html` — `chip-filter-selected`, `chip-filter`, `chip-action`
- **Input Field** → `@components/input-field.html` — `input-field-text`, `input-field-icon`
- **Searchbar** → `@components/searchbar.html` — `searchbar-standard`
- **Typography** → `@components/typography.html` — `typography-display`, `typography-headline`, `typography-body`, `typography-label`

### Flutter implementation

`src/frontend/lib/theme/rent_easy_theme.dart` is the source of truth for shared color tokens, default button styles, and input decoration styles. Reusable form controls and action layouts live in `src/frontend/lib/widgets/`; screens provide their values, validation, and callbacks.
