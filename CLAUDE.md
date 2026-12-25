# cartoon-steps: working notes

"Cough Up" (working name, no trademark check), a SwiftUI app concept for social media, to win clients. How it looks and moves is the point.

## The idea

An app that gets your friends to pay you back. A friend hangs upside down by one ankle and you shake him: what he owes for falls out of his pockets, and the number drops. At $0 you let go and he lands on the pile. The last friend is you.

In a real app a shake sends a reminder, and things fall when he pays.

## Where it stands

- `design/still-01/still.png` is the first picture: hanging, and mid-shake. The user answered it with "Make it move".
- `design/clip-01/shake.mp4` is the shake, 12 seconds, made from the same drawing. **Waiting for a yes.** No app code yet.
- After that: build it in SwiftUI. The ending, where he's let go, lands and gets up, needs new drawings: give the price first.
- The arm reaches out of the Dynamic Island. "Let him off" forgives the debt.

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
