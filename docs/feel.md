# Feel numbers

All of these live in `src/shared/Config`. **SB** means matched to Strikeborn's feel. **Godfall** means carried over from Godfall. **Ours** means a starting guess that needs a playtest.

## Dashes

| | Speed (studs/s) | Time | Cooldown | Source |
|---|---|---|---|---|
| Side | 185 down to 18.5, cubic out, about 28.6 studs | 0.475 s | 2 s | SB |
| Front | 165, 124 at 0.2 s, 82 at 0.325 s, 20 at the end | 0.653 s | 6 s | Godfall; the final 20 is ours |
| Back | 160, keeps 91% per frame, down to 10 | 0.49 s | 2 s, shared with side | Godfall |

- Side and back dashes follow the camera every frame and turn the body to face it for 0.5 s.
- A diagonal counts as a side dash. No input counts as forward.
- Holding dash fires again as soon as the cooldown ends.
- Jump cancels a front dash.

**Falling during a dash.** The upward force depends on where you started: 500 on the ground, 1500 off a ledge, 5000 with `AirHold`.

## Movestack

Attacking never touches the dash speed. Only the dash animation's weight changes, then it stops after 0.55 s.

| Case | Dash clip weight |
|---|---|
| Dash while attacking | 0.7 |
| Attack during a dash | 0.4 |
| Skill within 0.1 s of a dash | 0.01 |

## Ragdoll and fling cancel

A side or back dash gets you out, unless `EvasiveCooldown` is active. It ignores the dash cooldown. A side dash out of a fling also works through stun.

## Movement

| | Value | Source |
|---|---|---|
| Walk / run | 14 / 23.25 | SB |
| Running | Automatic when moving toward where the camera faces | SB |
| Backpedal | 1.5 slower | SB |
| Body lean | 0.005 rad per stud/s sideways | SB |
| Lean limit | 0.2 rad | Ours |
| Jump height | 7.2, minus 0.72 for each jump within 0.75 s of the last | SB |
| Jump lock | 2 s once height drops below 2.5 | SB |

## Parkour

| | Value | Source |
|---|---|---|
| Low vault | 17 forward and 15 up, then 25 and 5, 0.155 s each | SB |
| Medium vault | 16 forward and 18 up for 0.32 s | SB |
| Wall jump | 0.175 s cling, then 40 away, 35 forward, 25 up | SB |
| Wall jumps per airtime | 3, or 1 below about 38% health | SB |

## Lock-on (controller)

| | Value | Source |
|---|---|---|
| Range / cone | 70 studs, 60° | SB |
| Breaks at | 85 studs | SB |
| No correction within | 7° | SB |
| Turn speed cap | 150°/s sideways, 50°/s up and down | SB |

## Changed on purpose

- Adding a status again extends it to the later end time.
- The first jump after spawning is not counted as a quick jump.
- Letting go of the camera-facing hold keeps you facing the camera if shift-lock is on.
- Camera shake only moves the camera. It never rolls it.
