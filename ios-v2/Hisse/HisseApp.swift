import SwiftUI
import UserNotifications

@main
struct HisseApp: App {
    @State private var store = AppStore()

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
            RootView().environment(store).preferredColorScheme(.dark)
        }
    }
}

enum AppTab: Hashable { case home, programs, exercises, settings }

/// Liquid Glass tab bar: Accueil, Programmes, Exercices, Réglages.
struct RootView: View {
    @Environment(AppStore.self) private var store
    @State private var tab = AppTab.home

    var body: some View {
        TabView(selection: $tab) {
            Tab("Accueil", systemImage: "house.fill", value: AppTab.home) {
                NavigationStack { HomeView().routes() }
            }
            Tab("Programmes", systemImage: "list.bullet.rectangle.fill", value: AppTab.programs) {
                NavigationStack { ProgramsView().routes() }
            }
            Tab("Exercices", systemImage: "figure.strengthtraining.traditional", value: AppTab.exercises) {
                NavigationStack { ExercisesView().routes() }
            }
            Tab("Réglages", systemImage: "gearshape.fill", value: AppTab.settings) {
                NavigationStack {
                    Placeholder(title: "Réglages", symbol: "gearshape", text: "Tes données et les crédits.")
                }
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .tint(Theme.lime)
        .sensoryFeedback(.selection, trigger: tab)
        // A workout in progress always takes the whole screen, also when the app is reopened.
        .fullScreenCover(isPresented: Binding(get: { store.active != nil }, set: { if !$0 { store.cancelWorkout() } })) {
            NavigationStack { WorkoutView() }.tint(Theme.lime)
        }
    }
}

enum Route: Hashable { case exercise(String), program(UUID) }

private struct Routes: ViewModifier {
    func body(content: Content) -> some View {
        content.navigationDestination(for: Route.self) { route in
            switch route {
            case .exercise(let id): if let e = Exercise.find(id) { ExerciseDetailView(exercise: e) }
            case .program(let id): ProgramEditor(id: id)
            }
        }
    }
}

extension View {
    func routes() -> some View { modifier(Routes()) }
}

/// Empty tab root until its screen is built.
private struct Placeholder: View {
    let title: String, symbol: String, text: String

    var body: some View {
        ContentUnavailableView {
            Label(title, systemImage: symbol).font(.display(.title2))
        } description: {
            Text(text).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .hisseBackground()
        .navigationTitle(title)
        .toolbarTitleDisplayMode(.inlineLarge)
    }
}
