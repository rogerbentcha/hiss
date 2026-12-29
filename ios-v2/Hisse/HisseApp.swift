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

/// Onboarding until the profile is filled, then the Liquid Glass tab bar: Accueil, Programmes, Exercices, Réglages.
struct RootView: View {
    @Environment(AppStore.self) private var store
    @State private var tab = AppTab.home

    var body: some View {
        if store.profile == nil {
            OnboardingView().onDisappear { tab = .home } // after a reset, start again on Accueil
        } else {
            tabs
        }
    }

    private var tabs: some View {
        TabView(selection: $tab) {
            Tab(value: AppTab.home) {
                NavigationStack { HomeView().routes() }
            } label: { tabLabel("Accueil", "house", .home) }
            Tab(value: AppTab.programs) {
                NavigationStack { ProgramsView().routes() }
            } label: { tabLabel("Programmes", "list.bullet.rectangle", .programs) }
            Tab(value: AppTab.exercises) {
                NavigationStack { ExercisesView().routes() }
            } label: { tabLabel("Exercices", "dumbbell", .exercises) }
            Tab(value: AppTab.settings) {
                NavigationStack { SettingsView().routes() }
            } label: { tabLabel("Réglages", "gearshape", .settings) }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .tint(Theme.lime)
        .sensoryFeedback(.selection, trigger: tab)
        // A workout in progress always takes the whole screen, also when the app is reopened.
        .fullScreenCover(isPresented: Binding(get: { store.active != nil }, set: { if !$0 { store.cancelWorkout() } })) {
            NavigationStack { WorkoutView() }.tint(Theme.lime)
        }
    }

    /// Outlined icon, filled on the active tab.
    private func tabLabel(_ title: String, _ symbol: String, _ value: AppTab) -> some View {
        Label { Text(title) } icon: { Image(uiImage: flatSymbol(tab == value ? symbol + ".fill" : symbol)) }
    }

    /// The tab bar swaps every SF Symbol (even as a UIImage) for its .fill variant: drawn into a plain
    /// template bitmap, the outline stays an outline.
    private func flatSymbol(_ name: String) -> UIImage {
        guard let s = UIImage(systemName: name, withConfiguration: UIImage.SymbolConfiguration(pointSize: 19, weight: .medium))
        else { return UIImage() }
        return UIGraphicsImageRenderer(size: s.size).image { _ in s.draw(at: .zero) }.withRenderingMode(.alwaysTemplate)
    }
}

enum Route: Hashable { case exercise(String), program(UUID), workout(program: UUID, workout: UUID), history }

private struct Routes: ViewModifier {
    func body(content: Content) -> some View {
        content.navigationDestination(for: Route.self) { route in
            switch route {
            case .exercise(let id): if let e = Exercise.find(id) { ExerciseDetailView(exercise: e) }
            case .program(let id): ProgramEditor(id: id)
            case .workout(let p, let w): WorkoutEditor(programId: p, id: w)
            case .history: HistoryView()
            }
        }
    }
}

extension View {
    func routes() -> some View { modifier(Routes()) }
}
