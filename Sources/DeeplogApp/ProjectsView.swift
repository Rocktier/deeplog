import DeeplogCore
import SwiftUI
import DeeplogUI

/// Projects 列表：活跃（长按拖拽排序）+ 底部归档折叠分组（R1Q8/Q9）。
struct ProjectsView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.theme) private var theme

    @State private var showNewProject = false
    @State private var showArchived = false
    /// 排序必须进 EditMode 才生效：List 的 onMove 在 iOS 上只承认编辑态的拖拽，
    /// 非编辑态的长按只是视觉跟随，松手不落库。所以这里不给常驻 EditButton，
    /// 改成「长按任意项目 → 进入排序」，编辑时右上角换成 Done。
    @State private var editMode: EditMode = .inactive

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
                if editMode.isEditing {
                    Button("Done") {
                        withAnimation { editMode = .inactive }
                    }
                    .accessibilityIdentifier("projects-reorder-done")
                } else {
                    Button {
                        showNewProject = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityIdentifier("new-project")
                }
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
                    .onLongPressGesture(minimumDuration: 0.45) {
                        guard !editMode.isEditing else { return }
                        withAnimation { editMode = .active }
                        Haptics.selectionTick()
                    }
                }
                .onMove { from, to in
                    Haptics.selectionTick()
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
        .environment(\.editMode, $editMode)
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
