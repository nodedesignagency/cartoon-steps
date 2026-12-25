# cartoon-steps: working notes

"Cough Up" (working name, no trademark check), a SwiftUI app concept for social media, to win clients. How it looks and moves is the point.

## The idea

An app that gets your friends to pay you back. A friend hangs upside down by one ankle and you shake him: what he owes for falls out of his pockets, and the number drops. At $0 you let go and he lands on the pile. The last friend is you.

In a real app a shake sends a reminder, and things fall when he pays.

## Where it stands

- **The app is built** (`CoughUp/`, read README.md), from the clip the user liked. They asked for two things on top: an entrance, and that it feels like an actual app ("back button or anything ux wise"). So there's a list to go back to, a "…" menu, two buttons and messages.
- The user has run the first version in the simulator, and it looked as the preview does. **What's been added since hasn't been built in Xcode yet**: the ending, the sound, and Josh behind the ground.
- They circled the bottom of the list ("can we improve that part a bit"): it was one small line on the pink. Now Josh hides behind the ground, the line fills the width, and there's a button where the other screen's are.
- `design/still-01/still.png` is the first picture, `design/clip-01/shake.mp4` the clip.
- The ending took two new pictures, 130 credits, which they agreed to ("Drawings only"). They chose not to spend credits on sound, so it's made in code. **Nobody's listened to it here**: `tools/sound/look.py` only measures it. Ask how it sounds.

## How the app is built

- The engine decides everything and the views only draw a `Frame`. `tools/preview/preview.html` draws the same frames, so a change to how something looks goes in both, and `Art.metal` has its twin there in GLSL. How it moves goes in the engine only.
- The demo's script is `Demo.swift`, once, for the app and the preview.
- `Show` hands the buttons only what they need, not the whole frame: a menu that's drawn again 120 times a second shuts.
- `@Observable` takes one variable per line.
- What plays when is in `Noise.swift`, and again in `tools/sound/track.py` for the demo.
- A limb that lets go of another has to stop following it: the hand's fingers were stretched after his leg until `Josh.hand` cut them loose.
- Every control does something. Don't add one that doesn't.
- References used for the app's parts: Chime ("Remind", then "Reminder sent"), Splitwise ("settled up"), Monzo (round back button).

## Checking

There is no Xcode in a cloud session. Install Swift once:

```bash
mkdir -p /opt/swift && curl -sS https://download.swift.org/swift-6.2.1-release/ubuntu2404/swift-6.2.1-RELEASE/swift-6.2.1-RELEASE-ubuntu24.04.tar.gz | tar xz -C /opt/swift --strip-components=1
```

Then, before pushing:

```bash
export SWIFTC=/opt/swift/usr/bin/swiftc
tools/check/run.sh                  # the views against stand-ins, the shader as C++
tools/preview/run.sh 2.2 9.75       # the engine's checks, then those moments as build/look.png
tools/preview/run.sh                # previews/demo.mp4, about two minutes: run it in the background
```

`CALM=1` draws Reduce Motion. Never run two previews at once: they share `build/frames.json`. Look at the frames before showing anything.

## Rules

- **Never copy the reference** (it looks like Stompers, a step-counting game). Keep the rough ink line, odd skin colours, grainy ground and big number on an empty page. No steps, leaderboards, side-on walking, desert or bananas.
- Every part has a job. What sticks out of his pockets is what he owes for.
- Say the idea, show one picture or clip, wait for a yes, then build. Simple English, short.
- Ask before spending Magnific credits, and say the price. A picture is 65.
- There is no Xcode in a cloud session: say plainly what hasn't been compiled.
- End every reply that changes the app with the command that pulls and runs it.

## Redrawing the still

```bash
cd design/still-01 && python3 prep.py && node shot.js
```

`node shot.js blue` (or `tomato`, `ink`, `yellow`) changes the ground. `art/josh.png` is the Magnific drawing, on a transparent background; the ground, type, shadow and button are drawn in code. The type is Gasoek One (SIL Open Font License).

## The clip

```bash
cd design/still-01 && python3 prep.py                        # its ground is used here too
cd ../clip-01 && python3 cut.py && python3 rig.py && node clip.js
```

About a minute. `node clip.js 2.6 5.4 8.7` draws only those moments, as `build/look.png`.

- `cut.py` takes the drawing apart: his hand comes off the pocket, the pizza and taxi come out, and what was behind them is painted in. It also draws the shocked and blinking faces.
- `rig.py` gives him 18 bones and works out how much each point of a net over the drawing follows each one.
- `stage.js` is what happens, as a function of time, with no drawing in it. It's meant to become the app's Swift engine. `T` holds the moments, `LIMB` how each limb swings.
- `clip.html` draws it.

What went wrong first, so it isn't tried again: a chain where each joint throws the next (the ends gained energy and flailed for ever), and loose rope physics (a rag, not a person). Each limb now follows the one above it, late, on its own spring, with a limit, so it always comes to rest. Turns are blended as turns, or his joints pinch. An arm's pull is cut off at the shoulder, or it drags his side with it and the two halves of him come apart at the waist.
