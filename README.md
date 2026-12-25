# Cough Up

An invented app that gets your friends to pay you back, in SwiftUI (iPhone, iOS 17+, no dependencies). Josh owes you $42, so you hang him upside down by one ankle and shake him until it falls out of his pockets. The name is made up, with no trademark check behind it.

`previews/demo.mp4` is the whole thing, drawn from the app's own engine without Xcode. The status bar and the finger in it are drawn too.

## Run it

```bash
./scripts/run.sh
```

| Before the command | What it does |
| --- | --- |
| `COUGHUP_DEMO=1` | Plays by itself with a finger showing, over and over, for a recording. One round is 27 seconds |
| `COUGHUP_OPEN=josh` | Opens further in: on `josh`, or with him `paid` |

## What you can do

1. **The list.** Everyone's settled up but Josh, who's hiding behind the ground and keeps coming up for a look. Tap him, or "Go and get him": he ducks, his face drops out of his row, the $42 slides across, and he falls in from the top until the arm runs out.
2. **Drag him about.** The arm comes out of the Dynamic Island, and he swings a beat behind your finger. Shake hard enough and a reminder's sent, then something comes loose: the cinema ticket, the pizza, and last the taxi, which he's holding on to. It's paid when it lands.
3. **Shake him** does it for you, once a press.
4. **Let him off** forgives what's left, after asking.
5. **Let him go**, once his pockets are empty: he falls out of your hand on to the pile, head first. The hand keeps his shoe. He gets up, brushes himself down and hops off on the other one, and what he owed stays on the ground. A tap skips it.
6. **The "…" menu** sends him the bill, marks it as paid, or turns the sound off.
7. **Back** pulls him up out of the screen. What he's paid stays paid. If he's settled with things still in his pockets, "Put him back" does the same.
8. **Lend Josh $42 again** starts over.

Dragging in from the left edge goes back too. The thuds need a real iPhone. The sound follows the phone's silent switch. With Reduce Motion he fades in, hardly swings, and isn't dropped. VoiceOver has every action. On an iPhone without an island, the arm comes from the top of the screen.

Nothing's sent and no money moves: it's a concept.

## Where things are

| Path | What |
| --- | --- |
| `CoughUp/Engine/` | Everything that happens, as a function of time, in plain Swift. `Stage.swift` is what you can do, `Josh.swift` how he moves, `Falls.swift` what falls, `Landing.swift` the ending, `Rag.swift` his other two poses, `Demo.swift` the recording's script, `Frame.swift` what there is to draw |
| `CoughUp/Views/` | Draws a `Frame` and takes the touches. `Art.metal` bends the drawing |
| `CoughUp/Support/` | The font, colours, haptics, sound, and `Fit.swift`, which puts the arm on the island |
| `CoughUp/Resources/` | Josh in pieces and his nets, written by `tools/art/export.py`; the sounds, written by `tools/sound/make.py`; and the font |
| `tools/sound/` | Makes the sounds out of sine waves and noise, draws them, and puts them under the demo |
| `tools/preview/` | Checks the engine and draws the demo in a browser |
| `tools/check/` | Type-checks the views without Xcode, and runs the shader as C++ |
| `design/still-01/`, `design/clip-01/`, `design/clip-02/` | The first picture, the clip that Josh's pieces come from, and the ending's two poses |

## Credits

Josh was drawn with Magnific: three pictures, 195 credits. Everything else is drawn in code, and so is every sound. Gasoek One is under the SIL Open Font License.
