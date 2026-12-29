import SwiftUI
import UserNotifications

@main
struct HisseApp: App {
    @State private var model = AppModel()

    init() {
        UNUserNotificationCenter.current().delegate = RestNotification.delegate
        // Page titles in the brand font (SF Rounded), semibold rather than the system bold.
        func rounded(_ style: UIFont.TextStyle, _ size: CGFloat) -> UIFont {
            let base = UIFont.systemFont(ofSize: size, weight: .semibold)
            let font = base.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: size) } ?? base
            return UIFontMetrics(forTextStyle: style).scaledFont(for: font)
        }
        UINavigationBar.appearance().largeTitleTextAttributes = [.font: rounded(.largeTitle, 34)]
        UINavigationBar.appearance().titleTextAttributes = [.font: rounded(.headline, 17)]
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .preferredColorScheme(.dark)
        }
    }
}

/// Liquid Glass tab bar: Accueil, Suivis, Calendrier, Réglages — all for the selected program.
struct RootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        let store = model.store
        TabView(selection: $model.tab) {
            Tab("Accueil", systemImage: "house.fill", value: AppTab.home) {
                NavigationStack(path: $model.homePath) { HomeView(store: store).routes() }
            }
            Tab("Suivis", systemImage: "chart.bar.fill", value: AppTab.stats) {
                NavigationStack { StatsView(store: store) }
            }
            Tab("Calendrier", systemImage: "calendar", value: AppTab.calendar) {
                NavigationStack { CalendarView(store: store) }
            }
            Tab("Réglages", systemImage: "gearshape.fill", value: AppTab.settings) {
                NavigationStack(path: $model.settingsPath) { SettingsView(store: store).routes() }
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .tint(store.exercise.primary)
        .sensoryFeedback(.selection, trigger: model.tab)
    }
}

private struct Routes: ViewModifier {
    @Environment(AppModel.self) private var model

    func body(content: Content) -> some View {
        content.navigationDestination(for: Route.self) { route in
            Group {
                switch route {
                case .welcome(let id): WelcomeView(store: model[id])
                case .max(let id): MaxView(store: model[id])
                case .config(let id): ConfigView(store: model[id])
                case .session(let id, let n): SessionDetailView(store: model[id], number: n)
                case .workout(let id): WorkoutView(store: model[id])
                case .rules(let id): RulesView(store: model[id])
                case .data(let id): DataView(store: model[id])
                }
            }
            .tint(Exercise[route.exercise].primary)
        }
    }
}

extension View {
    func routes() -> some View { modifier(Routes()) }

    /// Tab root chrome: title, exercise background and the program switcher.
    func tabRoot(_ title: String, _ store: ExerciseStore) -> some View {
        hisseBackground(store.exercise.primary)
            .navigationTitle(title)
            // Large title in the header bar, on the left; the program switcher on the right.
            .toolbarTitleDisplayMode(.inlineLarge)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { ExerciseMenu() } }
    }
}

/// Switch between the two programs (both can run in parallel).
struct ExerciseMenu: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Menu {
            ForEach(Exercise.all) { e in
                Button { model.exercise = e.id } label: {
                    Label {
                        Text(e.name)
                        Text(model[e.id].statusText)
                    } icon: { Image(systemName: model.exercise == e.id ? "checkmark" : e.symbol) }
                }
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: model.store.exercise.symbol).foregroundStyle(.tint)
                Text(model.store.exercise.name).font(.subheadline.weight(.medium))
                Image(systemName: "chevron.down").font(.caption2.weight(.bold)).foregroundStyle(Theme.muted)
            }
            .padding(.horizontal, 6)
        }
        .accessibilityLabel("Programme \(model.store.exercise.name) : changer d'exercice")
        .sensoryFeedback(.selection, trigger: model.exercise)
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
