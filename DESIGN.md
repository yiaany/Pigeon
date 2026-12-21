---
name: Pigeon
description: Native macOS dictation with a quiet transcript workspace and a live microphone meter.
colors:
  rail: "light-dark(#F4F3EF, #212121)"
  paper: "light-dark(#FFFEFA, #1B1B1B)"
  inset: "light-dark(#F8F7F3, #212121)"
  ink: "light-dark(#252420, #ECEAE5)"
  muted: "light-dark(#6D6A64, #A6A39F)"
  line: "light-dark(#E4E2DC, #323231)"
  recording: "#000000"
  signal: "#FFFFFF"
  selected: "light-dark(#E6E4DD, #30302F)"
  plum: "light-dark(#704094, #DBB5EB)"
  plum-wash: "light-dark(#EEE5F5, #3E2B46)"
  apricot: "#FFAB4A"
typography:
  headline: { fontFamily: "Avenir Next", fontSize: "24pt", fontWeight: 600, letterSpacing: "-0.55pt" }
  metric: { fontFamily: "Baskerville", fontSize: "29pt", fontWeight: 400 }
  title: { fontFamily: "Avenir Next", fontSize: "12pt", fontWeight: 600 }
  overlay: { fontFamily: "SF Pro", fontSize: "13pt", fontWeight: 500 }
  body: { fontFamily: "Avenir Next", fontSize: "14pt", fontWeight: 400 }
  action: { fontFamily: "Avenir Next", fontSize: "14pt", fontWeight: 500 }
  key: { fontFamily: "SF Pro Rounded", fontSize: "13pt", fontWeight: 500 }
  caption: { fontFamily: "SF Pro", fontSize: "12pt", fontWeight: 400 }
rounded:
  key: "5pt"
  icon: "7pt"
  navigation: "6pt"
  action: "8pt"
  surface: "16pt"
  workspace: "23pt"
spacing:
  band: "1.5pt"
  control: "12pt"
  row: "16pt"
  inset: "20pt"
  gutter: "24pt"
  workspace: "40pt"
components:
  button-primary: { backgroundColor: "{colors.ink}", textColor: "{colors.paper}", typography: "{typography.action}", rounded: "{rounded.action}", padding: "0pt 16pt", height: "36pt" }
  button-icon: { textColor: "{colors.muted}", rounded: "{rounded.icon}", size: "32pt" }
  navigation: { textColor: "{colors.ink}", typography: "{typography.body}", height: "36pt", rounded: "{rounded.navigation}", padding: "0pt 9pt" }
  surface: { backgroundColor: "{colors.inset}", rounded: "{rounded.surface}", padding: "{spacing.inset}" }
  search: { backgroundColor: "{colors.inset}", rounded: "{rounded.surface}", height: "40pt", padding: "0pt 12pt" }
  keycap: { backgroundColor: "{colors.paper}", textColor: "{colors.ink}", rounded: "{rounded.key}", typography: "{typography.key}", padding: "0pt 8pt" }
  recording-bar: { backgroundColor: "{colors.recording}", textColor: "{colors.signal}", typography: "{typography.overlay}", width: "64pt", height: "28pt" }
---

# Design System: Pigeon

## Overview

**Creative North Star: "The Dictation Desk"**

Transcripts read like notes on clean paper. Timestamps sit in the margin so the words line up, even when a sentence switches languages.

While you speak, a small black meter floats over the active app without taking focus. Its white strokes show what the microphone hears.

**Key Characteristics:**
- Warm graphite and ivory surfaces
- Outline icons and an apricot dictation action
- A white spectrum on black

## Colors

`Sources/Design.swift` resolves each adaptive pair in Light, Dark order. System follows macOS. The rail frames the paper and inset surfaces group controls. Ink carries transcripts, muted carries context, and line separates rows. Checkmarks confirm readiness or permission.

Reserve apricot for the main dictation action. The plum lock opens details about local processing. The floating recording bar stays black in both appearances.

## Typography

Use Avenir Next for 24 pt page titles, 14 pt navigation and dictations, and 12 pt uppercase group labels. Set key figures in 29 pt Baskerville. Keep native controls in SF Pro. Use SF Pro Rounded for keycaps.

## Layout

The window defaults to 1350 × 850 pt with a 910 × 610 pt minimum. The 48 pt title bar reserves space for macOS window controls. The 216 pt navigation rail collapses to 60 pt. Home uses a flexible timeline and a 250 pt activity column with a 24 pt gutter. Below 870 pt of workspace width, reduce the outer padding from 40 to 26 pt, the activity column to 212 pt and the gutter to 16 pt. Other sections center their content within 800 pt.

## Elevation and shape

Use a 1 pt inside stroke and 23 pt workspace corners. Group transcript rows by day inside 16 pt corners. Draw navigation strokes 1.5 pt wide on an 18 pt grid. The sidebar uses the same monochrome pigeon silhouette as the Dock icon. The recording surface has a subtle top highlight and a 23% white inner edge, increased to 65% with Increase Contrast.

## Interaction

- Move the selected sidebar row with a 240 ms spring. Collapse the rail in 280 ms and transition pages over 180 ms. Reduce Motion removes movement and retains opacity feedback.
- Keep the timestamp in an 82 pt column, reduced to 58 pt on narrow layouts. Reveal actions on hover without moving text. The time tooltip and context menu identify the source app.
- Show the recording panel on the pointer’s display without taking focus, 12 pt inside the visible area. Keep that display through processing. While holding the shortcut, show a 64 × 28 pt meter. On hover or hands-free, expand to 108 × 30 pt with 28 pt targets around 20 pt control circles. Swap dimensions at either side edge. Keep text notices horizontal.
- Bind all 13 strokes to the same audio frame. Use 2.5 pt strokes, 1.5 pt gaps and 2.5–16.5 pt heights with a 160 ms spring. Reduce Motion fixes height at 10 pt and varies opacity.
- Follow the pointer directly during a drag. Mark the nearest destination, snap over 250 ms and persist the edge. With Reduce Motion, place immediately. During processing replace the spectrum with three dots and keep Cancel available. Offer Undo for six seconds after cancellation.
- Sounds are opt-in. Confirm the first audio buffer with a rising 105 ms cue and a stopped recorder with a falling 140 ms cue. Cancellation, paste and repositioning stay silent.

## Do's and Don'ts

- **Do** keep the insertion target focused during dictation.
- **Do** let transcript rows grow with their text.
- **Don't** animate keyboard commands or stagger microphone updates.
- **Don't** substitute the setup illustration for live audio data.
