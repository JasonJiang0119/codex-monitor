import AppKit
import Charts
import CodexMonitorCore
import SwiftUI

struct DashboardView: View {
    @ObservedObject var store: MonitorStore

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    Divider()
                    quotaSection
                    Divider()
                    usageSection
                    Divider()
                    creditsSection
                    if store.showsSettings {
                        Divider()
                        settingsSection
                    }
                }
                .padding(20)
            }
            Divider()
            footer
        }
        .frame(width: 420, height: 680)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 5) {
                Text("Codex Monitor")
                    .font(.title2.weight(.bold))
                Text(maskedEmail(store.snapshot.email))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 5) {
                Text(store.snapshot.planType?.capitalized ?? "未知套餐")
                    .font(.headline)
                Text(store.isLoading ? "正在更新..." : store.snapshot.refreshedAt.formatted(date: .omitted, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var quotaSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("每周额度", systemImage: "calendar.badge.clock")
                .font(.title3.weight(.semibold))

            if let rate = store.snapshot.primaryRate {
                ProgressView(value: max(0, 100 - rate.usedPercent), total: 100)
                    .tint(.teal)
                HStack {
                    Text("\(Int(max(0, 100 - rate.usedPercent)))% 剩余")
                        .font(.headline)
                    Spacer()
                    Text(resetText(rate.resetsAt))
                        .foregroundStyle(.secondary)
                }
            } else {
                ContentUnavailableView("暂无限额数据", systemImage: "gauge.with.dots.needle.0percent", description: Text("运行一次 Codex 任务后刷新"))
                    .frame(height: 110)
            }

            if let secondary = store.snapshot.secondaryRate {
                compactWindow(title: "附加窗口", rate: secondary)
            }
        }
    }

    private func compactWindow(title: String, rate: RateWindow) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text("\(Int(max(0, 100 - rate.usedPercent)))% · \(resetText(rate.resetsAt))")
                .foregroundStyle(.secondary)
        }
        .font(.subheadline)
    }

    private var usageSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                metric(title: "今日 · API 等价估算", value: currency(store.pricing.estimate(store.snapshot.today)))
                Spacer()
                metric(title: "30d · API 等价估算", value: currency(store.pricing.estimate(store.snapshot.last30Days)))
            }
            HStack {
                metric(title: "今日 token", value: compact(store.snapshot.today.total))
                Spacer()
                metric(title: "近 30 天 token", value: compact(store.snapshot.last30Days.total))
            }

            Chart(store.snapshot.recentDays) { item in
                BarMark(
                    x: .value("日期", item.date, unit: .day),
                    y: .value("Token", item.usage.total)
                )
                .foregroundStyle(Color.teal.gradient)
                .cornerRadius(2)
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { value in
                    AxisValueLabel(format: .dateTime.weekday(.narrow))
                }
            }
            .chartYAxis(.hidden)
            .frame(height: 118)

            VStack(alignment: .leading, spacing: 5) {
                Text("最常用模型：\(store.snapshot.mostUsedModel ?? "暂无")")
                    .font(.subheadline.weight(.semibold))
                Text("根据本机 Codex 日志估算。费用是本地用量乘以你设置的公开 API 单价，不是订阅账单。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var creditsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("额外额度", systemImage: "creditcard")
                .font(.title3.weight(.semibold))
            ProgressView(value: store.snapshot.hasCredits ? 1 : 0)
                .tint(.teal)
            HStack {
                Text(store.snapshot.hasCredits ? "可用" : "0 剩余")
                Spacer()
                Text(store.snapshot.creditBalance.map { "余额 \($0)" } ?? "未报告余额")
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var settingsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("费用估算设置", systemImage: "slider.horizontal.3")
                .font(.title3.weight(.semibold))
            Text("每百万 token，美元")
                .font(.caption)
                .foregroundStyle(.secondary)
            priceField("输入", value: $store.inputPrice)
            priceField("缓存输入", value: $store.cachedInputPrice)
            priceField("输出", value: $store.outputPrice)
            Text("初始值仅用于演示，请按你使用模型的当前官方 API 价格修改。")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func priceField(_ title: String, value: Binding<Double>) -> some View {
        HStack {
            Text(title)
            Spacer()
            TextField("0", value: value, format: .number.precision(.fractionLength(0...4)))
                .textFieldStyle(.roundedBorder)
                .frame(width: 100)
        }
    }

    private var footer: some View {
        HStack(spacing: 12) {
            Button { store.refresh() } label: {
                Label("刷新", systemImage: "arrow.clockwise")
            }
            .disabled(store.isLoading)
            Button { store.showsSettings.toggle() } label: {
                Label("设置", systemImage: "gearshape")
            }
            Button { store.openLogs() } label: {
                Label("日志", systemImage: "folder")
            }
            Spacer()
            Button("退出") { store.quit() }
                .keyboardShortcut("q")
        }
        .buttonStyle(.borderless)
        .padding(.horizontal, 20)
        .frame(height: 48)
    }

    private func metric(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title3.monospacedDigit().weight(.semibold))
        }
        .frame(maxWidth: 180, alignment: .leading)
    }

    private func maskedEmail(_ email: String?) -> String {
        guard let email, let at = email.firstIndex(of: "@") else { return "本机 Codex 账户" }
        let prefix = email[..<at]
        let visible = prefix.prefix(4)
        return "\(visible)…\(email[at...])"
    }

    private func resetText(_ date: Date?) -> String {
        guard let date else { return "重置时间未知" }
        let remaining = date.timeIntervalSinceNow
        guard remaining > 0 else { return "即将重置" }
        let days = Int(remaining) / 86_400
        let hours = (Int(remaining) % 86_400) / 3_600
        return days > 0 ? "\(days)d \(hours)h 后重置" : "\(hours)h 后重置"
    }

    private func compact(_ value: Int64) -> String {
        let number = Double(value)
        if number >= 1_000_000_000 { return String(format: "%.1fB", number / 1_000_000_000) }
        if number >= 1_000_000 { return String(format: "%.1fM", number / 1_000_000) }
        if number >= 1_000 { return String(format: "%.1fK", number / 1_000) }
        return "\(value)"
    }

    private func currency(_ value: Double) -> String {
        value.formatted(.currency(code: "USD").precision(.fractionLength(2)))
    }
}
