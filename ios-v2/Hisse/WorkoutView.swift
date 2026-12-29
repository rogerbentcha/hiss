import SwiftUI

/// Séance: exercise after exercise, set after set, with the rest timer in between.
struct WorkoutView: View {
    @Environment(AppStore.self) private var store
    @State private var now = Date.now
    @State private var restEnded = 0
    @State private var validated = 0
    @State private var confirmCancel = false
    @State private var info: Exercise?

    var body: some View {
        if let w = store.active { content(w) }
    }

    private func content(_ w: ActiveWorkout) -> some View {
        let left = w.timer.remaining(at: now)
        let running = w.timer.endsAt != nil && left > 0

        return ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if let entry = w.current, let e = entry.exercise {
                    progress(w, entry)
                    RestTimerPill(left: left, running: running, label: left > 0 ? "Repos" : "Minuteur", rest: entry.rest)
                    currentSet(w, entry, e, resting: left > 0)
                } else {
                    finished(w)
                }
                plan(w)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
            .animation(.smooth(duration: 0.22), value: w.setCount)
        }
        .hisseBackground()
        .navigationTitle(w.program.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Abandonner", systemImage: "xmark") { confirmCancel = true }
            }
        }
        .confirmationDialog("Abandonner la séance ?", isPresented: $confirmCancel, titleVisibility: .visible) {
            Button("Abandonner", role: .destructive) { store.cancelWorkout() }
        } message: {
            Text("Les séries faites ne seront pas enregistrées.")
        }
        .footerBar {
            if w.isFinished {
                PrimaryButton(title: "Terminer la séance", systemImage: "checkmark") { store.finishWorkout() }
            } else {
                Button { store.finishWorkout() } label: {
                    Label("Terminer la séance", systemImage: "checkmark").font(.headline).frame(maxWidth: .infinity)
                }
                .buttonStyle(.glass)
            }
        }
        .sheet(item: $info) { e in NavigationStack { ExerciseDetailView(exercise: e) } }
        // Tick while the rest timer runs; stop it at zero and buzz.
        .task(id: running) {
            while running && !Task.isCancelled {
                now = .now
                if store.active?.timer.remaining(at: now) == 0 { store.skipRest(); restEnded += 1; break }
                try? await Task.sleep(for: .milliseconds(250))
            }
            now = .now
        }
        .sensoryFeedback(.warning, trigger: restEnded)
        .sensoryFeedback(.success, trigger: validated)
        .task { await RestNotification.requestPermission() }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    private func progress(_ w: ActiveWorkout, _ entry: ProgramEntry) -> some View {
        let done = w.done[w.entry].count
        return VStack(alignment: .leading, spacing: 10) {
            Text("Exercice \(w.entry + 1) sur \(w.program.entries.count) · série \(done + 1) sur \(entry.sets)")
                .font(.footnote).foregroundStyle(Theme.subtle).monospacedDigit()
            HStack(spacing: 6) {
                ForEach(0..<entry.sets, id: \.self) { i in
                    Capsule().fill(i < done ? AnyShapeStyle(.tint) : AnyShapeStyle(i == done ? Theme.planned : Theme.surface2))
                        .frame(height: 6)
                }
            }
            .accessibilityHidden(true)
        }
    }

    private func currentSet(_ w: ActiveWorkout, _ entry: ProgramEntry, _ e: Exercise, resting: Bool) -> some View {
        VStack(spacing: 18) {
            HStack(spacing: 12) {
                RowIcon(symbol: e.symbol, size: 40)
                Text(e.name).font(.display(.title3))
                Spacer()
                Button("Comment faire", systemImage: "info.circle") { info = e }
                    .labelStyle(.iconOnly).font(.title3)
            }
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("\(entry.reps)").font(.display(size: 64)).foregroundStyle(.tint).monospacedDigit()
                Text("reps visées").font(.title3).foregroundStyle(Theme.muted)
                Spacer()
            }
            .accessibilityElement(children: .combine)

            ValueRow(title: "Faites", value: "\(w.reps)", label: "répétitions",
                     minus: { store.setReps(w.reps - 1) }, plus: { store.setReps(w.reps + 1) })
            // « Lest » for bodyweight moves: 0 kg means the body alone.
            ValueRow(title: e.bodyweight ? "Lest" : "Charge", value: w.kg == 0 ? "0 kg" : formatLoad(w.kg, bodyweight: e.bodyweight),
                     label: e.bodyweight ? "lest" : "charge",
                     minus: { store.setKg(w.kg - 2.5) }, plus: { store.setKg(w.kg + 2.5) })

            PrimaryButton(title: resting ? "Repos en cours…" : "Valider la série") {
                store.validateSet()
                validated += 1
            }
            .controlSize(.large)
            .disabled(resting)
        }
        .card()
    }

    private func finished(_ w: ActiveWorkout) -> some View {
        VStack(spacing: 10) {
            Image(systemName: "checkmark").font(.system(size: 30, weight: .bold)).foregroundStyle(Theme.onPrimary)
                .frame(width: 64, height: 64).background(.tint, in: .circle)
                .transition(.scale(scale: 0.86).combined(with: .opacity))
            Text("Tous les exercices sont faits").font(.display(.headline))
            Text("\(w.setCount) séries aujourd'hui. Termine la séance pour l'enregistrer.")
                .font(.footnote).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 14)
        .card()
    }

    private func plan(_ w: ActiveWorkout) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Programme du jour").font(.display(.headline)).padding(.bottom, 6)
            ForEach(Array(w.program.entries.enumerated()), id: \.element.id) { i, entry in
                let done = w.done[i], isCurrent = i == w.entry
                HStack(spacing: 10) {
                    SetDot(number: i + 1, state: done.count >= entry.sets ? .done : isCurrent ? .active : .pending, size: 30)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(entry.exercise?.name ?? entry.exerciseId) · \(entry.sets) × \(entry.reps)").font(.subheadline)
                        if !done.isEmpty {
                            Text(done.map { "\($0.reps)" }.joined(separator: ", ") + " reps").font(.footnote).foregroundStyle(Theme.muted)
                        }
                    }
                    Spacer()
                    Text("\(done.count)/\(entry.sets)").font(.footnote.weight(.medium)).monospacedDigit()
                        .foregroundStyle(done.count >= entry.sets ? AnyShapeStyle(.tint) : AnyShapeStyle(.white))
                }
                .padding(10)
                .background(isCurrent ? Theme.surface2 : .clear, in: .rect(cornerRadius: 14))
                .accessibilityElement(children: .combine)
            }
        }
        .card()
    }
}

/// « Faites   −  8  + » row.
private struct ValueRow: View {
    let title: String, value: String, label: String
    let minus: () -> Void, plus: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Text(title).font(.subheadline).foregroundStyle(Theme.subtle)
            Spacer()
            GlassIconButton(systemImage: "minus", label: "Moins de \(label)", action: minus)
            Text(value).font(.display(size: 22)).monospacedDigit().contentTransition(.numericText())
                .lineLimit(1).frame(minWidth: 80)
            GlassIconButton(systemImage: "plus", label: "Plus de \(label)", action: plus)
        }
        .accessibilityElement(children: .contain)
        .accessibilityValue(value)
    }
}

/// Rest timer pill on Liquid Glass: play/pause, stop, time left, and ±adjustments.
private struct RestTimerPill: View {
    @Environment(AppStore.self) private var store
    let left: Int, running: Bool, label: String, rest: Int

    var body: some View {
        GlassEffectContainer(spacing: 10) {
            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    GlassIconButton(systemImage: running ? "pause.fill" : "play.fill",
                                    label: running ? "Mettre le repos en pause" : left > 0 ? "Reprendre le repos" : "Lancer \(formatRest(rest)) de repos",
                                    prominent: true, size: 60) { store.togglePause() }
                        .contentTransition(.symbolEffect(.replace))
                    GlassIconButton(systemImage: "xmark", label: "Arrêter le repos", size: 60) { store.skipRest() }
                    Spacer(minLength: 0)
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(label).font(.display(.subheadline, .medium))
                        Text(formatClock(left)).font(.display(size: 44, .light)).monospacedDigit()
                            .contentTransition(.numericText(countsDown: true))
                            .accessibilityAddTraits(.updatesFrequently)
                    }
                    .foregroundStyle(.tint)
                }
                .padding(.leading, 14).padding(.trailing, 24).padding(.vertical, 14)
                .glassEffect(.regular, in: .capsule)

                HStack(spacing: 8) {
                    Button("−15 s") { store.adjustRest(-15) }
                    Button("+30 s") { store.adjustRest(30) }
                }
                .buttonStyle(.glass)
                .font(.footnote.weight(.medium))
            }
        }
        .animation(.smooth(duration: 0.16), value: running)
    }
}
