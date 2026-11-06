---
target: lib/ui/screens/live_match_screen.dart
total_score: 27
max_score: 40
na_heuristics: 
p0_count: 0
p1_count: 2
target_identity: "file:C:\\Users\\mgorczynski2\\work\\vs\\lib\\ui\\screens\\live_match_screen.dart"
target_fingerprint: "sha256:9562a59b6b54d84ef0759eb6568aa494484da62626979eb969fd4d80615b007a"
target_path: "C:\\Users\\mgorczynski2\\work\\vs\\lib\\ui\\screens\\live_match_screen.dart"
timestamp: 2026-10-21T09-14-59Z
slug: lib-ui-screens-live-match-screen-dart
---
Method: design review only (detector not applicable, native platform)
Evidence: source reading only; no device render. Layout figures assume a 360x780 dp phone.

## Design Health Score

| # | Heuristic | Score | Key Issue |
|---|-----------|-------|-----------|
| 1 | Visibility of System Status | 2 | Points move the score. Receptions and attack attempts don't, and their only confirmation is the Recent events card below the fold. |
| 2 | Match System / Real World | 3 | The court is drawn from behind the baseline with standard P1-P6 positions. The quick-row abbreviations ("Opp att. err", "PA", "Err. ataq. rival") don't read like that. |
| 3 | User Control and Freedom | 3 | Undo always works and even reopens a set. It sits in the top-right corner, the hardest spot to reach with one thumb. |
| 4 | Consistency and Standards | 2 | An attack kill can be recorded three different ways, each with a different UI. Quick-row buttons change position when the serve changes sides. |
| 5 | Error Prevention | 3 | Scoring locks once a set is decided, impossible point types are filtered out, and ending a set asks for confirmation. Layout shifts still invite mis-taps. |
| 6 | Recognition Rather Than Recall | 3 | Inline hints, full labels in the sheets, and big jersey numbers on court. The quick rows rely on abbreviations. |
| 7 | Flexibility and Efficiency | 3 | Quick rows and tapping a player on court are real shortcuts. The cost is clutter. |
| 8 | Aesthetic and Minimalist Design | 2 | Around 22 tappable targets on one live surface, with duplicate paths competing. |
| 9 | Error Recovery | 3 | The undo snackbar names what was undone, and a disabled substitution button explains why. |
| 10 | Help and Documentation | 3 | Context-specific hints and descriptions for each reception rating. |
| **Total** | | **27/40** | **Acceptable (top of band)** |

Cognitive load: high (4 of 8 checks fail).
- Single focus: the scoreboard, court, two big buttons, 10 quick buttons, substitution and recent events all compete.
- Chunking: the quick rows show 5 buttons each, above the limit of 4.
- Minimal choices: the point-type sheet offers up to 7 options.
- Progressive disclosure: the quick rows repeat what the sheets already offer instead of replacing them.

## Design Specificity Verdict

My assessment: half of the screen is specific to this product. The court diagram is the authored part:
- It's drawn from behind the baseline with the net on top and the 3 m line marked.
- Jersey numbers are large and the server is marked.
- Tapping a player only offers what's possible right now: reception while receiving, attack or block otherwise.

No generic stats app has that. The controls below the court are stock Material:
- outlined buttons in Material green and red;
- a hard-coded Colors.indigo for attack attempts and Colors.amber.shade100 for the set-decided panel;
- standard cards.

The navy and gold brand colours appear only in the app bar. Any other score-keeping app could use the control area unchanged.

Detector scan: not applicable (native platform).

## Overall Impression

The data model behind this screen is excellent: it knows who is serving, whether a rally is in progress, and when a set is decided. The layout doesn't match that rigour. The most important controls start around 480 dp down a scrolling list, and they move between rallies. The biggest opportunity is a fixed control area at the bottom of the screen, in thumb reach, that never changes shape.

## What's Working

- The court is the interface. Tap a player and the sheet shows only what's possible: reception (rated 0-3) while receiving, otherwise kill, attack in play, attack error or block.
- Guardrails come from the rules. Point types are filtered by who is serving, the set locks when it's decided, substitutions are capped and disabled during a rally with the reason shown, and undo reopens a set ended by mistake.
- Recovery is explicit. The undo snackbar names what was undone, so a quick glance confirms the right thing was reversed.

## Priority Issues

[P1] The live controls are below the fold and move between rallies
- Why it matters:
  - On a 360x780 phone the stack is: scoreboard (~92 dp), court (~269 dp), hint plus reception button (~96 dp), +1 buttons (~64 dp), then both quick rows (~250 dp).
  - "Their point" sits entirely off-screen, so recording means scrolling with one thumb mid-rally.
  - The "Record reception" button is inserted only when the opponent serves, which pushes everything below it down about 72 dp.
  - The quick rows hide unavailable types: Ace appears or disappears, and so do Opp srv. err and Srv. error. The remaining buttons then slide into new slots. For example, "Opp att. err" moves from slot 4 to slot 3 when the serve changes.
  - Muscle memory, the main way a sideline user works, is reset every side-out.
- Fix:
  - Split the body: the scoreboard and court scroll if they must, and a fixed bottom panel holds +1 Us, +1 Them, Undo and the quick outcomes.
  - Keep every quick button in a fixed slot and disable the ones that don't apply instead of hiding them.
  - Show the reception prompt as a state on the court itself, not as an inserted button.
- Suggested command: /impeccable layout

[P1] Undo is out of thumb reach, and receptions and attack attempts get no feedback
- Why it matters:
  - The main recovery action is a small icon in the app bar's top-right corner, the hardest spot for a one-handed, standing user.
  - Recording a reception or attack attempt doesn't change the score, and its only trace is the Recent events card, several hundred dp below.
  - In a noisy hall the user can't tell whether the tap registered. They either tap again (double entry) or look away from the game to check.
- Fix:
  - After every recorded event, show a short snackbar with an Undo action, e.g. "Reception 3 - #7 Ana · Undo".
  - Add a light haptic tick on each record.
  - Put Undo in the new bottom panel.
- Suggested command: /impeccable harden

[P2] Three overlapping ways to record and too many choices
- Why it matters:
  - There are three paths to record a point:
    - the "+1 Team" button, then a sheet with up to 7 types, then a player picker;
    - a quick-row button, then a player picker;
    - tapping a player on court, then the action sheet.
  - The quick rows show 10 options at once (5 per row). Each path works, but together they make a helper hesitate over which one is "right", and they nearly double the visible targets.
- Fix: give each path one job.
  - Court tap: anything attributed to one of our players (reception, kill, attack in play, attack error, block).
  - Quick panel: outcomes that aren't our players' actions, such as opponent kill, block or ace, opponent errors, and Unknown.
  - "+1" buttons: either remove them or make each one a single tap for "Other / unknown".
- Suggested command: /impeccable distill

[P2] Labels can't be read at a glance
- Why it matters:
  - The quick-row labels are abbreviations ("Opp att. err", "Err. ataq. rival", "PA", "Otro err. rival") at 14 sp, in outlined buttons about 105 dp wide. The longer Spanish labels will wrap or squeeze.
  - On the court, the position label is a fixed 9 px and player names are 11 sp pills.
  - The team names that tell the two sides apart are titleSmall text that gets cut off with an ellipsis.
- Fix:
  - Use two columns instead of three in the quick rows, with a full short word plus an icon ("Ace", "Bloqueo", "Error saque").
  - Remove the P-labels on the court (rotation is already implied by the position) or make them 11 sp or larger.
  - Check every label in Spanish at 1.3x font scale.
- Suggested command: /impeccable clarify

[P2] Not robust enough for a real match
- Why it matters:
  - Nothing keeps the screen awake, so it dims or locks during timeouts and between sets.
  - There's no back-navigation guard, so a one-handed edge swipe or Android predictive back drops the user out to the dashboard mid-rally. The data survives, but it costs a rally.
  - Colours are hard-coded (usColor/themColor, Colors.amber.shade100, Colors.indigo, the court colours) instead of using theme colour roles. The Soft theme doesn't affect this screen, and a dark theme isn't possible.
- Fix:
  - Keep the screen awake while a match is live.
  - Intercept back navigation with an "exit live match?" confirmation, or require a deliberate action to leave.
  - Move the side, rating and court colours into the theme as named roles.
- Suggested command: /impeccable harden

## Persona Red Flags

Marta (coach, one-handed on the sideline):
- She wins a side-out, so the serve changes and the Ace / Opp srv. err buttons swap.
- She reaches for "Opp att. err" by memory and hits a different button.
- Undo is at the top right, so she has to shift her grip or use her other hand. Meanwhile the next rally has started.

Jordan (parent handed the phone mid-match, first time):
- Sees "+1 Mi equipo", two rows of abbreviated buttons and a court, with no single obvious "do this".
- Taps "Err. ataq. rival" without knowing whether it means our error or theirs. The row heading "Punto nuestro" is 14 sp and an easy-to-miss colour.
- Records a reception and nothing visible changes, so he taps again and records it twice.

Alex (coach who records every match):
- Wants each rally to take one tap. A kill from a quick-row button still opens the player picker (two taps), the same as tapping a player on court.
- Can't set a default action for the court tap, and has no gesture shortcuts (for example, a long press on a player for "kill").
- The screen locks during timeouts, so he has to unlock it again.

## Minor Observations

- Duplicated set number: the app bar shows "Set 2 · Rotation 3" while the scoreboard also shows "Set 2". The app bar could carry only the rotation, or the opponent's name.
- Duplicate reception path: "Record reception" does the same thing as tapping a court player, and only one of them is needed.
- Recent events card: about 5 dense rows at the bottom that a live user never reaches. It's better moved behind the history action or shown as a one-line "last event" strip.
- Overflow menu: "Finish match" sits in it even mid-set (it is confirmed). "End set" disappears when recording isn't possible, so the menu changes length.
- Set-decided panel: the amber card with a trophy icon is the screen's only emotional peak, but it's the same amber as the server highlight on the court, so the meaning collides.
- iOS: the app is designed for both platforms but has no iOS project yet. On iPhone, the edge-swipe back and Reduce Motion settings still need handling.

## Questions to Consider

- What if the court were the only way to record anything about our players, and the rest of the screen handled only outcomes they weren't involved in?
- Does a live screen need to scroll at all, or can everything that matters during a rally fit in the bottom half under the thumb?
- What would recording look like if the user never looked at the phone for more than one second per rally?
