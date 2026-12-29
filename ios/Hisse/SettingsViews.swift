import SwiftUI

/// Réglages: program, test, rules and data, in glass cards.
struct SettingsView: View {
    @Environment(AppModel.self) private var model
    let store: ExerciseStore

    var body: some View {
        @Bindable var model = model
        let e = store.exercise
        ScrollView {
            VStack(spacing: 24) {
                GlassSection("Programme") {
                    Picker("Programme", selection: $model.exercise) {
                        ForEach(Exercise.all) { Text($0.name).tag($0.id) }
                    }
                    .pickerStyle(.segmented)
                    .padding(.vertical, 4)
                }

                GlassSection {
                    NavigationLink(value: Route.max(e.id)) {
                        SettingsRow(symbol: "flag.checkered", title: store.isDemo ? "Faire le test" : "Refaire le test",
                                    detail: store.program.map { "Max actuel : \($0.max)" })
                    }
                    RowDivider()
                    NavigationLink(value: Route.rules(e.id)) { SettingsRow(symbol: "list.bullet.clipboard", title: "Règles") }
                    RowDivider()
                    NavigationLink(value: Route.data(e.id)) { SettingsRow(symbol: "externaldrive", title: "Données") }
                }
                .buttonStyle(.plain)
            }
            .padding([.horizontal, .bottom], 16)
        }
        .tabRoot("Réglages", store)
    }
}

private struct SettingsRow: View {
    let symbol: String, title: String
    var detail: String?
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol).font(.body.weight(.medium)).foregroundStyle(.tint)
                .frame(width: 32, height: 32).background(Theme.surface2, in: .circle)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body)
                if let detail { Text(detail).font(.footnote).foregroundStyle(Theme.muted) }
            }
            Spacer()
            Image(systemName: "chevron.right").font(.footnote.weight(.medium)).foregroundStyle(Theme.faint)
        }
        .frame(minHeight: 44)
        .contentShape(.rect)
    }
}

struct RulesView: View {
    let store: ExerciseStore
    var body: some View {
        ScrollView {
            RulesCard(exercise: store.exercise, plan: store.plan).padding([.horizontal, .bottom], 16)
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
        ScrollView {
            VStack(spacing: 24) {
                GlassSection("Cycle en cours") {
                    if let p = store.program {
                        LabeledContent("Commencé le", value: Day.long.string(from: Day.parse(p.start)))
                        RowDivider()
                        LabeledContent("Max testé", value: "\(p.max) \(e.plural)")
                        RowDivider()
                        LabeledContent("Séances faites", value: "\(min(p.done.count, store.plan.count)) / \(store.plan.count)")
                    } else {
                        Text("Aucun cycle commencé.").foregroundStyle(Theme.muted)
                    }
                }

                GlassSection("Cycles précédents") {
                    if store.state.history.isEmpty {
                        Text("Aucun pour l'instant.").foregroundStyle(Theme.muted)
                    }
                    ForEach(Array(store.state.history.enumerated().reversed()), id: \.offset) { i, p in
                        if i < store.state.history.count - 1 { RowDivider() }
                        LabeledContent {
                            Text("\(p.done.count) séances").monospacedDigit()
                        } label: {
                            Text("Max \(p.max) \(e.plural)")
                            Text("Commencé le \(Day.long.string(from: Day.parse(p.start)))")
                        }
                    }
                }

                GlassSection(footer: "Tes données restent sur cet iPhone. L'autre programme n'est pas touché.") {
                    Button("Effacer les données \(e.name.lowercased())", role: .destructive) { confirming = true }
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity, minHeight: 32, alignment: .leading)
                        .disabled(store.isDemo && store.state.history.isEmpty)
                }
            }
            .padding([.horizontal, .bottom], 16)
        }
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

/// Grouped section: optional header and footer around one glass card.
private struct GlassSection<Content: View>: View {
    var title: String?
    var footer: String?
    @ViewBuilder var content: Content

    init(_ title: String? = nil, footer: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.footer = footer
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let title {
                Text(title).font(.subheadline.weight(.medium)).foregroundStyle(Theme.muted).padding(.horizontal, 16)
                    .accessibilityAddTraits(.isHeader)
            }
            VStack(alignment: .leading, spacing: 12) { content }.card(padding: 16)
            if let footer { Text(footer).font(.footnote).foregroundStyle(Theme.muted).padding(.horizontal, 16) }
        }
    }
}

private struct RowDivider: View {
    var body: some View { Divider().overlay(Theme.surface2) }
}
