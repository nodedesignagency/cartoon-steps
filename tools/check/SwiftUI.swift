// Stand-ins for the parts of SwiftUI the app uses, with Apple's signatures, so the views can be
// type-checked where there's no Xcode. They do nothing. See tools/check/run.sh.
@_exported import Foundation

public struct CGAffineTransform: Sendable {
    public init(translationX: CGFloat, y: CGFloat) {}
    public init(scaleX: CGFloat, y: CGFloat) {}
    public init(rotationAngle: CGFloat) {}
    public func concatenating(_ other: CGAffineTransform) -> CGAffineTransform { self }
}

@MainActor @preconcurrency public protocol View { associatedtype Body: View; @ViewBuilder @MainActor @preconcurrency var body: Body { get } }
extension Never: View { public var body: Never { fatalError() } }
public struct V: View { public init() {}; public var body: Never { fatalError() } }
public struct EmptyView: View { public init() {}; public var body: Never { fatalError() } }
public struct TupleView<T>: View { public var body: Never { fatalError() } }
public struct _Conditional<A, B>: View { public var body: Never { fatalError() } }
extension Optional: View where Wrapped: View { public var body: Never { fatalError() } }
@resultBuilder public struct ViewBuilder {
    public static func buildBlock() -> EmptyView { EmptyView() }
    public static func buildExpression<C: View>(_ c: C) -> C { c }
    public static func buildBlock<C: View>(_ c: C) -> C { c }
    public static func buildBlock<each C: View>(_ c: repeat each C) -> TupleView<(repeat each C)> { TupleView() }
    public static func buildIf<C: View>(_ c: C?) -> C? { c }
    public static func buildEither<A: View, B: View>(first: A) -> _Conditional<A, B> { _Conditional() }
    public static func buildEither<A: View, B: View>(second: B) -> _Conditional<A, B> { _Conditional() }
}

@propertyWrapper public struct State<T> { public init(wrappedValue: T) {}; public init(initialValue: T) {}; public var wrappedValue: T { get { fatalError() } nonmutating set {} }; public var projectedValue: Binding<T> { fatalError() } }
@propertyWrapper public struct Binding<T> { public init() {}; public var wrappedValue: T { get { fatalError() } nonmutating set {} } }
@propertyWrapper public struct GestureState<T> { public init(wrappedValue: T) {}; public var wrappedValue: T { fatalError() }; public var projectedValue: GestureState<T> { self } }
public enum ScenePhase: Sendable { case active, inactive, background }
public struct EnvironmentValues { public var accessibilityReduceMotion: Bool { false }; public var scenePhase: ScenePhase { .active } }
@propertyWrapper public struct Environment<T> { public init(_ k: KeyPath<EnvironmentValues, T>) {}; public var wrappedValue: T { fatalError() } }

public protocol ShapeStyle: Sendable {}
public struct Color: View, ShapeStyle, Hashable, Sendable { nonisolated public init(red: Double, green: Double, blue: Double, opacity: Double = 1) {}; nonisolated public static var clear: Color { fatalError() }; nonisolated public static var white: Color { fatalError() }; nonisolated public static var black: Color { fatalError() }; nonisolated public func opacity(_ o: Double) -> Color { self }; public var body: Never { fatalError() } }
extension ShapeStyle where Self == Color { public static var white: Color { fatalError() }; public static var black: Color { fatalError() } }
public struct Gradient: Sendable { public struct Stop: Sendable { public init(color: Color, location: CGFloat) {} }; public init(stops: [Stop]) {} }
public struct StrokeStyle: Sendable { public enum Cap: Sendable { case round, butt }; public enum Join: Sendable { case round, miter }; public init(lineWidth: CGFloat = 1, lineCap: Cap = .butt, lineJoin: Join = .miter) {} }
public struct Path: Shape { nonisolated public init() {}; nonisolated public init(_ r: CGRect) {}; nonisolated public init(ellipseIn: CGRect) {}; nonisolated public mutating func move(to: CGPoint) {}; nonisolated public mutating func addLines(_ p: [CGPoint]) {}; nonisolated public mutating func addLine(to: CGPoint) {}; nonisolated public mutating func closeSubpath() {}; nonisolated public mutating func addCurve(to: CGPoint, control1: CGPoint, control2: CGPoint) {}; nonisolated public func applying(_ t: CGAffineTransform) -> Path { self }; nonisolated public func path(in r: CGRect) -> Path { self } }
public protocol Shape: Sendable, View { nonisolated func path(in rect: CGRect) -> Path }
extension Shape { public var body: Never { fatalError() } }
public protocol InsettableShape: Shape {}
public struct Rectangle: InsettableShape { public init() {}; nonisolated public func path(in r: CGRect) -> Path { Path() } }
public struct Ellipse: InsettableShape { public init() {}; nonisolated public func path(in r: CGRect) -> Path { Path() } }
public struct Circle: InsettableShape { public init() {}; nonisolated public func path(in r: CGRect) -> Path { Path() } }
public struct Capsule: InsettableShape { public init() {}; nonisolated public func path(in r: CGRect) -> Path { Path() } }
extension Shape where Self == Rectangle { public static var rect: Rectangle { fatalError() } }
extension Shape where Self == Circle { public static var circle: Circle { fatalError() } }
extension Shape where Self == Capsule { public static var capsule: Capsule { fatalError() } }
public struct ShapeView: View { public var body: Never { fatalError() }; public func stroke<S: ShapeStyle>(_ s: S, lineWidth: CGFloat = 1, antialiased: Bool = true) -> ShapeView { self } }
extension Shape {
    public func fill<S: ShapeStyle>(_ s: S) -> ShapeView { fatalError() }
    nonisolated public func trim(from: CGFloat = 0, to: CGFloat = 1) -> some Shape { self }
    public func stroke<S: ShapeStyle>(_ s: S, style: StrokeStyle, antialiased: Bool = true) -> ShapeView { fatalError() }
}
extension InsettableShape { public func strokeBorder<S: ShapeStyle>(_ s: S, lineWidth: CGFloat = 1) -> some View { V() } }

public struct Alignment: Sendable { public static let center = Alignment(), leading = Alignment(), trailing = Alignment(), topLeading = Alignment() }
public struct Edge: Sendable { public struct Set: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let vertical = Set(rawValue: 1), horizontal = Set(rawValue: 2), all = Set(rawValue: 3), top = Set(rawValue: 4), leading = Set(rawValue: 8), trailing = Set(rawValue: 16) } }
public struct UnitPoint: Sendable { public init(x: CGFloat, y: CGFloat) {}; public static let center = UnitPoint(x: 0, y: 0), top = center, bottom = center, topLeading = center, bottomLeading = center, bottomTrailing = center, trailing = center }
public struct ZStack<C: View>: View { public init(alignment: Alignment = .center, @ViewBuilder content: () -> C) {}; public var body: Never { fatalError() } }
public struct VerticalAlignment { public static let center = VerticalAlignment() }
public struct HStack<C: View>: View { public init(alignment: VerticalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> C) {}; public var body: Never { fatalError() } }
public struct EdgeInsets { public var top: CGFloat { 0 }; public var bottom: CGFloat { 0 }; public var leading: CGFloat { 0 }; public var trailing: CGFloat { 0 } }
public struct GeometryProxy { public var size: CGSize { .zero }; public var safeAreaInsets: EdgeInsets { fatalError() } }
public struct GeometryReader<C: View>: View { public init(@ViewBuilder content: @escaping (GeometryProxy) -> C) {}; public var body: Never { fatalError() } }
public struct ForEach<D: RandomAccessCollection, ID: Hashable, C: View>: View { public var body: Never { fatalError() } }
extension ForEach where ID == D.Element.ID, D.Element: Identifiable { public init(_ d: D, @ViewBuilder content: @escaping (D.Element) -> C) {} }
extension ForEach where D == Range<Int>, ID == Int { public init(_ d: Range<Int>, @ViewBuilder content: @escaping (Int) -> C) {} }
extension ForEach { public init(_ d: D, id: KeyPath<D.Element, ID>, @ViewBuilder content: @escaping (D.Element) -> C) {} }

public protocol TimelineSchedule {}
public struct AnimationTimelineSchedule: TimelineSchedule {}
extension TimelineSchedule where Self == AnimationTimelineSchedule { public static var animation: AnimationTimelineSchedule { fatalError() }; public static func animation(minimumInterval: Double? = nil, paused: Bool = false) -> AnimationTimelineSchedule { fatalError() } }
public struct TimelineViewDefaultContext { public var date: Date { .now } }
public struct TimelineView<S: TimelineSchedule, C>: View { public var body: Never { fatalError() } }
extension TimelineView where C: View { public init(_ s: S, @ViewBuilder content: @escaping (TimelineViewDefaultContext) -> C) {} }

public struct Font: Sendable { public enum Weight: Sendable { case light, medium, semibold, bold }; public static func custom(_ n: String, fixedSize: CGFloat) -> Font { fatalError() }; public static func system(size: CGFloat, weight: Weight? = nil) -> Font { fatalError() } }
public struct Text: View { public init<S: StringProtocol>(_ s: S) {}; public init(verbatim: String) {}; public var body: Never { fatalError() } }
public struct Image: View { public init(_ n: String) {}; public init(systemName: String) {}; public init(uiImage: UIImage) {}; public func resizable() -> Image { self }; public var body: Never { fatalError() } }
public struct Button<L: View>: View { public init(action: @escaping @MainActor () -> Void, @ViewBuilder label: () -> L) {}; public var body: Never { fatalError() } }
@MainActor @preconcurrency public protocol ButtonStyle { associatedtype Body: View; @ViewBuilder func makeBody(configuration: Configuration) -> Body; typealias Configuration = ButtonStyleConfiguration }
public struct ButtonStyleConfiguration { public var label: V { V() }; public var isPressed: Bool { false } }

public struct Angle: Sendable { public static func degrees(_ d: Double) -> Angle { Angle() } }
public struct GraphicsContext { public struct Shading { public static func color(_ c: Color) -> Shading { fatalError() }; public static func linearGradient(_ g: Gradient, startPoint: CGPoint, endPoint: CGPoint) -> Shading { fatalError() } }
    public var opacity: Double { get { 1 } set {} }; public mutating func translateBy(x: CGFloat, y: CGFloat) {}; public mutating func scaleBy(x: CGFloat, y: CGFloat) {}; public mutating func rotate(by: Angle) {}; public mutating func clip(to: Path) {}; public func draw(_ i: Image, in: CGRect) {}
    public func fill(_ p: Path, with: Shading) {}; public func stroke(_ p: Path, with: Shading, style: StrokeStyle) {} }
public struct Canvas: View { public init(renderer: @escaping (inout GraphicsContext, CGSize) -> Void) {}; public var body: Never { fatalError() } }

public struct Shader { public struct Argument { public static func float2<A: BinaryFloatingPoint, B: BinaryFloatingPoint>(_ a: A, _ b: B) -> Argument { fatalError() }; public static func float<A: BinaryFloatingPoint>(_ a: A) -> Argument { fatalError() }; public static func color(_ c: Color) -> Argument { fatalError() } } }
@dynamicCallable public struct ShaderFunction { public func dynamicallyCall(withArguments: [Shader.Argument]) -> Shader { fatalError() } }
@dynamicMemberLookup public struct ShaderLibrary { public static subscript(dynamicMember n: String) -> ShaderFunction { fatalError() } }

public struct Animation: Sendable { public static func easeOut(duration: Double) -> Animation { fatalError() }; public func delay(_ d: Double) -> Animation { self }; public static func snappy(duration: Double = 0.5, extraBounce: Double = 0) -> Animation { fatalError() } }
public struct AnyTransition { public static let opacity = AnyTransition(), identity = AnyTransition(); public static func scale(scale: CGFloat, anchor: UnitPoint = .center) -> AnyTransition { fatalError() }; public func combined(with: AnyTransition) -> AnyTransition { self }; public func animation(_ a: Animation?) -> AnyTransition { self } }
public protocol Transition {}
public struct BlurReplaceTransition: Transition {}
extension Transition where Self == BlurReplaceTransition { public static var blurReplace: BlurReplaceTransition { fatalError() } }

public struct Transaction {}
@MainActor @preconcurrency public protocol Gesture<Value> { associatedtype Value }
public struct AnyG<T>: Gesture { public typealias Value = T }
extension Gesture {
    public func updating<S>(_ s: GestureState<S>, body: @escaping (Value, inout S, inout Transaction) -> Void) -> AnyG<Value> { fatalError() }
    public func onEnded(_ a: @escaping (Value) -> Void) -> AnyG<Value> { fatalError() }
}
extension Gesture where Value: Equatable { public func onChanged(_ a: @escaping (Value) -> Void) -> AnyG<Value> { fatalError() } }
public protocol CoordinateSpaceProtocol {}
public struct LocalCoordinateSpace: CoordinateSpaceProtocol {}
public struct GlobalCoordinateSpace: CoordinateSpaceProtocol {}
extension CoordinateSpaceProtocol where Self == GlobalCoordinateSpace { public static var global: GlobalCoordinateSpace { fatalError() } }
extension CoordinateSpaceProtocol where Self == LocalCoordinateSpace { public static var local: LocalCoordinateSpace { fatalError() } }
public struct DragGesture: Gesture { public struct Value: Equatable, Sendable { public var location: CGPoint { .zero }; public var startLocation: CGPoint { .zero }; public var translation: CGSize { .zero }; public var velocity: CGSize { .zero }; public static func == (a: Value, b: Value) -> Bool { true } }; public init(minimumDistance: CGFloat = 10, coordinateSpace: some CoordinateSpaceProtocol = .local) {} }

public struct AccessibilityTraits: Sendable { public static let isHeader = AccessibilityTraits(), isButton = AccessibilityTraits() }
public enum AccessibilityAdjustmentDirection { case increment, decrement }
public enum AccessibilityChildBehavior { case ignore }
public enum ColorScheme { case dark, light }
public enum Visibility { case hidden, visible }

extension View {
    public func frame(width: CGFloat? = nil, height: CGFloat? = nil, alignment: Alignment = .center) -> some View { V() }
    public func frame(minWidth: CGFloat? = nil, idealWidth: CGFloat? = nil, maxWidth: CGFloat? = nil, minHeight: CGFloat? = nil, idealHeight: CGFloat? = nil, maxHeight: CGFloat? = nil, alignment: Alignment = .center) -> some View { V() }
    public func font(_ f: Font?) -> some View { V() }
    public func foregroundStyle<S: ShapeStyle>(_ s: S) -> some View { V() }
    public func lineLimit(_ n: Int?) -> some View { V() }
    public func fixedSize() -> some View { V() }
    public func offset(x: CGFloat = 0, y: CGFloat = 0) -> some View { V() }
    public func opacity(_ o: Double) -> some View { V() }
    public func mask<M: View>(alignment: Alignment = .center, @ViewBuilder _ m: () -> M) -> some View { V() }
    public func transformEffect(_ t: CGAffineTransform) -> some View { V() }
    public func clipShape<S: Shape>(_ s: S) -> some View { V() }
    public func padding(_ e: Edge.Set = .all, _ l: CGFloat? = nil) -> some View { V() }
    public func layerEffect(_ s: Shader, maxSampleOffset: CGSize, isEnabled: Bool = true) -> some View { V() }
    public func scaleEffect(_ s: CGFloat, anchor: UnitPoint = .center) -> some View { V() }
    public func scaledToFill() -> some View { V() }
    public func allowsHitTesting(_ b: Bool) -> some View { V() }
    public func background<S: ShapeStyle>(_ s: S) -> some View { V() }
    public func background<S: ShapeStyle, T: Shape>(_ s: S, in t: T) -> some View { V() }
    public func background<C: View>(alignment: Alignment = .center, @ViewBuilder content: () -> C) -> some View { V() }
    public func overlay<C: View>(alignment: Alignment = .center, @ViewBuilder content: () -> C) -> some View { V() }
    public func overlay<S: ShapeStyle>(_ s: S) -> some View { V() }
    public func background<B: View>(_ b: B, alignment: Alignment = .center) -> some View { V() }
    public func shadow(color: Color, radius: CGFloat, x: CGFloat = 0, y: CGFloat = 0) -> some View { V() }
    public func blur(radius: CGFloat, opaque: Bool = false) -> some View { V() }
    public func position(_ p: CGPoint) -> some View { V() }
    public func padding(_ l: CGFloat) -> some View { V() }
    public func projectionEffect(_ t: ProjectionTransform) -> some View { V() }
    public func drawingGroup(opaque: Bool = false) -> some View { V() }
    public func rotationEffect(_ a: Angle, anchor: UnitPoint = .center) -> some View { V() }
    public func fixedSize(horizontal: Bool, vertical: Bool) -> some View { V() }
    public func lineSpacing(_ l: CGFloat) -> some View { V() }
    public func multilineTextAlignment(_ a: TextAlignment) -> some View { V() }
    public func statusBarHidden(_ b: Bool = true) -> some View { V() }
    public func ignoresSafeArea(_ r: SafeAreaRegions = .all, edges: Edge.Set = .all) -> some View { V() }
    public func disabled(_ b: Bool) -> some View { V() }
    public func modifier<M: ViewModifier>(_ m: M) -> some View { V() }
    public func gesture<G: Gesture>(_ g: G) -> some View { V() }
    public func onTapGesture(count: Int = 1, perform: @escaping () -> Void) -> some View { V() }
    public func accessibilityHint<S: StringProtocol>(_ s: S) -> some View { V() }
    public func accessibilityAction(_ a: @escaping () -> Void) -> some View { V() }
    public func contentShape<S: Shape>(_ s: S) -> some View { V() }
    public func ignoresSafeArea() -> some View { V() }
    public func preferredColorScheme(_ c: ColorScheme?) -> some View { V() }
    public func persistentSystemOverlays(_ v: Visibility) -> some View { V() }
    public func onChange<T: Equatable>(of: T, initial: Bool = false, _ a: @escaping (T, T) -> Void) -> some View { V() }
    public func task(_ a: @escaping @Sendable @MainActor () async -> Void) -> some View { V() }
    public func onTapGesture(count: Int = 1, coordinateSpace: some CoordinateSpaceProtocol = .local, perform: @escaping (CGPoint) -> Void) -> some View { V() }
    public func onLongPressGesture(minimumDuration: Double = 0.5, maximumDistance: CGFloat = 10, perform: @escaping () -> Void) -> some View { V() }
    public func simultaneousGesture<G: Gesture>(_ g: G) -> some View { V() }
    public func accessibilityElement(children: AccessibilityChildBehavior = .ignore) -> some View { V() }
    public func accessibilityLabel<S: StringProtocol>(_ s: S) -> some View { V() }
    public func accessibilityValue<S: StringProtocol>(_ s: S) -> some View { V() }
    public func accessibilityHidden(_ b: Bool) -> some View { V() }
    public func accessibilityAddTraits(_ t: AccessibilityTraits) -> some View { V() }
    public func accessibilityAdjustableAction(_ a: @escaping (AccessibilityAdjustmentDirection) -> Void) -> some View { V() }
    public func accessibilityAction<S: StringProtocol>(named: S, _ a: @escaping () -> Void) -> some View { V() }
    public func buttonStyle<S: ButtonStyle>(_ s: S) -> some View { V() }
    public func transition(_ t: AnyTransition) -> some View { V() }
    public func transition<T: Transition>(_ t: T) -> some View { V() }
    public func id<T: Hashable>(_ t: T) -> some View { V() }
    public func animation<T: Equatable>(_ a: Animation?, value: T) -> some View { V() }
}
extension View where Self: Equatable { public func equatable() -> some View { self } }

@MainActor @preconcurrency public protocol Scene { associatedtype Body: Scene; @SceneBuilder var body: Body { get } }
extension Never: Scene {}
@resultBuilder public struct SceneBuilder { public static func buildBlock<C: Scene>(_ c: C) -> C { c } }
public struct WindowGroup<C: View>: Scene { public init(@ViewBuilder content: () -> C) {}; public var body: Never { fatalError() } }
@MainActor @preconcurrency public protocol App { associatedtype Body: Scene; @SceneBuilder var body: Body { get }; init() }
extension App { public static func main() {} }

// UIKit's few.
public final class UIImage: @unchecked Sendable { public init() {}; public init?(named: String) {}; public var size: CGSize { .zero }; public func byPreparingForDisplay() async -> UIImage? { self } }
@MainActor public class UIImpactFeedbackGenerator { public enum FeedbackStyle: Sendable { case light, medium, heavy, soft, rigid }; public init(style: FeedbackStyle) {}; public func prepare() {}; public func impactOccurred() {}; public func impactOccurred(intensity: CGFloat) {} }

public enum TextAlignment { case leading, center, trailing }
public struct SafeAreaRegions: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let all = SafeAreaRegions(rawValue: 3), keyboard = SafeAreaRegions(rawValue: 2), container = SafeAreaRegions(rawValue: 1) }
@MainActor @preconcurrency public protocol ViewModifier { associatedtype Body: View; typealias Content = V; @ViewBuilder func body(content: Content) -> Body }
public struct VStack<C: View>: View { public init(alignment: Alignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> C) {}; public var body: Never { fatalError() } }
public struct Group<C: View>: View { public init(@ViewBuilder content: () -> C) {}; public var body: Never { fatalError() } }
public struct Spacer: View { public init(minLength: CGFloat? = nil) {}; public var body: Never { fatalError() } }
public struct RoundedRectangle: InsettableShape { public init(cornerRadius: CGFloat) {}; nonisolated public func path(in r: CGRect) -> Path { Path() } }
public struct LinearGradient: View, ShapeStyle { nonisolated public init(stops: [Gradient.Stop], startPoint: UnitPoint, endPoint: UnitPoint) {}; nonisolated public init(colors: [Color], startPoint: UnitPoint, endPoint: UnitPoint) {}; public var body: Never { fatalError() } }
public struct CATransform3D: Sendable { public var m11: CGFloat = 0, m12: CGFloat = 0, m13: CGFloat = 0, m14: CGFloat = 0, m21: CGFloat = 0, m22: CGFloat = 0, m24: CGFloat = 0, m41: CGFloat = 0, m42: CGFloat = 0, m44: CGFloat = 0 }
public let CATransform3DIdentity = CATransform3D()
public struct ProjectionTransform { public init(_ t: CATransform3D) {} }
public enum AccessibilityNotification { public struct Announcement { public init(_ s: String) {}; public func post() {} } }
public final class Bundle { public static let main = Bundle(); public func url(forResource: String?, withExtension: String?) -> URL? { nil } }
public typealias CFURL = NSURL
public enum CTFontManagerScope { case process }
@discardableResult public func CTFontManagerRegisterFontsForURL(_ u: CFURL, _ s: CTFontManagerScope, _ e: UnsafeMutableRawPointer?) -> Bool { true }

public struct ProposedViewSize { public func replacingUnspecifiedDimensions(by: CGSize = .zero) -> CGSize { .zero } }
public struct UIViewRepresentableContext<R: UIViewRepresentable> { public var coordinator: R.Coordinator { fatalError() } }
@MainActor @preconcurrency public protocol UIViewRepresentable: View where Body == Never {
    associatedtype UIViewType: UIView
    associatedtype Coordinator = Void
    typealias Context = UIViewRepresentableContext<Self>
    func makeUIView(context: Context) -> UIViewType
    func updateUIView(_ v: UIViewType, context: Context)
    func makeCoordinator() -> Coordinator
    func sizeThatFits(_ p: ProposedViewSize, uiView: UIViewType, context: Context) -> CGSize?
}
extension UIViewRepresentable { public var body: Never { fatalError() }; public func sizeThatFits(_ p: ProposedViewSize, uiView: UIViewType, context: Context) -> CGSize? { nil } }
extension UIViewRepresentable where Coordinator == Void { public func makeCoordinator() -> Void {} }
public struct UIEdgeInsets: Sendable { public static let zero = UIEdgeInsets() }
public final class UIColor: @unchecked Sendable { public init(_ c: Color) {}; public static let clear = UIColor(.clear) }
public final class UIFont: @unchecked Sendable { public init?(name: String, size: CGFloat) {}; public static func systemFont(ofSize: CGFloat) -> UIFont { fatalError() } }
public final class UIWindow {}
@MainActor open class UIView: NSObject { public var backgroundColor: UIColor?; public var tintColor: UIColor!; public var bounds: CGRect { .zero }; public var window: UIWindow? { nil }; public var accessibilityLabel: String?; open func didMoveToWindow() {}; @discardableResult open func becomeFirstResponder() -> Bool { true } }
public enum UIReturnKeyType { case done }
public enum UIKeyboardAppearance { case dark }
public final class NSTextContainer: NSObject { public var lineFragmentPadding: CGFloat = 0 }
public final class NSLayoutManager: NSObject { public var numberOfGlyphs: Int { 0 }; public func enumerateLineFragments(forGlyphRange: NSRange, using: @escaping (CGRect, CGRect, NSTextContainer, NSRange, UnsafeMutablePointer<Bool>) -> Void) {}; public func characterRange(forGlyphRange: NSRange, actualGlyphRange: UnsafeMutablePointer<NSRange>?) -> NSRange { NSRange() } }
@MainActor public protocol UITextViewDelegate: AnyObject { func textView(_ v: UITextView, shouldChangeTextIn: NSRange, replacementText: String) -> Bool; func textViewDidChange(_ v: UITextView) }
@MainActor open class UITextView: UIView { public convenience init(usingTextLayoutManager: Bool) { self.init() }; public override init() { super.init() }
    public weak var delegate: UITextViewDelegate?; public var isScrollEnabled = true; public var textContainerInset = UIEdgeInsets.zero; public var textContainer = NSTextContainer(); public var layoutManager = NSLayoutManager()
    public var returnKeyType = UIReturnKeyType.done; public var keyboardAppearance = UIKeyboardAppearance.dark; public var typingAttributes: [NSAttributedString.Key: Any] = [:]; public var attributedText: NSAttributedString!; public var text: String! }
open class NSParagraphStyle: NSObject {}
public final class NSMutableParagraphStyle: NSParagraphStyle { public var lineSpacing: CGFloat = 0 }
extension NSAttributedString.Key { public static let font = NSAttributedString.Key("f"), foregroundColor = NSAttributedString.Key("c"), paragraphStyle = NSAttributedString.Key("p") }
public struct NSStringDrawingOptions: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let usesLineFragmentOrigin = NSStringDrawingOptions(rawValue: 1), usesFontLeading = NSStringDrawingOptions(rawValue: 2) }
public final class NSStringDrawingContext {}
extension NSAttributedString { public func boundingRect(with: CGSize, options: NSStringDrawingOptions, context: NSStringDrawingContext?) -> CGRect { .zero } }

// This app's own.
public struct LocalizedStringKey: ExpressibleByStringInterpolation, Sendable { public init(stringLiteral: String) {} }
public struct ButtonRole: Sendable { public static let destructive = ButtonRole(), cancel = ButtonRole() }
public struct Label<T: View, I: View>: View { public var body: Never { fatalError() } }
extension Label where T == Text, I == Image { public init(_ t: LocalizedStringKey, systemImage: String) {} }
public struct DefaultShareLabel: View { public var body: Never { fatalError() } }
public struct ShareLink<L: View>: View { public var body: Never { fatalError() } }
extension ShareLink { public init(item: String, subject: Text? = nil, message: Text? = nil, @ViewBuilder label: () -> L) {} }
public struct Menu<L: View, C: View>: View { public init(@ViewBuilder content: () -> C, @ViewBuilder label: () -> L) {}; public var body: Never { fatalError() } }
extension Button where L == Text { public init(_ t: LocalizedStringKey, role: ButtonRole?, action: @escaping @MainActor () -> Void) {} }
extension Visibility { public static var automatic: Visibility { .visible } }
extension View {
    public func confirmationDialog<A: View, M: View>(_ t: LocalizedStringKey, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M) -> some View { V() }
    public func kerning(_ k: CGFloat) -> some View { V() }
    public func clipped(antialiased: Bool = false) -> some View { V() }
    public func scaleEffect(x: CGFloat = 1, y: CGFloat = 1, anchor: UnitPoint = .center) -> some View { V() }
    public func onAppear(perform: (() -> Void)? = nil) -> some View { V() }
}
public typealias CFTimeInterval = Double
public struct CAFrameRateRange: Sendable { public init(minimum: Float, maximum: Float, preferred: Float? = nil) {} }
public struct Selector { public init(_ s: String) {} }
public final class CADisplayLink { public init(target: Any, selector: Selector) {}; public var preferredFrameRateRange: CAFrameRateRange { get { fatalError() } set {} }; public func add(to: RunLoop, forMode: RunLoop.Mode) {}; public func invalidate() {}; public var targetTimestamp: CFTimeInterval { 0 } }
@MainActor public enum UIAccessibility { public static var isReduceMotionEnabled: Bool { false } }
extension UIView { public var isOpaque: Bool { get { true } set {} }; public var isUserInteractionEnabled: Bool { get { true } set {} }; public func setNeedsDisplay() {} }

public final class CGImage { public var width: Int { 0 }; public var height: Int { 0 } }
public enum CGImageAlphaInfo: UInt32 { case premultipliedFirst = 2 }
public struct CGBitmapInfo: OptionSet { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let byteOrder32Little = CGBitmapInfo(rawValue: 8192) }
public final class CGColorSpace { public init?(name: NSString) {}; public static let sRGB: NSString = "sRGB" }
public final class CGContext { public init?(data: UnsafeMutableRawPointer?, width: Int, height: Int, bitsPerComponent: Int, bytesPerRow: Int, space: CGColorSpace, bitmapInfo: UInt32) {}; public func draw(_ i: CGImage, in: CGRect) {}; public var data: UnsafeMutableRawPointer? { nil }; public var bytesPerRow: Int { 0 } }
public final class CGImageSource {}
public func CGImageSourceCreateWithURL(_ u: CFURL, _ o: NSDictionary?) -> CGImageSource? { nil }
public func CGImageSourceCreateImageAtIndex(_ s: CGImageSource, _ i: Int, _ o: NSDictionary?) -> CGImage? { nil }

public protocol MTLBuffer: AnyObject {}
public protocol MTLTexture: AnyObject { var width: Int { get }; var height: Int { get }; func replace(region: MTLRegion, mipmapLevel: Int, withBytes: UnsafeRawPointer, bytesPerRow: Int) }
public struct MTLRegion {}
public func MTLRegionMake2D(_ x: Int, _ y: Int, _ w: Int, _ h: Int) -> MTLRegion { MTLRegion() }
public protocol MTLFunction: AnyObject {}
public protocol MTLLibrary: AnyObject { func makeFunction(name: String) -> MTLFunction? }
public protocol MTLRenderPipelineState: AnyObject {}
public protocol MTLDrawable: AnyObject {}
public protocol CAMetalDrawable: MTLDrawable {}
public struct MTLResourceOptions: OptionSet { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let storageModeShared = MTLResourceOptions([]) }
public struct MTLTextureUsage: OptionSet { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let shaderRead = MTLTextureUsage(rawValue: 1) }
public enum MTLPixelFormat { case bgra8Unorm }
public enum MTLBlendFactor { case one, oneMinusSourceAlpha }
public enum MTLPrimitiveType { case triangle, triangleStrip }
public enum MTLIndexType { case uint16 }
public struct MTLClearColor { public init(red: Double, green: Double, blue: Double, alpha: Double) {} }
public final class MTLRenderPassDescriptor {}
public final class MTLTextureDescriptor { public static func texture2DDescriptor(pixelFormat: MTLPixelFormat, width: Int, height: Int, mipmapped: Bool) -> MTLTextureDescriptor { fatalError() }; public var usage: MTLTextureUsage = [] }
public final class MTLRenderPipelineColorAttachmentDescriptor { public var pixelFormat = MTLPixelFormat.bgra8Unorm, isBlendingEnabled = false; public var sourceRGBBlendFactor = MTLBlendFactor.one, sourceAlphaBlendFactor = MTLBlendFactor.one, destinationRGBBlendFactor = MTLBlendFactor.one, destinationAlphaBlendFactor = MTLBlendFactor.one }
public final class MTLRenderPipelineColorAttachmentDescriptorArray { public subscript(i: Int) -> MTLRenderPipelineColorAttachmentDescriptor! { nil } }
public final class MTLRenderPipelineDescriptor { public init() {}; public var vertexFunction: MTLFunction?, fragmentFunction: MTLFunction?; public var colorAttachments: MTLRenderPipelineColorAttachmentDescriptorArray { fatalError() } }
public protocol MTLRenderCommandEncoder: AnyObject {
    func setRenderPipelineState(_ s: MTLRenderPipelineState); func setVertexBuffer(_ b: MTLBuffer?, offset: Int, index: Int); func setVertexBytes(_ b: UnsafeRawPointer, length: Int, index: Int); func setFragmentBytes(_ b: UnsafeRawPointer, length: Int, index: Int); func setFragmentTexture(_ t: MTLTexture?, index: Int)
    func drawIndexedPrimitives(type: MTLPrimitiveType, indexCount: Int, indexType: MTLIndexType, indexBuffer: MTLBuffer, indexBufferOffset: Int); func drawPrimitives(type: MTLPrimitiveType, vertexStart: Int, vertexCount: Int); func endEncoding() }
public protocol MTLBlitCommandEncoder: AnyObject { func generateMipmaps(for: MTLTexture); func endEncoding() }
public protocol MTLCommandBuffer: AnyObject { func makeRenderCommandEncoder(descriptor: MTLRenderPassDescriptor) -> MTLRenderCommandEncoder?; func makeBlitCommandEncoder() -> MTLBlitCommandEncoder?; func present(_ d: MTLDrawable); func commit() }
public protocol MTLCommandQueue: AnyObject { func makeCommandBuffer() -> MTLCommandBuffer? }
public protocol MTLDevice: AnyObject { func makeCommandQueue() -> MTLCommandQueue?; func makeDefaultLibrary() -> MTLLibrary?; func makeRenderPipelineState(descriptor: MTLRenderPipelineDescriptor) throws -> MTLRenderPipelineState; func makeBuffer(bytes: UnsafeRawPointer, length: Int, options: MTLResourceOptions) -> MTLBuffer?; func makeTexture(descriptor: MTLTextureDescriptor) -> MTLTexture? }
public func MTLCreateSystemDefaultDevice() -> MTLDevice? { nil }
@MainActor public protocol MTKViewDelegate: AnyObject { func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize); func draw(in view: MTKView) }
@MainActor open class MTKView: UIView { public weak var delegate: MTKViewDelegate?; public var device: MTLDevice?; public var colorPixelFormat = MTLPixelFormat.bgra8Unorm; public var clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0); public var isPaused = false, enableSetNeedsDisplay = false; public var currentRenderPassDescriptor: MTLRenderPassDescriptor? { nil }; public var currentDrawable: CAMetalDrawable? { nil } }
public struct Divider: View { public init() {}; public var body: Never { fatalError() } }
public class AVAudioPlayer { public init(contentsOf: URL) throws {}; public var volume: Float = 1; public var currentTime: Double = 0; @discardableResult public func prepareToPlay() -> Bool { true }; @discardableResult public func play() -> Bool { true } }
public class AVAudioSession { public struct Category { public static let ambient = Category() }; public struct Mode { public static let `default` = Mode() }; public static func sharedInstance() -> AVAudioSession { AVAudioSession() }; public func setCategory(_ c: Category, mode: Mode) throws {}; public func setActive(_ b: Bool) throws {} }
