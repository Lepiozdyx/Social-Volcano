import SwiftUI
import SwiftData

// MARK: - Two Finger Pan Modifier

struct TwoFingerPanModifier: ViewModifier {
    @Binding var offset: CGSize
    @Binding var lastOffset: CGSize
    @Binding var scale: CGFloat
    @Binding var lastScale: CGFloat
    var onTap: (() -> Void)? = nil

    func body(content: Content) -> some View {
        content
            .background(
                CanvasGestureInstaller(
                    offset: $offset,
                    lastOffset: $lastOffset,
                    scale: $scale,
                    lastScale: $lastScale,
                    onTap: onTap
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .allowsHitTesting(false)
            )
    }
}

struct CanvasGestureInstaller: UIViewRepresentable {
    @Binding var offset: CGSize
    @Binding var lastOffset: CGSize
    @Binding var scale: CGFloat
    @Binding var lastScale: CGFloat
    var onTap: (() -> Void)? = nil

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = false

        DispatchQueue.main.async {
            guard let window = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .flatMap({ $0.windows })
                .first(where: { $0.isKeyWindow })
            else { return }

            let pan = UIPanGestureRecognizer(
                target: context.coordinator,
                action: #selector(Coordinator.handlePan(_:))
            )
            pan.minimumNumberOfTouches = 2
            pan.maximumNumberOfTouches = 2
            pan.delegate = context.coordinator

            let pinch = UIPinchGestureRecognizer(
                target: context.coordinator,
                action: #selector(Coordinator.handlePinch(_:))
            )
            pinch.delegate = context.coordinator

            let tap = UITapGestureRecognizer(
                target: context.coordinator,
                action: #selector(Coordinator.handleTap(_:))
            )
            tap.numberOfTouchesRequired = 1
            tap.numberOfTapsRequired = 1
            tap.require(toFail: pan)
            tap.delegate = context.coordinator

            window.addGestureRecognizer(pan)
            window.addGestureRecognizer(pinch)
            window.addGestureRecognizer(tap)

            context.coordinator.installedPan = pan
            context.coordinator.installedPinch = pinch
            context.coordinator.installedTap = tap
        }

        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.parent = self
    }

    static func dismantleUIView(_ uiView: UIView, coordinator: Coordinator) {
        coordinator.installedPan?.view?.removeGestureRecognizer(coordinator.installedPan!)
        coordinator.installedPinch?.view?.removeGestureRecognizer(coordinator.installedPinch!)
        coordinator.installedTap?.view?.removeGestureRecognizer(coordinator.installedTap!)
    }

    class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var parent: CanvasGestureInstaller
        weak var installedPan: UIPanGestureRecognizer?
        weak var installedPinch: UIPinchGestureRecognizer?
        weak var installedTap: UITapGestureRecognizer?

        init(_ parent: CanvasGestureInstaller) { self.parent = parent }

        func gestureRecognizer(
            _ gr: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
        ) -> Bool {
            if (gr == installedPan && other == installedPinch) ||
               (gr == installedPinch && other == installedPan) { return true }
            return false
        }

        func gestureRecognizer(
            _ gr: UIGestureRecognizer,
            shouldRequireFailureOf other: UIGestureRecognizer
        ) -> Bool {
            if gr == installedTap {
                let name = String(describing: type(of: other))
                if name.contains("Button") || name.contains("Tap") || name.contains("Click") {
                    return true
                }
            }
            return false
        }

        @objc func handlePan(_ g: UIPanGestureRecognizer) {
            let t = g.translation(in: g.view)
            switch g.state {
            case .changed:
                parent.offset = CGSize(
                    width:  parent.lastOffset.width  + t.x,
                    height: parent.lastOffset.height + t.y
                )
            case .ended, .cancelled:
                parent.lastOffset = parent.offset
            default: break
            }
        }

        @objc func handlePinch(_ g: UIPinchGestureRecognizer) {
            switch g.state {
            case .changed:
                parent.scale = max(0.3, min(3.0, parent.lastScale * g.scale))
            case .ended, .cancelled:
                parent.lastScale = parent.scale
            default: break
            }
        }

        @objc func handleTap(_ g: UITapGestureRecognizer) {
            guard g.state == .recognized else { return }
            if let window = g.view,
               hitTestIsInteractive(view: window, point: g.location(in: window)) {
                return
            }
            parent.onTap?()
        }

        private func hitTestIsInteractive(view: UIView, point: CGPoint) -> Bool {
            guard let hit = view.hitTest(point, with: nil) else { return false }
            var v: UIView? = hit
            while let current = v {
                if current is UIControl { return true }
                let name = String(describing: type(of: current))
                if name.contains("Button") || name.contains("Gesture") { return true }
                v = current.superview
            }
            return false
        }
    }
}

class PassthroughView: UIView {}

// MARK: - Canvas Tab

enum CanvasTab {
    case display, free, ledger
}

// MARK: - Action Menu

enum NodeAction {
    case createCourt, groupPeople, addOptions
}

// MARK: - Home View

struct HomeView: View {
    @Environment(\.modelContext) private var context
    @Query private var people: [PersonNode]
    @Query private var courts: [Court]
    @Query private var connections: [Connection]

    // Canvas state
    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero

    // UI state
    @State private var activeTab: CanvasTab = .free
    @State private var showAddPerson = false
    @State private var showAddCourt = false
    @State private var showLedger = false
    @State private var actionMenuFor: PersonNode? = nil

    // Connection mode
    @State private var connectingFrom: PersonNode? = nil

    private let accent = Color(red: 0.85, green: 0.65, blue: 0.13)
    private let dark   = Color(red: 0.48, green: 0.08, blue: 0.08)
    private let darkPurple = Color(red: 0.28, green: 0.06, blue: 0.35)

    private let hints = """
    • Tap — Create a node (add person)
    • Long Press — Open action menu (Create Circle / Group People / Additional Options)
    • Tap one node, then tap another — Create a connection line
    • Pinch — Zoom in / out
    • Two-finger drag — Move / pan canvas
    """

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.6, green: 0.15, blue: 0.0),
                    Color(red: 0.45, green: 0.08, blue: 0.0),
                    Color(red: 0.35, green: 0.06, blue: 0.0)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                navBar
                tabRow

                ZStack(alignment: .bottomLeading) {
                    canvasArea
                    hintsBox
                        .padding(16)
                        .padding(.bottom, 8)
                }
                .clipped()
            }

            if showLedger {
                LedgerView(onClose: { showLedger = false })
                    .transition(.move(edge: .bottom))
                    .onDisappear { activeTab = .free }
            }

            if let person = actionMenuFor {
                actionMenu(for: person)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: showAddPerson)
        .animation(.easeInOut(duration: 0.2), value: showAddCourt)
        .animation(.easeInOut(duration: 0.25), value: showLedger)
        .animation(.easeInOut(duration: 0.15), value: actionMenuFor?.id)
        .sheet(isPresented: $showAddPerson) {
            AddPersonSheet(
                onCreated: { _ in showAddPerson = false },
                onCancel: { showAddPerson = false }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showAddCourt) {
            AddCourtSheet(
                onCreated: { _ in showAddCourt = false },
                onCancel: { showAddCourt = false }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
    }

    // MARK: - Nav Bar

    private var navBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "mountain.2.fill")
                .font(.system(size: 22))
                .foregroundColor(accent)
            Text("SOCIAL VOLCANO")
                .font(.system(size: 18, weight: .black))
                .tracking(1)
                .foregroundColor(accent)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.top, 55.fitH)
        .padding(.bottom, 10)
    }

    // MARK: - Tab Row

    private var tabRow: some View {
        HStack(spacing: 10) {
            tabButton(.display, icon: "square.3.layers.3d", label: "Display")
            tabButton(.free,    icon: "person.2.fill",      label: "Free")
            tabButton(.ledger,  icon: "book.fill",           label: "Ledger") {
                showLedger = true
            }
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 10)
    }

    private func tabButton(_ tab: CanvasTab, icon: String, label: String, action: (() -> Void)? = nil) -> some View {
        let isSelected = activeTab == tab
        return Button {
            activeTab = tab
            action?()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 13))
                Text(label)
                    .font(.system(size: 14, weight: .medium))
            }
            .foregroundColor(isSelected ? accent : accent.opacity(0.7))
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(accent.opacity(isSelected ? 1 : 0.5), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Canvas Area

    private var canvasArea: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(courts) { court in
                    if activeTab == .free {
                        courtCircle(court)
                    }
                }
                ForEach(connections) { conn in
                    connectionLine(conn, size: geo.size)
                }
                ForEach(Array(people.enumerated()), id: \.element.id) { index, person in
                    if activeTab == .display {
                        displayNode(person, index: index, total: people.count, size: geo.size)
                    } else {
                        personNode(person)
                    }
                }
            }
            .scaleEffect(scale)
            .offset(offset)
            .contentShape(Rectangle())
            // Canvas tap handled via UIKit UITapGestureRecognizer in modifier —
            // correctly yields to SwiftUI node buttons, works on empty canvas too.
            .modifier(TwoFingerPanModifier(
                offset: $offset,
                lastOffset: $lastOffset,
                scale: $scale,
                lastScale: $lastScale,
                onTap: {
                    if activeTab == .display { return }
                    if connectingFrom != nil { connectingFrom = nil; return }
                    if actionMenuFor != nil { actionMenuFor = nil; return }
                    showAddPerson = true
                }
            ))
        }
    }

    // MARK: - Display Node

    private func displayNode(_ person: PersonNode, index: Int, total: Int, size: CGSize) -> some View {
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let radius: CGFloat = min(size.width, size.height) * 0.32
        let angle = (2 * CGFloat.pi / CGFloat(max(total, 1))) * CGFloat(index) - CGFloat.pi / 2
        let x = center.x + radius * cos(angle)
        let y = center.y + radius * sin(angle)
        let isConnecting = connectingFrom?.id == person.id

        return VStack(spacing: 4) {
            ZStack {
                Circle()
                    .fill(RadialGradient(colors: [accent.opacity(0.4), Color.clear], center: .center, startRadius: 18, endRadius: 38))
                    .frame(width: 76, height: 76)
                Circle()
                    .stroke(style: StrokeStyle(lineWidth: 1.2, dash: [4, 3]))
                    .foregroundColor(accent.opacity(0.6))
                    .frame(width: 56, height: 56)
                Circle()
                    .fill(LinearGradient(colors: [Color(red: 0.75, green: 0.3, blue: 0.0), Color(red: 0.55, green: 0.12, blue: 0.0)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 44, height: 44)
                    .overlay(Circle().stroke(isConnecting ? Color.white : accent, lineWidth: isConnecting ? 2.5 : 1.5).frame(width: 44, height: 44))
                Image(systemName: "mountain.2.fill")
                    .font(.system(size: 18))
                    .foregroundColor(accent)
            }
            Text(person.name)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white)
            if !person.tag.isEmpty {
                Text(person.tag)
                    .font(.system(size: 10))
                    .foregroundColor(accent.opacity(0.8))
            }
        }
        .position(x: x, y: y)
        .onTapGesture { handleNodeTap(person) }
        .onLongPressGesture { actionMenuFor = person }
    }

    // MARK: - Court Circle

    private func courtCircle(_ court: Court) -> some View {
        Circle()
            .stroke(court.courtColor.color, lineWidth: 2)
            .frame(width: court.radius * 2, height: court.radius * 2)
            .overlay(
                Text(court.name)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(court.courtColor.color)
                    .offset(y: -(court.radius + 14))
            )
            .position(x: court.x, y: court.y)
            .gesture(
                DragGesture()
                    .onChanged { val in court.x = val.location.x; court.y = val.location.y }
                    .onEnded { _ in try? context.save() }
            )
    }

    private func isInsideCourt(_ person: PersonNode, court: Court) -> Bool {
        let dx = person.x - court.x
        let dy = person.y - court.y
        return sqrt(dx * dx + dy * dy) < court.radius
    }

    private func courtsContaining(_ person: PersonNode) -> [Court] {
        courts.filter { isInsideCourt(person, court: $0) }
    }

    private func displayPosition(for person: PersonNode, size: CGSize) -> CGPoint {
        let index = people.firstIndex(where: { $0.id == person.id }) ?? 0
        let total = people.count
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let radius: CGFloat = min(size.width, size.height) * 0.32
        let angle = (2 * CGFloat.pi / CGFloat(max(total, 1))) * CGFloat(index) - CGFloat.pi / 2
        return CGPoint(x: center.x + radius * cos(angle), y: center.y + radius * sin(angle))
    }

    // MARK: - Connection Line

    private func connectionLine(_ conn: Connection, size: CGSize) -> some View {
        let from = people.first(where: { $0.id.uuidString == conn.fromID })
        let to   = people.first(where: { $0.id.uuidString == conn.toID })
        return Group {
            if let f = from, let t = to {
                let fPos = activeTab == .display ? displayPosition(for: f, size: size) : CGPoint(x: f.x, y: f.y)
                let tPos = activeTab == .display ? displayPosition(for: t, size: size) : CGPoint(x: t.x, y: t.y)
                Path { path in path.move(to: fPos); path.addLine(to: tPos) }
                    .stroke(style: StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
                    .foregroundColor(accent.opacity(0.7))
            }
        }
    }

    // MARK: - Person Node

    private func personNode(_ person: PersonNode) -> some View {
        let isConnecting = connectingFrom?.id == person.id
        let highlightColor: Color? = courtsContaining(person).first?.courtColor.color

        return VStack(spacing: 4) {
            ZStack {
                if let hColor = highlightColor {
                    Circle()
                        .stroke(hColor, lineWidth: 3)
                        .frame(width: 64, height: 64)
                        .shadow(color: hColor.opacity(0.6), radius: 6)
                }
                Circle()
                    .fill(RadialGradient(colors: [accent.opacity(0.4), Color.clear], center: .center, startRadius: 18, endRadius: 38))
                    .frame(width: 76, height: 76)
                Circle()
                    .stroke(style: StrokeStyle(lineWidth: 1.2, dash: [4, 3]))
                    .foregroundColor(accent.opacity(0.6))
                    .frame(width: 56, height: 56)
                Circle()
                    .fill(LinearGradient(colors: [Color(red: 0.75, green: 0.3, blue: 0.0), Color(red: 0.55, green: 0.12, blue: 0.0)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 44, height: 44)
                    .overlay(Circle().stroke(isConnecting ? Color.white : accent, lineWidth: isConnecting ? 2.5 : 1.5).frame(width: 44, height: 44))
                Image(systemName: "mountain.2.fill")
                    .font(.system(size: 18))
                    .foregroundColor(accent)
            }
            Text(person.name)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white)
            if !person.tag.isEmpty {
                Text(person.tag)
                    .font(.system(size: 10))
                    .foregroundColor(accent.opacity(0.8))
            }
        }
        .position(x: person.x, y: person.y)
        .onTapGesture { handleNodeTap(person) }
        .onLongPressGesture { actionMenuFor = person }
        .simultaneousGesture(
            DragGesture()
                .onChanged { val in
                    person.x = val.location.x
                    person.y = val.location.y
                    person.courtIDs = courts.filter { isInsideCourt(person, court: $0) }.map { $0.id.uuidString }
                }
                .onEnded { _ in try? context.save() }
        )
    }

    private func handleNodeTap(_ person: PersonNode) {
        if let from = connectingFrom {
            if from.id != person.id {
                let exists = connections.contains(where: {
                    ($0.fromID == from.id.uuidString && $0.toID == person.id.uuidString) ||
                    ($0.fromID == person.id.uuidString && $0.toID == from.id.uuidString)
                })
                if !exists {
                    let conn = Connection(fromID: from.id.uuidString, toID: person.id.uuidString)
                    context.insert(conn)
                    try? context.save()
                }
            }
            connectingFrom = nil
        } else {
            connectingFrom = person
        }
    }

    // MARK: - Action Menu

    private func actionMenu(for person: PersonNode) -> some View {
        let personConns = connections.filter {
            $0.fromID == person.id.uuidString || $0.toID == person.id.uuidString
        }
        return ZStack {
            Color.black.opacity(0.3)
                .ignoresSafeArea()
                .onTapGesture { actionMenuFor = nil }
            VStack(spacing: 0) {
                Text(person.name)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(dark)
                    .padding(.bottom, 12)
                Divider()
                actionMenuButton("Create Circle / Court") {
                    actionMenuFor = nil; showAddCourt = true
                }
                Divider()
                actionMenuButton("Connect to another node") {
                    actionMenuFor = nil; connectingFrom = person
                }
                if !personConns.isEmpty {
                    Divider()
                    ForEach(personConns) { conn in
                        let otherID = conn.fromID == person.id.uuidString ? conn.toID : conn.fromID
                        let otherName = people.first(where: { $0.id.uuidString == otherID })?.name ?? "Unknown"
                        actionMenuButton("Break link with \(otherName)", isDestructive: true) {
                            context.delete(conn); try? context.save(); actionMenuFor = nil
                        }
                        Divider()
                    }
                }
                if personConns.isEmpty { Divider() }
                actionMenuButton("Delete person", isDestructive: true) {
                    personConns.forEach { context.delete($0) }
                    context.delete(person); try? context.save(); actionMenuFor = nil
                }
            }
            .padding(16)
            .background(Color(red: 0.96, green: 0.93, blue: 0.86))
            .cornerRadius(18)
            .padding(.horizontal, 40)
        }
    }

    private func actionMenuButton(_ title: String, isDestructive: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(isDestructive ? .red : dark)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Hints Box

    private var hintsBox: some View {
        Text(hints)
            .font(.system(size: 12))
            .foregroundColor(.white.opacity(0.85))
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 20).fill(Color.black.opacity(0.55)))
    }
}
