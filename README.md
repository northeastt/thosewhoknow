# BG framework: client

The client side of a battlegrounds framework for Roblox (R6). Players own their own movement, so dashes and movestacks respond instantly. The server owns combat.

The feel is modelled on Strikeborn. The code is written from scratch, and none of Strikeborn's source, animations or sounds are included.

**Status:** the rules are tested, and the controllers have been run on a rig in Studio's Edit mode. Nothing has been playtested yet.

## Where things are

| Folder | What is in it |
|---|---|
| `src/shared/Config` | Every number you would tune |
| `src/shared/Rules` | Plain functions that decide things: can I dash, how fast, which direction |
| `src/shared/Motion` | Things that move a body: the mover, flings, ragdolls |
| `src/client` | Controllers that connect input, rules, motion and animation |
| `src/server` | Collision groups and ragdoll joints |
| `tests` | Checks for the rules |

Good places to start reading:

- **Side dash and movestack:** `client/Dash.luau`, `Rules/DashRules.luau`, `Config/Dash.luau`
- **Running, jumping, landing, body lean:** `client/Locomotion.luau`, `Rules/MoveRules.luau`
- **Vaults and wall jumps:** `client/Parkour.luau`
- **Lock-on camera:** `client/LockOn.luau`, `Rules/AimRules.luau`
- **What each key does:** `client/Actions.luau`, `Config/Input.luau`

## How it fits together

`init.client` starts one `Session` per spawn. The session builds a `Character` (humanoid, root, animations, statuses) and hands it to each controller.

- **Statuses** say what a character can do right now, such as `Stunned` or `DashLock`. Local ones have a timer. Server ones are attributes on the character named `Status_<Name>`.
- **One mover per body.** Starting a new push replaces the old one, so a knockback always ends a dash.
- **Outbox** numbers every message for the server. Nothing is sent yet: connect `outbox.Sent` to your networking.

The server is expected to set these statuses:

`Attacking`, `Skill`, `Stunned`, `Ragdolled`, `Flung`, `EvasiveCooldown`, `AirHold`, `Rooted`, `NoTurn`, `ForceTurn`, `NoSprint`, `NoJump`, `NoSideDash`, `WalkSpeedOverride`, `WalkSpeedBonus`

## Setup

With Rojo, serve `default.project.json`. Without it, copy the folders to the places listed in that file.

Animations go in `ReplicatedStorage.Assets.Animations.<Style>.<Group>.<Name>`, with `Default` as the fallback style:

- `Movement`: Idle, Walk, Run, Fall, Jump, Land, LandHeavy, VaultLow, VaultMedium, WallJumpLeft, WallJumpRight
- `Dash`: Left, Right, Forward, Back, and optionally AttackLeft and AttackRight

Missing clips are skipped. Without an `Idle` clip, Roblox's default animations stay on.

Footstep sounds go in `ReplicatedStorage.Assets.Sounds.Footsteps.<Material>`, and play on `Left` and `Right` markers in the Walk and Run clips. Dummies need the `Fighter` tag to be lock-on targets.

To run the tests, put `tests/Spec.luau` in ReplicatedStorage and run this in the command bar:

```lua
print(require(game.ReplicatedStorage.Spec)(game.ReplicatedStorage.Framework))
```

It prints the number passed and a table of failures.

## Not included yet

M1s, blocking, hit detection, networking, HUD, mobile buttons and visual effects.

The numbers and where they come from are in [docs/feel.md](docs/feel.md).
