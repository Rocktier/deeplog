import DeeplogCore
import SwiftUI
import DeeplogUI

/// Projects 列表：活跃（长按拖拽排序）+ 底部归档折叠分组（R1Q8/Q9）。
struct ProjectsView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.theme) private var theme

    @State private var showNewProject = false
    @State private var showArchived = false

    var body: some View {
        Group {
            if app.activeProjects.isEmpty {
                EmptyStateView { showNewProject = true }
            } else {
                projectList
            }
        }
        .background(theme.background)
        .navigationTitle("Projects")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showNewProject = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityIdentifier("new-project")
            }
        }
        .sheet(isPresented: $showNewProject) {
            NewProjectSheet()
        }
    }

    private var projectList: some View {
        List {
            Section {
                ForEach(app.activeProjects) { project in
                    NavigationLink {
                        ProjectDetailView(project: project)
                    } label: {
                        ProjectRow(project: project, hours: app.totalHours(of: project))
                    }
                }
                .onMove { from, to in
                    Task { await app.moveProject(activeAt: from.first ?? 0, to: to) }
                }
            } header: {
                Text("ACTIVE")
            } footer: {
                Text("Long-press and drag to reorder")
            }

            if !app.archivedProjects.isEmpty {
                Section {
                    if showArchived {
                        ForEach(app.archivedProjects) { project in
                            HStack {
                                ProjectRow(project: project, hours: app.totalHours(of: project))
                                Spacer()
                                Button("Restore") {
                                    Task { await app.setArchived(project, false) }
                                }
                                .font(.caption)
                                .buttonStyle(.bordered)
                            }
                        }
                    }
                } header: {
                    Button {
                        withAnimation { showArchived.toggle() }
                    } label: {
                        HStack {
                            Text("ARCHIVED (\(app.archivedProjects.count))")
                            Spacer()
                            Image(systemName: showArchived ? "chevron.down" : "chevron.right")
                                .font(.caption2)
                        }
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
    }
}

/// 项目行：强调色点 + 名称 + 累计时长。
struct ProjectRow: View {
    let project: Project
    let hours: Double

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(ProjectAccent.resolved(project.accentKey).color)
                .frame(width: 10, height: 10)
            VStack(alignment: .leading, spacing: 2) {
                Text(project.title)
                    .font(.body.weight(.medium))
                if let goal = project.goal {
                    Text(goal)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            Text("\(Format.hours(hours)) h")
                .font(.subheadline)
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
    }
}
