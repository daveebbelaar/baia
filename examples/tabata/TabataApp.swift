import SwiftUI
import UserNotifications

@main
struct TabataApp: App {
    @StateObject private var store = WorkoutStore()
    @StateObject private var runner = WorkoutRunner()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(store)
                .environmentObject(runner)
                .preferredColorScheme(.dark)
                .tint(Palette.lime)
                .onAppear {
                    runner.onCheckpoint = { snapshot in store.archive.active = snapshot; store.save() }
                    runner.onFinish = { finished in
                        store.record(finished)
                    }
                    if runner.active == nil, let snapshot = store.archive.active { runner.restore(snapshot) }
                }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .background { runner.setBackgrounded(true) }
                    if phase == .active { runner.setBackgrounded(false) }
                }
                .alert("Unable to Save Workouts", isPresented: Binding(get: { store.error != nil }, set: { if !$0 { store.error = nil } })) {
                    Button("OK") { store.error = nil }
                } message: { Text(store.error ?? "") }
                .alert("Saved Data Restored", isPresented: Binding(get: { store.notice != nil }, set: { if !$0 { store.notice = nil } })) {
                    Button("OK") { store.notice = nil }
                } message: { Text(store.notice ?? "") }
        }
    }
}

enum Palette {
    static let lime = Color(red: 0.78, green: 0.96, blue: 0.32)
    static let ink = Color(red: 0.055, green: 0.065, blue: 0.065)
    static let card = Color(red: 0.105, green: 0.12, blue: 0.115)
    static let rest = Color(red: 0.42, green: 0.78, blue: 0.98)
}

struct BigButton: PrimitiveButtonStyle {
    var color = Palette.lime
    @ViewBuilder
    func makeBody(configuration: Configuration) -> some View {
        if #available(iOS 26.0, *) {
            Button(action: configuration.trigger) {
                configuration.label.font(.headline).frame(maxWidth: .infinity).padding(.vertical, 10)
            }.buttonStyle(.glassProminent).controlSize(.large).tint(color).foregroundStyle(Palette.ink)
                .buttonBorderShape(.roundedRectangle(radius: 24))
        } else {
            Button(action: configuration.trigger) {
                configuration.label.font(.headline).frame(maxWidth: .infinity).padding(.vertical, 10)
            }.buttonStyle(.borderedProminent).controlSize(.large).tint(color).foregroundStyle(Palette.ink)
                .buttonBorderShape(.roundedRectangle(radius: 24))
        }
    }
}

extension View {
    @ViewBuilder func glassControl() -> some View {
        if #available(iOS 26.0, *) { self.glassEffect(.regular.interactive(), in: .circle) }
        else { self.background(.ultraThinMaterial, in: Circle()) }
    }
}

struct HomeView: View {
    @EnvironmentObject private var store: WorkoutStore
    @EnvironmentObject private var runner: WorkoutRunner
    @State private var editor: Workout?
    @State private var showTimer = false
    @State private var tab = 0

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        if runner.active != nil && !runner.finished {
                            Button { showTimer = true } label: { Label("Return to Workout", systemImage: "play.fill") }
                                .buttonStyle(BigButton())
                        }
                        VStack(alignment: .leading, spacing: 20) {
                            HStack {
                                ZStack {
                                    Circle().stroke(Palette.lime.opacity(0.15), lineWidth: 4)
                                    Circle().trim(from: 0, to: 0.72).stroke(Palette.lime, style: StrokeStyle(lineWidth: 4, lineCap: .round)).rotationEffect(.degrees(-90))
                                    Circle().trim(from: 0, to: 0.46).stroke(Palette.rest, style: StrokeStyle(lineWidth: 3, lineCap: .round)).padding(8).rotationEffect(.degrees(-90))
                                }.frame(width: 48, height: 48).accessibilityHidden(true)
                                Spacer()
                                Text("40 / 20").font(.system(.title2, design: .rounded).bold()).monospacedDigit()
                            }
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Interval Timer").font(.title2.bold())
                                Text("Set work, rest and rounds.").foregroundStyle(.secondary)
                            }
                            Button { editor = .custom } label: { Label("New Workout", systemImage: "plus") }
                                .buttonStyle(BigButton())
                                .disabled(runner.active != nil && !runner.finished)
                        }.padding(24).background(Palette.card, in: RoundedRectangle(cornerRadius: 28))

                        HStack {
                            Text("Workouts").font(.title2.bold())
                            Spacer()
                            Button("EMOM") { editor = .emom }
                                .font(.subheadline.bold()).disabled(runner.active != nil && !runner.finished)
                        }
                        ForEach(store.archive.workouts) { workout in
                            NavigationLink {
                                WorkoutDetail(workout: workout) { start(store.archive.workouts.first { $0.id == workout.id } ?? workout) }
                            } label: {
                                WorkoutRow(workout: workout)
                            }.accessibilityIdentifier("workout." + workout.name)
                        }
                    }.padding(24)
                }
                .background(Palette.ink)
                .toolbar(.hidden, for: .navigationBar)
                .sheet(item: $editor) { workout in
                    WorkoutEditor(workout: workout) { selected, save in
                        var selected = selected
                        if save {
                            selected.id = UUID()
                            store.archive.workouts.append(selected)
                            store.save()
                        }
                        editor = nil
                        start(selected)
                    }
                }
            }.tabItem { Label("Workouts", systemImage: "timer") }.tag(0)
            HistoryView().tabItem { Label("Sessions", systemImage: "chart.bar.xaxis") }.tag(2)
            SettingsView().tabItem { Label("Settings", systemImage: "slider.horizontal.3") }.tag(3)
        }
        .fullScreenCover(isPresented: $showTimer) { TimerView() }
        #if DEBUG && targetEnvironment(simulator)
        .onAppear {
            // Layout checks: open a running session directly.
            if ProcessInfo.processInfo.arguments.contains("--preview-workout") { start(.kettlebell) }
        }
        #endif
    }

    private func start(_ workout: Workout) {
        guard runner.active == nil || runner.finished else { showTimer = true; return }
        runner.start(workout)
        showTimer = true
    }
}

// Compact navigation row: graphic, two-line content, disclosure.
// Keep short metadata inline; allow wrapping only for accessibility text sizes.
struct WorkoutRow: View {
    let workout: Workout
    @Environment(\.dynamicTypeSize) private var textSize

    private var exerciseCount: String {
        "\(workout.exercises.count) \(workout.exercises.count == 1 ? "exercise" : "exercises")"
    }

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: "figure.strengthtraining.functional")
                .font(.title2).foregroundStyle(Palette.lime).frame(width: 44)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text(workout.name).font(.headline).foregroundStyle(.white)
                    .lineLimit(textSize.isAccessibilitySize ? nil : 1)
                if textSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 6) {
                        duration
                        Text(exerciseCount)
                    }.font(.subheadline).foregroundStyle(.secondary)
                } else {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 16) {
                            duration
                            Text(exerciseCount)
                        }.fixedSize(horizontal: true, vertical: false)
                        HStack(spacing: 12) {
                            Text(clockText(workout.duration)).monospacedDigit()
                                .accessibilityLabel("Duration, \(clockText(workout.duration))")
                            Text(exerciseCount)
                        }.fixedSize(horizontal: true, vertical: false)
                    }.font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                }
            }.frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }.foregroundStyle(.white).padding(20).background(Palette.card, in: RoundedRectangle(cornerRadius: 24))
            .accessibilityElement(children: .combine)
    }

    private var duration: some View {
        Label(clockText(workout.duration), systemImage: "clock").monospacedDigit()
            .accessibilityLabel("Duration, \(clockText(workout.duration))")
    }
}

struct WorkoutMetrics: View {
    let workout: Workout
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        if textSize.isAccessibilitySize {
            VStack(spacing: 10) {
                LabeledContent("Work", value: "\(workout.work) sec")
                LabeledContent("Rest", value: "\(workout.rest) sec")
                LabeledContent("Intervals", value: "\(workout.intervals)")
            }
        } else {
            HStack(alignment: .top, spacing: 16) {
                metric("Work", value: "\(workout.work) sec", color: Palette.lime)
                metric("Rest", value: "\(workout.rest) sec", color: Palette.rest)
                metric("Intervals", value: "\(workout.intervals)", color: .white)
            }.padding(.vertical, 4)
        }
    }

    private func metric(_ label: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.title3.weight(.semibold)).monospacedDigit().foregroundStyle(color)
        }.frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .ignore).accessibilityLabel("\(label), \(value)")
    }
}

struct ExerciseTitle: View {
    let exercise: String
    var alignment: HorizontalAlignment = .leading

    var body: some View {
        let name = ExerciseName(exercise)
        VStack(alignment: alignment, spacing: 4) {
            Text(name.title)
            if let side = name.side { Text(side).font(.subheadline).foregroundStyle(.secondary) }
        }.accessibilityElement(children: .ignore).accessibilityLabel(name.accessibleName)
    }
}

struct WorkoutDetail: View {
    let workout: Workout
    var start: () -> Void
    @EnvironmentObject private var runner: WorkoutRunner
    @EnvironmentObject private var store: WorkoutStore
    static let weights: [Double] = [4, 6, 8, 10, 12, 14, 16, 18, 20, 22, 24, 26, 28, 32, 36, 40, 48]

    private var kettlebell: Binding<Double> {
        Binding(get: { store.archive.workouts.first { $0.id == workout.id }?.kettlebellKg ?? 0 },
                set: { store.setKettlebell($0 > 0 ? $0 : nil, workout: workout.id) })
    }

    var body: some View {
        List {
            Section {
                Text(workout.name).font(.largeTitle.bold())
                WorkoutMetrics(workout: workout)
                LabeledContent("Duration", value: clockText(workout.duration))
                LabeledContent("Rounds", value: "\(workout.rounds)")
                LabeledContent("Countdown", value: "\(workout.preparation) seconds")
            }
            if workout.source != nil {
                Section {
                    Picker("Kettlebell", selection: kettlebell) {
                        Text("Not Set").tag(0.0)
                        ForEach(Self.weights, id: \.self) { Text(kgText($0)).tag($0) }
                    }
                } footer: { Text("Saved with each session.") }
            }
            Section("Exercises") {
                ForEach(Array(workout.exercises.enumerated()), id: \.offset) { index, exercise in
                    HStack(spacing: 16) {
                        Text(String(format: "%02d", index + 1)).monospacedDigit().foregroundStyle(Palette.lime)
                        ExerciseTitle(exercise: exercise)
                    }.padding(.vertical, 5)
                }
            }
            if let source = workout.source, let url = URL(string: source) {
                Section {
                    Link("Watch Workout Video", destination: url)
                    Text("Samuel Jordan").font(.subheadline)
                    Text("40 seconds work, 20 seconds rest. Two rounds, with no rest after the last exercise. Warm up before starting.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
        }.navigationTitle("Workout").navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .bottom) {
                Button(action: start) { Label("Start Workout", systemImage: "play.fill") }
                    .buttonStyle(BigButton()).accessibilityIdentifier("startWorkout").padding().background(Palette.ink)
                    .disabled(runner.active != nil && !runner.finished)
            }
    }
}

struct WorkoutEditor: View {
    @State var workout: Workout
    var start: (Workout, Bool) -> Void
    @State private var save = false
    @State private var exerciseText = ""
    @State private var preset = "Intervals"
    @Environment(\.dismiss) private var dismiss

    private var configured: Workout {
        var value = workout
        let names = exerciseText.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        value.exercises = names.isEmpty ? [workout.rest == 0 ? "Complete your reps" : "Work"] : names
        return value
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(clockText(configured.duration)).font(.system(size: 48, weight: .bold, design: .rounded)).monospacedDigit()
                    WorkoutMetrics(workout: configured)
                }
                Section("Intervals") {
                    Picker("Format", selection: $preset) {
                        Text("Intervals").tag("Intervals")
                        Text("Tabata").tag("Tabata")
                        Text("EMOM").tag("EMOM")
                    }.pickerStyle(.segmented)
                        .onChange(of: preset) { _, selected in
                            switch selected {
                            case "Tabata": workout.work = 20; workout.rest = 10; workout.rounds = 8
                            case "EMOM": workout.work = 60; workout.rest = 0; workout.rounds = 10
                            default: workout.work = 40; workout.rest = 20; workout.rounds = 10
                            }
                        }
                    SecondsInput(title: "Work", value: $workout.work, range: 1...600)
                    SecondsInput(title: "Rest", value: $workout.rest, range: 0...600)
                    Stepper("Rounds: \(workout.rounds)", value: $workout.rounds, in: 1...100)
                    Stepper("Countdown: \(workout.preparation) seconds", value: $workout.preparation, in: 0...30, step: 5)
                    if workout.rest > 0 { Toggle("Rest After Last Interval", isOn: $workout.finalRest) }
                    if workout.rest == 0 {
                        Text("Complete your reps, then rest until the next interval.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }
                Section {
                    TextField("Exercise names (optional)", text: $exerciseText, axis: .vertical).lineLimit(3...8)
                } header: { Text("Exercises") } footer: {
                    Text("Enter one exercise per line. Each round repeats the list. Leave blank to use the timer without exercise names. Maximum 200 intervals.")
                }
                Section {
                    Toggle("Save Workout", isOn: $save)
                    if save { TextField("Workout Name", text: $workout.name) }
                }
            }.navigationTitle("New Workout").navigationBarTitleDisplayMode(.inline)
                .onAppear { if workout.rest == 0 { preset = "EMOM" } }
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
                .safeAreaInset(edge: .bottom) {
                    Button { start(configured, save) } label: { Label("Start Workout", systemImage: "play.fill") }
                        .buttonStyle(BigButton()).disabled(!configured.isValid).padding().background(Palette.ink)
                }
        }
    }
}

struct SecondsInput: View {
    let title: String
    @Binding var value: Int
    let range: ClosedRange<Int>
    var body: some View {
        HStack {
            Text(title)
            Spacer()
            TextField(title + " seconds", value: $value, format: .number)
                .keyboardType(.numberPad).multilineTextAlignment(.trailing).monospacedDigit()
                .frame(width: 56).accessibilityLabel(title + " seconds")
            Text("sec").foregroundStyle(.secondary).font(.subheadline)
            Stepper(title, value: $value, in: range, step: 5).labelsHidden()
                .fixedSize().accessibilityLabel("Adjust " + title.lowercased())
        }
    }
}

struct TimerView: View {
    @EnvironmentObject private var runner: WorkoutRunner
    @EnvironmentObject private var store: WorkoutStore
    @Environment(\.dismiss) private var dismiss
    @State private var showEnd = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var color: Color { runner.position.phase?.kind == .rest ? Palette.rest : Palette.lime }
    private var exercise: String {
        guard let workout = runner.active?.workout else { return "" }
        let index = runner.position.phase?.interval ?? 0
        return workout.exercises[index % workout.exercises.count]
    }
    private var nextExercise: String {
        guard let workout = runner.active?.workout, let phase = runner.position.phase else { return "Workout Complete" }
        let next = phase.kind == .prepare ? 0 : phase.interval + 1
        if next < workout.intervals { return workout.exercises[next % workout.exercises.count] }
        return phase.kind == .work && workout.finalRest && workout.rest > 0 ? "Final Rest" : "Workout Complete"
    }

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 26) {
                    HStack {
                        Button { dismiss() } label: { Image(systemName: "chevron.down").frame(width: 44, height: 44).glassControl() }
                            .accessibilityLabel("Minimize Workout")
                        Spacer()
                        VStack(spacing: 2) {
                            Text(runner.active?.workout.name ?? "Workout").font(.subheadline.weight(.semibold))
                            if let kg = runner.active?.workout.kettlebellKg {
                                Text(kgText(kg)).font(.caption).foregroundStyle(.secondary).monospacedDigit()
                            }
                        }
                        Spacer()
                        SessionMenu(voiceEnabled: $runner.voiceEnabled, endTitle: "End Workout", canEnd: !runner.finished) { showEnd = true }
                    }.foregroundStyle(.white)
                    if runner.finished {
                        Spacer(minLength: 40)
                        Image(systemName: "checkmark.circle.fill").font(.system(size: 90)).foregroundStyle(Palette.lime)
                        Text(runner.position.phase == nil ? "Workout Complete" : "Workout Ended").font(.largeTitle.bold())
                        Text("\(runner.position.completedIntervals) \(runner.position.completedIntervals == 1 ? "interval" : "intervals") completed").foregroundStyle(.secondary)
                        Spacer(minLength: 60)
                        Button("Done") { runner.close(); dismiss() }.buttonStyle(BigButton())
                    } else {
                        HStack {
                            Label(runner.paused ? "Paused" : (runner.position.phase?.kind.rawValue ?? "Ready"),
                                  systemImage: runner.paused ? "pause.fill" : "circle.fill")
                                .accessibilityIdentifier("timerPhase")
                            Spacer()
                            if let workout = runner.active?.workout, let phase = runner.position.phase {
                                Text("\(phase.interval + 1) / \(workout.intervals)").monospacedDigit()
                            }
                        }.font(.caption.weight(.bold)).tracking(2).foregroundStyle(color)
                        ZStack {
                            Circle().stroke(Palette.card, lineWidth: 12)
                            Circle().trim(from: 0, to: 1 - runner.position.progress)
                                .stroke(color.gradient, style: StrokeStyle(lineWidth: 12, lineCap: .round)).rotationEffect(.degrees(-90))
                                .animation(reduceMotion ? nil : .linear(duration: 0.1), value: runner.position.progress)
                            VStack(spacing: 8) {
                                Text(clockText(runner.position.remaining))
                                    .font(.system(size: 76, weight: .semibold, design: .rounded)).monospacedDigit().minimumScaleFactor(0.5).lineLimit(1)
                                Text("Time Remaining").font(.caption2.weight(.semibold)).tracking(2).foregroundStyle(.secondary)
                            }.padding(32)
                        }.frame(width: max(0, min(geometry.size.width - 72, geometry.size.height * 0.4, 310)), height: max(0, min(geometry.size.width - 72, geometry.size.height * 0.4, 310)))
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("\(runner.position.remaining) seconds remaining")
                        VStack(spacing: 8) {
                            ExerciseTitle(exercise: runner.position.phase?.kind == .rest ? "Rest" : exercise, alignment: .center)
                                .font(.system(.title, design: .rounded).bold()).multilineTextAlignment(.center)
                            if let workout = runner.active?.workout, let phase = runner.position.phase {
                                VStack(spacing: 4) {
                                    Text("Round \(phase.interval / workout.exercises.count + 1) of \(workout.rounds)").font(.subheadline)
                                    Text("\(max(0, workout.intervals - runner.position.completedIntervals)) intervals remaining").font(.caption)
                                }.foregroundStyle(.secondary)
                                ProgressView(value: Double(runner.position.completedIntervals), total: Double(workout.intervals))
                                    .tint(color).padding(.top, 8)
                                    .accessibilityLabel("Workout Progress")
                            }
                        }.frame(minHeight: 68)
                        HStack(spacing: 16) {
                            Image(systemName: "arrow.forward").foregroundStyle(color)
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Up Next").font(.caption2.weight(.bold)).tracking(1.5).foregroundStyle(.secondary)
                                ExerciseTitle(exercise: nextExercise).font(.headline)
                                    .accessibilityElement(children: .ignore).accessibilityLabel(nextExercise).accessibilityIdentifier("nextExercise")
                            }
                            Spacer()
                        }.padding(20).background(Palette.card, in: RoundedRectangle(cornerRadius: 22))
                        Button { runner.togglePause() } label: {
                            Label(runner.paused ? "Resume" : "Pause", systemImage: runner.paused ? "play.fill" : "pause.fill")
                        }.buttonStyle(BigButton(color: color)).accessibilityIdentifier("pauseWorkout")
                    }
                }.padding(.horizontal, 28).padding(.vertical, 12).frame(minHeight: geometry.size.height)
            }
        }.background {
            ZStack {
                Palette.ink
                RadialGradient(colors: [color.opacity(0.055), .clear], center: .topTrailing, startRadius: 0, endRadius: 500)
            }.ignoresSafeArea()
        }.interactiveDismissDisabled()
            .confirmationDialog("End Workout?", isPresented: $showEnd, titleVisibility: .visible) {
                Button("End Workout", role: .destructive) { runner.refresh(); runner.finish(completed: false) }
                Button("Continue Workout", role: .cancel) {}
            } message: {
                Text("Your progress will appear in Sessions.")
            }
    }
}

struct ArchiveExport: Transferable {
    let data: Data
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .json) { $0.data }.suggestedFileName("Tabata Sessions.json")
    }
}

/// Top-right session menu: voice cues and ending the session. Ending is a deliberate, confirmed action.
struct SessionMenu: View {
    @Binding var voiceEnabled: Bool
    let endTitle: String
    var canEnd = true
    let end: () -> Void

    var body: some View {
        Menu {
            Toggle(isOn: $voiceEnabled) { Label("Voice Cues", systemImage: "speaker.wave.2") }
            if canEnd {
                Button(role: .destructive, action: end) { Label(endTitle, systemImage: "xmark.circle") }
            }
        } label: {
            Image(systemName: "ellipsis").frame(width: 44, height: 44).glassControl()
        }.accessibilityLabel("Session Options")
    }
}

struct HistoryView: View {
    @EnvironmentObject private var store: WorkoutStore
    var body: some View {
        NavigationStack {
            List {
                if store.archive.sessions.isEmpty {
                    ContentUnavailableView("No Sessions", systemImage: "chart.bar.xaxis", description: Text("Workouts are saved here when you finish or end them."))
                        .listRowBackground(Color.clear)
                } else {
                    Section {
                        LabeledContent("Completed Workouts", value: "\(store.archive.sessions.filter(\.completed).count)")
                        LabeledContent("Total Time", value: clockText(Int(store.archive.sessions.reduce(0) { $0 + $1.elapsed })))
                    }
                    if !store.archive.sessions.isEmpty {
                    Section("Workouts") {
                        ForEach(store.archive.sessions) { session in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(session.workout.name).font(.headline)
                                    Spacer()
                                    Image(systemName: session.completed ? "checkmark.circle.fill" : "circle.lefthalf.filled").foregroundStyle(Palette.lime)
                                }
                                Text(session.startedAt.formatted(date: .abbreviated, time: .shortened)).font(.subheadline).foregroundStyle(.secondary)
                                Text(session.completed ? "Completed" : "Ended Early")
                                    .font(.subheadline.weight(.medium))
                                VStack(spacing: 6) {
                                    LabeledContent("Duration", value: clockText(Int(session.elapsed)))
                                    LabeledContent("Intervals", value: "\(session.completedIntervals) of \(session.workout.intervals)")
                                    if let kg = session.workout.kettlebellKg { LabeledContent("Kettlebell", value: kgText(kg)) }
                                    if session.recovered == true { Text("Recovered after the app closed. Time counted up to the last save.").font(.footnote) }
                                }.font(.subheadline).foregroundStyle(.secondary)
                            }.padding(.vertical, 8)
                        }
                    }
                    }
                }
            }.navigationTitle("Sessions")
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject private var runner: WorkoutRunner
    @EnvironmentObject private var store: WorkoutStore
    @Environment(\.openURL) private var openURL
    var body: some View {
        NavigationStack {
            Form {
                Section("Audio") {
                    Toggle("Voice Cues", isOn: $runner.voiceEnabled)
                    if runner.voiceEnabled && runner.active == nil {
                        Picker("Workout Coach", selection: $runner.coach) {
                            ForEach(WorkoutRunner.WorkoutCoach.allCases, id: \.self) { coach in
                                Text(coach.rawValue).tag(coach)
                            }
                        }
                        Menu {
                            Button("Countdown") { runner.previewCoach(Workout.countdownCue) }
                            Button("Work") { runner.previewCoach("Goblet squat. Go!") }
                            Button("Rest") { runner.previewCoach("Rest. Next up, Swing.") }
                        } label: {
                            Label("Preview Workout Coach", systemImage: "play.circle")
                        }
                    }
                    Text("Start your music, then preview a cue. Missing recordings use the system voice.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section("During Workouts") {
                    Text("The screen stays on during workouts. Voice cues play while the app is open. Allow notifications for interval alerts when your iPhone is locked.")
                    Button("Allow Interval Notifications") {
                        Task { _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) }
                    }
                    Button("Notification Settings") { openURL(URL(string: UIApplication.openSettingsURLString)!) }
                }
                Section {
                    if let backup = store.latestBackup {
                        LabeledContent("Last Backup", value: backup.formatted(date: .abbreviated, time: .shortened))
                    }
                    if let data = store.exportData() {
                        ShareLink(item: ArchiveExport(data: data), preview: SharePreview("Tabata Sessions")) {
                            Label("Export Sessions", systemImage: "square.and.arrow.up")
                        }
                    }
                } header: { Text("Data") } footer: {
                    Text("Workouts and sessions are saved on this iPhone, with a backup each day for the last 14 days. They are included in your iPhone backup.")
                }
            }.navigationTitle("Settings")
        }
    }
}
