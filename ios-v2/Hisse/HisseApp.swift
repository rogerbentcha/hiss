import SwiftUI

@main
struct HisseApp: App {
    @State private var store = AppStore()

    init() {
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
    @State private var tab = AppTab.home

    var body: some View {
        TabView(selection: $tab) {
            Tab("Accueil", systemImage: "house.fill", value: AppTab.home) {
                NavigationStack {
                    Placeholder(title: "Accueil", symbol: "calendar", text: "La séance du jour apparaîtra ici.")
                }
            }
            Tab("Programmes", systemImage: "list.bullet.rectangle.fill", value: AppTab.programs) {
                NavigationStack {
                    Placeholder(title: "Programmes", symbol: "list.bullet.rectangle", text: "Crée un programme : ses exercices et ses jours.")
                }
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
    }
}

enum Route: Hashable { case exercise(String) }

private struct Routes: ViewModifier {
    func body(content: Content) -> some View {
        content.navigationDestination(for: Route.self) { route in
            switch route {
            case .exercise(let id): if let e = Exercise.find(id) { ExerciseDetailView(exercise: e) }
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
