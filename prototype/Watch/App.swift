import SwiftUI
import HealthKit
import WatchKit

@main
struct WottaApp: App {
    @StateObject private var timer = WorkoutTimer()

    var body: some Scene {
        WindowGroup {
            VStack(spacing: 5) {
                Text(timer.title).font(.headline)
                if timer.active {
                    Text(String(format: "%02d:%02d", timer.seconds / 60, timer.seconds % 60))
                        .font(.system(size: 42, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(timer.resting ? Color.cyan : Color.green)
                    HStack {
                        Button(timer.paused ? "Riprendi" : "Pausa") { timer.toggle() }
                        Button("Avanti") { timer.next() }.disabled(timer.paused)
                    }.font(.caption)
                    Button("Termina", role: .destructive) { timer.stop() }
                        .buttonStyle(.plain)
                } else {
                    Button("Avvia") { Task { await timer.start() } }
                        .disabled(timer.busy)
                }
            }
        }
    }
}

@MainActor
final class WorkoutTimer: NSObject, ObservableObject, HKWorkoutSessionDelegate {
    @Published private(set) var title = "Wotta · 30 / 15 / 30"
    @Published private(set) var seconds = 0
    @Published private(set) var paused = false
    @Published private(set) var active = false
    @Published private(set) var busy = false
    var resting: Bool { state.phase == 1 }

    private let store = HKHealthStore()
    private var session: HKWorkoutSession?
    private var state = Wotta()
    private var loop: Task<Void, Never>?
    private let origin = ContinuousClock.now

    private var now: UInt64 {
        let d = origin.duration(to: .now).components
        return UInt64(d.seconds) * 1000 + UInt64(d.attoseconds / 1_000_000_000_000_000)
    }

    func start() async {
        guard !busy, session == nil else { return }
        busy = true
        title = "Avvio…"
        do {
            let workout = HKObjectType.workoutType()
            try await store.requestAuthorization(toShare: [workout], read: [])
            guard store.authorizationStatus(for: workout) == .sharingAuthorized else {
                finish("Autorizza gli allenamenti in Salute")
                return
            }
            let config = HKWorkoutConfiguration()
            config.activityType = .functionalStrengthTraining
            config.locationType = .indoor
            let current = try HKWorkoutSession(healthStore: store, configuration: config)
            session = current
            current.delegate = self
            current.startActivity(with: Date())
        } catch {
            finish(error.localizedDescription)
        }
    }

    private func begin() {
        busy = false
        active = true
        wotta_start(&state, now, 30_000, 15_000, 30_000)
        loop = Task { [weak self] in
            while !Task.isCancelled {
                self?.refresh()
                try? await Task.sleep(for: .milliseconds(200))
            }
        }
    }

    private func refresh() {
        guard active else { return }
        let remaining = wotta_tick(&state, now)
        if state.phase == 3 {
            WKInterfaceDevice.current().play(.success)
            finish("Completato")
            return
        }
        let label = ["Serie 1 di 2", "Recupero", "Serie 2 di 2"][Int(state.phase)]
        if title != label {
            title = label
            WKInterfaceDevice.current().play(resting ? .stop : .start)
        }
        let value = Int((remaining + 999) / 1000)
        if seconds != value { seconds = value }
    }

    func next() {
        guard active, !paused else { return }
        wotta_next(&state, now)
        refresh()
    }

    func toggle() {
        if paused { session?.resume() } else { session?.pause() }
    }

    func stop() { finish("Interrotto") }

    private func finish(_ message: String) {
        loop?.cancel()
        let current = session
        session = nil
        if let current, current.state != .ended { current.end() }
        active = false
        paused = false
        busy = false
        title = message
    }

    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession,
        didChangeTo toState: HKWorkoutSessionState,
        from fromState: HKWorkoutSessionState, date: Date) {
        Task { @MainActor in
            guard self.session === workoutSession else { return }
            switch toState {
            case .running where !self.active:
                self.begin()
            case .paused, .running:
                self.paused = toState == .paused
                wotta_pause(&self.state, self.now, self.paused ? 1 : 0)
                self.refresh()
            case .ended, .stopped:
                self.stop()
            default: break
            }
        }
    }

    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession,
        didFailWithError error: Error) {
        Task { @MainActor in
            guard self.session === workoutSession else { return }
            self.finish(error.localizedDescription)
        }
    }
}
