import SwiftUI
import UIKit

// MARK: - Session detail

struct SessionDetailView: View {
    @Environment(AppModel.self) private var model
    let store: ExerciseStore
    @State var number: Int
    @State private var confirming = false
    @State private var confirmingSwitch = false

    init(store: ExerciseStore, number: Int) {
        self.store = store
        _number = State(initialValue: number)
    }

    var body: some View {
        let e = store.exercise, program = store.displayProgram, sessions = store.plan, a = store.availability
        let index = min(max(number, 1), sessions.count) - 1
        let session = sessions[index], plan = session.sets
        let done = index < program.done.count ? program.done[index] : nil
        let skipped = done?.skipped == true
        let reps = skipped ? nil : done?.reps
        let status = a.status(of: index, in: program)
        // Nothing when available: the badge already says it.
        let sub: String? = skipped ? "Validée sans suivi : aucune répétition enregistrée."
            : status == .done ? "Faite le \(Day.long.string(from: Day.parse(done!.date)))."
            : status == .locked ? "Se débloque après la séance \(index)."
            : status == .resting ? "\(a.longText.capitalizedFirst)."
            : nil

        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // No « Disponible » badge: the pinned start button already says it.
                if status != .available || sub != nil {
                    VStack(alignment: .leading, spacing: 10) {
                        if status != .available { StatusBadge(status: status) }
                        if let sub { Text(sub).font(.subheadline).foregroundStyle(Theme.muted) }
                    }
                }

                Grid(horizontalSpacing: 10, verticalSpacing: 10) {
                    GridRow {
                        StatCard(label: reps != nil ? "Réalisé" : "Total minimum",
                                 value: Text(reps.map { "\($0.reduce(0, +)) / \(plan.reduce(0, +))" } ?? "\(plan.reduce(0, +)) \(e.plural)"), large: false)
                        StatCard(label: "Repos entre séries", value: Text(formatRest(session.rest)), large: false)
                    }
                    GridRow {
                        StatCard(label: "Durée estimée", value: Text(estimateDuration(session)), large: false)
                        StatCard(label: "Repos après", value: Text(formatRestDays(session.restDaysAfter)), large: false)
                    }
                }

                VStack(alignment: .leading, spacing: 14) {
                    Text("Au programme").font(.display(.title3)).accessibilityAddTraits(.isHeader)
                    VStack(spacing: 8) {
                        ForEach(Array(plan.enumerated()), id: \.offset) { j, target in
                            let last = j == plan.count - 1
                            HStack(spacing: 14) {
                                SetDot(number: j + 1, state: reps != nil ? .done : last ? .active : .pending, size: 36)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(formatTarget(target, j, plan.count)) \(e.plural)").font(.subheadline.weight(.medium))
                                    Text(last ? "Dernière série : au maximum" : "Puis \(formatRest(session.rest)) de repos")
                                        .font(.footnote).foregroundStyle(Theme.muted)
                                }
                                Spacer()
                                if let reps { Text("\(j < reps.count ? reps[j] : 0) faites").font(.footnote.weight(.medium)).foregroundStyle(.tint) }
                            }
                            .card(padding: 14)
                            .accessibilityElement(children: .combine)
                        }
                    }
                }

                cta(status: status, availability: a, skipped: skipped)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 32)
            .contentTransition(.numericText())
            .animation(.smooth(duration: 0.22), value: number)
        }
        .hisseBackground(e.primary)
        .toolbarVisibility(.hidden, for: .tabBar)
        .footerBar {
            if status == .available || status == .resting {
                PrimaryButton(title: store.workoutInProgress ? "Reprendre la séance" : "Commencer la séance", systemImage: "play.fill") {
                    model.push(store.isDemo ? .welcome(e.id) : .workout(e.id))
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // Title on the left, right after the back chevron (no centered system title).
            ToolbarItem(placement: .topBarLeading) {
                Text("Séance \(number)").font(.display(.title2)).fixedSize().contentTransition(.numericText())
                    .accessibilityAddTraits(.isHeader)
            }
            .sharedBackgroundVisibility(.hidden)
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button("Séance précédente", systemImage: "chevron.left") { number -= 1 }.disabled(number <= 1)
                Button("Séance suivante", systemImage: "chevron.right") { number += 1 }.disabled(number >= sessions.count)
            }
        }
        .sensoryFeedback(.selection, trigger: number)
    }

    /// Start the session, validate it without tracking, or remind that it is locked.
    @ViewBuilder
    private func cta(status: SessionStatus, availability a: Availability, skipped: Bool) -> some View {
        let first = a.nextIndex + 1
        switch status {
        case .available, .resting:
            // The start button itself is pinned in the bottom bar.
            if !store.isDemo { doneElsewhereSwitch(isOn: false) }
        case .locked:
            let range = number - first > 1 ? "les séances \(first) à \(number)" : "les séances \(first) et \(number)"
            VStack(alignment: .leading, spacing: 10) {
                Label("Termine d'abord la séance \(number - 1)", systemImage: "lock.fill")
                    .font(.footnote).foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .overlay(Capsule().strokeBorder(Theme.surface3, style: StrokeStyle(lineWidth: 2, dash: [6, 4])))
                if !store.isDemo {
                    markDone(prompt: "Défi commencé sur un autre site ?", action: "Valider \(range)",
                             confirm: "\(range.capitalizedFirst) seront validées sans enregistrer de répétitions.")
                }
            }
        case .done:
            // Only the last validated session can be undone, to keep a coherent order.
            if skipped && !store.isDemo && number == a.nextIndex { doneElsewhereSwitch(isOn: true) }
        }
    }

    /// « Considérée comme faite » switch: on validates this session without reps, off puts it back to do.
    private func doneElsewhereSwitch(isOn: Bool) -> some View {
        let doneSets = store.progress.reps.compactMap { $0 }.count
        let label = "Considérée comme faite"
        return HStack {
            Text(label).font(.subheadline.weight(.medium))
            Spacer()
            Toggle(label, isOn: Binding(get: { isOn }, set: { on in
                if !on { store.undoSkippedSession() }
                // Turning it on drops a workout in progress: ask first, the sets can't come back.
                else if store.workoutInProgress { confirmingSwitch = true }
                else { store.markSessionsDone(count: number) }
            }))
            .labelsHidden()
            // iOS has no smaller switch (controlSize is ignored): scale it, right edge kept in place.
            .scaleEffect(0.8, anchor: .trailing)
        }
        .padding(.horizontal, 6) // 20 pt on the sides in all
        .card(padding: 14)
        .sensoryFeedback(.selection, trigger: isOn)
        .confirmationDialog("Marquer la séance \(number) comme faite ?", isPresented: $confirmingSwitch, titleVisibility: .visible) {
            Button("Marquer comme faite", role: .destructive) { store.markSessionsDone(count: number) }
            Button("Annuler", role: .cancel) {}
        } message: {
            Text("\(doneSets) série\(doneSets > 1 ? "s" : "") déjà validée\(doneSets > 1 ? "s" : "") dans l'appli seront perdue\(doneSets > 1 ? "s" : "").")
        }
    }

    private func markDone(prompt: String, action: String, confirm: String) -> some View {
        HStack(spacing: 8) {
            Text(prompt).font(.footnote).foregroundStyle(Theme.muted)
            Button(action) { confirming = true }.font(.footnote.weight(.medium))
        }
        .confirmationDialog(action, isPresented: $confirming, titleVisibility: .visible) {
            Button("Confirmer") { store.markSessionsDone(count: number) }
            Button("Annuler", role: .cancel) {}
        } message: { Text(confirm) }
    }
}

// MARK: - Guided workout

struct WorkoutView: View {
    @Environment(AppModel.self) private var model
    let store: ExerciseStore
    @State private var now = Date.now
    @State private var restEnded = 0
    @State private var validated = 0

    var body: some View {
        let e = store.exercise, p = store.progress, plan = store.session.sets
        let left = ExerciseStore.remaining(p.timer, at: now)
        let running = p.timer.endsAt != nil && left > 0
        let allDone = p.current >= plan.count
        let doneSets = p.reps.compactMap { $0 }.count
        let total = p.reps.compactMap { $0 }.reduce(0, +)
        let label = left > 0 ? "Repos" : p.current > 0 && !allDone ? "Prêt pour la série" : "Minuteur"

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Progress
                VStack(alignment: .leading, spacing: 10) {
                    Text("\(doneSets) / \(plan.count) séries · \(total) \(e.plural)").font(.footnote).foregroundStyle(Theme.subtle).monospacedDigit()
                    HStack(spacing: 6) {
                        ForEach(p.reps.indices, id: \.self) { i in
                            Capsule().fill(p.reps[i] != nil ? AnyShapeStyle(.tint) : AnyShapeStyle(i == p.current ? Theme.planned : Theme.surface2))
                                .frame(height: 6)
                        }
                    }
                    .accessibilityHidden(true)
                }

                RestTimerPill(left: left, running: running, label: label, rest: store.session.rest, store: store)

                // Current set
                Group {
                    if allDone {
                        VStack(spacing: 10) {
                            Image(systemName: "checkmark").font(.system(size: 30, weight: .bold)).foregroundStyle(Theme.onPrimary)
                                .frame(width: 64, height: 64).background(.tint, in: .circle)
                                .transition(.scale(scale: 0.86).combined(with: .opacity))
                            Text("Toutes les séries sont faites").font(.display(.headline))
                            Text("\(total) \(e.plural) aujourd'hui. Termine la séance pour l'enregistrer.")
                                .font(.footnote).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                    } else {
                        currentSet(p: p, plan: plan, resting: left > 0)
                    }
                }
                .card()

                // Day program
                VStack(alignment: .leading, spacing: 4) {
                    Text("Programme du jour").font(.display(.headline)).padding(.bottom, 6)
                    ForEach(plan.indices, id: \.self) { i in
                        let done = p.reps[i] != nil, isCurrent = i == p.current
                        HStack(spacing: 10) {
                            SetDot(number: i + 1, state: done ? .done : isCurrent ? .active : .pending, size: 30)
                            Text("\(formatTarget(plan[i], i, plan.count)) \(e.plural)").font(.subheadline)
                                .foregroundStyle(done ? Theme.muted : .white)
                            Spacer()
                            Text(done ? "\(p.reps[i]!) faites" : isCurrent ? "En cours" : "")
                                .font(.footnote.weight(.medium)).foregroundStyle(done ? AnyShapeStyle(.tint) : AnyShapeStyle(.white))
                        }
                        .padding(10)
                        .background(isCurrent ? Theme.surface2 : .clear, in: .rect(cornerRadius: 14))
                    }
                }
                .card()
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
            .animation(.smooth(duration: 0.22), value: p.current)
        }
        .hisseBackground(e.primary)
        .toolbarVisibility(.hidden, for: .tabBar)
        .navigationTitle("Séance \(store.sessionIndex + 1)")
        .navigationBarTitleDisplayMode(.inline)
        .footerBar {
            if allDone {
                PrimaryButton(title: "Terminer la séance", systemImage: "checkmark") { finish(doneSets: doneSets) }
            } else {
                Button { finish(doneSets: doneSets) } label: {
                    Label("Terminer la séance", systemImage: "checkmark").font(.headline).frame(maxWidth: .infinity)
                }
                .buttonStyle(.glass)
            }
        }
        // Tick while the rest timer runs; stop it at zero and buzz.
        .task(id: running) {
            while running && !Task.isCancelled {
                now = .now
                if ExerciseStore.remaining(store.progress.timer, at: now) == 0 { store.skipRest(); restEnded += 1; break }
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

    private func currentSet(p: WorkoutProgress, plan: [Int], resting: Bool) -> some View {
        let e = store.exercise
        let last = p.current == plan.count - 1
        return VStack(spacing: 18) {
            HStack(alignment: .firstTextBaseline) {
                Text("Série \(p.current + 1) sur \(plan.count)").font(.display(.headline, .medium))
                Spacer()
                Text(last ? "Dernière série : au maximum" : "Objectif de la série").font(.footnote).foregroundStyle(Theme.muted)
            }
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(formatTarget(plan[p.current], p.current, plan.count))
                    .font(.display(size: 76)).foregroundStyle(.tint).monospacedDigit().contentTransition(.numericText())
                Text(e.plural).font(.title3).foregroundStyle(Theme.muted)
            }
            // Up to twice the target (the target is a minimum), never below what is already set.
            let upper = e.clamp(Swift.max(plan[p.current] * 2, p.value, 10))
            VStack(spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Réalisées").font(.subheadline).foregroundStyle(Theme.subtle)
                    Spacer()
                    Text("\(p.value)").font(.display(size: 26)).monospacedDigit().contentTransition(.numericText())
                }
                .accessibilityHidden(true)
                Slider(value: Binding(get: { Double(p.value) }, set: { store.setValue(Int($0.rounded())) }),
                       in: 0...Double(upper), step: 1) {
                    Text("Répétitions réalisées")
                } minimumValueLabel: {
                    Text("0").font(.footnote).foregroundStyle(Theme.muted)
                } maximumValueLabel: {
                    Text("\(upper)").font(.footnote).foregroundStyle(Theme.muted)
                }
                .accessibilityValue("\(p.value) \(e.plural)")
            }
            .sensoryFeedback(.selection, trigger: p.value)

            PrimaryButton(title: resting ? "Repos en cours…" : "Valider la série") {
                store.validateSet()
                validated += 1
            }
            .controlSize(.large)
            .disabled(resting)
        }
    }

    private func finish(doneSets: Int) {
        // A session without any validated set is not saved.
        if doneSets > 0 { store.completeSession(reps: store.progress.reps.map { $0 ?? 0 }) }
        model.showHome()
    }
}

/// Rest timer pill on Liquid Glass: play/pause, stop, time left, and ±adjustments.
private struct RestTimerPill: View {
    let left: Int, running: Bool, label: String, rest: Int
    let store: ExerciseStore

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
                    Button("+30 s") { store.adjustRest(30, forceRun: true) }
                }
                .buttonStyle(.glass)
                .font(.footnote.weight(.medium))
            }
        }
        .animation(.smooth(duration: 0.16), value: running)
    }
}
