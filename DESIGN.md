---
name: Wispr
description: Native macOS dictation with a quiet transcript workspace and a live microphone meter.
colors:
  honey: "#FFBC59"
  action-ink: "#1A1A1A"
  rail: "light-dark(#F2F1ED, #232322)"
  paper: "light-dark(#FDFCF9, #191918)"
  inset: "light-dark(#F4F3EF, #242423)"
  ink: "light-dark(#211F1C, #F8F7F3)"
  muted: "light-dark(#65635F, #B5B3AD)"
  line: "light-dark(#E5E3DD, #343432)"
  highlight: "light-dark(#965500, #FFC073)"
  mint-ink: "light-dark(#247451, #86D8B7)"
  recording: "#000000"
  signal: "#FFFFFF"
typography:
  headline: { fontFamily: "SF Pro", fontSize: "25pt", fontWeight: 600, letterSpacing: "-0.7pt" }
  metric: { fontFamily: "SF Pro", fontSize: "22pt", fontWeight: 500 }
  title: { fontFamily: "SF Pro", fontSize: "15pt", fontWeight: 600 }
  overlay: { fontFamily: "SF Pro", fontSize: "14pt", fontWeight: 500 }
  body: { fontFamily: "SF Pro", fontSize: "13pt", fontWeight: 400 }
  action: { fontFamily: "SF Pro", fontSize: "13pt", fontWeight: 600 }
  key: { fontFamily: "SF Pro Rounded", fontSize: "13pt", fontWeight: 500 }
  caption: { fontFamily: "SF Pro", fontSize: "12pt", fontWeight: 400 }
rounded:
  key: "6pt"
  icon: "7pt"
  navigation: "9pt"
  action: "10pt"
  surface: "15pt"
  workspace: "18pt"
spacing:
  band: "4pt"
  control: "12pt"
  row: "16pt"
  inset: "20pt"
  gutter: "24pt"
  workspace: "34pt"
components:
  button-primary: { backgroundColor: "{colors.honey}", textColor: "{colors.action-ink}", typography: "{typography.action}", rounded: "{rounded.action}", padding: "0pt 17pt", height: "37pt" }
  button-icon: { textColor: "{colors.muted}", rounded: "{rounded.icon}", size: "28pt" }
  navigation: { textColor: "{colors.ink}", typography: "{typography.body}", height: "36pt", rounded: "{rounded.navigation}", padding: "0pt 12pt" }
  surface: { backgroundColor: "{colors.inset}", rounded: "{rounded.surface}", padding: "{spacing.inset}" }
  search: { backgroundColor: "{colors.inset}", rounded: "{rounded.surface}", height: "40pt", padding: "0pt 12pt" }
  keycap: { backgroundColor: "{colors.paper}", textColor: "{colors.ink}", rounded: "{rounded.key}", typography: "{typography.key}", padding: "0pt 8pt" }
  recording-bar: { backgroundColor: "{colors.recording}", textColor: "{colors.signal}", typography: "{typography.overlay}", width: "206pt", height: "54pt" }
---

# Design System: Wispr

## Overview

**Creative North Star: "The Dictation Desk"**

Transcripts read like notes on warm paper. Dates and app names sit in the margins so the words line up, even when a sentence switches languages.

While you speak, a small black meter floats over the active app without taking focus. Its white strokes show what the microphone hears.

**Key Characteristics:**
- Warm graphite and ivory surfaces
- Amber actions and native SF Symbols
- A white spectrum on black

## Colors

`Sources/Design.swift` resolves each adaptive pair in Light, Dark order. System follows macOS. Rail frames paper; inset groups controls. Ink carries transcripts, muted carries context, and line separates rows. Mint checkmarks confirm readiness or permission.

**The Amber Rule.** Use honey for filled actions and progress. Use adaptive highlight for text, the mark and the setup ribbon.

## Typography

Use the macOS system font at native point sizes. Page titles sit above semibold section titles. Body text wraps with 3 pt extra line spacing in transcripts. Use monospaced digits for metrics, timestamps and percentages. Reserve the rounded face for keycaps.

## Layout

At a minimum of 910 × 610 pt, the window holds a fixed 182 pt rail and a flexible workspace. Keep the header above the scroll view. Align both to 34 pt side insets. Home leaves 24 pt between its flexible column and the 198 pt guide and totals column. History gives that width back to the text.

## Elevation & Depth

Separate the workspace with a 1 pt inside stroke and inset groups with a 0.8 pt stroke. Only keycaps cast a small shadow inside the workspace. The recording panel has a 19% white inside edge.

## Shapes

Step down from the workspace radius through grouped surfaces to controls. Use capsules for voice strokes and the floating panel. The sidebar mark tilts five strokes by 9°, with the fourth in amber. `Tools/Icon.swift` renders the app icon from the same motif at each native size.

## Components

- **Navigation and actions.** Selected rows use semibold ink over 9.5% ink; hover uses 5.5%. Icon buttons brighten from muted to ink on a 9% wash. Give each symbol a help string and accessibility label. Keep native controls for permissions, fields and settings.
- **Setup.** The 59-stroke amber ribbon is decorative. Download, progress, preparation and ready states share a 37 pt slot above the permission rows.
- **History.** Place plain search inside an inset surface. Group rows by date, reserve 72 pt for time and app, and allow selection across wrapped transcript text. Copy changes to a checkmark for one second.
- **Recording.** Anchor the nonactivating panel 18 pt above the visible screen bottom. Clicking the spectrum moves it to the right edge at 54 × 206 pt. Keep Cancel and Finish in 34 pt circles. Processing replaces the meter with progress; cancellation offers Undo.
- **Feedback.** Keyboard actions are instant. Pressed buttons dim to 76% and scale to 97% over 120 ms. All 13 measured bands update together, each 4 pt wide with a 4 pt gap and 4–28 pt height. Reduce Motion removes press scaling and fixes band height at 13 pt, varying opacity from 35% to 100%.

## Do's and Don'ts

- **Do** keep the insertion target focused during dictation.
- **Do** let transcript rows grow with their text.
- **Don't** animate keyboard commands or stagger microphone updates.
- **Don't** substitute the setup illustration for live audio data.
