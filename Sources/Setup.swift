import SwiftUI

struct Setup: View {
    let engine: Dictation
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var entered = false
    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 12) {
                ribbon.frame(height: 75).padding(.bottom, 8)
                Text("Dictate on your Mac").font(.system(size: 24, weight: .semibold)).tracking(-0.65)
                Text("Rumble 2 Flash turns speech into text offline.\nYour audio stays on this Mac.")
                    .foregroundStyle(Color.muted).multilineTextAlignment(.center).lineSpacing(3)
                modelAction.padding(.top, 9)
            }.padding(.vertical, 30).frame(maxWidth: .infinity)
            Rectangle().fill(Color.line).frame(height: 1)
            VStack(spacing: 18) {
                permission("mic", "Microphone", "Record while you dictate.", engine.microphone) {
                    Task { await engine.allowMic() }
                }
                permission("keyboard", "Accessibility", "Use your shortcut and insert text.", engine.access) {
                    let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
                    _ = AXIsProcessTrustedWithOptions(options)
                    engine.settings("Accessibility")
                }
                if engine.access && engine.microphone && engine.model == .ready && !engine.listeningForKey {
                    Button("Reconnect shortcut") { engine.refreshPermissions() }
                    Text("If this keeps happening, quit Wispr and reopen it.").foregroundStyle(Color.muted)
                }
            }.padding(24)
        }.surface().onAppear { entered = true }
        .task {
            while !Task.isCancelled && !engine.ready {
                engine.refreshPermissions()
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }
    private var ribbon: some View {
        GeometryReader { geo in
            let count = 59
            HStack(spacing: 0) {
                ForEach(0..<count, id: \.self) { i in
                    let x = Double(i - count / 2) / 29
                    let envelope = pow(1 - abs(x), 1.3)
                    let pulse = 0.19 + 0.81 * abs(cos(11 * x + 0.1) * cos(4 * x - 0.48))
                    Capsule().fill(Color.highlight.opacity(0.28 + 0.72 * envelope))
                        .frame(width: 3.6, height: 4 + 73 * envelope * pulse)
                        .frame(width: geo.size.width / CGFloat(count))
                }
            }.frame(height: geo.size.height)
        }.padding(.horizontal, 28).scaleEffect(y: entered || reduce ? 1 : 0.92)
            .opacity(entered ? 1 : 0.3).animation(.easeOut(duration: 0.25), value: entered).accessibilityHidden(true)
    }
    @ViewBuilder private var modelAction: some View {
        switch engine.model {
        case .missing:
            Button { engine.prepare(download: true) } label: { ActionLabel(title: "Download model · 724 MB", symbol: "arrow.down.to.line") }.buttonStyle(PressStyle())
        case .downloading(let progress):
            HStack {
                ProgressView(value: progress).tint(.honey).frame(width: 150)
                Text(progress, format: .percent.precision(.fractionLength(0))).monospacedDigit()
                IconButton(icon: "xmark", title: "Cancel download", action: engine.cancelDownload)
            }.frame(height: 37)
        case .warming:
            HStack { ProgressView().controlSize(.small); Text("Preparing Rumble 2 Flash…") }.frame(height: 37)
        case .failed(let reason):
            Text(reason).foregroundStyle(Color.muted).padding(.horizontal).fixedSize(horizontal: false, vertical: true)
            Button("Retry download") { engine.prepare(download: true) }
        case .ready: Label("Model ready", systemImage: "checkmark.circle.fill").foregroundStyle(Color.mintInk).frame(height: 37)
        }
    }
    private func permission(_ icon: String, _ title: String, _ description: String, _ granted: Bool,
                            action: @escaping () -> Void) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.system(size: 18)).frame(width: 22)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).fontWeight(.medium)
                Text(description).font(.system(size: 12)).foregroundStyle(Color.muted)
            }
            Spacer()
            if granted { Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.mintInk).accessibilityLabel("Allowed") }
            else { Button("Allow", action: action).controlSize(.regular) }
        }
    }
}
