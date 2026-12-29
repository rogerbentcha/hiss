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

/// Placeholder until the history step: filled in with the estimated max and recent sessions.
struct ExerciseProgress: View {
    let exercise: Exercise
    var body: some View { EmptyView() }
}
