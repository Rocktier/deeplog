import SwiftUI
import DeeplogUI

/// 新建项目 sheet（goal 在此录入；免费版第 2 个活跃项目触发付费墙）。
struct NewProjectSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var goal = ""
    @State private var targetText = ""
    @State private var accentKey = "sage"

    private let presets = ["Language", "Instrument", "Writing", "Coding", "Fitness"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("e.g. Piano", text: $title)
                }
                Section {
                    TextField("I want to play Chopin's Nocturnes", text: $goal, axis: .vertical)
                        .lineLimit(2...3)
                } header: {
                    Text("Goal (optional)")
                } footer: {
                    Text("Your why — shown under the title on Home")
                }
                Section("Target hours (optional)") {
                    TextField("e.g. 100", text: $targetText)
                        .keyboardType(.decimalPad)
                }
                Section("Accent") {
                    HStack(spacing: 14) {
                        ForEach(ProjectAccent.allCases, id: \.self) { accent in
                            Button {
                                accentKey = accent.rawValue
                            } label: {
                                Circle()
                                    .fill(accent.color)
                                    .frame(width: 32, height: 32)
                                    .overlay(
                                        Circle().stroke(
                                            accentKey == accent.rawValue
                                                ? Color.accentColor : .clear,
                                            lineWidth: 2.5
                                        )
                                    )
                                    .frame(width: 44, height: 44)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                Section {
                    Menu("Start from a template…") {
                        ForEach(presets, id: \.self) { preset in
                            Button(preset) {
                                title = preset
                            }
                        }
                    }
                }
            }
            .navigationTitle("New Project")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        Task {
                            let created = await app.createProject(
                                title: title.trimmingCharacters(in: .whitespaces),
                                goal: goal,
                                targetHours: Double(targetText),
                                accentKey: accentKey
                            )
                            if created { dismiss() }
                        }
                    }
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
