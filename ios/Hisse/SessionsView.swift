import Charts
import SwiftUI

// MARK: - Tabs

/// Accueil: the session in progress and the list of sessions.
struct HomeView: View {
    @Environment(AppModel.self) private var model
    let store: ExerciseStore
    @State private var showAll = false

    var body: some View {
        let e = store.exercise, plan = store.plan, a = store.availability
        let sessions = SessionView.build(e, store.displayProgram, plan, a)
        // Folded: the next session and the two after it (the last three at the end of the cycle).
        let start = max(0, min(a.nextIndex, sessions.count - 3))
        let visible = showAll ? sessions : Array(sessions[start..<min(start + 3, sessions.count)])

        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                VStack(alignment: .leading, spacing: 14) {
                    if store.isDemo {
                        HStack {
                            Text("Exemple de programme.").font(.footnote).foregroundStyle(Theme.subtle)
                            Spacer()
                            Button("Fais l'onboarding") { model.push(.welcome(e.id)) }
                                .buttonStyle(.glass).controlSize(.small).font(.footnote.weight(.medium))
                        }
                        .card(padding: 12)
                    }
                    Section2(title: "Séance en cours") { CurrentSessionCard(store: store) }
                }

                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("Les séances").font(.display(.title3)).accessibilityAddTraits(.isHeader)
                        Spacer()
                        if sessions.count > 3 {
                            Button { withAnimation(.smooth(duration: 0.32)) { showAll.toggle() } } label: {
                                HStack(spacing: 4) {
                                    Text(showAll ? "Réduire" : "Tout afficher")
                                    Image(systemName: "chevron.down").font(.caption.weight(.semibold))
                                        .rotationEffect(.degrees(showAll ? 180 : 0))
                                }
                                .font(.subheadline.weight(.medium))
                                .frame(minHeight: 44)
                                .contentShape(.rect)
                            }
                            .sensoryFeedback(.selection, trigger: showAll)
                        }
                    }
                    VStack(spacing: 8) {
                        ForEach(visible) { s in
                            NavigationLink(value: Route.session(e.id, s.number)) { SessionRow(session: s).card(padding: 14) }
                                .buttonStyle(.plain)
                                .transition(.opacity.combined(with: .scale(scale: 0.96)))
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 32)
        }
        .tabRoot("Accueil", store)
    }
}

/// Suivis: level, max, goal, sessions done, reps chart and road to the final goal.
struct StatsView: View {
    let store: ExerciseStore

    var body: some View {
        let e = store.exercise, program = store.displayProgram, plan = store.plan, a = store.availability
        ScrollView {
            VStack(spacing: 10) {
                StatsGrid(exercise: e, program: program, count: plan.count)
                RepsChart(exercise: e, sessions: SessionView.build(e, program, plan, a), defaultIndex: a.nextIndex)
                GoalProgress(exercise: e, max: program.max)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 32)
        }
        .tabRoot("Suivis", store)
    }
}

struct CalendarView: View {
    let store: ExerciseStore

    var body: some View {
        ScrollView {
            TrackingCalendar(program: store.displayProgram, availability: store.availability)
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
        }
        .tabRoot("Calendrier", store)
    }
}

/// Next session to do: resume it if a workout is in progress, else start it; or the test once the cycle is done.
private struct CurrentSessionCard: View {
    @Environment(AppModel.self) private var model
    let store: ExerciseStore

    var body: some View {
        let e = store.exercise, a = store.availability
        if a.cycleDone {
            VStack(alignment: .leading, spacing: 12) {
                Label("Cycle terminé", systemImage: "flag.checkered").font(.display(.headline)).foregroundStyle(.tint)
                Text("Toutes les séances sont faites. Repasse le test pour lancer le cycle suivant.")
                    .font(.footnote).foregroundStyle(Theme.muted)
                PrimaryButton(title: "Passer le test", systemImage: "flag.checkered") { model.push(.max(e.id)) }
                    .controlSize(.large)
            }
            .card()
        } else {
            let n = a.nextIndex + 1
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    Text("Séance \(n)").font(.display(.title3))
                    StatusBadge(status: a.resting ? .resting : .available)
                    Spacer()
                    NavigationLink(value: Route.session(e.id, n)) {
                        Image(systemName: "chevron.right").font(.subheadline.weight(.medium)).foregroundStyle(Theme.faint)
                            .frame(width: 44, height: 44, alignment: .trailing) // full tap target
                            .contentShape(.rect)
                    }
                    .accessibilityLabel("Détails de la séance \(n)")
                    .padding(.vertical, -10) // keep the header row height
                }
                PrimaryButton(title: store.workoutInProgress ? "Reprendre la séance" : "Commencer la séance", systemImage: "play.fill") {
                    model.push(store.isDemo ? .welcome(e.id) : .workout(e.id))
                }
                .controlSize(.large)
            }
            .card()
        }
    }
}

private struct Section2<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title).font(.display(.title3)).accessibilityAddTraits(.isHeader)
            content
        }
    }
}

// MARK: - Stats

private struct StatsGrid: View {
    let exercise: Exercise, program: Program, count: Int
    var body: some View {
        let level = exercise.level(for: program.max)
        let done = min(program.done.count, count)
        Grid(horizontalSpacing: 10, verticalSpacing: 10) {
            GridRow {
                StatCard(label: "Niveau", value: Text(level.label).foregroundStyle(.tint), caption: "\(level.range) \(exercise.plural)")
                StatCard(label: "Max actuel", value: Text("\(program.max)"), caption: "\(exercise.plural) d'affilée")
            }
            GridRow {
                StatCard(label: "Objectif", value: Text("\(exercise.cycleGoal(for: program.max))"), caption: "au prochain test")
                StatCard(label: "Séances", value: Text("\(done)\(Text("/\(count)").foregroundStyle(Theme.faint))")) {
                    ProgressRing(value: Double(done) / Double(count), lineWidth: 7).frame(width: 44, height: 44)
                }
            }
        }
    }
}

/// Reps per session: done (tint) vs planned (gray). Tap or drag to inspect a bar.
private struct RepsChart: View {
    let exercise: Exercise, sessions: [SessionView], defaultIndex: Int
    @State private var selected: String?

    var body: some View {
        let activeIndex = sessions.firstIndex { "S\($0.number)" == selected } ?? min(defaultIndex, sessions.count - 1)
        let s = sessions[activeIndex]
        let top = Int((Double(sessions.map(\.total).max() ?? 10) * 1.15 / 10).rounded(.up)) * 10

        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("\(exercise.name) par séance").font(.display(.headline))
                Spacer()
                Legend(color: AnyShapeStyle(.tint), label: "Réalisé")
                Legend(color: AnyShapeStyle(Theme.planned), label: "Prévu")
            }
            Text(s.reps != nil ? "Séance \(s.number) : \(s.total) \(exercise.plural) réalisées, \(s.plannedTotal) prévues"
                 : s.skipped ? "Séance \(s.number) : validée sans suivi, \(s.plannedTotal) \(exercise.plural) prévues"
                 : "Séance \(s.number) : \(s.plannedTotal) \(exercise.plural) prévues au minimum")
                .font(.footnote).monospacedDigit().contentTransition(.numericText())

            Chart(sessions) { v in
                BarMark(x: .value("Séance", "S\(v.number)"), y: .value(exercise.name, v.total), width: .ratio(0.62))
                    .foregroundStyle(v.reps != nil ? AnyShapeStyle(.tint) : AnyShapeStyle(Theme.planned))
                    .clipShape(UnevenRoundedRectangle(topLeadingRadius: 6, bottomLeadingRadius: 2, bottomTrailingRadius: 2, topTrailingRadius: 6))
                    .opacity(v.index == activeIndex ? 1 : 0.55)
            }
            .chartYScale(domain: 0...top)
            .chartYAxis { AxisMarks(position: .leading, values: [0, top / 2, top]) { AxisGridLine().foregroundStyle(Theme.surface2); AxisValueLabel() } }
            .chartXAxis { AxisMarks { AxisValueLabel() } }
            .chartXSelection(value: $selected)
            .frame(height: 200)
            .animation(.smooth(duration: 0.2), value: activeIndex)
        }
        .card()
        .sensoryFeedback(.selection, trigger: activeIndex)
    }
}

private struct Legend: View {
    let color: AnyShapeStyle, label: String
    var body: some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 3).fill(color).frame(width: 10, height: 10)
            Text(label).font(.caption).foregroundStyle(Theme.subtle)
        }
    }
}

/// « Vers 50 tractions »: current max, cycle goal and what is left.
private struct GoalProgress: View {
    let exercise: Exercise, max: Int
    var body: some View {
        let target = exercise.goal, goal = exercise.cycleGoal(for: max)
        VStack(alignment: .leading, spacing: 16) {
            Text("Vers \(target) \(exercise.plural)").font(.display(.headline))
            VStack(spacing: 10) {
                GeometryReader { geo in
                    let x = { (v: Int) in geo.size.width * min(1, Double(v) / Double(target)) }
                    ZStack(alignment: .leading) {
                        Capsule().fill(Theme.surface2)
                        Capsule().fill(.tint).frame(width: x(max))
                        RoundedRectangle(cornerRadius: 2).fill(.white).frame(width: 3, height: 24).offset(x: x(goal) - 1.5)
                    }
                }
                .frame(height: 12)
                HStack { Text("0"); Spacer(); Text("\(target / 2)"); Spacer(); Text("\(target)") }
                    .font(.caption).foregroundStyle(Theme.muted).monospacedDigit()
            }
            .accessibilityHidden(true)
            VStack(spacing: 12) {
                LegendRow(swatch: Capsule().fill(.tint).frame(width: 12, height: 12), label: "Max actuel", value: max)
                LegendRow(swatch: Capsule().fill(.white).frame(width: 12, height: 3), label: "Objectif du cycle", value: goal)
                LegendRow(swatch: Capsule().fill(Theme.surface2).frame(width: 12, height: 12), label: "Reste jusqu'à \(target)",
                          value: Swift.max(0, target - max))
            }
        }
        .card()
    }
}

private struct LegendRow<S: View>: View {
    let swatch: S, label: String, value: Int
    var body: some View {
        HStack(spacing: 10) {
            swatch.frame(width: 12)
            Text(label).font(.footnote).foregroundStyle(Theme.subtle)
            Spacer()
            Text("\(value)").font(.footnote.weight(.medium)).monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Session list

private struct SessionRow: View {
    let session: SessionView
    var body: some View {
        HStack(spacing: 10) {
            Group {
                if session.status == .done {
                    Image(systemName: "checkmark").font(.footnote.weight(.heavy)).foregroundStyle(Theme.onPrimary)
                        .frame(width: 32, height: 32).background(.tint, in: .circle)
                        .accessibilityLabel("Séance \(session.number) faite")
                } else {
                    Text(String(format: "%02d", session.number)).font(.body).monospacedDigit()
                }
            }
            .frame(width: 32)

            VStack(alignment: .leading, spacing: 8) {
                Text(session.headline).font(.display(.callout, .medium))
                HStack(spacing: 4) {
                    ForEach(Array(session.plan.enumerated()), id: \.offset) { j, target in
                        Text(formatTarget(target, j, session.plan.count))
                            .font(.subheadline.weight(.medium)).monospacedDigit()
                            .lineLimit(1).minimumScaleFactor(0.7)
                            .foregroundStyle(session.status == .done ? Theme.muted : .white)
                            .frame(maxWidth: .infinity, minHeight: 36)
                            .background(Theme.surface2, in: .rect(cornerRadius: 10))
                    }
                }
                if let sub = session.sub { Text(sub).font(.footnote).foregroundStyle(Theme.muted) }
            }
            Image(systemName: "chevron.right").font(.subheadline.weight(.medium)).foregroundStyle(Theme.faint)
        }
        .contentShape(.rect)
    }
}

// MARK: - Calendar

private struct TrackingCalendar: View {
    let program: Program, availability: Availability
    @State private var monthShift = 0

    private enum Mark { case done(String), plan(String)
        var label: String { switch self { case .done(let l), .plan(let l): l } }
    }

    var body: some View {
        let today = Day.today
        let comps = Day.cal.dateComponents([.year, .month], from: today)
        let month = Day.cal.date(byAdding: .month, value: monthShift, to: Day.cal.date(from: comps)!)!
        let monthNumber = Day.cal.component(.month, from: month)
        // Grid starts on the Monday of the week of the 1st: 6 weeks shown.
        let first = Day.add(month, -((Day.cal.component(.weekday, from: month) + 5) % 7))
        let cells = (0..<42).map { Day.add(first, $0) }

        var marks: [String: Mark] = [:]
        // Sessions validated without tracking have no real date: they stay off the calendar.
        for (i, d) in program.done.prefix(availability.nextIndex).enumerated() where d.skipped != true { marks[d.date] = .done("S\(i + 1)") }
        let nextDay = Day.iso(availability.resting ? availability.availableFrom : today)
        if marks[nextDay] == nil { marks[nextDay] = .plan(availability.cycleDone ? "Test" : "S\(availability.nextIndex + 1)") }

        return VStack(spacing: 14) {
            HStack {
                Text(Day.month.string(from: month).capitalizedFirst).font(.display(.headline))
                    .contentTransition(.numericText())
                Spacer()
                GlassEffectContainer(spacing: 6) {
                    HStack(spacing: 6) {
                        GlassIconButton(systemImage: "chevron.left", label: "Mois précédent", size: 32) { monthShift -= 1 }
                        GlassIconButton(systemImage: "chevron.right", label: "Mois suivant", size: 32) { monthShift += 1 }
                    }
                }
            }

            Grid(horizontalSpacing: 0, verticalSpacing: 4) {
                GridRow {
                    ForEach(["lun.", "mar.", "mer.", "jeu.", "ven.", "sam.", "dim."], id: \.self) {
                        Text($0).font(.caption).foregroundStyle(Theme.muted).frame(maxWidth: .infinity)
                    }
                }
                ForEach(0..<6, id: \.self) { week in
                    GridRow {
                        ForEach(cells[(week * 7)..<(week * 7 + 7)], id: \.self) { date in
                            dayCell(date, mark: marks[Day.iso(date)], today: today, month: monthNumber)
                        }
                    }
                }
            }
            .animation(.smooth(duration: 0.22), value: monthShift)

            Divider().overlay(Theme.surface2)
            HStack(spacing: 16) {
                CalendarLegend(label: "Faite") { Circle().fill(.tint) }
                CalendarLegend(label: "Prochaine") { Circle().strokeBorder(.tint, style: StrokeStyle(lineWidth: 2, dash: [2, 2])) }
                CalendarLegend(label: "Aujourd'hui") { Circle().strokeBorder(.white, lineWidth: 2) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .card()
    }

    private func dayCell(_ date: Date, mark: Mark?, today: Date, month: Int) -> some View {
        let isToday = Day.cal.isDate(date, inSameDayAs: today)
        let inMonth = Day.cal.component(.month, from: date) == month
        var isDone: Bool { if case .done = mark { true } else { false } }
        return VStack(spacing: 3) {
            Text("\(Day.cal.component(.day, from: date))")
                .font(.footnote.weight(isToday ? .semibold : .regular)).monospacedDigit()
                .foregroundStyle(isDone ? Theme.onPrimary : inMonth ? .white : Theme.faint)
                .frame(width: 34, height: 34)
                .background { if isDone { Circle().fill(.tint) } }
                .overlay {
                    if case .plan = mark { Circle().strokeBorder(.tint, style: StrokeStyle(lineWidth: 2, dash: [3, 3])) }
                    else if mark == nil && isToday { Circle().strokeBorder(.white, lineWidth: 2) }
                }
            Text(mark?.label ?? (isToday ? "Auj." : " "))
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(mark != nil ? AnyShapeStyle(.tint) : AnyShapeStyle(.white))
        }
        .frame(maxWidth: .infinity, minHeight: 56)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Day.long.string(from: date) + (mark == nil ? "" : isDone ? ", séance faite" : ", prochaine séance possible"))
    }
}

private struct CalendarLegend<S: View>: View {
    let label: String
    @ViewBuilder var swatch: S
    var body: some View {
        HStack(spacing: 6) { swatch.frame(width: 14, height: 14); Text(label).font(.caption).foregroundStyle(Theme.subtle) }
    }
}

// MARK: - Rules

struct RulesCard: View {
    let exercise: Exercise, plan: [SessionPlan]
    var body: some View {
        let rules = [
            ("stopwatch", "\(describeRest(plan)) de repos",
             "Minimum entre deux séries\(restVaries(plan) ? ", selon la séance" : ""). Prends plus si tu en as besoin."),
            ("calendar", "Des jours de récupération", describeRecovery(plan)),
            ("arrow.up", "Dernière série au max", "Le chiffre « + » est un minimum : va le plus loin possible."),
            ("checkmark", "Seules les reps propres comptent", exercise.form),
        ]
        VStack(alignment: .leading, spacing: 20) {
            Text("Les règles").font(.display(.headline)).accessibilityAddTraits(.isHeader)
            ForEach(rules, id: \.1) { symbol, title, text in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: symbol).font(.body.weight(.medium)).foregroundStyle(.tint)
                        .frame(width: 40, height: 40).background(Theme.surface2, in: .circle)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(title).font(.display(.subheadline, .medium))
                        Text(text).font(.footnote).foregroundStyle(Theme.muted)
                    }
                }
            }
        }
        .card()
    }
}
