# Voice command test: one set, 25–10

A scripted set for checking voice recognition end to end on a phone. The whole set is recorded **by voice only**: receptions, attacks, how each rally ends, the substitution, the position swaps, undo and ending the set. If every press is recognised, the app ends on exactly the score, rotation and statistics listed below.

The same script runs automatically in [test/voice_scenario_test.dart](test/voice_scenario_test.dart) (English and Spanish), so the expected numbers below are what the app logic produces.

## 1. Setup

1. **Premium:** voice commands need Premium (or a `FAKE_BILLING` test build), with Settings › Voice commands › Voice recognition on.
2. **Offline speech pack:** the app downloads it when needed, or install it for the app language in Android Settings.
3. **Language:** the recogniser listens in the **app language** (Settings › Language). Use the **EN** column with the app in English, or the **ES** column with the app in Spanish.
4. **Team:** create a team with these 7 players. Names don't matter; jersey numbers do: **10, 5, 11, 9, 15, 3, 23**.
5. **New match:** default rules (to 25), opponent any name. **First serve: our team.**
6. **Starting rotation:**

| Zone  | Where                     | Player  |
| ----- | ------------------------- | ------- |
| P1    | Back right (serves first) | **#10** |
| P2    | Front right, at the net   | **#5**  |
| P3    | Front centre, at the net  | **#11** |
| P4    | Front left, at the net    | **#9**  |
| P5    | Back left                 | **#15** |
| P6    | Back centre               | **#3**  |
| Bench | —                         | **#23** |

## 2. The voice commands

Player first, then what happened. For the opponent, English puts **their** in front, Spanish puts **rival** after.

| Button                         | EN                                                     | ES                                                        |
| ------------------------------ | ------------------------------------------------------ | --------------------------------------------------------- |
| Reception                      | `10 value 2` · `10 good` (perfect 3 · good 2 · poor 1) | `10 valor 2` · `10 buena` (perfecta 3 · buena 2 · mala 1) |
| Reception error (they serve)   | `10 error`                                             | `10 error`                                                |
| Attack in play                 | `9 in play`                                            | `9 sigue`                                                 |
| Kill · Att. error              | `9 kill` · `9 error`                                   | `9 punto` · `9 error`                                     |
| Block (one or more)            | `9 block` · `9 15 block`                               | `9 bloqueo` · `9 15 bloqueo`                              |
| Other error (ours)             | `10 fault`                                             | `10 falta`                                                |
| Ace · Srv error (serving team) | `ace` · `serve error`                                  | `ace` · `error de saque`                                  |
| Their kill · their block       | `their kill` · `their block`                           | `punto rival` · `bloqueo rival`                           |
| Their att. error · other error | `their error` · `their fault`                          | `error rival` · `falta rival`                             |
| Opp block out                  | `block out`                                            | `bloqueo fuera`                                           |
| Substitution (out, in)         | `change 3 for 23`                                      | `cambio 3 por 23`                                         |
| Position swap                  | `swap 15 9`                                            | `intercambio 15 9`                                        |
| Undo · End set (once won)      | `undo` · `end set`                                     | `deshacer` · `fin de set`                                 |

`ace`, `serve error` and a player's `error` depend on the moment: an ace or serve error belongs to whoever is serving, and `10 error` is a reception error while they serve and nobody has received yet, otherwise an attack error. Extra words are ignored, so the old long forms (`reception 10 value 2`, `player 9 attack no point`) still work.

- **One press per item:** each `code` item is **one press of the mic button**. Hold, wait for the beep and the wave icon, speak, release.
- **Several commands in one press:** a whole rally can go in one press: `10 value 2 9 in play 15 in play`.
- **Half-heard on purpose (»):** `say` » **tap** means the press is deliberately incomplete. The app opens the reception sheet instead of failing; tap what's in bold.
- **After every step:** check that the snackbar shows a ✓ for each command and that the score matches the **Score after** column. On a mismatch, say `undo` / `deshacer` and repeat.
- **Top bar:** "Rotation" in the **Top bar shows** column is what the top bar should read _before_ the rally.

## 3. The set

| #   | Serving  | Top bar shows      | Say (EN)                                          | Say (ES)                                                             | Score after |
| --- | -------- | ------------------ | ------------------------------------------------- | -------------------------------------------------------------------- | ----------- |
| 1   | Us · #10 | Set 1 · Rotation 1 | `ace`                                             | `ace`                                                                | **1–0**     |
| 2   | Us · #10 | Rotation 1         | `9 in play 11 kill`                               | `9 sigue 11 punto`                                                   | **2–0**     |
| 3   | Us · #10 | Rotation 1         | `serve error`                                     | `error de saque`                                                     | **2–1**     |
| 4   | Them     | Rotation 1         | `15 value 3 9 kill`                               | `15 valor 3 9 punto`                                                 | **3–1**     |
| 5   | Us · #5  | Rotation 2         | `11 block`                                        | `11 bloqueo`                                                         | **4–1**     |
| 6   | Us · #5  | Rotation 2         | `ace`                                             | `ace`                                                                | **5–1**     |
| 7   | Us · #5  | Rotation 2         | `their kill`                                      | `punto rival`                                                        | **5–2**     |
| 8   | Them     | Rotation 2         | `ace`                                             | `ace`                                                                | **5–3**     |
| 9   | Them     | Rotation 2         | `3 error`                                         | `3 error`                                                            | **5–4**     |
| 10  | Them     | Rotation 2         | `10 value 2 9 in play 15 in play`, then `9 kill`  | `10 valor 2 9 sigue 15 sigue`, then `9 punto`                        | **6–4**     |
| 11  | Us · #11 | Rotation 3         | `their error`                                     | `error rival`                                                        | **7–4**     |
| 12  | Us · #11 | Rotation 3         | `9 15 block`                                      | `9 15 bloqueo`                                                       | **8–4**     |
| 13  | Us · #11 | Rotation 3         | `3 error`                                         | `3 error`                                                            | **8–5**     |
| 14  | Them     | Rotation 3         | `serve error`                                     | `error de saque`                                                     | **9–5**     |
| 15  | Us · #9  | Rotation 4         | `ace`                                             | `ace`                                                                | **10–5**    |
| 16  | Us · #9  | Rotation 4         | `3 in play their fault`                           | `3 sigue falta rival`                                                | **11–5**    |
| 17  | Us · #9  | Rotation 4         | `block out`                                       | `bloqueo fuera`                                                      | **11–6**    |
| 18  | Them     | Rotation 4         | `5 value 3 10 kill`                               | `5 valor 3 10 punto`                                                 | **12–6**    |
| 19  | Us · #15 | Rotation 5         | `10 fault`                                        | `10 falta`                                                           | **12–7**    |
| 20  | Them     | Rotation 5         | `9 value 1 10 in play their block`                | `9 valor 1 10 sigue bloqueo rival`                                   | **12–8**    |
| 21  | Them     | Rotation 5         | `reception 11 value 2`, then `3 kill`             | `recepción 11 valor 2`, then `3 punto`                               | **13–8**    |
| 22  | Us · #3  | Rotation 6         | `swap 15 9`, `swap 15 9`, `5 kill`, `undo`, `ace` | `intercambio 15 9`, `intercambio 15 9`, `5 punto`, `deshacer`, `ace` | **14–8**    |
| 23  | Us · #3  | Rotation 6         | `5 in play 11 in play 10 kill`                    | `5 sigue 11 sigue 10 punto`                                          | **15–8**    |
| 24  | Us · #3  | Rotation 6         | `their error`                                     | `error rival`                                                        | **16–8**    |
| 25  | Us · #3  | Rotation 6         | `serve error`                                     | `error de saque`                                                     | **16–9**    |
| 26  | Them     | Rotation 6         | `15 value` » **3 Perfect**, then `11 kill`        | `15 valor` » **3 Perfecta**, then `11 punto`                         | **17–9**    |
| 27  | Us · #10 | Rotation 1         | `9 kill`                                          | `9 punto`                                                            | **18–9**    |
| 28  | Us · #10 | Rotation 1         | `5 11 block`                                      | `5 11 bloqueo`                                                       | **19–9**    |
| 29  | Us · #10 | Rotation 1         | `ace`                                             | `ace`                                                                | **20–9**    |
| 30  | Us · #10 | Rotation 1         | `their kill`                                      | `punto rival`                                                        | **20–10**   |
| 31  | Them     | Rotation 1         | `3 good 9 in play 5 kill`                         | `3 buena 9 sigue 5 punto`                                            | **21–10**   |
| 32  | Us · #5  | Rotation 2         | `11 kill`                                         | `11 punto`                                                           | **22–10**   |
| 33  | Us · #5  | Rotation 2         | `change 3 for 23`, then `ace`                     | `cambio 3 por 23`, then `ace`                                        | **23–10**   |
| 34  | Us · #5  | Rotation 2         | `player 23 attack no point 9 kill`                | `jugador 23 ataque sin punto 9 punto`                                | **24–10**   |
| 35  | Us · #5  | Rotation 2         | `9 kill`                                          | `9 punto`                                                            | **25–10**   |

After rally 35 the app shows "Team won set 1 (25–10)" and locks scoring. Say **`end set`** / **`fin de set`**: the set ends and the mic disappears. Then tap **Finish match** (or check stats first from ⋮ › Statistics).

### What you should see along the way

- **Rally 8:** `ace` while they serve records an **opponent** ace.
- **Rally 9:** "Reception 0 (Error)": they serve and nobody has received yet, so `3 error` is a reception error. The point goes to them.
- **Rally 10:** the first press shows three ✓ in the snackbar: the reception and two attacks in play.
- **Rally 13:** we serve, so `3 error` is an attack error.
- **Rally 22:** each swap shows "Position swap: #15 … ↔ #9 …". The kill adds a point (15–8), and `undo` shows "Undone: Attack kill – #5 …" (back to 14–8).
- **Rally 26:** "15 value" has no rating, so the reception sheet opens with #15 already selected. Tap **3**; the snackbar then shows the recorded reception.
- **Rally 33:** the substitution button shows **(1/6)**, and #23 is now in the back-left (P5) circle.
- **Quick checks** (optional; each ends with nothing recorded):
  - Rally 1: "10 value 2" / "10 valor 2" → "Reception only while the opponent serves".
  - Rally 4, after the reception: "15 value 3" again → "Reception only while the opponent serves" (one reception per rally).
  - Any rally: "kill" / "punto" alone → the player picker opens. Dismiss it → "Not recorded".
  - Any rally: "change 3 for 50" / "cambio 3 por 50" → the substitution sheet opens (there's no #50 on the bench). Dismiss it → "Not recorded".
  - Before rally 35: "end set" / "fin de set" → "The set isn't won yet".
  - A lone "9" → `Didn't understand "9"`.
  - Any rally: "fifty in play" / "cincuenta sigue" → records an attack by **#15**: there's no #50, and #15 is the only fifteen/fifty sound-alike on court. Then say `undo`.

## 4. Expected statistics

Open ⋮ › Statistics, or Matches › this match. **Whole match** and **Set 1** show the same numbers.

### Team statistics

| Stat                       | Value                                     |
| -------------------------- | ----------------------------------------- |
| Sets W–L                   | 1–0 (after End set)                       |
| Points W–L                 | 25–10                                     |
| Attack kills               | 12                                        |
| Attacks                    | 22                                        |
| Attack errors              | 1                                         |
| Attack % (kills ÷ attacks) | 54.5%                                     |
| Block points               | 3                                         |
| Service aces               | 6                                         |
| Service errors             | 2                                         |
| Reception errors           | 1                                         |
| Receptions                 | 8                                         |
| Positive reception         | 75.0%                                     |
| Perfect reception          | 37.5%                                     |
| Avg reception (0–3)        | 2.00                                      |
| Reception quality          | 66.7%                                     |
| Substitutions              | 1                                         |
| Set duration               | Real elapsed time (first point → End set) |

**Points we gave away: total 6**

- Service errors: 2
- Attack errors: 1
- Reception errors: 1
- Other errors: 1
- Their ace: 1

**Points the opponent gave us: total 10**

- Service errors: 1
- Attack errors: 2
- Other errors: 1
- Our aces: 6

The opponent's 10 points add up: 5 from our errors, plus 2 opponent kills, 1 opponent block, 1 opponent ace and 1 block out.

Our 25 points add up: 12 kills, 3 blocks, 6 aces and 4 opponent errors.

### Player statistics

| Player | Pts | K   | Att | AE  | K%    | B   | A   | SE  | Rec | Perf%  | Pos%   | Avg  | Q%     |
| ------ | --- | --- | --- | --- | ----- | --- | --- | --- | --- | ------ | ------ | ---- | ------ |
| #3     | 2   | 1   | 3   | 1   | 33.3% | 0   | 1   | 1   | 2   | 0.0%   | 50.0%  | 1.00 | 33.3%  |
| #5     | 4   | 1   | 2   | 0   | 50.0% | 1   | 2   | 0   | 1   | 100.0% | 100.0% | 3.00 | 100.0% |
| #9     | 7   | 5   | 8   | 0   | 62.5% | 1   | 1   | 0   | 1   | 0.0%   | 0.0%   | 1.00 | 33.3%  |
| #10    | 4   | 2   | 3   | 0   | 66.7% | 0   | 2   | 1   | 1   | 0.0%   | 100.0% | 2.00 | 66.7%  |
| #11    | 5   | 3   | 4   | 0   | 75.0% | 2   | 0   | 0   | 1   | 0.0%   | 100.0% | 2.00 | 66.7%  |
| #15    | 1   | 0   | 1   | 0   | 0.0%  | 1   | 0   | 0   | 2   | 100.0% | 100.0% | 3.00 | 100.0% |
| #23    | 0   | 0   | 1   | 0   | 0.0%  | 0   | 0   | 0   | 0   | –      | –      | –    | –      |

**Points don't match the team kills + blocks + aces:** player points add up to 23, not 21. Both blockers get credit for a double block (rallies 12 and 28), while the team counts each block once (3).

### Extra per-player checks (Players › player)

The player screen counts completed matches only, so check it after **Finish match**. If you have other completed matches, those add to these numbers.

| Player | Serves | Aces | Service errors | Reception ratings (0 / 1 / 2 / 3) |
| ------ | ------ | ---- | -------------- | --------------------------------- |
| #3     | 4      | 1    | 1              | 1 / 0 / 1 / 0                     |
| #5     | 7      | 2    | 0              | 0 / 0 / 0 / 1                     |
| #9     | 3      | 1    | 0              | 0 / 1 / 0 / 0                     |
| #10    | 7      | 2    | 1              | 0 / 0 / 1 / 0                     |
| #11    | 3      | 0    | 0              | 0 / 0 / 1 / 0                     |
| #15    | 1      | 0    | 0              | 0 / 0 / 0 / 2                     |
| #23    | 0      | 0    | 0              | 0 / 0 / 0 / 0                     |

Serves add up to 25: one per rally we served, credited to whoever was in P1. #10's other error from rally 19 appears under **Points we gave away › Other errors**.

### Set 1 only: point history and rotations

Select the **Set 1** chip. The bottom of the screen shows:

- **Point history:** our score numbers on the top row and theirs below, one column per point. Runs of 3 or more in a row are tinted.
  - **Tinted runs, our numbers:** 3–5, 6–8, 9–11, 13–16, 17–20, 21–25.
  - **Tinted runs, their numbers:** 2–4.
  - **Longest run:** us 5 (rallies 31–35, 21–10 → 25–10), them 3 (rallies 7–9, 5–1 → 5–4).
  - The point-by-point sequence (W = us, L = them): W W L W W W L L L W W W L W W W L W L L W W W W L W W W W L W W W W W.

| Rot | P1  | Won | Lost | +/– |                                                       |
| --- | --- | --- | ---- | --- | ----------------------------------------------------- |
| 1   | #10 | 7   | 2    | +5  | **Best rotation** (highest +/–; ties go to more won)  |
| 2   | #5  | 7   | 3    | +4  |                                                       |
| 3   | #11 | 3   | 1    | +2  |                                                       |
| 4   | #9  | 3   | 1    | +2  |                                                       |
| 5   | #15 | 1   | 2    | –1  | **Worst rotation** (lowest +/–; ties go to more lost) |
| 6   | #3  | 4   | 1    | +3  |                                                       |

## 5. Voice coverage

| Voice command                                          | Rallies                                          |
| ------------------------------------------------------ | ------------------------------------------------ |
| Reception, every value 0–3                             | 9 (0), 20 (1), 10 · 21 · 31 (2), 4 · 18 · 26 (3) |
| Reception: `N value R`                                 | 4, 10, 18, 20                                    |
| Reception: `N good` (rating as a word)                 | 31                                               |
| Reception error: `N error` while they serve            | 9                                                |
| Reception: `reception N value R` (long form)           | 21                                               |
| Reception without rating, finished on the sheet        | 26                                               |
| Attack in play: `N in play`                            | 2, 10, 16, 20, 23, 31                            |
| Attack in play: `player N attack no point` (long form) | 34                                               |
| Kill: `N kill`                                         | 2, 4, 10, 18, 21, 22, 23, 26, 27, 31, 32, 34, 35 |
| Attack error: `N error` while we serve                 | 13                                               |
| Block: `N block` · two blockers `N N block`            | 5 · 12, 28                                       |
| Other error: `N fault`                                 | 19                                               |
| Ace (ours · theirs)                                    | 1, 6, 15, 22, 29, 33 · 8                         |
| Serve error (ours · theirs)                            | 3, 25 · 14                                       |
| `their kill` · `their block`                           | 7, 30 · 20                                       |
| `their error` · `their fault`                          | 11, 24 · 16                                      |
| `block out`                                            | 17                                               |
| `change N for N`                                       | 33                                               |
| `swap N N` · `undo`                                    | 22                                               |
| `end set`                                              | After rally 35                                   |
| Several commands in one press                          | 2, 4, 10, 16, 18, 20, 23, 31, 34                 |
| Misheard teen/ten (`fifty` → #15)                      | Quick checks                                     |

No button is needed during the set; only the half-heard press in rally 26 opens a sheet on purpose.
