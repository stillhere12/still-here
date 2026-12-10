---
name: Still Here
description: A menu bar app that covers for you while you are out, and leaves a note like any good office.
colors:
  ink-red: "#8A1C32"
  ink-blue: "#1F45A8"
  ink-violet: "#583BA0"
  ink-green: "#14573F"
  ink-black: "#26262B"
  ink-red-carbon: "#DEBFC6"
  ply-pink: "#F5CBD3"
  ply-white: "#F9F9F6"
  ply-canary: "#F6E9A0"
  carbon: "#1D1E24"
  carbon-bubble: "#2A2B33"
  typed: "#20243A"
  typed-carbon: "#ECEAEE"
  secondary: "#4D4859"
  secondary-carbon: "#B7A9B1"
  strip-morning: "#F8F0C2"
  strip-midday: "#F5E28C"
  strip-afternoon: "#F2D778"
  strip-carbon: "#26272E"
typography:
  wordmark:
    fontFamily: "Archivo, SF Pro Compressed, system-ui, sans-serif"
    fontSize: "17pt"
    fontWeight: 900
    letterSpacing: "0.02em"
    fontVariation: "'wdth' 62, 'wght' 900"
  headline:
    fontFamily: "Courier Prime, Courier, monospace"
    fontSize: "30pt"
    fontWeight: 700
  status:
    fontFamily: "Courier Prime, Courier, monospace"
    fontSize: "16pt"
    fontWeight: 700
  body:
    fontFamily: "Courier Prime, Courier, monospace"
    fontSize: "13pt"
    fontWeight: 400
    lineHeight: 1.3
  field:
    fontFamily: "Courier Prime, Courier, monospace"
    fontSize: "15pt"
    fontWeight: 400
  small:
    fontFamily: "Courier Prime, Courier, monospace"
    fontSize: "11pt"
    fontWeight: 400
    fontFeature: "'tnum'"
  label:
    fontFamily: "Archivo, SF Pro Condensed, system-ui, sans-serif"
    fontSize: "11pt"
    fontWeight: 700
    letterSpacing: "0.1em"
    fontVariation: "'wdth' 75, 'wght' 700"
  pill:
    fontFamily: "Archivo, SF Pro Condensed, system-ui, sans-serif"
    fontSize: "12pt"
    fontWeight: 700
    letterSpacing: "0.06em"
    fontVariation: "'wdth' 75, 'wght' 700"
  button:
    fontFamily: "Archivo, SF Pro Condensed, system-ui, sans-serif"
    fontSize: "12.5pt"
    fontWeight: 700
    letterSpacing: "0.08em"
    fontVariation: "'wdth' 75, 'wght' 700"
  interface:
    fontFamily: "SF Pro, system-ui, sans-serif"
    fontSize: "12.5pt"
    fontWeight: 400
rounded:
  none: "0pt"
  row: "6pt"
  bubble: "10pt"
  panel: "12pt"
  capsule: "999pt"
spacing:
  hair: "3pt"
  xxs: "4pt"
  pill-gap: "6pt"
  xs: "8pt"
  s: "12pt"
  menu-edge: "14pt"
  m: "16pt"
  xl: "24pt"
  page-x: "36pt"
components:
  pill:
    textColor: "{colors.ink-red}"
    typography: "{typography.pill}"
    rounded: "{rounded.capsule}"
    padding: "0 10pt"
    height: "26pt"
  pill-selected:
    backgroundColor: "{colors.ink-red}"
    textColor: "{colors.ply-pink}"
    typography: "{typography.pill}"
    rounded: "{rounded.capsule}"
    height: "26pt"
  button-primary:
    backgroundColor: "{colors.ink-red}"
    textColor: "{colors.ply-white}"
    typography: "{typography.button}"
    rounded: "{rounded.capsule}"
    padding: "0 16pt"
    height: "32pt"
  button-outline:
    textColor: "{colors.ink-red}"
    typography: "{typography.button}"
    rounded: "{rounded.capsule}"
    padding: "0 16pt"
    height: "32pt"
  tab:
    textColor: "{colors.ink-red}"
    typography: "{typography.button}"
    rounded: "{rounded.capsule}"
    padding: "0 14pt"
    height: "30pt"
  tab-selected:
    backgroundColor: "{colors.ink-red}"
    textColor: "{colors.ply-white}"
    rounded: "{rounded.capsule}"
    height: "30pt"
  switch-on:
    backgroundColor: "{colors.ink-red}"
    rounded: "{rounded.capsule}"
    width: "34pt"
    height: "20pt"
  typed-field:
    textColor: "{colors.typed}"
    typography: "{typography.field}"
    rounded: "{rounded.none}"
    height: "28pt"
  day-box-on:
    backgroundColor: "{colors.ink-red}"
    textColor: "{colors.ply-canary}"
    typography: "{typography.pill}"
    rounded: "{rounded.none}"
    width: "44pt"
    height: "40pt"
  menu-row:
    textColor: "{colors.typed}"
    typography: "{typography.interface}"
    rounded: "{rounded.row}"
    padding: "0 8pt"
    height: "24pt"
  speech-bubble:
    backgroundColor: "{colors.ply-white}"
    textColor: "{colors.typed}"
    typography: "{typography.body}"
    rounded: "{rounded.bubble}"
    padding: "7pt 10pt 7pt 17pt"
  panel:
    backgroundColor: "{colors.ply-pink}"
    rounded: "{rounded.panel}"
    width: "300pt"
  strip-frame:
    backgroundColor: "{colors.ply-canary}"
    textColor: "{colors.typed}"
    height: "332pt"
---

# Design System: Still Here

## Overview

**Creative North Star: "The While You Were Out Slip"**

Still Here's interior is office paper printed in one spot ink and filled in on a typewriter. Every ground is a carbonless ply that owns its whole region: the pink ply is the menu bar panel and the Appearance page, the white ply is Overview and the first launch, the canary ply is Schedule. The user's accent is the ink, and it prints everything the form itself says: the wordmark, caps labels, rules, pills, switches, outlines and SF Symbols. Everything the app fills in for you (the status, values, times, what the companion says) is typed in Courier Prime in a near-black. The printed/typed split is the whole system: if the form says it, it is ink; if the app wrote it, it is typed.

Density is that of a small paper form: thin ink rules separate facts instead of cards or grouped boxes, rows keep their positions while only values change, and a pixel companion stands at 3 pt per pixel on one baseline and speaks one dry line in a speech bubble beside it. The world refuses the grey-group, blue-toggle System Settings panel; nothing here is a rounded grey card, a blue control or a translucent material.

In the dark appearance ("carbon") every ply turns to the same carbon ground, each ink turns to a light tint of itself (72% of the way to white) so it keeps its hue at night, and typed text turns near-white.

**Key Characteristics:**
- One spot ink per screen, chosen by the user from five print inks; red is the default.
- Plies as whole grounds, never as tints or accent fills.
- Archivo condensed for printed words, Courier Prime for typed ones, SF Pro only for interface prose.
- Single thin rules instead of containers; square 1.5 pt ink frames where a thing must be boxed.
- Capsules for choices and actions; square corners for boxes on the form.
- Pixel companions in colour at 3 pt per pixel, always on one ground line.

## Colors

One spot ink on three coloured papers, with a typewriter near-black for everything filled in.

### Primary
- **Print Red** (ink-red): the default ink (stored as `peach` for saved settings). Prints every label, rule, pill, switch, outline and icon. Contrast as text: 6.27:1 on pink, 8.68:1 on white, 7.45:1 on canary.
- **The other inks**, offered in this order: **Print Blue** (ink-blue; 5.80 / 8.04 / 6.90:1), **Print Violet** (ink-violet, stored as `lilac`; 5.64 / 7.81 / 6.70:1), **Print Green** (ink-green, stored as `sage`; 5.83 / 8.08 / 6.93:1), **Print Black** (ink-black, stored as `graphite`; 10.30 / 14.28 / 12.25:1). Ratios are on pink / white / canary; every ink clears 4.5:1 on every ply.
- **Carbon tint** (ink-red-carbon for the default; the others follow the same formula): the ink mixed 72% toward white, used on carbon. 9.35 to 10.34:1 on carbon and 7.92 to 8.76:1 on the carbon bubble across all five inks.

### Neutral
- **Pink Ply** (ply-pink): the panel's ground and the Appearance page; also the moon and stars in the night scene.
- **White Ply** (ply-white): Overview, the first launch, and the speech bubble's fill.
- **Canary Ply** (ply-canary): Schedule; also the daytime sky in the companion scene.
- **Carbon** (carbon): every ground in the dark appearance; the bubble lifts to Carbon Bubble (carbon-bubble).
- **Typewriter Navy** (typed): everything the app fills in. 10.45:1 on pink, 14.48:1 on white, 12.42:1 on canary. On carbon it is typed-carbon (13.9:1).
- **Carbon Copy** (secondary): detail lines, hints, placeholders, shortcuts and axis numbers. 6.02 / 8.34 / 7.16:1 on the plies; secondary-carbon is 7.38:1 on carbon.
- **Strip papers** (strip-morning, ply-canary, strip-midday, strip-afternoon): the day's light on the Overview strip's frames, which are prints on the White Ply like the scene, not plies: #F8F0C2 at 09:00, canary at 11:00, #F5E28C at 13:00 and #F2D778 from 15:30, blended in between. Navy keeps 10.7:1 or more and Carbon Copy 6.2:1 or more on all of them. At night every frame is strip-carbon.

### Named Rules
**The One Ink Rule.** A screen is printed in exactly one ink, the user's accent. Hover tints and rules are that same ink at reduced opacity; no second hue ever appears in the chrome.

**The Whole-Ply Rule.** A ply is the ground of a whole region (the panel, a Settings page). Never use a ply colour as a tinted chip, badge or highlight inside another ply.

**The Printed/Typed Rule.** What the form prints is ink; what the app fills in is Typewriter Navy in Courier Prime. A status, value or time is never set in ink, and a label is never set in navy.

## Typography

**Display Font:** Archivo at width 62, weight 900 (with SF Pro Compressed Black)
**Label Font:** Archivo at width 75, weight 700 (with SF Pro Condensed Bold)
**Typed Font:** Courier Prime Regular and Bold (with Apple's Courier)
**Interface Font:** SF Pro, for prose hints, menu rows and errors only

**Character:** A condensed grotesque printed in caps does the form's talking; a typewriter face fills it in. Both are bundled under the SIL Open Font License in `packaging/Fonts` and copied into the app's Resources/Fonts by the bundle script; without them the SF fallbacks keep the same proportions.

### Hierarchy
- **Wordmark** (Archivo 62/900, 17 pt in the panel, 18 pt in the Settings title bar, tracking 2%): "STILL HERE" in ink, top left. The only display type in the app.
- **Headline** (Courier Prime Bold, 30 pt): the first launch's question and the welcome's headlines; its detail follows in Courier Prime 16 pt in Carbon Copy. Overview's status, under the strip, is Courier Prime Bold 22 pt over a 14 pt detail.
- **Status** (Courier Prime Bold, 16 pt): the panel's typed status line, one line, scaling down to 85% before truncating; its detail is Courier Prime 13 pt in Carbon Copy. Settings uses 14 pt bold for typed sub-statuses and about lines, 22 pt bold for first-launch step numbers.
- **Body / value** (Courier Prime, 13 pt): fact values and the bubble line (2 pt extra leading).
- **Field** (Courier Prime, 15 pt): what the user types into a field or time chip.
- **Small** (Courier Prime, 11 pt, tabular digits): workday rule ends, week-grid axis and "off" marks.
- **Label** (Archivo 75/700, 11 pt, caps, tracking 10% of size): every printed field label, with an optional SF Symbol in front at the same size, semibold, centred in a 16 pt column so stacked labels start on one edge, 5 pt gap. First-launch step titles use 12 pt.
- **Pill** (Archivo 75/700, 12 pt, caps, tracking 0.72 pt) and **Button / tab** (Archivo 75/700, 12.5 pt, caps, tracking 1 pt).
- **Interface** (SF Pro, 12.5 pt; 13 pt in menu rows; 12 pt in the panel's access notice): explanatory hints, the Settings and Quit rows, and printed errors.

### Named Rules
**The Caps-Are-Printed Rule.** Uppercase belongs to Archivo labels, pills, buttons and tabs, which are the form's printed parts. Typed text keeps the case it was written in.

**The One Display Rule.** The wordmark is the only display type. There is no form title, stamp or page heading above the content; the typed status is the headline.

## Layout

**The panel** is a 300 pt sheet. Its content edge is 14 pt (a 6 pt menu inset plus an 8 pt text inset), shared by the wordmark row, the rules and the menu rows. Reading order is fixed: a 40 pt header (wordmark left, switch right), a thin rule, the typed status and detail (3 pt apart), the Last nudge fact row, today's workday rule, the companion with its bubble, the Stop after pills while active (four presets in equal widths, 6 pt apart, under a 14 pt label line), a thin rule, then the Settings and Quit menu rows. The sheet has 6 pt of vertical padding; sections sit 8 to 12 pt apart.

**Settings** opens at 720 × 520 minimum. The wordmark and pill tabs live in the title bar beside the traffic lights (22 pt from wordmark to tabs, 4 pt between tabs), above a thin rule inset 20 pt. Pages are padded 36 pt left and right, 26 pt top, 28 pt bottom, capped at 880 pt wide, with 24 pt between sections. Rows are label-and-control lines: a 112 pt label column (120 pt for Nudge every), 16 pt to the hint or control, 12 pt of vertical padding, a thin rule under each. Schedule pairs its controls with a 280 pt week grid; Appearance pairs a full-width companion grid with a 296 pt ink-and-about column, stacking below that width.

**Overview** is the day's strip over its status: up to four frames 12 pt apart sharing the width (three when the page is under 780 pt wide), 332 pt tall, then, 20 pt down, the typed status on the left and the one Start or Stop button on the right. Last nudge, the workday rule and Stop after live in the panel only.

**The Row-Holds-Its-Place Rule.** State changes in place: rows keep their position and only values change. Sections that come and go (Stop after, the access notice) fade in and out rather than pushing others around with motion.

## Elevation & Depth

The system is flat. Paper sits on paper; depth comes from the ply colour of each region and from ink rules, never from shadows inside the content. The only shadow is the one macOS draws for the panel window, cast from the rounded sheet's own shape like a system menu. There are no materials, blurs or vibrancy in the interior.

**The Flat Paper Rule.** No shadow, glow or translucency inside a ply. If something needs to stand out, it gets ink: a fill, an outline or a rule.

## Shapes

Two families. **Capsules** for anything you choose or press: pills, buttons, tabs, the switch, the swatch rings (circles). **Square corners** for anything boxed on the form: weekday boxes, the access notice, the scene frame and the companion grid, all drawn as 1.5 pt ink outlines with no fill and no radius. The panel sheet itself takes 12 pt continuous corners like the Wi-Fi and Control Center menus; menu-row highlights take 6 pt; the speech bubble takes 10 pt with a left-pointing tail near its bottom.

Strokes have two weights: 1.5 pt for every outline (pills, buttons, switch, boxes, bubble, field underlines) and 1 pt for rules. Rules print at 38% of the ink (about 1.8 to 2.2:1 against the ply; they are dividers, not text) and at 70% with Increase Contrast.

**The Single Rule Rule.** Every divider is one thin rule. No double rules, no boxed cards, no grouped containers.

**The Dashed-Means-Wrong Rule.** A solid line is valid; a dashed line (3 on, 2 off) marks a typed value that can't be read, or a day that ends before it starts. The one other dash is the workday rule's untravelled remainder (3 on, 3 off at 55% ink).

## Components

### Buttons
Solid ink capsules, confident and printed.
- **Shape:** capsule, 32 pt tall, 16 pt horizontal padding, 1.5 pt ink outline.
- **Primary:** filled with ink, the label and optional 11 pt bold symbol in the ply colour (7 pt gap). One per region.
- **Outline:** no fill, ink label and outline; used for Cancel timer, Change…, Choose…, Quit.
- **Press:** scales to 96%. Focus uses the system focus ring on the capsule shape.

### Pills
- **Style:** 26 pt capsule with a 1.5 pt ink outline, ink caps label, 10 pt horizontal padding; in a row they share the width equally, 6 pt apart (28 pt tall for the access notice's Allow access…).
- **State:** only the chosen pill fills with ink, its label in the ply colour. Unchosen pills tint to about 11% ink under the pointer (a 0.12 s colour fade). Press scales to 96%.

### Tabs (Settings navigation)
- **Style:** pill tabs in the title bar after the wordmark: 30 pt capsules, 14 pt padding, an 11 pt semibold SF Symbol and a 12.5 pt caps label, 6 pt apart. No outline at rest.
- **State:** the chosen tab is solid ink with the page's ply colour as its label; others are ink text, tinting to 10% ink on hover. Changing page cross-fades over 0.18 s; nothing slides.

### Switch
- **Style:** 34 × 20 pt capsule with a 13 pt knob inset 3.5 pt. On: ink track, ply-coloured knob at the right. Off: outlined track, ink knob at the left. It flips with the snappy spring and is a real switch to VoiceOver.

### Fact Row
- An SF Symbol and caps label on the left, the typed value (Courier Prime 13 pt) on the right, a thin rule beneath; 7 pt above, 6 pt below. Long values truncate at the tail. Used for Last nudge.

### Paper Row (Settings)
- A 112 pt printed label column, then an SF Pro hint in Carbon Copy, then the control at the trailing edge, 12 pt vertical padding and a thin rule underneath (the last row in a group may drop it).

### Inputs / Fields
- **Typed field:** a caps label ("OR") then Courier Prime 15 pt on a 1.5 pt ink underline, 28 pt tall, no box; placeholder in Carbon Copy.
- **Time chip:** the same underline form for FROM / TO; while focused the underline thickens to 2 pt and the chip takes an 8% ink wash.
- **Error:** the underline turns dashed, and a Printed Error appears directly below the control: an SF exclamation-circle and SF Pro 12.5 pt text in ink, sliding down from the top edge with a fade.

### Weekday Boxes
- 44 × 40 pt square boxes with a 1.5 pt ink outline and 12 pt caps labels. Selected days fill with ink, label in the ply colour; unselected tint to 10% on hover.

### Week Grid
- Day labels in 11 pt caps in a 34 pt column; hour lines at 16% ink; work hours as solid ink bars; a day that ends before it starts as a dashed ink outline; "off" typed in 11 pt Carbon Copy; a 1.5 pt Typewriter Navy line for now on today's row; axis hours 00 / 06 / 12 / 18 / 24 below.

### Workday Rule
- Today's hours as a printed line between typed start and end times (11 pt): a 2 pt solid ink line for the part behind you, a 6 pt ink square for now, a dashed 55% ink line for the rest. Progress moves with the calm spring.

### Menu Rows
- Settings… and Quit Still Here at the panel's foot: SF Pro 13 pt in Typewriter Navy, shortcuts right-aligned in Carbon Copy, 24 pt tall, 8 pt padding, a 6 pt rounded 12% ink highlight under the pointer.

### Ink Frame (notices and scenes)
- A square 1.5 pt ink outline with no fill. Holds the access notice (a caps label with symbol, an SF Pro line, a filled pill; 10 pt padding), the brief Access granted line (shown for 2.4 s), the Overview strip's frames, the scene beside the access steps and the Appearance companion grid.

### Companion Grid and Ink Swatches (Appearance)
- **Companion grid:** every companion in one framed row of equal cells, 48 pt sprites over 11 pt caps names, separated by single thin rules, with no card chrome. The chosen cell fills with ink and its name turns to the ply colour; hover tints 10%; press scales to 98%. Only the chosen or hovered companion animates.
- **Ink swatches:** 30 pt ink circles named in 11 pt caps beneath; the chosen one gets a 1.5 pt ring in its own ink 4 pt out and an 800-weight name.

### Speech Bubble and Companion (signature)
The companion speaks the aside in a bubble beside it; this replaces any Message or From rows.
- **Bubble:** White Ply fill (Carbon Bubble at night), 1.5 pt ink outline, 10 pt corners, a 7 pt tail on the left edge pointing at the speaker near the bottom. Courier Prime 13 pt in Typewriter Navy, padded 17 pt left (clearing the tail), 10 pt right, 7 pt top and bottom.
- **Companion:** pixel art in its own colours at 48 pt, 16 pixels across, so one pixel is 3 pt. The bubble sits 12 pt to its right, its bottom 16 pt above the companion's baseline. The same scale and baseline hold in the panel, on Overview and in Appearance.
- **Scene (Appearance previews, Overview's access steps):** a two-colour print. By day a canary sky with a square ink sun that crosses as the workday goes by; at night an ink sky with a pink moon and twinkling pink stars. The companion stands on a 1.5 pt ground line; every element snaps to the 3 pt pixel cell. On carbon the sky turns to near-black and the sun to canary.
- **Motion:** the bubble pops in once when the line changes (each time the panel opens), scaling from 86% at its bottom-left with a fade on the snappy spring, and simply appears with Reduce Motion. The companion blinks every few seconds; stars twinkle and sea crests drift. Every loop stops with Reduce Motion or when ambient motion is off.
- **The companions:** cat, ghost, snail, bunny, penguin, duck, hamster, sprout, palm, mug and robot. The penguin, snail and robot replaced the frog, owl and dot in 0.6; a saved retired one loads as its successor.

### Day Strip (Overview)
- **Frames:** clocking in (the schedule's start, else the first moment Still Here saw the day; "Day off." on a day off), the latest stretches away, oldest first, and the present. While you are away the open stretch is the present; back at the Mac a last frame shows the time now and the whole wall so far, every stroke at 38%. A short day has fewer, wider frames, never an empty one. Each frame is a print in a square 1.5 pt ink frame: a 1.5 pt ground line 46 pt above the bottom, the companion at 48 pt standing on it, its bubble 18 pt above the line, and a typed 12 pt caption on the floor ("+45 nudges", "+7 so far, 61 today").
- **Time box:** Courier Prime Bold 13 in a square 1.5 pt ink box at the top-left ("13:10"). The frame under way reads "15:31–now" and fills with ink, its text in the paper's colour; the present at the Mac shows the time now, inked the same way.
- **Tally:** the companion's count of the nudges on the wall, the same strokes in every frame: groups of four 20 pt strokes 4.5 pt apart and a strike, 2 pt with round caps, each a little crooked (up to 3°); groups 26 pt apart, rows 28 pt apart, starting 13 pt in and 64 pt down; four rows at most, then "+N earlier" in 11 pt Carbon Copy. Strokes from earlier frames print at 38% ink, the frame's own batch in full.
- **Lines:** "Clocked in."; "Out? I’ll keep count." the first time away; "Long lunch." for 40 minutes or more begun between 11:30 and 14:00; "Coffee, I hope." when a coffee break began during it; "Here we go again." while it lasts; otherwise "Back soon, surely.", "Another one." or "Still counting.". The present at the Mac says "Welcome back.", "All quiet so far." before any stretch, "Off the clock." while Still Here rests, or "Coffee break." during one, over "61 nudges today".
- **Seasonal print:** pixel shapes on the 3 pt cell in the ink at 34%, kept clear of the time box, the tally, the bubble and the companion: snowflakes (December to February); a blossoming branch from the top-right corner (wood at 60%, blossoms at 40%), drifting petals and three tulips on the ground (March to May); butterflies and far-off birds (June to August); falling leaves, with a few fallen on the ground at 45% (September to November). The seasons turn round south of the equator, by the Mac's region.
- **Data:** the engine logs each stretch away, from the last real input to its return, with its nudges, and the moments coffee breaks begin. It keeps one day, starts afresh the next, and is saved as day.json in Application Support so a relaunch keeps the strip.

### Coffee Break
- **Schedule rows:** a Paper Row with the cup symbol and a switch; under it "At" with up to three time chips (each with a small ink cross to remove it, and an Add pill while there is room) and "For" with four 72 pt pills (10, 15, 20, 30 min). In the welcome the rows stay visible at 40% while the switch is off, as a preview.
- **In the panel:** while Still Here runs, a menu row above Settings…, "Coffee break (15 min)", ⌘B; during the break it reads "End coffee break". A break is a pause: the pointer stays put, the switch shows off, the status reads "On a coffee break" over "Resumes at 11:15", and the companion's asides come from a coffee pool of resting statements. Switching on ends the break early.
- **Notice:** when a scheduled break begins, a plain banner in the companion's name: "Cat is taking five too. Still Here pauses until 11:15."

### Welcome (first launch)
- **Window:** 880 × 560 on the White Ply, the Settings title bar with the wordmark and six step marks (done filled, current a 28 pt capsule, ahead outlined); a thin rule under it and over the bottom bar; the pink and canary plies show as two 4 pt edges along the foot, like the rest of a form set.
- **Sheets:** hello, access, hours, coffee, companion, done. Each types its headline (Courier Prime Bold 30), sets a 15 pt typed detail and printed fact rows in the left column, and has its own 300 × 380 scene on the right: the companion walking in at sunrise, the pointer tracing its square, the sun sweeping the workday, a steaming cup, the picked companion hopping, a sliver of menu bar with its icon ringed. The last sheet reads like a receipt of what was set.
- **Leaving:** Open Still Here (or Skip setup) folds a picture of the window into the menu bar item, where the app lives, and Settings opens with its tabs.

### Motion Vocabulary
- **Snappy** (spring 0.32 s response, 0.82 damping): switches, selections, the bubble.
- **Calm** (spring 0.45 s, 0.9 damping): state changes and sections appearing.
- **Quick** (ease-out 0.12 s): hover tints, colour only, so it survives Reduce Motion.
- **Page** (ease-in-out 0.18 s): Settings page cross-fade.
- **Typed status:** each time the panel opens, its two status lines type themselves in, one character every 24 ms in Courier Prime: the title first, then the detail, starting where the title ends. The rest of each line is laid out but clear, so no row moves while it types; the schedule runs out when a line is done. Under Reduce Motion the lines are simply there, and VoiceOver reads them whole.
- **Welcome:** the wordmark presses in letter by letter (from 170% with a blur, 45 ms apart); the plies' edges slide in; sheets move like paper being fed (70 pt with a fade, calm spring, the way you're going); each sheet's rows rise 12 pt into place 70 ms apart; scenes run their own short loops. Under Reduce Motion it all simply appears, and the window just fades away at the end.
- **Strip:** only the frame under way moves: its companion, its seasonal print (stepped: snow sinks and melts, petals drift, butterflies flutter, leaves sway down) and its newest stroke, which draws itself in eight steps every 2.4 s. Past frames hold still, and everything stands still under Reduce Motion or with ambient motion off.
- Numbers in the status detail roll when they change (macOS 14 and later). Everything animated checks Reduce Motion and stands still under it.

## Do's and Don'ts

### Do:
- **Do** print every label, rule, pill, switch, outline and symbol in the user's one ink, and type every filled-in value in Courier Prime in Typewriter Navy.
- **Do** give each region a whole ply: pink for the panel and Appearance, white for Overview and the first launch, canary for Schedule, carbon for all of them at night.
- **Do** separate facts with a single thin rule at 38% ink (70% with Increase Contrast).
- **Do** use capsules for choices and actions, and square 1.5 pt ink frames for boxed content.
- **Do** keep the companion at 3 pt per pixel on one baseline everywhere, with its aside in a speech bubble beside it.
- **Do** keep the panel at 300 pt with a 14 pt content edge, pills at 26 pt and buttons at 32 pt.
- **Do** keep all copy, labels and names in English.
- **Do** stop every looping animation under Reduce Motion, and let the bubble and the typed status simply appear.
- **Do** keep Overview to the day itself, the strip and one action; Last nudge, the workday rule and Stop after belong to the panel.

### Don't:
- **Don't** put a form title, slip heading or stamp in the panel, and don't add You, Every, Message or From fields.
- **Don't** use double rules; every divider is a single thin rule.
- **Don't** use grey grouped boxes, blue toggles, system-accent controls, translucent materials or shadows inside the content.
- **Don't** introduce a second ink on a screen, or use a ply colour as a tint inside another ply.
- **Don't** set typed values in Archivo or in ink, or set printed labels in Courier Prime.
- **Don't** redraw, rescale or recolour the pixel companions, or put them in cards.
- **Don't** use a dashed line for anything except an unreadable value, an inverted day, or the workday's remainder.
