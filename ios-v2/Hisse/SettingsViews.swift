import SwiftUI

/// Réglages: body weight, history, data and credits.
struct SettingsView: View {
    @Environment(AppStore.self) private var store
    @State private var confirmReset = false

    var body: some View {
        @Bindable var store = store
        ScrollView {
            VStack(spacing: 24) {
                GlassSection("Poids du corps", footer: "Sert au max estimé des exercices au poids du corps.") {
                    Stepper(value: $store.bodyWeight, in: 30...200, step: 0.5) {
                        HStack {
                            Text("Poids").foregroundStyle(Theme.subtle)
                            Spacer()
                            Text("\(formatKg(store.bodyWeight)) kg").font(.display(.body)).monospacedDigit()
                        }
                    }
                    .accessibilityValue("\(formatKg(store.bodyWeight)) kilos")
                }

                GlassSection {
                    NavigationLink(value: Route.history) {
                        HStack(spacing: 12) {
                            RowIcon(symbol: "clock.arrow.circlepath")
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Historique des séances")
                                Text("\(store.logs.count) séance\(store.logs.count > 1 ? "s" : "")").font(.footnote).foregroundStyle(Theme.muted)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").font(.footnote.weight(.medium)).foregroundStyle(Theme.faint)
                        }
                        .frame(minHeight: 44)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    RowDivider()
                    Button(role: .destructive) { confirmReset = true } label: {
                        HStack(spacing: 12) {
                            RowIcon(symbol: "trash").tint(.red)
                            Text("Effacer toutes les données")
                            Spacer()
                        }
                        .frame(minHeight: 44)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.red)
                }

                GlassSection("Crédits") {
                    Text("Illustrations des muscles : projet wger, d'après Wikimedia Commons (CC BY-SA 3.0).")
                    Text("Muscles et consignes des exercices : free-exercise-db (domaine public).")
                }
                .font(.footnote)
                .foregroundStyle(Theme.subtle)
            }
            .padding([.horizontal, .bottom], 16)
        }
        .tabRoot("Réglages")
        .confirmationDialog("Effacer toutes les données ?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Tout effacer", role: .destructive) { store.reset() }
        } message: {
            Text("Ton profil, tes programmes et ton historique seront supprimés, puis l'accueil de l'app s'ouvrira. C'est définitif.")
        }
    }
}

/// Every logged session, newest first.
struct HistoryView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                ForEach(store.logs.sorted { $0.date > $1.date }) { log in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .firstTextBaseline) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(log.workoutName ?? log.programName).font(.display(.headline))
                                Text(Day.long.string(from: log.date).capitalizedFirst + (log.workoutName != nil ? " · \(log.programName)" : "")).font(.footnote).foregroundStyle(Theme.muted)
                            }
                            Spacer()
                            Menu {
                                Button("Supprimer", systemImage: "trash", role: .destructive) { store.delete(log) }
                            } label: {
                                Image(systemName: "ellipsis").font(.body.weight(.semibold)).frame(width: 44, height: 44).contentShape(.rect)
                            }
                            .accessibilityLabel("Options de la séance")
                        }
                        ForEach(log.exercises, id: \.exerciseId) { x in
                            let e = Exercise.find(x.exerciseId)
                            HStack(alignment: .firstTextBaseline) {
                                Text(e?.name ?? x.exerciseId).font(.subheadline)
                                Spacer()
                                Text(describeSets(x.sets, bodyweight: e?.bodyweight ?? false)).font(.subheadline).monospacedDigit()
                                    .foregroundStyle(Theme.subtle).multilineTextAlignment(.trailing)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                    .card()
                }
                if store.logs.isEmpty {
                    ContentUnavailableView("Aucune séance", systemImage: "clock",
                                           description: Text("Les séances terminées apparaîtront ici."))
                        .padding(.top, 80)
                }
            }
            .padding([.horizontal, .bottom], 16)
        }
        .hisseBackground()
        .navigationTitle("Historique")
        .navigationBarTitleDisplayMode(.inline)
    }
}
