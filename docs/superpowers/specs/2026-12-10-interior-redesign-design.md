# Still Here interior redesign: design

Approved by the user on the Claude Design canvas "Still Here: app design"
(https://claude.ai/artifact/BpxvVvjnLintV5FM89X27F), 2026-12-10, with the
instruction to implement it and to update the app icon to match.

## Intent

The interior stops looking like a copy of System Settings and becomes its own
small object: office paper and one ink. Still Here covers for you while you
step away; your companion tells you how it went. Function, states and copy
stay as they are; only the look and the layout change.

## The world

- Paper (plies) as grounds: white `#F9F9F6` (Overview, first launch), canary
  `#F6E9A0` (Schedule, the day sky), pink `#F5CBD3` (menu bar panel,
  Appearance).
- One ink, the accent the user picks, prints every label, rule, pill, switch
  and icon. Inks: red `#8A1C32` (new default, stored as `peach`), blue
  `#1F45A8` (`blue`), violet `#583BA0` (`lilac`), green `#14573F` (`sage`),
  black `#26262B` (`graphite`). Raw values stay, so saved settings load.
- Typed text (status, values, what the companion says) `#20243A`; secondary
  `#4D4859`; rules are the ink at 38%; the speech bubble is `#F9F9F6`.
- Dark appearance, "carbon": every ground `#1D1E24`, ink a light tint of the
  chosen accent, typed `#ECEAEE`, secondary `#B7A9B1`, bubble `#2A2B33`.
- Type: printed titles in Archivo Condensed Black (width 62, 900), printed
  labels in Archivo Condensed Bold caps (width 75, 700, 11 pt, +0.1 em),
  typed text in Courier Prime, menu rows and hints in SF Pro. Until the font
  files are bundled, SF Pro Compressed/Condensed and Apple Courier stand in.
- Companions keep their art and loops, at 3 pt per pixel (48 pt) in the panel
  and Settings.
- Thin single rules only; no double rules, no stamps, no grey groups, no
  colour tiles.

## Decisions the user made on the canvas

- The panel has no form title and no stamp; no You or Every fields.
- The aside sits in a speech bubble beside the companion (no Message or From
  rows); "40 sec ago" aligns right on its row.
- Every double rule is a single thin rule. Everything is in English.

## Screens

- Menu bar panel, 300 pt: wordmark and switch; thin rule; status typed bold
  with its detail; Accessibility block when needed (or "Access granted" for
  2.4 s); Last nudge row; today's rule (start, elapsed line, square for now,
  end); companion with bubble; Stop after pills with Cancel timer while
  active; Settings… and Quit rows.
- Settings window: the wordmark and pill tabs (Overview, Schedule,
  Appearance) in the title bar row beside the traffic lights, the sidebar
  gone; each section on its own ply.
  - Overview: status, Stop/Start, Last nudge, today's rule, Stop after with a
    typed custom field and the countdown; a print scene (canary sky, ink sun
    following the workday; at night ink sky with pink moon and stars) where
    the companion says the aside. Without Accessibility access the page is
    the first launch: "Before you step away", three numbered steps (Allow
    Accessibility, Check your hours, Pick a companion).
  - Schedule: Work hours switch, day boxes, Same hours switch, From/To typed
    fields or one row per day with the inline error, a week grid (seven rows
    on a 24-hour scale, now as a hairline), Nudge every pills with a typed
    field, Open at login.
  - Appearance: the eleven companions in one edge-to-edge strip, two print
    scenes (at work, off the clock), the five inks, About with Quit.
- App icon: the pink ply squircle with the cat in colour and a speech bubble;
  small sizes drop the bubble.

## Non-goals

The menu bar status item, the right-click menu, Messages (hidden behind
`Features.messaging`) and the engine are unchanged.
