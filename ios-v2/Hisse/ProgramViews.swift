import SwiftUI

/// Programmes: every program with its days and exercises.
struct ProgramsView: View {
    @Environment(AppStore.self) private var store
    @State private var created: UUID?

    var body: some View {
        // A List (not a ScrollView) for the swipe-to-delete; rows keep the glass card look.
        List {
            ForEach(store.programs) { p in
                ZStack {
                    // Hidden link: a visible one would add List's own chevron next to the card's.
                    NavigationLink(value: Route.program(p.id)) { EmptyView() }.opacity(0)
                    ProgramRow(program: p)
                }
                .accessibilityAddTraits(.isButton)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                .swipeActions(edge: .trailing) {
                    Button("Supprimer", systemImage: "trash", role: .destructive) { store.delete(p) }
                        .tint(.red) // else it takes the app's lime
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .overlay {
            if store.programs.isEmpty {
                ContentUnavailableView {
                    Label("Aucun programme", systemImage: "list.bullet.rectangle")
                } description: {
                    Text("Un programme regroupe des exercices et les jours où tu les fais.")
                } actions: {
                    Button("Créer un programme", action: create).buttonStyle(.glassProminent).foregroundStyle(Theme.onPrimary)
                }
            }
        }
        .tabRoot("Programmes")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Nouveau programme", systemImage: "plus", action: create)
            }
        }
        .navigationDestination(item: $created) { ProgramEditor(id: $0) }
    }

    private func create() {
        let p = Program(name: "Nouveau programme")
        store.upsert(p)
        created = p.id
    }
}

private struct ProgramRow: View {
    let program: Program

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text(program.name).font(.display(.headline))
                // Not a Label: inside a List it gets the wide list-row icon spacing.
                HStack(spacing: 6) { Image(systemName: "calendar"); Text(formatDays(program.days)) }
                    .font(.footnote).foregroundStyle(Theme.subtle)
                Text(program.entries.isEmpty ? "Aucun exercice"
                     : program.entries.compactMap { e in e.exercise.map { "\($0.name) \(e.sets)×\(e.reps)" } }.joined(separator: " · "))
                    .font(.footnote).foregroundStyle(Theme.muted)
            }
            Spacer()
            Image(systemName: "chevron.right").font(.footnote.weight(.medium)).foregroundStyle(Theme.faint)
        }
        .card(padding: 16)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

/// Edits a program in place: every change is saved right away.
struct ProgramEditor: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let id: UUID
    @State private var confirmDelete = false

    var body: some View {
        // By id rather than by index, so deleting the program can't leave a dangling index binding.
        let p = Binding(get: { store.programs.first { $0.id == id } ?? Program(name: "") }, set: { store.upsert($0) })
        ScrollView {
            VStack(spacing: 24) {
                GlassSection("Nom") {
                    TextField("Nom du programme", text: p.name).font(.body).submitLabel(.done)
                }

                GlassSection("Jours", footer: "La séance apparaît sur l'accueil ces jours-là.") {
                    DayPicker(days: p.days)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Exercices").font(.subheadline.weight(.medium)).foregroundStyle(Theme.muted).padding(.horizontal, 16)
                    ForEach(p.entries) { $entry in
                        EntryCard(entry: $entry, entries: p.entries)
                    }
                    Menu {
                        ForEach(Exercise.catalog) { e in
                            Button(e.name, systemImage: e.symbol) { p.wrappedValue.entries.append(ProgramEntry(exerciseId: e.id)) }
                        }
                    } label: {
                        Label("Ajouter un exercice", systemImage: "plus").font(.headline).frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glass)
                    .controlSize(.large)
                }

                Button(role: .destructive) { confirmDelete = true } label: {
                    Label("Supprimer le programme", systemImage: "trash").frame(maxWidth: .infinity)
                }
                .buttonStyle(.glass)
                .controlSize(.large)
                .foregroundStyle(.red)
                .confirmationDialog("Supprimer « \(p.wrappedValue.name) » ?", isPresented: $confirmDelete, titleVisibility: .visible) {
                    Button("Supprimer", role: .destructive) {
                        let program = p.wrappedValue
                        dismiss()
                        store.delete(program)
                    }
                } message: {
                    Text("L'historique des séances déjà faites est gardé.")
                }
            }
            .padding([.horizontal, .bottom], 16)
        }
        .scrollDismissesKeyboard(.interactively)
        .hisseBackground()
        .navigationTitle(p.wrappedValue.name.isEmpty ? "Programme" : p.wrappedValue.name)
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.selection, trigger: p.wrappedValue.days)
    }
}

/// Seven round toggles, Monday to Sunday.
struct DayPicker: View {
    @Binding var days: Set<Int>

    var body: some View {
        HStack(spacing: 0) {
            ForEach(1...7, id: \.self) { d in
                let on = days.contains(d)
                Button {
                    if on { days.remove(d) } else { days.insert(d) }
                } label: {
                    Text(Day.letters[d - 1]).font(.subheadline.weight(.semibold))
                        .foregroundStyle(on ? Theme.onPrimary : Theme.subtle)
                        .frame(width: 40, height: 40)
                        .background(on ? AnyShapeStyle(.tint) : AnyShapeStyle(Theme.surface2), in: .circle)
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity)
                .accessibilityLabel(Day.names[d - 1].capitalizedFirst)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }
}

/// One exercise of the program: sets, reps and rest, plus reorder and delete.
private struct EntryCard: View {
    @Binding var entry: ProgramEntry
    @Binding var entries: [ProgramEntry]

    var body: some View {
        let i = entries.firstIndex { $0.id == entry.id } ?? 0
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                RowIcon(symbol: entry.exercise?.symbol ?? "questionmark")
                Text(entry.exercise?.name ?? entry.exerciseId).font(.display(.headline))
                Spacer()
                Menu {
                    Button("Monter", systemImage: "arrow.up") { entries.swapAt(i, i - 1) }.disabled(i == 0)
                    Button("Descendre", systemImage: "arrow.down") { entries.swapAt(i, i + 1) }.disabled(i == entries.count - 1)
                    Button("Retirer", systemImage: "trash", role: .destructive) { entries.remove(at: i) }
                } label: {
                    Image(systemName: "ellipsis").font(.body.weight(.semibold)).frame(width: 44, height: 44).contentShape(.rect)
                }
                .accessibilityLabel("Options de \(entry.exercise?.name ?? "l'exercice")")
            }
            RowDivider()
            StepperRow(title: "Séries", value: "\(entry.sets)", number: $entry.sets, range: 1...10)
            StepperRow(title: "Répétitions", value: "\(entry.reps)", number: $entry.reps, range: 1...100)
            StepperRow(title: "Repos", value: formatRest(entry.rest), number: $entry.rest, range: 15...600, step: 15)
        }
        .card(padding: 16)
    }
}

private struct StepperRow: View {
    let title: String, value: String
    @Binding var number: Int
    let range: ClosedRange<Int>
    var step = 1

    var body: some View {
        Stepper(value: $number, in: range, step: step) {
            HStack {
                Text(title).foregroundStyle(Theme.subtle)
                Spacer()
                Text(value).font(.display(.body)).monospacedDigit().contentTransition(.numericText())
            }
        }
        .accessibilityValue(value)
    }
}
