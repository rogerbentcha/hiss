import SwiftUI

@main
struct HisseApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .preferredColorScheme(.dark)
        }
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        NavigationStack(path: $model.path) {
            HomeView()
                .navigationDestination(for: Route.self) { route in
                    Group {
                        switch route {
                        case .welcome(let id): WelcomeView(store: model[id])
                        case .max(let id): MaxView(store: model[id])
                        case .config(let id): ConfigView(store: model[id])
                        case .sessions(let id): SessionsView(store: model[id])
                        case .session(let id, let n): SessionDetailView(store: model[id], number: n)
                        case .workout(let id): WorkoutView(store: model[id])
                        }
                    }
                    // Outermost, so toolbars and the bottom bar get the exercise color too.
                    .tint(Exercise[route.exercise].primary)
                }
        }
    }
}

// MARK: - Home

/// Platform home: pick tractions or pompes (both can run in parallel).
struct HomeView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(spacing: 32) {
                VStack(spacing: 14) {
                    HisseMark(symbol: "figure.climbing")
                    VStack(spacing: 8) {
                        Text("Bienvenue sur Hisse").font(.display(.title2))
                        Text("Choisis ton programme. Tu peux suivre les deux en parallèle.")
                            .font(.subheadline).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                    }
                }
                .padding(.top, 24)

                GlassEffectContainer(spacing: 10) {
                    VStack(spacing: 10) {
                        ForEach(Exercise.all) { ExerciseCard(store: model[$0.id]) }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 32)
        }
        .hisseBackground(Theme.lime)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Text("Hisse").font(.display(.title3, .heavy)).foregroundStyle(Theme.lime).fixedSize()
            }
            .sharedBackgroundVisibility(.hidden)
            #if DEBUG
            ToolbarItem(placement: .topBarTrailing) {
                Menu("Dev", systemImage: "ellipsis") {
                    Button("Effacer les données", systemImage: "arrow.counterclockwise", role: .destructive) {
                        Exercise.all.forEach { model[$0.id].reset() }
                    }
                }
            }
            #endif
        }
    }
}

/// Card of one program: goal, pitch and, once started, where you are.
private struct ExerciseCard: View {
    @Environment(AppModel.self) private var model
    let store: ExerciseStore

    var body: some View {
        let e = store.exercise
        Button {
            model.path.append(store.isDemo ? .welcome(e.id) : .sessions(e.id))
        } label: {
            VStack(alignment: .leading, spacing: 20) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(e.name).font(.display(.title3))
                        Text(e.pitch).font(.footnote).foregroundStyle(Theme.muted)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 0) {
                        Text("\(e.goal)").font(.display(size: 44)).foregroundStyle(.tint).monospacedDigit()
                        Text("objectif").font(.caption).foregroundStyle(Theme.muted)
                    }
                }
                Divider().overlay(Theme.surface2)
                HStack {
                    Text(status).font(.footnote.weight(.medium)).foregroundStyle(Theme.subtle)
                    Spacer()
                    Image(systemName: "chevron.right").font(.body.weight(.bold)).foregroundStyle(Theme.onPrimary)
                        .frame(width: 36, height: 36).background(.tint, in: .circle)
                }
            }
            .padding(20)
            .contentShape(.rect(cornerRadius: Theme.cardRadius))
        }
        .buttonStyle(.plain)
        .foregroundStyle(.white)
        .glassEffect(.regular.tint(e.primary.opacity(0.06)).interactive(), in: .rect(cornerRadius: Theme.cardRadius))
        .tint(e.primary)
    }

    private var status: String {
        guard let p = store.program else { return "Commencer" }
        let count = store.plan.count
        return "Niveau \(store.exercise.level(for: p.max).label) · \(min(p.done.count, count))/\(count) séances"
    }
}

/// Stand-in for the animated web logo: the exercise figure in a tinted glass disc.
struct HisseMark: View {
    let symbol: String
    var size: CGFloat = 112
    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.46, weight: .semibold))
            .foregroundStyle(.tint)
            .symbolEffect(.bounce, options: .nonRepeating)
            .frame(width: size, height: size)
            .glassEffect(.regular, in: .circle)
            .accessibilityHidden(true)
    }
}
