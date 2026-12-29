import Charts
import SwiftUI

/// Exercices: the fixed catalog.
struct ExercisesView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                ForEach(Exercise.catalog) { e in
                    NavigationLink(value: Route.exercise(e.id)) {
                        HStack(spacing: 14) {
                            RowIcon(symbol: e.symbol, size: 44)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(e.name).font(.display(.headline))
                                Text(e.primary.map(\.name).joined(separator: ", ")).font(.footnote).foregroundStyle(Theme.muted)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").font(.footnote.weight(.medium)).foregroundStyle(Theme.faint)
                        }
                        .card(padding: 14)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding([.horizontal, .bottom], 16)
        }
        .tabRoot("Exercices")
    }
}

/// Fiche exercice: tracking, muscles worked and how to do the move.
struct ExerciseDetailView: View {
    let exercise: Exercise

    var body: some View {
        let e = exercise
        ScrollView {
            VStack(spacing: 24) {
                GlassSection(footer: "Photos : free-exercise-db (domaine public).", padding: 4) { DemoView(id: e.id) }

                ExerciseProgress(exercise: e)

                GlassSection("Muscles travaillés", footer: "Illustrations : wger, d'après Wikimedia Commons (CC BY-SA).") {
                    BodyFigure(primary: e.primary, secondary: e.secondary).padding(.vertical, 4)
                    RowDivider()
                    MuscleLegend(title: "Principal", muscles: e.primary, color: Theme.lime)
                    MuscleLegend(title: "Secondaires", muscles: e.secondary, color: Theme.lime.opacity(0.45))
                }

                GlassSection("Comment faire") {
                    ForEach(Array(e.steps.enumerated()), id: \.offset) { i, step in
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            Text("\(i + 1)").font(.footnote.weight(.semibold)).monospacedDigit().foregroundStyle(Theme.onPrimary)
                                .frame(width: 24, height: 24).background(.tint, in: .circle)
                                .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 5 }
                            Text(step).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
            .padding([.horizontal, .bottom], 16)
        }
        .hisseBackground()
        .navigationTitle(e.name)
        .toolbarTitleDisplayMode(.inlineLarge)
    }
}

/// Front and back figures with the worked muscles in lime (primary) and faded lime (secondary).
struct BodyFigure: View {
    let primary: [Muscle], secondary: [Muscle]

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            side(front: true)
            side(front: false)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Muscles travaillés : " + (primary + secondary).map(\.name).joined(separator: ", "))
    }

    private func side(front: Bool) -> some View {
        VStack(spacing: 8) {
            // Overlays share the figure's width and top edge (wger lays them out the same way).
            ZStack(alignment: .top) {
                let figure = front ? "body-front" : "body-back"
                Image(figure).resizable().scaledToFit().background { HighlightFill(image: figure) }
                ForEach(secondary.filter { $0.isFront == front }) { m in
                    Image("muscle-\(m.rawValue)").resizable().scaledToFit().foregroundStyle(Theme.lime.opacity(0.45))
                }
                ForEach(primary.filter { $0.isFront == front }) { m in
                    Image("muscle-\(m.rawValue)").resizable().scaledToFit().foregroundStyle(Theme.lime)
                }
            }
            Text(front ? "Face" : "Dos").font(.footnote).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity)
    }
}

/// The drawing leaves its highlights as holes (white on wger's page, black on ours): blur + threshold
/// of its shape closes them with a light gray, without growing the outline.
private struct HighlightFill: View {
    let image: String
    var body: some View {
        Canvas { ctx, size in
            ctx.addFilter(.alphaThreshold(min: 0.5, color: Color(hex: 0xC7C7C7)))
            ctx.addFilter(.blur(radius: 4))
            ctx.drawLayer { $0.draw(ctx.resolve(Image(image)), in: CGRect(origin: .zero, size: size)) }
        }
        .accessibilityHidden(true)
    }
}

private struct MuscleLegend: View {
    let title: String, muscles: [Muscle], color: Color

    var body: some View {
        if !muscles.isEmpty {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Circle().fill(color).frame(width: 10, height: 10).accessibilityHidden(true)
                Text(title).font(.subheadline).foregroundStyle(Theme.muted)
                Spacer()
                Text(muscles.map(\.name).joined(separator: ", ")).font(.subheadline).multilineTextAlignment(.trailing)
            }
            .accessibilityElement(children: .combine)
        }
    }
}

/// Suivi: estimated max (last session and best), its curve, and the last sessions.
struct ExerciseProgress: View {
    @Environment(AppStore.self) private var store
    let exercise: Exercise

    var body: some View {
        let e = exercise, bw = store.bodyWeight
        let history = store.history(of: e.id)
        let points = history.compactMap { h in e.estimatedMax(h.sets, bodyWeight: bw).map { (date: h.date, kg: $0) } }

        if points.isEmpty {
            GlassSection("Suivi") {
                Text("Fais une séance avec cet exercice pour voir ton max estimé et ta progression.")
                    .font(.subheadline).foregroundStyle(Theme.muted)
            }
        } else {
            VStack(alignment: .leading, spacing: 8) {
                Text("Suivi").font(.subheadline.weight(.medium)).foregroundStyle(Theme.muted).padding(.horizontal, 16)
                HStack(spacing: 8) {
                    StatCard(label: "Max estimé", value: Text(formatLoad(points.last!.kg.rounded(), bodyweight: e.bodyweight)),
                             caption: "sur 1 répétition")
                    StatCard(label: "Meilleur", value: Text(formatLoad(points.map(\.kg).max()!.rounded(), bodyweight: e.bodyweight)),
                             caption: "\(points.count) séance\(points.count > 1 ? "s" : "")")
                }
                .fixedSize(horizontal: false, vertical: true)

                if points.count > 1 {
                    Chart(Array(points.enumerated()), id: \.offset) { _, p in
                        LineMark(x: .value("Date", p.date), y: .value("Max estimé", p.kg)).interpolationMethod(.monotone)
                        PointMark(x: .value("Date", p.date), y: .value("Max estimé", p.kg))
                    }
                    .foregroundStyle(Theme.lime)
                    .chartYAxis { AxisMarks { AxisGridLine().foregroundStyle(Theme.surface2); AxisValueLabel() } }
                    .chartXAxis { AxisMarks(values: .automatic(desiredCount: 4)) { AxisValueLabel(format: .dateTime.day().month(.abbreviated).locale(Locale(identifier: "fr_FR"))) } }
                    .frame(height: 160)
                    .card()
                    .accessibilityLabel("Courbe du max estimé, de \(formatKg(points.first!.kg.rounded())) à \(formatKg(points.last!.kg.rounded())) kg")
                }

                VStack(alignment: .leading, spacing: 12) {
                    ForEach(Array(history.suffix(5).reversed().enumerated()), id: \.offset) { i, h in
                        if i > 0 { RowDivider() }
                        SessionSetsRow(date: h.date, sets: h.sets, bodyweight: e.bodyweight)
                    }
                }
                .card()
            }
            .footer("Formule d'Epley : charge × (1 + reps / 30)\(e.bodyweight ? ", ton poids du corps compris (Réglages)" : "").")
        }
    }
}

/// « mar. 29 déc.   7, 6 reps · +5 kg »
struct SessionSetsRow: View {
    let date: Date, sets: [SetLog], bodyweight: Bool

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(Day.short.string(from: date).capitalizedFirst).font(.subheadline).foregroundStyle(Theme.subtle)
            Spacer()
            Text(describeSets(sets, bodyweight: bodyweight)).font(.subheadline).monospacedDigit().multilineTextAlignment(.trailing)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Reps per set, with the load once when it never changed: « 7, 6 reps · +5 kg ».
func describeSets(_ sets: [SetLog], bodyweight: Bool) -> String {
    let loads = Set(sets.map(\.kg))
    if loads.count == 1 { return sets.map { "\($0.reps)" }.joined(separator: ", ") + " reps · " + formatLoad(sets[0].kg, bodyweight: bodyweight) }
    return sets.map { "\($0.reps) × \(formatLoad($0.kg, bodyweight: bodyweight))" }.joined(separator: ", ")
}

private extension View {
    func footer(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            self
            Text(text).font(.footnote).foregroundStyle(Theme.muted).padding(.horizontal, 16)
        }
    }
}

/// Start and end photos shown in turn, like a GIF. Stops on the current photo with Reduce Motion.
private struct DemoView: View {
    let id: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1, paused: reduceMotion)) { t in
            let frame = Int(t.date.timeIntervalSinceReferenceDate) % 2
            ZStack {
                ForEach(0..<2) { n in
                    Image("demo-\(id)-\(n)").resizable().scaledToFit().opacity(frame == n ? 1 : 0)
                }
            }
            .animation(.easeInOut(duration: 0.16), value: frame)
        }
        // Concentric with the card.
        .clipShape(.rect(cornerRadius: Theme.cardRadius - 4))
        .accessibilityElement()
        .accessibilityLabel("Démonstration en photos : position de départ, puis d'arrivée")
        .accessibilityAddTraits(.isImage)
    }
}
