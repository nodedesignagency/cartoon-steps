# Cough Up

An invented app that gets your friends to pay you back, in SwiftUI (iPhone, iOS 17+, no dependencies). Josh owes you $42, so you hang him upside down by one ankle and shake him until it falls out of his pockets. The name is made up, with no trademark check behind it.

`previews/demo.mp4` is the whole thing, drawn from the app's own engine without Xcode. The status bar and the finger in it are drawn too.

## Run it

```bash
./scripts/run.sh
```

| Before the command | What it does |
| --- | --- |
| `COUGHUP_DEMO=1` | Plays by itself with a finger showing, over and over, for a recording. One round is 21 seconds |
| `COUGHUP_OPEN=josh` | Opens further in: on `josh`, or with him `paid` |

## What you can do

1. **The list.** Everyone's settled up but Josh. Tap him: his face drops out of his row, the $42 slides across, and he falls in from the top until the arm runs out.
2. **Drag him about.** The arm comes out of the Dynamic Island, and he swings a beat behind your finger. Shake hard enough and a reminder's sent, then something comes loose: the cinema ticket, the pizza, and last the taxi, which he's holding on to. It's paid when it lands.
3. **Shake him** does it for you, once a press.
4. **Let him off** forgives what's left, after asking.
5. **The "…" menu** sends him the bill, or marks it as paid.
6. **Back** pulls him up out of the screen. What he's paid stays paid. When he's settled, "Let him go" does the same.
7. **Lend Josh $42 again** starts over.

Dragging in from the left edge goes back too. The thuds need a real iPhone. With Reduce Motion he fades in, and hardly swings. VoiceOver has every action. On an iPhone without an island, the arm comes from the top of the screen.

Nothing's sent and no money moves: it's a concept.

## Where things are

| Path | What |
| --- | --- |
| `CoughUp/Engine/` | Everything that happens, as a function of time, in plain Swift. `Stage.swift` is what you can do, `Josh.swift` how he moves, `Falls.swift` what falls, `Demo.swift` the recording's script, `Frame.swift` what there is to draw |
| `CoughUp/Views/` | Draws a `Frame` and takes the touches. `Art.metal` bends the drawing |
| `CoughUp/Support/` | The font, colours, haptics, and `Fit.swift`, which puts the arm on the island |
| `CoughUp/Resources/` | Josh in pieces, his net and the font. Written by `tools/art/export.py` |
| `tools/preview/` | Checks the engine and draws the demo in a browser |
| `tools/check/` | Type-checks the views without Xcode, and runs the shader as C++ |
| `design/still-01/`, `design/clip-01/` | The first picture, and the clip that Josh's pieces come from |

## Credits

Josh was drawn with Magnific: one picture, 65 credits. Everything else is drawn in code. Gasoek One is under the SIL Open Font License.
