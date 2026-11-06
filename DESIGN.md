---
name: Volleyball Statistics
description: Calm, standard Material 3 tooling for youth coaches recording volleyball live from the sideline.
colors:
  deep-navy: "#0A1A4F"
  royal-blue: "#1E4FD8"
  amber-gold: "#FFB300"
  us-green: "#2E7D32"
  them-red: "#C62828"
  neutral-side: "#607D8B"
  attack-indigo: "#3F51B5"
  rating-error: "#C62828"
  rating-poor: "#EF6C00"
  rating-good: "#7CB342"
  rating-perfect: "#2E7D32"
  court-sand: "#FFCC80"
  front-zone: "#FFB74D"
  net-black: "#212121"
  server-highlight: "#FFECB3"
  server-ring: "#FF8F00"
  soft-grey: "#9E9E9E"
  soft-periwinkle: "#B8C6EA"
  soft-teal: "#78D2D9"
  hc-black: "#000000"
  hc-white: "#FFFFFF"
  signal-yellow: "#FFD600"
  hc-us-green: "#1B5E20"
  hc-them-red: "#A30000"
  hc-neutral-side: "#37474F"
  hc-attack-indigo: "#283593"
  hc-rating-poor: "#8F3A00"
  hc-rating-good: "#3D5A00"
  hc-front-zone: "#E6E6E6"
  surface: "#FFFBFE"
  surface-container: "#F3EDF7"
  on-surface: "#1C1B1F"
  on-surface-variant: "#49454F"
  outline: "#79747E"
  error: "#BA1A1A"
typography:
  display:
    fontFamily: "Roboto, system-ui, sans-serif"
    fontSize: "45px"
    fontWeight: 700
    lineHeight: 1.16
  headline:
    fontFamily: "Roboto, system-ui, sans-serif"
    fontSize: "24px"
    fontWeight: 700
    lineHeight: 1.33
  title:
    fontFamily: "Roboto, system-ui, sans-serif"
    fontSize: "16px"
    fontWeight: 500
    lineHeight: 1.5
    letterSpacing: "0.15px"
  body:
    fontFamily: "Roboto, system-ui, sans-serif"
    fontSize: "14px"
    fontWeight: 400
    lineHeight: 1.43
    letterSpacing: "0.25px"
  label:
    fontFamily: "Roboto, system-ui, sans-serif"
    fontSize: "12px"
    fontWeight: 500
    lineHeight: 1.33
    letterSpacing: "0.5px"
rounded:
  xs: "4px"
  sm: "6px"
  md: "10px"
  lg: "12px"
  full: "9999px"
spacing:
  xs: "4px"
  sm: "8px"
  md: "12px"
  lg: "16px"
  xl: "20px"
components:
  button-primary:
    backgroundColor: "{colors.royal-blue}"
    textColor: "#FFFFFF"
    rounded: "{rounded.full}"
    padding: "0 24px"
    height: "40px"
  button-primary-prominent:
    backgroundColor: "{colors.royal-blue}"
    textColor: "#FFFFFF"
    rounded: "{rounded.full}"
    height: "56px"
    width: "100%"
  button-outcome-us:
    textColor: "{colors.us-green}"
    rounded: "{rounded.full}"
    height: "36px"
    padding: "0 8px"
  button-outcome-them:
    textColor: "{colors.them-red}"
    rounded: "{rounded.full}"
    height: "36px"
    padding: "0 4px"
  card:
    backgroundColor: "{colors.surface}"
    rounded: "{rounded.lg}"
    padding: "12px"
  rating-tile:
    textColor: "#FFFFFF"
    rounded: "{rounded.lg}"
    height: "64px"
  player-tile:
    backgroundColor: "{colors.surface-container}"
    rounded: "{rounded.md}"
    height: "64px"
  input-outlined:
    textColor: "{colors.on-surface}"
    rounded: "{rounded.xs}"
    padding: "4px 12px"
  app-bar-classic:
    backgroundColor: "{colors.deep-navy}"
    textColor: "#FFFFFF"
  nav-bar-classic:
    backgroundColor: "{colors.deep-navy}"
    textColor: "{colors.amber-gold}"
  nav-bar-soft:
    backgroundColor: "{colors.surface-container}"
    textColor: "{colors.on-surface}"
  app-bar-high-contrast:
    backgroundColor: "{colors.hc-black}"
    textColor: "{colors.hc-white}"
  nav-bar-high-contrast:
    backgroundColor: "{colors.hc-black}"
    textColor: "{colors.signal-yellow}"
  card-high-contrast:
    backgroundColor: "{colors.hc-white}"
    rounded: "{rounded.lg}"
    padding: "12px"
---

# Design System: Volleyball Statistics

## Overview

**Creative North Star: "The Coach's Clipboard"**

This is a working tool, not a showpiece. It should feel like the clipboard a coach keeps on the bench: plain, dependable and always in the same place. The statistics and the court are the subject. The interface around them is standard Material 3, quiet enough that a parent picking up the phone mid-match recognises every control at once. Brand colour lives in the chrome (app bar, navigation bar, primary button). The working surface stays neutral, so the semantic colours (our side, their side, reception quality) are the only loud colours where data is recorded.

The density is that of a phone tool used standing up with one hand: generous touch targets (48–64 dp), single-column scrolling lists, and cards that group one idea each. Phones are locked to portrait; tablets (shortest side 600 dp and up) rotate freely. On wide landscape windows (720 dp and up) the live screen splits into two columns, and stat grids add columns every 160 dp. There's no decoration beyond the court diagram, which is the one illustrative element and the visual signature of the app.

Three themes ship as equal, user-selectable worlds. **Classic** carries the logo's navy, royal blue and gold. **Soft** swaps them for quiet grey, periwinkle and teal on a pale surface. **High contrast** is black on pure white, with black chrome, black outlines in place of tonal surfaces, and signal yellow for selection. All three share the same type, shape and layout, and green and red keep their meaning in each. High contrast swaps in darker versions of the side, rating and court colours that the theme carries as `StatColors`.

**Key Characteristics:**

- Standard Material 3 components with no custom imitations. Brand colours are applied through the theme.
- Brand colour in the chrome, semantic colour on the data, neutral surfaces everywhere else.
- Large, bold numerals for scores and stats. The labels stay quiet.
- The court diagram is the only illustration, and it is functional: it is the live input surface.
- Three first-class themes (Classic, Soft, High contrast). Semantic colours come from the active theme, never from constants.

## Colors

A restrained Material palette where colour encodes meaning (whose point, how good the reception) rather than decoration.

### Primary

- **Royal Blue** (Classic): the theme seed and primary role. Used for filled buttons such as "New match", "Start match" and "Resume", and for the default selection colour of Material controls.
- **Soft Grey** (Soft): the primary role in the Soft theme, paired with black text on top.

### Secondary

- **Amber Gold** (Classic): the secondary role. Used for the navigation bar's selected-item indicator and label, and the FAB background, with Deep Navy text on top. It echoes the "STATISTICS" wordmark in the logo.
- **Soft Periwinkle** (Soft): the navigation bar's selected-item indicator.

### Tertiary

- **Soft Teal** (Soft): the FAB background in the Soft theme.

### High Contrast

- **HC Black / HC White**: black is the primary role, app bar, navigation bar, text, icons, outlines and dividers. White is every surface: page, cards, sheets and dialogs. No tonal greys separate surfaces; a 1.5 px black outline does.
- **Signal Yellow**: selection and highlight only. The navigation indicator and selected label, selected chips and list rows, the primary container (active match card), the FAB, the in-progress badge, the server disc and the set-decided panel. Text on it is always black.
- **HC side and rating colours**: HC Us Green, HC Them Red, HC Neutral Side, HC Attack Indigo, HC Rating Poor and HC Rating Good are darker versions of the standard ones. Each carries white text at 7:1 or more (rating 0 and 3 reuse HC Them Red and HC Us Green).
- **HC court**: a white back zone, HC Front Zone grey for the attack zone, black lines, net and "3 m" label, black disc rings, and white name pills with a black outline.

### Brand Chrome

- **Deep Navy** (Classic): the app bar and navigation bar background, the launcher icon background, the native splash and the animated splash. It is the colour of the brand artwork in [assets/branding/splash.png](assets/branding/splash.png).

### Semantic: Sides

- **Us Green**: everything that belongs to our team, including our score, the "Our point" column, point events we won, and won matches.
- **Them Red**: everything that belongs to the opponent, including their score, the "Their point" column (which includes our errors), point events we lost, and lost matches.
- **Neutral Side** (blue-grey): events with no winner, such as substitutions.
- **Attack Indigo**: an attack that kept the ball in play, with no point to either side.

### Semantic: Reception Quality (0–3)

- **Rating Error** (0): ace or no playable second contact.
- **Rating Poor** (1): playable, but out of system.
- **Rating Good** (2): the setter can still attack, with limited options.
- **Rating Perfect** (3): on target, with all attack options. It shares its value with Us Green on purpose: perfect reception is "good for us".

### Court

- **Court Sand**: the back zone of the court diagram.
- **Front Zone**: the 3 m attack zone between the net and the attack line, one step deeper in tone.
- **Net Black**: the net band at the top of the court. White lines at 3 px and a white 1 px mesh are drawn over it.
- **Server Highlight / Server Ring**: the disc fill and ring that mark the player in P1 when we serve.

### Neutral

- **Surface**, **Surface Container**, **On Surface**, **On Surface Variant** and **Outline** are the Material 3 baseline neutrals. They are written out explicitly in the Soft scheme and derived from the Royal Blue seed in Classic. They carry backgrounds, list and sheet surfaces, body text, secondary text and input borders.
- **Error**: form validation only, such as an invalid jersey number, birth year or age range.

### Named Rules

**The Chrome-Only Brand Rule.** Navy and gold (or grey and periwinkle in Soft) belong to the app bar, the navigation bar, primary buttons and the FAB. They never mark data. Data colour is semantic.

**The Two Sides Rule.** Green means us, red means them, everywhere and in every theme. A colour that says "whose point" must never be reused for a different meaning.

**The Theme Owns Meaning Rule.** Side, rating, status and court colours come from `StatColors.of(context)` (or `sideColor(context, …)` / `ratingColor(context, …)`), never from hex constants in widgets, so every theme can tune them. Exported PDFs are the exception and always use the standard palette.

## Typography

**Display Font:** Roboto (the Material platform face, via the default `ThemeData`)
**Body Font:** Roboto
**Label/Mono Font:** Roboto

**Character:** There is one neutral family, used through the Material 3 type scale. Emphasis comes from weight and size on numbers, not from a second typeface.

### Hierarchy

- **Display** (700, 45px, 1.16): live scoreboard points, in the side colour.
- **Headline** (700, 24px, 1.33): the value in each stat card, and the reception rating digit.
- **Title** (500, 16px, 1.5): section titles ("Team statistics", "Player statistics"), panel headings, and selected-player titles in sheets. Sheet titles step up to titleLarge (22px).
- **Body** (400, 14px, 1.43): list content, dialog body text and table cells. Hints and secondary lines use bodySmall (12px).
- **Label** (500, 12px): navigation bar labels (600 when selected), stat card captions and court name pills (labelSmall, 11px).

### Named Rules

**The Numbers Speak Rule.** Scores, stat values and jersey numbers are the boldest text on any screen (700). Labels next to them stay at regular or medium weight and at smaller sizes.

**The Type Scale Only Rule.** Text uses `Theme.of(context).textTheme` roles. Fixed pixel sizes are reserved for numerals inside fixed-size shapes (court discs, rating tiles).

## Layout

- **Phone-first and single-column.** Screens are a `ListView` with 12–16 px padding on all sides. Related blocks are separated by 8–12 px gaps, and sections open with a 20 px top gap before their title.
- **Root navigation.** A five-destination Material bottom navigation bar: Home, Matches, Players, Teams, Settings. Each live, setup or detail screen is pushed on top of it as a full page route.
- **Wide windows.** In landscape at 720 dp and up the live match screen splits into two equal columns: scoreboard and court on one side, controls on the other.
- **Grids.** Stat grids add a column for every 160 dp of width (two at minimum) with 8 px gutters. Players on court and the bench use three equal columns with 8 px gutters. The live outcome buttons sit in two side-by-side columns (Our point left, Their point right, 12 px apart) of six stacked buttons with 8 px gaps.
- **Touch targets.** 48 dp minimum for every control, 52–56 dp for primary full-width actions, and 64 dp for rating tiles and player tiles. The one deliberate exception is the live outcome buttons: 36 dp tall with 8 dp gaps, so the whole live screen fits with less scrolling (the user chose this).
- **Pinned score.** On phones, once the full scoreboard scrolls half out of view, a one-line compact score slides in pinned to the top of the live screen. On wide windows the scoreboard sits fixed above the court column instead.
- **Court.** Drawn at an aspect ratio of 1.25, capped at 560 dp wide and centred. Player discs are sized at one seventh of the court width, between 44 and 68 dp.
- **Sheets over pages for live input.** Recording actions open modal bottom sheets with a drag handle and safe area insets, so the score and court stay in context.

## Elevation & Depth

The system is flat and tonal. Surfaces separate through Material 3 tonal containers (surface, surface container, primary container) rather than shadows. Cards use Material's default resting elevation and nothing higher. Bottom sheets and dialogs take the platform's standard modal elevation. In High contrast, cards drop to elevation 0 and separate with a 1.5 px black outline, and dialogs take a 2 px black outline.

### Shadow Vocabulary

- **Court player lift** (Material elevation 3): only on the player discs in the court diagram, so the tappable players read as physical tokens on the court.

### Named Rules

**The Only Tokens Lift Rule.** The only thing that casts a deliberate shadow is a player on the court. Everything else is depth through tone.

## Shapes

- **Stadium buttons:** standard Material filled, tonal, outlined and text buttons keep their full pill radius.
- **12 px rounded rectangles** for anything bespoke and tappable: rating tiles, player action rows, the court's clipped corners and cards.
- **10 px** for the on-court player tiles in pickers.
- **6 px** for the small name pills under court discs.
- **4 px** for outlined inputs and dropdown filters (Material default).
- **Circles** for the player discs on court (2 px dark ring, or an amber ring for the server) and for event avatars in lists (28 px).
- Borders appear only on outlined buttons, inputs and court discs. Outlined outcome buttons take a 1 px border in their side colour, and player action rows take a 1.5 px border on a 10% tint of their colour.

## Components

### Buttons

Plain Material 3 buttons, made larger where the sideline needs it.

- **Shape:** full pill (Material default).
- **Primary:** a filled button in the theme's primary colour. Main actions span the full width at 52–56 dp ("New match", "Start match", "Set up set N").
- **Outcome (outlined):** a side-coloured border and text, 36 dp tall (layout height, not padded to 48), 8 px horizontal padding, stacked in the Our point / Their point columns. Every outcome keeps its slot. One that is impossible right now (for example an ace when the other side serves) is disabled, never hidden, so buttons never move between rallies.
- **Secondary:** outlined buttons for alternatives such as "Finish match" next to "Set up next set", and text buttons for tertiary links such as "View all" or "No player".
- **Disabled:** Material defaults. On the navy app bar, disabled icons are set to 38% white so they stay visible.

### Cards / Containers

- **Corner Style:** 12 px (Material default).
- **Background:** the theme surface. Highlighted cards use primary container (for example the active match card on Home).
- **Shadow Strategy:** default resting elevation only (see Elevation & Depth).
- **Internal Padding:** 12 px for stat cards and 16 px for panels.

### Stat Card

A bold headline value with a small caption below it, aligned left, laid out in a responsive grid. This is the main unit of every statistics screen.

### Inputs / Fields

- **Style:** Material outlined text fields and dropdown filters with a 4 px radius. Labels float.
- **Error:** the Material error colour, with a plain-language message under the field (for example "Enter a number from 0 to 99").

### Navigation

- **Classic:** a Deep Navy bar with icons and labels at 70% white. The selected item gets an Amber Gold indicator pill, a Deep Navy icon and a gold label at weight 600.
- **Soft:** a Surface Container bar with an On Surface Variant icon. The selected item gets a Soft Periwinkle indicator pill and an On Surface label at weight 600.
- **High contrast:** a black bar with white icons and labels at weight 500. The selected item gets a Signal Yellow indicator pill, a black icon and a yellow label at weight 700.
- **App bar:** Deep Navy with white text in Classic, Surface Container with On Surface text in Soft, and black with white text in High contrast. Titles are aligned left.

### Bottom Sheets

Modal, scroll-controlled, with a drag handle and safe area insets. Content has 16 px side padding, a titleLarge heading (in the side colour for point-type sheets), then full-width options at least 52 dp tall.

### Reception Rating Tile

A solid fill in the rating colour, with a white bold digit and a white caption. There are two forms: a compact form (64 dp tile, 24px digit, 11px caption, laid out four in a row) and a full form (a row with a displaySmall digit, then the title and description). Unavailable full tiles drop to 35% opacity.

### Court Diagram (signature)

Our half court seen from behind the baseline, with the net at the top. Sand back zone, deeper front zone, white boundary and 3 m line, black net with white mesh, and a white "3 m" label. Players are white elevated discs showing the jersey number and position, with a name pill underneath. The serving player in P1 gets a highlight fill, a ring and a small ball badge (amber in Classic and Soft, Signal Yellow with a black ring in High contrast). Classic and Soft draw the court the same way. High contrast uses its own court colours (see Colors).

Tapping a disc records an action for that player. Long-pressing opens the "Swap positions" sheet, which corrects a wrong lineup by trading two on-court players' positions; it is confirmed with a snackbar that has an Undo action.

### Voice Button (live screen, Android)

The one FAB in the app: a standard Material FAB at bottom-right, used push-to-talk. Press shows a small spinner until the recogniser is listening, then a "graphic_eq" icon and a 1.15× scale; releasing sends the words. While held, an inverse-surface stadium pill to its left shows the words as they are recognised. The list gets 88 dp of bottom padding so the button never covers a control. Results come back as one snackbar with a check or error icon per command and an Undo action.

### Scoreboard

A single card with three columns: our name and points in Us Green, the set number and set score in the middle, and the opponent in Them Red. A small ball icon marks the serving side.

The **compact** form is a flat bar on Surface Container with a bottom outline (no shadow): our name and points on the left, "Set N · sets" in the middle, and the opponent's points and name on the right. Points use headlineSmall bold in the side colours, and both point values sit next to the centre. It slides in over 180 ms (easeOutCubic), and instantly when the system turns animations off.

## Do's and Don'ts

### Do:

- **Do** use stock Material 3 components and theme them through `ColorScheme` and component themes in [lib/ui/theme.dart](lib/ui/theme.dart).
- **Do** design and check every screen in the Classic, Soft and High contrast themes.
- **Do** keep text and icons pure black (or white on black chrome) in High contrast, and mark selection with Signal Yellow plus a weight change, never with colour alone.
- **Do** keep green for "us" and red for "them" in every chart, button, avatar and list badge.
- **Do** keep touch targets at 48 dp or more. Rating tiles and player tiles are 64 dp. The live outcome buttons are the only exception (36 dp).
- **Do** make the number the boldest element in any stat or score display.
- **Do** use bottom sheets for live recording choices, so the score and court stay in view.

### Don't:

- **Don't** use navy, gold, periwinkle, teal or signal yellow to encode data. They are chrome and selection only.
- **Don't** add shadows to cards, panels or buttons beyond Material's defaults. Only court player discs lift.
- **Don't** introduce a second typeface or decorative illustrations. The court diagram is the only illustration.
- **Don't** reuse Them Red for warnings or Us Green for success messages unrelated to a side. Use the Material error and tonal roles.
- **Don't** place small white text on Rating Good or Rating Poor fills. Keep white text there bold and large (18px or more) to stay legible.
