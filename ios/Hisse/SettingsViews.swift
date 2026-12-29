import SwiftUI

/// Réglages: program, test, rules and data. A native List on the Hisse surfaces.
struct SettingsView: View {
    @Environment(AppModel.self) private var model
    let store: ExerciseStore

    var body: some View {
        @Bindable var model = model
        let e = store.exercise
        List {
            Section {
                Picker("Programme", selection: $model.exercise) {
                    ForEach(Exercise.all) { Text($0.name).tag($0.id) }
                }
                .pickerStyle(.segmented)
                .listRowInsets(EdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12))
            } header: { Text("Programme") } footer: { Text(store.statusText) }
            .listRowBackground(Theme.card)

            Section {
                NavigationLink(value: Route.max(e.id)) {
                    SettingsRow(symbol: "flag.checkered", title: store.isDemo ? "Faire le test" : "Refaire le test",
                                detail: store.program.map { "Max actuel : \($0.max)" })
                }
                NavigationLink(value: Route.rules(e.id)) { SettingsRow(symbol: "list.bullet.clipboard", title: "Règles") }
                NavigationLink(value: Route.data(e.id)) { SettingsRow(symbol: "externaldrive", title: "Données") }
            }
            .listRowBackground(Theme.card)
        }
        .settingsList()
        .tabRoot("Réglages", store)
    }
}

private struct SettingsRow: View {
    let symbol: String, title: String
    var detail: String?
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol).font(.body.weight(.semibold)).foregroundStyle(.tint)
                .frame(width: 32, height: 32).background(Theme.surface2, in: .circle)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body)
                if let detail { Text(detail).font(.footnote).foregroundStyle(Theme.muted) }
            }
        }
    }
}

struct RulesView: View {
    let store: ExerciseStore
    var body: some View {
        ScrollView {
            RulesCard(exercise: store.exercise, plan: store.plan).padding(16)
        }
        .hisseBackground(store.exercise.primary)
        .navigationTitle("Règles")
    }
}

/// Données: current cycle, past cycles and erasing this program.
struct DataView: View {
    @Environment(AppModel.self) private var model
    let store: ExerciseStore
    @State private var confirming = false

    var body: some View {
        let e = store.exercise
        List {
            Section("Cycle en cours") {
                if let p = store.program {
                    LabeledContent("Commencé le", value: Day.long.string(from: Day.parse(p.start)))
                    LabeledContent("Max testé", value: "\(p.max) \(e.plural)")
                    LabeledContent("Séances faites", value: "\(min(p.done.count, store.plan.count)) / \(store.plan.count)")
                } else {
                    Text("Aucun cycle commencé.").foregroundStyle(Theme.muted)
                }
            }
            .listRowBackground(Theme.card)

            Section("Cycles précédents") {
                if store.state.history.isEmpty {
                    Text("Aucun pour l'instant.").foregroundStyle(Theme.muted)
                }
                ForEach(Array(store.state.history.enumerated().reversed()), id: \.offset) { _, p in
                    LabeledContent {
                        Text("\(p.done.count) séances").monospacedDigit()
                    } label: {
                        Text("Max \(p.max) \(e.plural)")
                        Text("Commencé le \(Day.long.string(from: Day.parse(p.start)))")
                    }
                }
            }
            .listRowBackground(Theme.card)

            Section {
                Button("Effacer les données \(e.name.lowercased())", role: .destructive) { confirming = true }
                    .disabled(store.isDemo && store.state.history.isEmpty)
            } footer: {
                Text("Tes données restent sur cet iPhone. L'autre programme n'est pas touché.")
            }
            .listRowBackground(Theme.card)
        }
        .settingsList()
        .hisseBackground(e.primary)
        .navigationTitle("Données")
        .confirmationDialog("Effacer les données \(e.name.lowercased()) ?", isPresented: $confirming, titleVisibility: .visible) {
            Button("Effacer", role: .destructive) {
                store.reset()
                model.showHome()
            }
            Button("Annuler", role: .cancel) {}
        } message: {
            Text("Le cycle en cours, l'historique et la séance commencée seront supprimés. Impossible d'annuler.")
        }
    }
}

extension View {
    /// Native List on the Hisse card color instead of the system grouped gray.
    func settingsList() -> some View {
        scrollContentBackground(.hidden)
            .listSectionSpacing(24)
            .environment(\.defaultMinListRowHeight, 52)
    }
}
