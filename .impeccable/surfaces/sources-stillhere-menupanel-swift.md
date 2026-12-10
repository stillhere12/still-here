---
version: 1
slug: "sources-stillhere-menupanel-swift"
primary_target: "Sources/StillHere/MenuPanel.swift"
related_targets: ["Sources/StillHere/SettingsView.swift","Sources/StillHere/DesignSystem.swift"]
---

## Scope

The app's interior: the menu bar panel, the Settings window (Overview, Schedule, Appearance) and the first launch (Accessibility access, empty states). Visitor mode: Operate. Mocked up first as a Claude Design canvas, then rebuilt in SwiftUI.

## Audience and task

Remote and hybrid Mac workers who step away from the desk during work hours. They glance at the panel to see whether they are covered and until when, flip the switch or set a "Stop after" timer; they open Settings rarely, to set days and hours, the nudge interval, the companion and the accent.

## Constraints

Keep the pixel companions exactly as drawn and the dry asides. Keep every function and state the app has today. Panel 300 pt wide, Settings window from 720 × 520. English interface. Menu navigation and its craft level follow Museas: a top strip with the wordmark, pill tabs with icons (the chosen one solid), facts as small-icon label and value pairs, the ground tinted by what is shown.

## Direction contract

THESIS: Still Here covers for you while you are out, and like any good office it leaves a note. The interior is a While You Were Out message form, filled in live. It refuses the grey-group, blue-toggle System Settings panel.

OWN-WORLD: Carbonless plies as grounds (pink panel, white Overview, canary Schedule, pink Appearance). One spot ink, the user's accent, prints every label, rule, pill and switch. Typed values in Courier Prime; printed titles and caps labels in Archivo Condensed; rules instead of cards; companions in colour at 3 pt per pixel.

STORY: The user reads the slip, knows what Still Here is doing and until when, then flips the switch or picks a Stop after pill. In Settings they set the week on a grid and pick a companion and an ink.

FIRST VIEWPORT: The 300 pt panel: wordmark and switch over a thin rule; status typed bold with its detail; one Last nudge fact row; today's rule; the companion with a speech bubble carrying the aside; Stop after pills; Settings and Quit rows.

FORM: assigned direction, candidate 5 of 7; seed:a1df356ea9f0b62b. Signature move: the companion speaks the aside in a bubble beside it. Motion: status lines type in once when the panel opens; the bubble pops in once.

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance

## Raises carried from the round

- Paper colour owns whole regions: the ply is the panel's ground, never a tinted accent (from the zoo guide map).
- One scale and one baseline for the companion in every state and screen (from the botanical folio).
- State changes in place: rows keep their position and only values change (from the split-flap board).
- Companions sit in a whole-cell grid, edge to edge, with no card chrome (from the event catalog).

## Decisions the user made on the canvas (2026-12-10)

- No slip title and no stamp in the panel; no You or Every fields; the aside sits in a speech bubble beside the companion instead of Message and From rows.
- Every double rule becomes a single thin rule, like the dividers.
- Everything in English, board copy and canvas names included.

## Memorable moment

The panel opens on a status typed for you a second ago, and your companion says one dry line about it.

## Open decisions

- The accent set reads as print inks: red (new default, stored as `peach`), blue, violet (`lilac`), green (`sage`), black (`graphite`). Raw values stay for saved settings.
- Dark appearance as "carbon": a carbon ground where the plies become the inks.
