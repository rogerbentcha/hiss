import SwiftUI

// MARK: - Step 1: welcome

struct WelcomeView: View {
    @Environment(AppModel.self) private var model
    let store: ExerciseStore

    var body: some View {
        let e = store.exercise
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 14) {
                    HisseMark(symbol: e.symbol, size: 128)
                    VStack(spacing: 8) {
                        Text("\(e.name) avec Hisse").font(.display(.title2))
                        Text(e.tagline).font(.subheadline).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                    }
                }
                VStack(alignment: .leading, spacing: 18) {
                    FeatureRow(symbol: "chart.bar.fill", title: "Un programme à ta mesure",
                               text: "Entre ton max actuel : on calcule ton niveau et tes séries.")
                    FeatureRow(symbol: "stopwatch", title: "Des séances guidées",
                               text: "Tes séries du jour et un minuteur pour chaque repos.")
                    FeatureRow(symbol: "chart.line.uptrend.xyaxis", title: "Suis ta progression", text: e.progress)
                }
                .card()
            }
            .padding([.horizontal, .bottom], 16)
        }
        .hisseBackground(e.primary)
        .toolbarVisibility(.hidden, for: .tabBar)
        .navigationTitle("Étape 1 sur 3")
        .navigationBarTitleDisplayMode(.inline)
        .footerBar { PrimaryButton(title: "Commencer") { model.push(.max(e.id)) } }
    }
}

private struct FeatureRow: View {
    let symbol: String, title: String, text: String
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: symbol).font(.title2).foregroundStyle(.tint).frame(width: 36)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.display(.callout, .medium))
                Text(text).font(.footnote).foregroundStyle(Theme.muted)
            }
        }
    }
}

// MARK: - Step 2: max test (also « Refaire le test »)

struct MaxView: View {
    @Environment(AppModel.self) private var model
    let store: ExerciseStore
    @State private var max: Int
    @FocusState private var focused: Bool

    init(store: ExerciseStore) {
        self.store = store
        _max = State(initialValue: store.program?.max ?? store.exercise.defaultMax)
    }

    var body: some View {
        let e = store.exercise
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 10) {
                    Text(e.testQuestion).font(.display(.title2))
                    Text("D'affilée, sans t'arrêter. \(e.form)").font(.subheadline).foregroundStyle(Theme.muted)
                }
                .multilineTextAlignment(.center)

                VStack(spacing: 16) {
                    Text("Ton max actuel").font(.subheadline.weight(.medium)).foregroundStyle(Theme.muted)
                    GlassEffectContainer(spacing: 10) {
                        HStack(spacing: 10) {
                            GlassIconButton(systemImage: "minus", label: "Une \(e.singular) de moins", size: 48) { max = e.clamp(max - 1) }
                            TextField("Max", value: $max, format: .number)
                                .keyboardType(.numberPad)
                                .focused($focused)
                                .multilineTextAlignment(.center)
                                .font(.display(size: 60)).monospacedDigit()
                                .onChange(of: max) { _, v in if e.clamp(v) != v { max = e.clamp(v) } }
                            GlassIconButton(systemImage: "plus", label: "Une \(e.singular) de plus", prominent: true, size: 48) { max = e.clamp(max + 1) }
                        }
                    }
                    .sensoryFeedback(.selection, trigger: max)
                    Divider().overlay(Theme.surface2)
                    LevelMeter(exercise: e, max: max)
                }
                .card()
            }
            .padding([.horizontal, .bottom], 16)
        }
        .scrollDismissesKeyboard(.interactively)
        .hisseBackground(e.primary)
        .toolbarVisibility(.hidden, for: .tabBar)
        .navigationTitle("Étape 2 sur 3")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .keyboard) { Button("OK") { focused = false } }
        }
        .footerBar {
            PrimaryButton(title: "Continuer") {
                store.startCycle(max: max)
                model.push(.config(e.id))
            }
        }
    }
}

/// Level from the max, 12-segment gauge and distance to the final goal.
private struct LevelMeter: View {
    let exercise: Exercise
    let max: Int
    var body: some View {
        let level = exercise.level(for: max)
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("Niveau \(level.label)").font(.subheadline.weight(.medium))
                Spacer()
                Text("\(level.range) \(exercise.plural)").font(.footnote).foregroundStyle(Theme.muted)
            }
            .monospacedDigit()
            HStack(spacing: 4) {
                ForEach(exercise.levels.indices, id: \.self) { i in
                    Capsule().fill(i <= level.index ? AnyShapeStyle(.tint) : AnyShapeStyle(Theme.surface3)).frame(height: 6)
                }
            }
            .animation(.smooth(duration: 0.2), value: level.index)
            .accessibilityHidden(true)
            Text(max >= exercise.goal ? "Objectif \(exercise.goal) atteint. Bravo."
                 : "Encore \(exercise.goal - max) \(exercise.plural) avant l'objectif \(exercise.goal).")
                .font(.footnote).foregroundStyle(Theme.muted).monospacedDigit()
        }
    }
}

// MARK: - Step 3: animated program generation

struct ConfigView: View {
    @Environment(AppModel.self) private var model
    let store: ExerciseStore
    @State private var progress = 0

    var body: some View {
        let e = store.exercise, plan = store.plan, max = store.displayProgram.max
        let ready = progress >= 100
        let steps: [(at: Int, label: String, detail: String)] = [
            (25, "Calcul de ton niveau", "Niveau \(e.level(for: max).label)"),
            (50, "Répartition des séries", "\(plan.count) séances, \(describeSetCount(plan)) séries"),
            (75, "Planification des repos", "\(describeRest(plan)) / série"),
            (100, "Préparation du suivi", "\(plan.count) séances"),
        ]

        ScrollView {
            VStack(spacing: 24) {
                ZStack {
                    ProgressRing(value: Double(progress) / 100, lineWidth: 10)
                    if ready {
                        Image(systemName: "checkmark").font(.system(size: 32, weight: .bold)).foregroundStyle(.tint)
                            .transition(.scale(scale: 0.86).combined(with: .opacity))
                            .accessibilityLabel("Terminé")
                    } else {
                        Text("\(progress)%").font(.headline).monospacedDigit().contentTransition(.numericText())
                    }
                }
                .frame(width: 96, height: 96)

                VStack(spacing: 8) {
                    Text(ready ? "Ton programme est prêt" : "Configuration de tes séances…").font(.display(.title2))
                        .contentTransition(.opacity)
                    Text(ready ? "\(plan.count) séances à faire à ton rythme, en respectant les repos. Puis un nouveau test."
                         : "On adapte chaque série à ton max de \(max) \(e.plural).")
                        .font(.subheadline).foregroundStyle(Theme.muted)
                }
                .multilineTextAlignment(.center)

                VStack(spacing: 12) {
                    ForEach(Array(steps.enumerated()), id: \.offset) { i, step in
                        let done = progress >= step.at
                        let active = !done && (i == 0 || progress >= steps[i - 1].at)
                        if i > 0 { Divider().overlay(Theme.surface2) }
                        HStack(spacing: 10) {
                            ZStack {
                                if done {
                                    Circle().fill(.tint)
                                    Image(systemName: "checkmark").font(.caption.weight(.heavy)).foregroundStyle(Theme.onPrimary)
                                } else {
                                    Circle().strokeBorder(active ? AnyShapeStyle(.tint) : AnyShapeStyle(Theme.surface3), lineWidth: 2)
                                }
                            }
                            .frame(width: 24, height: 24)
                            Text(step.label).font(.subheadline).foregroundStyle(done || active ? .white : Theme.faint)
                            Spacer()
                            if done { Text(step.detail).font(.footnote).foregroundStyle(Theme.muted).transition(.opacity) }
                        }
                    }
                }
                .card()
            }
            .padding([.horizontal, .bottom], 16)
            .animation(.smooth(duration: 0.22), value: ready)
        }
        .hisseBackground(e.primary)
        .toolbarVisibility(.hidden, for: .tabBar)
        .navigationTitle("Étape 3 sur 3")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(!ready)
        .sensoryFeedback(.success, trigger: ready)
        .task {
            while progress < 100 {
                try? await Task.sleep(for: .milliseconds(60))
                withAnimation(.linear(duration: 0.06)) { progress = min(100, progress + 2) }
            }
        }
        .footerBar {
            if ready { PrimaryButton(title: "Voir mes séances") { model.showHome() } }
        }
    }
}
