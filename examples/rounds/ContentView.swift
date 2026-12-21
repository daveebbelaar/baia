import SwiftUI
import RoundsKit

struct ContentView: View {
    @Environment(\.scenePhase) private var scene
    @State private var coach = Coach()
    @State private var start: ContinuousClock.Instant?
    @State private var elapsed: Duration = .zero
    @State private var phase = Interval.ready
    @State private var muted = false
    @ScaledMetric private var size = 252.0

    private var seconds: Int { max(0, phase.end - Int(elapsed.components.seconds)) }
    private var running: Bool { start != nil }
    private var action: String {
        if running { return "Pause" }
        return phase == .ready || phase == .done ? "Start" : "Resume"
    }
    private var title: String {
        switch phase {
        case .ready: "Kettlebell"
        case .countdown: "Get ready"
        case .squat: "Goblet squat"
        case .rest: "Rest"
        case .swing: "Swing"
        case .done: "Complete"
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Space.xxl) {
                    Text(title).font(.largeTitle.bold()).accessibilityIdentifier("phase")
                    ZStack {
                        Circle().stroke(.quaternary, lineWidth: 12)
                        Circle().trim(from: 0, to: phase.length > 0 ? CGFloat(seconds) / CGFloat(phase.length) : 1)
                            .stroke(phase == .rest ? Color.cyan : .mint,
                                    style: StrokeStyle(lineWidth: 12, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        VStack {
                            Text(phase == .ready ? "20" : String(seconds))
                                .font(.system(size: 88, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                            Text("seconds").font(.headline)
                        }
                    }
                    .aspectRatio(1, contentMode: .fit).frame(maxWidth: min(size, 320))
                    .accessibilityElement(children: .combine)
                    Text(phase == .ready ? "Goblet squat, then swing" :
                         phase == .rest ? "Next up, swing" :
                         phase == .done ? "Two exercises finished" :
                         phase == .swing ? "Last exercise" : "20 seconds on, 10 seconds off")
                        .font(.title3).foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.center).padding(Space.xxl).frame(maxWidth: .infinity)
            }
            .defaultScrollAnchor(.center, for: .alignment)
            .navigationTitle("Rounds").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Button(muted ? "Enable coach" : "Mute coach", systemImage: muted ? "speaker.slash" : "speaker.wave.2") {
                    muted.toggle()
                    if muted { coach.stop() }
                }.accessibilityIdentifier("sound")
            }
            .safeAreaInset(edge: .bottom) {
                HStack(spacing: Space.lg) {
                    Button {
                        running ? pause() : begin()
                    } label: {
                        Label(action, systemImage: running ? "pause.fill" : "play.fill")
                            .font(.headline).frame(minWidth: 112)
                    }
                        .buttonStyle(.glassProminent).tint(.indigo).controlSize(.extraLarge)
                        .accessibilityIdentifier("timer")
                    if phase != .ready {
                        Button("Reset", systemImage: "arrow.counterclockwise") {
                            pause()
                            phase = .ready
                            elapsed = .zero
                        }.labelStyle(.iconOnly).buttonStyle(.glass).controlSize(.extraLarge)
                            .accessibilityIdentifier("reset")
                    }
                }.padding()
            }
        }
        .onChange(of: scene) { if scene != .active && running { pause() } }
        .task(id: start) {
            guard let start else { return }
            while !Task.isCancelled && running {
                elapsed = start.duration(to: .now)
                let next = Interval.at(Int(elapsed.components.seconds))
                if next != phase {
                    phase = next
                    if !muted { coach.play(next) }
                    if next == .done { self.start = nil; return }
                }
                try? await Task.sleep(for: .milliseconds(50))
            }
        }
    }

    private func begin() {
        if phase == .done { elapsed = .zero }
        start = .now - elapsed
    }

    private func pause() {
        if let start { elapsed = start.duration(to: .now) }
        if phase == .countdown {
            elapsed = .zero
            phase = .ready
        }
        start = nil
        coach.stop()
    }
}
