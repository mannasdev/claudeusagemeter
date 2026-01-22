import SwiftUI

struct PopoverView: View {
    @ObservedObject private var usageManager = UsageManager.shared

    var body: some View {
        VStack(spacing: 16) {
            // Header
            HStack {
                Text("Claude Usage")
                    .font(.headline)
                    .fontWeight(.semibold)

                Spacer()

                if usageManager.isLoading {
                    ProgressView()
                        .scaleEffect(0.7)
                } else {
                    Button(action: {
                        Task {
                            await usageManager.refresh()
                        }
                    }) {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 12))
                    }
                    .buttonStyle(.borderless)
                }
            }

            Divider()

            if let error = usageManager.error {
                ErrorView(message: error)
            } else {
                // Session Usage
                UsageSection(
                    title: "Session (5-hour)",
                    usage: usageManager.usage.session,
                    color: .blue
                )

                // Weekly Usage
                UsageSection(
                    title: "Weekly",
                    usage: usageManager.usage.weekly,
                    color: .purple
                )
            }

            Spacer()

            // Footer
            VStack(spacing: 8) {
                if let lastRefresh = usageManager.lastRefresh {
                    Text("Updated \(lastRefresh.formatted(.relative(presentation: .numeric)))")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }

                HStack {
                    Button("Quit") {
                        NSApplication.shared.terminate(nil)
                    }
                    .buttonStyle(.borderless)
                    .foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .frame(width: 300, height: 280)
    }
}

struct UsageSection: View {
    let title: String
    let usage: UsagePeriod?
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)

                Spacer()

                if let usage = usage {
                    Text("Resets in \(usage.timeRemaining)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            if let usage = usage {
                VStack(alignment: .leading, spacing: 4) {
                    ProgressView(value: Double(usage.percentageUsed), total: 100)
                        .tint(progressColor(for: usage.percentageUsed))

                    HStack {
                        Text("\(usage.percentageUsed)% used")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        Spacer()

                        Text("\(usage.percentageRemaining)% remaining")
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(progressColor(for: usage.percentageUsed))
                    }
                }
            } else {
                Text("No data available")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }

    private func progressColor(for percentage: Int) -> Color {
        if percentage >= 90 {
            return .red
        } else if percentage >= 70 {
            return .orange
        } else {
            return color
        }
    }
}

struct ErrorView: View {
    let message: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.largeTitle)
                .foregroundColor(.orange)

            Text(message)
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Button("Retry") {
                Task {
                    await UsageManager.shared.refresh()
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    PopoverView()
        .frame(width: 320, height: 400)
}
