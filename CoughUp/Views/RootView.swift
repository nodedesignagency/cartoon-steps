import SwiftUI

/// The whole app: a list of who owes you, and Josh.
///
/// Tap him and he drops in from the top. Drag him about, or press the button, until he's paid. Then let him go.
struct RootView: View {
    @State private var show: Show
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let environment = ProcessInfo.processInfo.environment
        _show = State(initialValue: Show(isDemo: environment["COUGHUP_DEMO"] == "1", opening: environment["COUGHUP_OPEN"]))
    }

    var body: some View {
        GeometryReader { proxy in
            let insets = proxy.safeAreaInsets
            let fit = Fit(size: CGSize(width: proxy.size.width, height: proxy.size.height + insets.top + insets.bottom), top: insets.top)
            ZStack(alignment: .topLeading) {
                PeekView(peek: show.peek, fit: fit)
                GroundView(fit: fit)
                FingersView(peek: show.peek, fit: fit)
                PictureView(show: show, fit: fit)
                TargetsView(show: show, fit: fit)
                FingerView(show: show, fit: fit)
            }
            // Everything on it jumps when he lands.
            .offset(y: fit(show.thud))
            .frame(width: fit.size.width, height: fit.size.height, alignment: .topLeading)
            .offset(y: -insets.top)
        }
        .background(Paint.page.ignoresSafeArea())
        .preferredColorScheme(.light)
        .onAppear { show.start() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { show.start() } else if phase == .background { show.stop() }
        }
    }
}

/// The same ground on both screens. It never moves.
private struct GroundView: View {
    let fit: Fit

    var body: some View {
        let top = fit.y + fit(682), scale = fit.size.width / Frame.width
        ZStack(alignment: .topLeading) {
            Paint.ground
                .frame(width: fit.size.width, height: max(0, fit.size.height - top - 40))
                .offset(y: top + 40)
            Image("ground")
                .resizable()
                .frame(width: fit.size.width, height: 180 * scale)
                .offset(y: top)
        }
        .frame(width: fit.size.width, height: fit.size.height, alignment: .topLeading)
        .clipped()
        .accessibilityHidden(true)
    }
}

/// What's drawn again for every frame. Nothing here can be touched.
private struct PictureView: View {
    let show: Show, fit: Fit

    var body: some View {
        let frame = show.frame
        ZStack(alignment: .topLeading) {
            if frame.home[0] > 0 || frame.home[5] > 0 || frame.heading.show > 0 { HomeView(frame: frame, fit: fit) }
            BillView(frame: frame, fit: fit)
            JoshView(frame: frame, fit: fit)
                .frame(width: fit.size.width, height: fit.size.height)
                // All of him at once: his two halves overlap at the waist, and it'd show.
                .opacity(frame.presence)
            SayingsView(frame: frame, fit: fit)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// What can be touched, on whichever screen it is.
private struct TargetsView: View {
    let show: Show, fit: Fit
    @State private var isAsking = false
    @GestureState private var isPulling = false

    var body: some View {
        ZStack(alignment: .topLeading) {
            if show.place == .home { list }
            if show.place == .home || show.place == .ending { action }
            if show.place != .home, show.place != .ending || show.bill[6] > 0 {
                Group { josh }.allowsHitTesting(show.place != .ending)
            }
            if show.place == .ending {
                // Seen it before: a tap goes on to the list.
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { show.skip() }
                    .accessibilityElement()
                    .accessibilityLabel("Josh is on his way")
                    .accessibilityHint("Double tap to go on to the list")
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction { show.skip() }
            }
        }
        .frame(width: fit.size.width, height: fit.size.height, alignment: .topLeading)
        .onChange(of: isPulling) { _, isPulling in
            // The system can take a drag away without ending it.
            if !isPulling { show.release() }
        }
    }

    // MARK: The list

    @ViewBuilder
    private var list: some View {
        Color.clear
            .frame(width: fit(353), height: fit(120))
            .accessibilityElement()
            .accessibilityLabel("You're owed \(show.owed) dollars")
            .accessibilityAddTraits(.isHeader)
            .at(20, 78, fit)
        ForEach(Array(Friend.all.enumerated()), id: \.element.id) { index, friend in
            let y = HomeView.firstRow + Double(index) * HomeView.rowHeight
            if index == 0, !show.isSettled {
                Button(action: show.open) {
                    Color.clear
                        .frame(width: fit.size.width, height: fit(HomeView.rowHeight - 4))
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressedRow())
                .accessibilityLabel("Josh owes you \(show.owed) dollars. \(show.reason)")
                .offset(y: fit.y + fit(y + 1))
            } else {
                Color.clear
                    .frame(width: fit(353), height: fit(HomeView.rowHeight))
                    .accessibilityElement()
                    .accessibilityLabel("\(friend.name), settled up. \(index == 0 ? show.reason : friend.reason)")
                    .at(20, y, fit)
            }
        }
    }

    /// The button at the bottom of the list, where the other screen's are.
    private var action: some View {
        Button(action: show.isSettled ? show.lend : show.open) {
            label(show.isSettled ? "Lend Josh $\(Item.total) again" : "Go and get him", width: 353, height: 50, isLoud: !show.isSettled)
        }
        .buttonStyle(Pressed())
        .opacity(show.list)
        .at(20, 770 + (1 - show.list) * 24, fit)
    }

    // MARK: Josh

    @ViewBuilder
    private var josh: some View {
        // Anywhere on him, or near him. The system's own edge swipe isn't here, so this does that too.
        Color.clear
            .frame(width: fit.size.width, height: fit(714))
            .contentShape(Rectangle())
            .gesture(hold)
            .accessibilityElement()
            .accessibilityLabel(show.isSettled ? "Josh, hanging upside down. He's settled up" : "Josh, hanging upside down. He owes you \(show.owed) dollars")
            .accessibilityHint(show.isSettled ? "" : "Double tap to shake him")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { show.shake() }
            .offset(y: fit.y + fit(50))

        Button(action: show.leave) {
            ZStack {
                InkBox(fill: Paint.page, line: fit(2.4))
                Chevron().inked(fit(3)).frame(width: fit(8.5), height: fit(17)).offset(x: fit(-1))
            }
            .frame(width: fit(42), height: fit(42))
            .padding(fit(4))
            .contentShape(Rectangle())
        }
        .buttonStyle(Pressed())
        .accessibilityLabel("Back")
        .scaleEffect(0.9 + 0.1 * show.bill[4])
        .opacity(show.bill[4])
        .at(13, 55, fit)

        MoreMenu(owed: show.owed, isSettled: show.isSettled, isQuiet: show.isQuiet, scale: fit.scale, markPaid: show.markPaid, hush: show.hush)
            .equatable()
            .scaleEffect(0.9 + 0.1 * show.bill[5])
            .opacity(show.bill[5])
            .at(330, 55, fit)

        buttons
    }

    @ViewBuilder
    private var buttons: some View {
        let show = show, old = 1 - clamp(show.settled * 3), new = clamp(show.settled * 1.5 - 0.5), up = 770 + (1 - show.bill[6]) * 24
        if old > 0 {
            Button { isAsking = true } label: { label("Let him off", width: 148, height: 50, isLoud: false) }
                .buttonStyle(Pressed())
                .confirmationDialog("Let Josh off $\(show.owed)?", isPresented: $isAsking, titleVisibility: .visible) {
                    Button("Let him off", role: .destructive, action: show.letOff)
                    Button("Keep shaking", role: .cancel) {}
                } message: {
                    Text(verbatim: "He keeps what's in his pockets.")
                }
                .disabled(show.isSettled)
                .opacity(show.bill[6] * old)
                .at(20, up, fit)
            Button(action: show.shake) { label("Shake him", width: 195, height: 50, isLoud: true) }
                .buttonStyle(Pressed())
                .disabled(show.isSettled)
                .opacity(show.bill[6] * old)
                .at(178, up, fit)
        }
        if new > 0 {
            Button(action: show.letGo) { label(show.goodbye, width: 353, height: 50, isLoud: true) }
                .buttonStyle(Pressed())
                .scaleEffect(0.97 + 0.03 * new)
                .opacity(show.bill[6] * new)
                .at(20, up, fit)
        }
    }

    private func label(_ words: String, width: Double, height: Double, isLoud: Bool) -> some View {
        ZStack {
            InkBox(fill: isLoud ? Paint.ink : Paint.page, line: fit(2.4))
            Words(text: words, size: fit(17), height: fit(height), color: isLoud ? Paint.page : Paint.ink)
        }
        .frame(width: fit(width), height: fit(height))
        .contentShape(Rectangle())
    }

    private var hold: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .global)
            .updating($isPulling) { _, isPulling, _ in isPulling = true }
            .onChanged { drag in
                if drag.startLocation.x < 20 {
                    if drag.translation.width > 70 { show.leave() }
                    return
                }
                show.pull(Vec(drag.translation.width / fit.scale, drag.translation.height / fit.scale))
            }
            .onEnded { _ in show.release() }
    }
}

/// Kept apart, and only drawn again when what he owes changes, or it would shut while it's open.
private struct MoreMenu: View, Equatable {
    let owed: Int, isSettled: Bool, isQuiet: Bool, scale: CGFloat
    let markPaid: () -> Void, hush: () -> Void

    nonisolated static func == (a: MoreMenu, b: MoreMenu) -> Bool {
        a.owed == b.owed && a.isSettled == b.isSettled && a.isQuiet == b.isQuiet && a.scale == b.scale
    }

    var body: some View {
        Menu {
            if isSettled {
                ShareLink(item: "All settled. Lunch is on you next time.") { Label("Thank Josh", systemImage: "square.and.arrow.up") }
            } else {
                ShareLink(item: "You owe me $\(owed). I know where you hang out.") { Label("Send Josh the bill", systemImage: "square.and.arrow.up") }
                Button(action: markPaid) { Label("Mark as paid", systemImage: "checkmark") }
            }
            Divider()
            Button(action: hush) { Label(isQuiet ? "Turn sound on" : "Turn sound off", systemImage: isQuiet ? "speaker.wave.2" : "speaker.slash") }
        } label: {
            ZStack {
                InkBox(fill: Paint.page, line: 2.4 * scale)
                HStack(spacing: 3.4 * scale) {
                    ForEach(0..<3, id: \.self) { _ in Circle().fill(Paint.ink).frame(width: 4.7 * scale, height: 4.7 * scale) }
                }
            }
            .frame(width: 42 * scale, height: 42 * scale)
            .padding(4 * scale)
            .contentShape(Rectangle())
        }
        .accessibilityLabel("More")
    }
}

/// The finger in the recording.
private struct FingerView: View {
    let show: Show, fit: Fit

    var body: some View {
        if let touch = show.touch {
            Circle()
                .fill(Paint.ink.opacity(0.18))
                .overlay { Circle().strokeBorder(Color.white.opacity(0.7), lineWidth: 1.5) }
                .frame(width: fit(50), height: fit(50))
                .scaleEffect(1.32 - 0.32 * touch.press)
                .opacity(touch.opacity)
                .at(touch.place.x - 25, touch.place.y - 25, fit)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

#Preview {
    RootView()
}
