import SwiftUI

/// First launch (and after « Effacer toutes les données »): welcome, then three steps.
struct OnboardingView: View {
    enum Step: Hashable { case you, body, goal }

    @Environment(AppStore.self) private var store
    @State private var path: [Step] = []
    @State private var profile = Profile()
    @State private var weight = 75.0

    var body: some View {
        NavigationStack(path: $path) {
            WelcomeStep { path.append(.you) }
                .navigationDestination(for: Step.self) { step in
                    switch step {
                    case .you: YouStep(profile: $profile) { path.append(.body) }
                    case .body: BodyStep(age: $profile.age, weight: $weight) { path.append(.goal) }
                    case .goal: GoalStep(profile: $profile) {
                        store.bodyWeight = weight
                        store.profile = profile
                    }
                    }
                }
        }
        .tint(Theme.lime)
    }
}

private struct WelcomeStep: View {
    let next: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 32) {
                VStack(spacing: 14) {
                    Image(systemName: "figure.strengthtraining.traditional")
                        .font(.system(size: 56, weight: .medium)).foregroundStyle(.tint)
                        .frame(width: 128, height: 128)
                        .glassEffect(.regular, in: .circle)
                        .accessibilityHidden(true)
                    Text("Bienvenue sur Hisse").font(.display(.title))
                    Text("Tes programmes de musculation, séance par séance.")
                        .font(.subheadline).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                }
                .padding(.top, 48)

                VStack(alignment: .leading, spacing: 18) {
                    FeatureRow(symbol: "calendar", title: "Des séances à jour fixe",
                               text: "Un programme regroupe tes séances, chacune sur un jour de la semaine.")
                    FeatureRow(symbol: "stopwatch", title: "Des séances guidées",
                               text: "Tes séries une par une, et un minuteur pour chaque repos.")
                    FeatureRow(symbol: "chart.line.uptrend.xyaxis", title: "Suis ta progression",
                               text: "Ton max estimé, exercice par exercice.")
                }
                .card()
            }
            .padding([.horizontal, .bottom], 16)
        }
        .hisseBackground()
        .toolbarVisibility(.hidden, for: .navigationBar)
        .footerBar { PrimaryButton(title: "Commencer", action: next).controlSize(.large) }
    }
}

private struct FeatureRow: View {
    let symbol: String, title: String, text: String

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: symbol).font(.title2).foregroundStyle(.tint).frame(width: 36).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.display(.callout, .medium))
                Text(text).font(.footnote).foregroundStyle(Theme.muted)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Title and subtitle at the top of each step.
private struct StepHeader: View {
    let title: String, text: String

    var body: some View {
        VStack(spacing: 8) {
            Text(title).font(.display(.title2)).accessibilityAddTraits(.isHeader)
            Text(text).font(.subheadline).foregroundStyle(Theme.muted)
        }
        .multilineTextAlignment(.center)
        .padding(.top, 8)
    }
}

private struct YouStep: View {
    @Binding var profile: Profile
    let next: () -> Void
    @FocusState private var nameFocused: Bool

    var body: some View {
        let name = profile.firstName.trimmingCharacters(in: .whitespaces)
        ScrollView {
            VStack(spacing: 24) {
                StepHeader(title: "Faisons connaissance", text: "Pour t'appeler par ton prénom.")
                GlassSection("Civilité") {
                    Picker("Civilité", selection: $profile.civility) {
                        ForEach(Profile.Civility.allCases, id: \.self) { Text($0.label) }
                    }
                    .pickerStyle(.segmented)
                }
                GlassSection("Prénom") {
                    TextField("Ton prénom", text: $profile.firstName)
                        .textContentType(.givenName).submitLabel(.next).focused($nameFocused)
                        .onSubmit { if !name.isEmpty { next() } }
                }
            }
            .padding([.horizontal, .bottom], 16)
        }
        .scrollDismissesKeyboard(.interactively)
        .hisseBackground()
        .navigationTitle("Étape 1 sur 3")
        .navigationBarTitleDisplayMode(.inline)
        .footerBar { PrimaryButton(title: "Continuer", action: next).controlSize(.large).disabled(name.isEmpty) }
    }
}

private struct BodyStep: View {
    @Binding var age: Int
    @Binding var weight: Double
    let next: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                StepHeader(title: "Ton âge et ton poids",
                           text: "Ton poids sert à estimer ton max sur les exercices au poids du corps.")
                NumberCard(title: "Âge", value: "\(age) ans",
                           number: Binding(get: { Double(age) }, set: { age = Int($0) }), range: 13...90)
                NumberCard(title: "Poids", value: "\(formatKg(weight)) kg", number: $weight, range: 30...150)
            }
            .padding([.horizontal, .bottom], 16)
        }
        .hisseBackground()
        .navigationTitle("Étape 2 sur 3")
        .navigationBarTitleDisplayMode(.inline)
        .footerBar { PrimaryButton(title: "Continuer", action: next).controlSize(.large) }
    }
}

/// Big number with a slider under it.
private struct NumberCard: View {
    let title: String, value: String
    @Binding var number: Double
    let range: ClosedRange<Double>

    var body: some View {
        VStack(spacing: 12) {
            Text(title).font(.subheadline.weight(.medium)).foregroundStyle(Theme.muted)
            Text(value).font(.display(size: 48)).monospacedDigit().contentTransition(.numericText())
                .accessibilityHidden(true)
            Slider(value: $number, in: range, step: 1) {
                Text(title)
            } minimumValueLabel: {
                Text("\(Int(range.lowerBound))").font(.footnote).foregroundStyle(Theme.muted)
            } maximumValueLabel: {
                Text("\(Int(range.upperBound))").font(.footnote).foregroundStyle(Theme.muted)
            }
            // A slider reads its raw fraction to VoiceOver; a stepper reads « 30 ans ».
            .accessibilityRepresentation {
                Stepper(title, value: $number, in: range).accessibilityValue(value)
            }
            .sensoryFeedback(.selection, trigger: number)
        }
        .frame(maxWidth: .infinity)
        .card()
    }
}

private struct GoalStep: View {
    @Binding var profile: Profile
    let finish: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                StepHeader(title: "Ton objectif", text: "Et combien de séances tu veux faire chaque semaine.")

                VStack(spacing: 8) {
                    ForEach(Profile.Goal.allCases, id: \.self) { goal in
                        let on = profile.goal == goal
                        Button { profile.goal = goal } label: {
                            HStack(spacing: 14) {
                                RowIcon(symbol: goal.symbol, size: 44)
                                Text(goal.label).font(.display(.headline))
                                Spacer()
                                Image(systemName: on ? "checkmark.circle.fill" : "circle").font(.title2)
                                    .foregroundStyle(on ? AnyShapeStyle(.tint) : AnyShapeStyle(Theme.faint))
                            }
                            .card(padding: 14)
                            .overlay { if on { RoundedRectangle(cornerRadius: Theme.cardRadius).strokeBorder(.tint, lineWidth: 2) } }
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }

                GlassSection("Séances par semaine", footer: "Tu créeras tes séances dans l'onglet Programmes.") {
                    HStack(spacing: 0) {
                        ForEach(1...7, id: \.self) { n in
                            let on = profile.workoutsPerWeek == n
                            Button { profile.workoutsPerWeek = n } label: {
                                Text("\(n)").font(.subheadline.weight(.semibold)).monospacedDigit()
                                    .foregroundStyle(on ? Theme.onPrimary : Theme.subtle)
                                    .frame(width: 40, height: 40)
                                    .background(on ? AnyShapeStyle(.tint) : AnyShapeStyle(Theme.surface2), in: .circle)
                            }
                            .buttonStyle(.plain)
                            .frame(maxWidth: .infinity)
                            .accessibilityLabel("\(n) par semaine")
                            .accessibilityAddTraits(on ? .isSelected : [])
                        }
                    }
                }
            }
            .padding([.horizontal, .bottom], 16)
        }
        .hisseBackground()
        .navigationTitle("Étape 3 sur 3")
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.selection, trigger: profile)
        .footerBar { PrimaryButton(title: "C'est parti", action: finish).controlSize(.large) }
    }
}
