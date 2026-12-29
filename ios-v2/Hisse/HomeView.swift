import SwiftUI

/// Accueil: this week, then the active program's séances for today and the others.
struct HomeView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        let today = Day.weekday(.now)
        let program = store.activeProgram
        let todays = program?.workouts(on: today) ?? []
        let others = program?.workouts.filter { w in !w.entries.isEmpty && w.day != today } ?? []

        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Aujourd'hui").font(.display(.title3)).accessibilityAddTraits(.isHeader)
                    if todays.isEmpty {
                        RestDayCard(next: nextPlanned(after: today))
                    }
                    if let program { ForEach(todays) { w in TodayCard(program: program, workout: w, doneToday: doneToday(w, of: program)) } }
                }

                if let program, !others.isEmpty {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Autres séances").font(.display(.title3)).accessibilityAddTraits(.isHeader)
                        VStack(spacing: 8) {
                            ForEach(others) { w in OtherRow(program: program, workout: w) }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 32)
        }
        .hisseBackground()
        .navigationTitle("Accueil")
        // No header: the week card sits at the very top instead.
        .toolbarVisibility(.hidden, for: .navigationBar)
        .safeAreaInset(edge: .top, spacing: 0) { WeekHeader() }
    }

    private func doneToday(_ w: Workout, of p: Program) -> Bool {
        store.logs.contains { $0.programName == p.name && $0.workoutName == w.name && Day.cal.isDateInToday($0.date) }
    }

    /// First séance planned in the next six days: « Haut du corps, jeudi ».
    private func nextPlanned(after today: Int) -> String? {
        for offset in 1...6 {
            let d = (today + offset - 1) % 7 + 1
            if let w = store.activeProgram?.workouts(on: d).first { return "\(w.name), \(Day.names[d - 1])" }
        }
        return nil
    }
}

private struct TodayCard: View {
    @Environment(AppStore.self) private var store
    let program: Program, workout: Workout
    let doneToday: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text(workout.name).font(.display(.title2))
                Spacer()
                if doneToday {
                    Label("Faite", systemImage: "checkmark").font(.footnote.weight(.medium)).foregroundStyle(.tint)
                }
            }
            VStack(spacing: 10) {
                ForEach(workout.entries) { entry in
                    HStack(spacing: 12) {
                        RowIcon(symbol: entry.exercise?.symbol ?? "questionmark")
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.exercise?.name ?? entry.exerciseId).font(.body.weight(.medium))
                            Text("Repos \(formatRest(entry.rest))").font(.footnote).foregroundStyle(Theme.muted)
                        }
                        Spacer()
                        Text("\(entry.sets) × \(entry.reps)").font(.display(.headline)).monospacedDigit()
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            PrimaryButton(title: doneToday ? "Refaire la séance" : "Commencer la séance", systemImage: "play.fill") {
                store.start(workout, of: program)
            }
            .controlSize(.large)
        }
        .card()
    }
}

private struct RestDayCard: View {
    let next: String?
    var body: some View {
        HStack(spacing: 14) {
            RowIcon(symbol: "moon.zzz.fill", size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text("Pas de séance prévue").font(.display(.headline))
                Text(next.map { "Prochaine : \($0)" } ?? "Ajoute des séances à ton programme.")
                    .font(.footnote).foregroundStyle(Theme.muted)
            }
            Spacer()
        }
        .card(padding: 14)
        .accessibilityElement(children: .combine)
    }
}

private struct OtherRow: View {
    @Environment(AppStore.self) private var store
    let program: Program, workout: Workout

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(workout.name).font(.display(.headline))
                Text(Day.names[workout.day - 1].capitalizedFirst).font(.footnote).foregroundStyle(Theme.muted)
            }
            Spacer()
            GlassIconButton(systemImage: "play.fill", label: "Commencer \(workout.name)") { store.start(workout, of: program) }
        }
        .card(padding: 14)
    }
}

/// Top card under the status bar: brand and this week's count, then Monday to Sunday with a check on days
/// with a logged session and a dashed ring on days still planned.
private struct WeekHeader: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        let today = Day.today, monday = Day.monday(of: today)
        let doneDays = Set(store.logs.filter { $0.date >= monday }.map { Day.cal.startOfDay(for: $0.date) })
        let planned = Set(store.activeProgram?.workouts.filter { !$0.entries.isEmpty }.map(\.day) ?? [])
        let shape = UnevenRoundedRectangle(bottomLeadingRadius: Theme.cardRadius, bottomTrailingRadius: Theme.cardRadius)

        VStack(spacing: 18) {
            HStack(spacing: 14) {
                Label { Text("Hisse") } icon: { Image("Logo").resizable().scaledToFit().frame(width: 26, height: 26) }
                    .font(.display(.title3, .bold)).labelStyle(.titleAndIcon)
                Spacer()
                Label { Text("\(doneDays.count) cette semaine") } icon: {
                    Image(systemName: "flame.fill").foregroundStyle(.orange)
                }
                .font(.subheadline.weight(.medium))
            }

            HStack(spacing: 0) {
                ForEach(1...7, id: \.self) { d in
                    let date = Day.add(monday, d - 1)
                    let isToday = date == today, isDone = doneDays.contains(date)
                    let isPlanned = !isDone && date >= today && planned.contains(d)
                    VStack(spacing: 10) {
                        Text(Day.letters[d - 1]).font(.subheadline.weight(.medium))
                            .foregroundStyle(isToday ? AnyShapeStyle(.tint) : AnyShapeStyle(Theme.muted))
                        ZStack {
                            if isDone {
                                Circle().fill(.tint)
                                Image(systemName: "checkmark").font(.headline.weight(.bold)).foregroundStyle(Theme.onPrimary)
                            } else {
                                Circle().fill(Theme.surface2)
                                if isPlanned { Circle().strokeBorder(.tint, style: StrokeStyle(lineWidth: 2, dash: [3, 3])) }
                                Text("\(Day.cal.component(.day, from: date))").font(.subheadline.weight(.medium)).monospacedDigit()
                                    .foregroundStyle(Theme.subtle)
                            }
                        }
                        .frame(width: 40, height: 40)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Day.long.string(from: date) + (isDone ? ", séance faite" : isPlanned ? ", séance prévue" : "")
                                        + (isToday ? ", aujourd'hui" : ""))
                }
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 18)
        // Glass reaches up under the status bar; only the bottom corners are rounded.
        .background { Color.clear.glassEffect(.regular, in: shape).ignoresSafeArea(edges: .top) }
    }
}
