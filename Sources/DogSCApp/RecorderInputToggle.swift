import AppKit
import SwiftUI

/// SwiftUI's root focus-effect policy does not suppress NSSwitch's native
/// AppKit ring. Keep the native switch and responder, with the same neutral,
/// keyboard-only capsule cue used by the other recorder controls.
struct RecorderInputToggleStyle: ToggleStyle {
    let title: String

    func makeBody(configuration: Configuration) -> some View {
        Surface(configuration: configuration, title: title)
    }

    private struct Surface: View {
        let configuration: Configuration
        let title: String
        @State private var hasFocus = false

        var body: some View {
            HStack(spacing: 8) {
                configuration.label.accessibilityHidden(true)
                Spacer(minLength: 8)
                RecorderInputSwitch(isOn: configuration.$isOn, title: title) {
                    hasFocus = $0
                }
                .fixedSize()
                .appKeyboardFocus(in: Capsule(), color: RecorderStyle.ink.opacity(0.40), isFocused: hasFocus)
            }
        }
    }
}

private struct RecorderInputSwitch: NSViewRepresentable {
    @Binding var isOn: Bool
    let title: String
    let onFocusChange: (Bool) -> Void
    @Environment(\.isEnabled) private var isEnabled

    func makeCoordinator() -> Coordinator { Coordinator(isOn: $isOn) }

    func makeNSView(context: Context) -> RecorderInputSwitchNSView {
        let control = RecorderInputSwitchNSView()
        control.focusRingType = .none
        control.target = context.coordinator
        control.action = #selector(Coordinator.changed(_:))
        return control
    }

    func updateNSView(_ control: RecorderInputSwitchNSView, context: Context) {
        context.coordinator.isOn = $isOn
        control.onFocusChange = onFocusChange
        control.isEnabled = isEnabled
        control.state = isOn ? .on : .off
        control.setAccessibilityLabel(title)
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: RecorderInputSwitchNSView, context: Context) -> CGSize? {
        nsView.intrinsicContentSize
    }

    @MainActor final class Coordinator: NSObject {
        var isOn: Binding<Bool>
        init(isOn: Binding<Bool>) { self.isOn = isOn }
        @objc func changed(_ sender: NSSwitch) { isOn.wrappedValue = sender.state == .on }
    }
}

private final class RecorderInputSwitchNSView: NSSwitch {
    var onFocusChange: (Bool) -> Void = { _ in }

    override func draw(_ dirtyRect: NSRect) {
        let track = bounds.insetBy(dx: 0, dy: 1)
        let radius = track.height / 2
        let isOn = state == .on
        let trackColor: NSColor
        if isOn {
            trackColor = isEnabled
                ? .systemBlue
                : NSColor.systemBlue.withAlphaComponent(0.45)
        } else {
            let off = RecorderStyle.adaptive(
                NSColor(white: 0.80, alpha: 1),
                NSColor(white: 0.30, alpha: 1)
            )
            trackColor = isEnabled ? off : off.withAlphaComponent(0.5)
        }

        trackColor.setFill()
        NSBezierPath(
            roundedRect: track,
            xRadius: radius,
            yRadius: radius
        ).fill()

        let knobDiameter = track.height - 4
        let knobRect = NSRect(
            x: isOn ? track.maxX - knobDiameter - 2 : track.minX + 2,
            y: track.minY + 2,
            width: knobDiameter,
            height: knobDiameter
        )
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowOffset = NSSize(width: 0, height: -1)
        shadow.shadowBlurRadius = 2
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.28)
        shadow.set()
        NSColor.white.setFill()
        NSBezierPath(ovalIn: knobRect).fill()
        NSGraphicsContext.restoreGraphicsState()
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }

    override func becomeFirstResponder() -> Bool {
        let accepted = super.becomeFirstResponder()
        if accepted { reportFocus() }
        return accepted
    }

    override func resignFirstResponder() -> Bool {
        let accepted = super.resignFirstResponder()
        if accepted { reportFocus() }
        return accepted
    }

    private func reportFocus() {
        // Avoid publishing SwiftUI state during the native view update. Read
        // the current responder when delivered, so rapid Tab does not leave
        // a stale cue or manufacture another focus target.
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.onFocusChange(self.window?.firstResponder === self)
        }
    }
}
