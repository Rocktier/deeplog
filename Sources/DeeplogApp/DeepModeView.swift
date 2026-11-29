import DeeplogCore
import SwiftUI
import DeeplogUI

/// Deep Mode 全屏：承诺时长倒计时环 + focus 行 + End early。
/// 无暂停（R1Q5）；完成时刻 = 环收拢为 ✓ + 一行投入陈述 + 轻触觉（R1Q3，静音庆祝）。
/// 中断 = 离开 App（scenePhase 处理），如实标注不惩罚。
struct DeepModeView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.theme) private var theme

    let session: PracticeSession
    var isPaused: Bool = false

    @State private var completed = false
    @State private var showEndSheet = false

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

            if completed {
                completionView
            } else {
                countdownView
            }

            Spacer()

            if !completed {
                Button {
                    showEndSheet = true
                } label: {
                    Text("End early")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(theme.accent)
                }
                .disabled(isPaused)
                .padding(.bottom, 12)

                Text("Leaving the app marks this session interrupted")
                    .font(.caption2)
                    .foregroundStyle(.secondary.opacity(0.7))
                    .padding(.bottom, 28)
            }

            // Home indicator 区域
            Capsule()
                .fill(theme.foreground.opacity(0.3))
                .frame(width: 134, height: 5)
                .padding(.bottom, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.background)
        .sheet(isPresented: $showEndSheet) {
            EndSheetView()
        }
        .onChange(of: remaining) { _, newValue in
            if newValue <= 0 && !completed && !isPaused {
                completed = true
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            }
        }
    }

    /// 倒计时态：进度环（elapsed/planned）+ 剩余时间 + focus 行。
    private var countdownView: some View {
        VStack(spacing: 0) {
            ZStack {
                Circle()
                    .stroke(theme.accent.opacity(0.16), lineWidth: 12)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(theme.accent, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut, value: progress)
                VStack(spacing: 8) {
                    Text(Format.countdown(remaining))
                        .font(.system(size: 56, weight: .semibold))
                        .monospacedDigit()
                    Text(projectTitle)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                }
                .padding(28)
            }
            .frame(width: 280, height: 280)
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

    /// 完成态：✓ + 投入陈述 + Done（Ive/Rams：静音庆祝，无 confetti）。
    private var completionView: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(theme.accent.opacity(0.3), lineWidth: 10)
                Image(systemName: "checkmark")
                    .font(.system(size: 44, weight: .semibold))
                    .foregroundStyle(theme.accent)
            }
            .frame(width: 140, height: 140)

            Text("\(session.plannedMinutes ?? 45) min invested")
                .font(.title2.weight(.semibold))
            if let focus = session.focus {
                Text(focus)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Button {
                Task {
                    await app.endTimer(note: nil)
                }
            } label: {
                Text("Done")
                    .font(.headline)
                    .foregroundStyle(theme.buttonText)
                    .frame(width: 200, height: 14)
            }
            .buttonStyle(.borderedProminent)
            .tint(theme.accent)
            .padding(.top, 12)
        }
    }

    private var projectTitle: String {
        app.projects.first { $0.id == session.projectId }?.title ?? ""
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
                    .frame(maxWidth: .infinity, minHeight: 14)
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
    }

    private func tierButton(_ label: String, minutes m: Int) -> some View {
        Button {
            minutes = m
        } label: {
            Text(label)
                .font(.subheadline.weight(.medium))
                .frame(maxWidth: .infinity, minHeight: 22)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill((minutes == m) ? theme.accent : theme.foreground.opacity(0.06))
                )
                .foregroundStyle((minutes == m) ? theme.buttonText : theme.foreground)
        }
        .buttonStyle(.plain)
    }
}
