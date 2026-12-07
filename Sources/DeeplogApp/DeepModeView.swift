import DeeplogCore
import SwiftUI
import DeeplogUI

/// Deep Mode 全屏：承诺时长倒计时环 + focus 行 + End early。
/// 无暂停（R1Q5）；到点由 AppModel 自动收尾（裁到承诺时刻），
/// 界面随即切到 DeepModeCompletionView——完成态不再由本视图自己推断。
/// 中断 = 离开 App（handleBackground 盖 leftAppAt 戳），如实标注不惩罚。
struct DeepModeView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.theme) private var theme

    let session: PracticeSession
    var isPaused: Bool = false

    @State private var showEndSheet = false

    /// 倒计时数字随 Dynamic Type 放大，但封顶：再大就装不进环里了。
    @ScaledMetric(relativeTo: .largeTitle) private var countdownSize: CGFloat = 56

    private var plannedSeconds: Double {
        Double(session.plannedMinutes ?? 45) * 60
    }

    private var elapsed: TimeInterval {
        TimerEngine.totalSeconds(of: session, at: app.now)
    }

    private var remaining: TimeInterval {
        max(0, plannedSeconds - elapsed)
    }

    private var progress: Double {
        min(1, elapsed / plannedSeconds)
    }

    var body: some View {
        VStack(spacing: 0) {
            Text("DEEP MODE")
                .font(.caption.weight(.medium))
                .tracking(3)
                .foregroundStyle(theme.accent)
                .padding(.top, 24)

            Spacer(minLength: 30)

            countdownView

            Spacer()

            VStack(spacing: 0) {
                Button {
                    showEndSheet = true
                } label: {
                    Text("End early")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(theme.accent)
                }
                .padding(.bottom, 12)

                Text("Leaving the app marks this session interrupted")
                    .font(.caption2)
                    .foregroundStyle(.secondary.opacity(0.7))
                    .padding(.bottom, 28)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.background)
        .sheet(isPresented: $showEndSheet) {
            EndSheetView()
        }
    }

    /// 倒计时态：进度环（elapsed/planned）+ 剩余时间 + focus 行。
    private var countdownView: some View {
        VStack(spacing: 0) {
            ImmersiveRing(accent: theme.accent, progress: progress) {
                VStack(spacing: 8) {
                    Text(Format.countdown(remaining))
                        .font(.system(size: min(countdownSize, 72), weight: .semibold))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                    Text(projectTitle)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .padding(28)
            }
            .padding(.top, 20)

            if let focus = session.focus {
                Text("Focus · \(focus)")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(theme.foreground.opacity(0.85))
                    .lineLimit(1)
                    .padding(.top, 40)
            }

            Text("\(session.plannedMinutes ?? 45) min session · started \(session.startedAt.formatted(date: .omitted, time: .shortened))")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.top, 8)

            if isPaused {
                Text("paused")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)
            }
        }
    }

    private var projectTitle: String {
        app.projects.first { $0.id == session.projectId }?.title ?? ""
    }
}

/// Deep Mode 完成态（到点自动收尾后由 TimerView 呈现）。
/// ✓ + 投入陈述 + 中断如实标注 + Done。静音庆祝：无 confetti、无音效，只有一次轻触觉。
struct DeepModeCompletionView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let session: PracticeSession

    /// 关闭整个计时覆盖面。Card 4 之后计时页不再是 `fullScreenCover`，
    /// `@Environment(\.dismiss)` 在覆盖层里是空操作——必须由上层给回调，
    /// 否则「Done」按下去数据已经收尾、界面却停在原地。
    var onDone: () -> Void = {}

    @State private var ringDrawn = false
    @State private var posterData: EndedPosterData?

    private var project: Project? {
        app.projects.first { $0.id == session.projectId }
    }

    /// 记录下来的时长（到点收尾后等于承诺时长，提前结束则如实更短）。
    private var minutes: Int {
        max(1, Int((session.accumulatedSeconds / 60).rounded()))
    }

    private var interrupted: Bool {
        TimerEngine.isInterrupted(session)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button {
                    finish()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                        .frame(minWidth: 44, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel(Text("Back"))
                Spacer()
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)

            Spacer(minLength: 20)

            ZStack {
                Circle()
                    .stroke(theme.accent.opacity(0.16), lineWidth: 12)
                Circle()
                    .trim(from: 0, to: ringDrawn ? 1 : 0)
                    .stroke(theme.accent, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.6), value: ringDrawn)
                CheckmarkShape()
                    .stroke(
                        theme.accent,
                        style: StrokeStyle(lineWidth: 12, lineCap: .round, lineJoin: .round)
                    )
                    .opacity(ringDrawn ? 1 : 0)
                    .animation(reduceMotion ? nil : .easeIn(duration: 0.22).delay(0.42), value: ringDrawn)
            }
            .frame(width: 160, height: 160)

            Text("\(minutes) min invested")
                .font(.title2.weight(.semibold))
                .monospacedDigit()
                .padding(.top, 28)

            if let project {
                Text(project.title)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)
            }

            if let focus = session.focus {
                Text("Focus · \(focus)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .padding(.top, 10)
            }

            if interrupted {
                Text("Interrupted · you left the app")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .padding(.top, 10)
            }

            if let milestone = app.justReachedMilestone {
                Text(milestone.line)
                    .font(.footnote)
                    .foregroundStyle(theme.foreground.opacity(0.75))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                    .padding(.top, 16)
                    .accessibilityIdentifier("milestone-line")
            }

            Spacer()

            if let project {
                Text("Total \(Format.naturalDuration(hours: app.totalHours(of: project))) in this project")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            // 练完那一刻分享欲最强：入口放在这里，而不是只留在详情页工具栏。
            // 安静的次要按钮——Done 仍然是唯一的主行动。
            Button {
                posterData = EndedPosterData(
                    projectTitle: project?.title ?? "",
                    hours: Double(minutes) / 60,
                    focusLine: session.focus,
                    milestoneLine: app.justReachedMilestone?.line
                )
            } label: {
                Label("Share this session", systemImage: "square.and.arrow.up")
                    .font(.subheadline.weight(.medium))
            }
            .buttonStyle(.plain)
            .foregroundStyle(theme.accent)
            .padding(.top, 14)
            .padding(.bottom, 18)
            .accessibilityIdentifier("completion-share")

            Button {
                finish()
            } label: {
                Text("Done")
                    .font(.headline)
                    .foregroundStyle(theme.buttonText)
                    .frame(maxWidth: .infinity, minHeight: 50)
            }
            .buttonStyle(.borderedProminent)
            .tint(theme.accent)
            .padding(.horizontal, 36)

            Text("Saved to your record")
                .font(.caption2)
                .foregroundStyle(.secondary.opacity(0.6))
                .padding(.top, 12)
                .padding(.bottom, 28)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.background)
        .onAppear {
            ringDrawn = true
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
        .sheet(item: $posterData, onDismiss: { posterData = nil }) { data in
            SharePosterSheet(
                theme: theme,
                title: data.projectTitle,
                hours: data.hours,
                targetHours: nil,
                focusLine: data.focusLine,
                dateText: Format.posterStamp(Date()),
                milestoneLine: data.milestoneLine
            )
        }
    }

    private func finish() {
        app.dismissCompletedDeepMode()
        onDone()
    }
}

/// Deep Mode 配置 sheet（R2Q6）：时长四档分段 + focus 输入 + Start + 中断说明。
struct DeepModeSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss

    @State private var minutes = 45
    @State private var focus = ""

    private let presets = [25, 45, 60]

    var body: some View {
        VStack(spacing: 0) {
            Capsule()
                .fill(.secondary.opacity(0.4))
                .frame(width: 36, height: 5)
                .padding(.top, 10)

            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Deep Mode")
                        .font(.headline.weight(.semibold))
                    Text("One commitment. No pause.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)

            // 时长四档（25 / 45 / 60 / 自定义）
            HStack(spacing: 10) {
                ForEach(presets, id: \.self) { m in
                    tierButton("\(m)m", minutes: m)
                }
                tierButton("Custom", minutes: -1)
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)

            if minutes == -1 {
                HStack {
                    TextField("Minutes", value: $minutes, format: .number.grouping(.never))
                        .keyboardType(.numberPad)
                        .textFieldStyle(.plain)
                        .multilineTextAlignment(.center)
                        .padding(.vertical, 10)
                }
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(theme.foreground.opacity(0.06))
                )
                .padding(.horizontal, 24)
                .padding(.top, 16)
            }

            // focus（承诺仪式的一部分）
            TextField("What's today's focus? (optional)", text: $focus)
                .font(.subheadline)
                .textFieldStyle(.plain)
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(theme.foreground.opacity(0.06))
                )
                .padding(.horizontal, 24)
                .padding(.top, 16)

            Spacer()

            Button {
                Task {
                    if let project = app.currentProject {
                        await app.startDeepMode(
                            project: project,
                            minutes: max(1, minutes),
                            focus: focus
                        )
                    }
                    dismiss()
                }
            } label: {
                Text("Start Deep Mode")
                    .font(.headline)
                    .foregroundStyle(theme.buttonText)
                    .frame(maxWidth: .infinity, minHeight: 50)
            }
            .buttonStyle(.borderedProminent)
            .tint(theme.accent)
            .padding(.horizontal, 24)
            .disabled(minutes == -1 || minutes <= 0)

            Text("Leaving the app marks this session interrupted")
                .font(.caption2)
                .foregroundStyle(.secondary.opacity(0.7))
                .padding(.vertical, 16)
        }
        .presentationDetents([.medium])
        // 通知权限就在这个语境里问：用户此刻正准备一段承诺时长的专注，
        // 「到点提醒」这句话才讲得通。权限被拒不影响计时。
        .task {
            await app.prepareDeepModeNotifications()
        }
    }

    // 标签收 LocalizedStringKey：Text(String) 不查表，"Custom" 会一直是英文。
    private func tierButton(_ label: LocalizedStringKey, minutes m: Int) -> some View {
        Button {
            minutes = m
        } label: {
            Text(label)
                .font(.subheadline.weight(.medium))
                .frame(maxWidth: .infinity, minHeight: 36)
                .background(
                    Capsule()
                        .fill((minutes == m) ? theme.accent : theme.foreground.opacity(0.06))
                )
                .foregroundStyle((minutes == m) ? theme.buttonText : theme.foreground)
        }
        .buttonStyle(.plain)
    }
}

/// 完成态的对勾。与设计稿 1:1（160×160 画布上，笔画 12、圆头端点）。
///
/// 为什么不用 SF Symbol：`checkmark` 的笔画宽度是固定的，字号放大到与环匹配时
/// 笔画仍只有环的一半粗，看着发飘。用 Path 画，笔画宽度才能和环一样是 12，
/// 整个完成态才像一个符号而不是两个图层。
struct CheckmarkShape: Shape {
    func path(in rect: CGRect) -> Path {
        let sx = rect.width / 160
        let sy = rect.height / 160
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * sx, y: rect.minY + y * sy)
        }
        var path = Path()
        path.move(to: pt(48, 82))
        path.addLine(to: pt(69, 103))
        path.addLine(to: pt(114, 53))
        return path
    }
}
