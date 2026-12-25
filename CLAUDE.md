# cartoon-steps: working notes

"Cough Up" (working name, no trademark check), a SwiftUI app concept for social media, to win clients. How it looks and moves is the point.

## The idea

An app that gets your friends to pay you back. A friend hangs upside down by one ankle and you shake him: what he owes for falls out of his pockets, and the number drops. At $0 you let go and he lands on the pile. The last friend is you.

In a real app a shake sends a reminder, and things fall when he pays.

## Where it stands

- `design/still-01/still.png` is the first picture: hanging, and mid-shake. **Waiting for a yes.** No app code yet.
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
