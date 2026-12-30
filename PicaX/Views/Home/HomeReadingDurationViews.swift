import SwiftUI

struct HomeReadingDurationHeader: View {
    let service: ComicContentService

    var body: some View {
        HStack {
            Text("阅读时长")
            Spacer()
            NavigationLink {
                ReadingDurationListPage(service: service)
                    .picaxHidesTabBar()
            } label: {
                Image(systemName: "chevron.right.circle")
                    .imageScale(.medium)
            }
            .accessibilityLabel("查看全部阅读时长")
        }
    }
}

struct HomeReadingDurationCard: View {
    let records: [ReadingDurationRecord]
    let todayKey: String
    let todayDurationText: String
    let totalDurationText: String
    let openDetail: (ReadingDurationRecord) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 16) {
                ReadingDurationSummaryItem(title: "今日", value: todayDurationText)
                Divider()
                ReadingDurationSummaryItem(title: "累计", value: totalDurationText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if records.isEmpty {
                Text("开始阅读后会在这里显示统计。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(records.enumerated()), id: \.element.id) { index, record in
                        Button {
                            openDetail(record)
                        } label: {
                            ReadingDurationCardItem(record: record, todayKey: todayKey)
                        }
                        .buttonStyle(.plain)

                        if index < records.count - 1 {
                            Divider()
                                .padding(.leading, 70)
                        }
                    }
                }
                .background(AppColor.secondaryGroupedBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
        }
        .padding(.vertical, 6)
    }
}

struct HomeReadingDurationEntryLink: View {
    let todayDurationText: String
    let totalDurationText: String
    let service: ComicContentService

    var body: some View {
        NavigationLink {
            ReadingDurationListPage(service: service)
                .picaxHidesTabBar()
        } label: {
            ToolRow(
                title: "阅读时长",
                subtitle: "今日 \(todayDurationText) · 累计 \(totalDurationText)",
                systemImage: "timer"
            )
        }
    }
}

private struct ReadingDurationSummaryItem: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.headline)
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct ReadingDurationCardItem: View {
    let record: ReadingDurationRecord
    let todayKey: String

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            ComicCoverView(url: record.item.coverURL, accentColor: record.item.accentColor, width: 56, height: 76)
                .layoutPriority(1)

            VStack(alignment: .leading, spacing: 5) {
                ZestText(record.item.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)

                if !record.item.subtitle.isEmpty {
                    ZestText(record.item.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                HStack(spacing: 6) {
                    Label(record.durationText(for: todayKey), systemImage: "timer")
                    Text("累计 \(record.totalDurationText)")
                }
                .font(.caption.weight(.medium))
                .foregroundStyle(record.item.accentColor)
                .lineLimit(1)
            }

            Spacer(minLength: 8)
        }
        .padding(10)
        .contentShape(Rectangle())
    }
}

struct ReadingDurationListPage: View {
    @EnvironmentObject private var readingDuration: ReadingDurationService
    let service: ComicContentService
    @State private var range: Range = .week
    @State private var offset = 0
    @State private var selectedPointID: String?

    enum Range: String, CaseIterable, Identifiable {
        case day = "日", week = "周", month = "月", year = "年", all = "全部"
        static var allCases: [Range] { [.day, .week, .month, .year, .all] }
        var id: String { rawValue }
    }

    private var calendar: Calendar { Calendar.current }
    private var periodStart: Date {
        let now = Date()
        let base: Date
        switch range {
        case .day: base = calendar.startOfDay(for: now)
        case .week: base = calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? calendar.startOfDay(for: now)
        case .month: base = calendar.dateInterval(of: .month, for: now)?.start ?? calendar.startOfDay(for: now)
        case .year: base = calendar.dateInterval(of: .year, for: now)?.start ?? calendar.startOfDay(for: now)
        case .all: return Date.distantPast
        }
        let component: Calendar.Component = range == .day ? .day : range == .week ? .weekOfYear : range == .month ? .month : .year
        return calendar.date(byAdding: component, value: offset, to: base) ?? base
    }
    private var periodEnd: Date {
        if range == .all { return Date.distantFuture }
        let component: Calendar.Component = range == .day ? .day : range == .week ? .weekOfYear : range == .month ? .month : .year
        return calendar.date(byAdding: component, value: 1, to: periodStart) ?? periodStart
    }
    private var dailyTotals: [String: TimeInterval] {
        var totals: [String: TimeInterval] = [:]
        for record in readingDuration.records {
            if record.dailySeconds.isEmpty {
                totals[ReadingDurationService.dayKey(for: record.lastReadAt), default: 0] += max(record.totalSeconds, 0)
            } else {
                for (k, v) in record.dailySeconds { totals[k, default: 0] += max(v, 0) }
            }
        }
        return totals
    }
    private func seconds(in start: Date, _ end: Date) -> TimeInterval {
        dailyTotals.reduce(0) { sum, pair in
            guard let date = Self.dayFormatter.date(from: pair.key), date >= start, date < end else { return sum }
            return sum + pair.value
        }
    }
    private var periodSeconds: TimeInterval { range == .all ? readingDuration.records.reduce(0) { $0 + $1.totalSeconds } : seconds(in: periodStart, periodEnd) }
    private var chartPoints: [ReadingDurationTrendPoint] {
        let days: Int
        let start: Date
        switch range {
        case .day: days = 1; start = periodStart
        case .week: days = 7; start = periodStart
        case .month: days = calendar.range(of: .day, in: .month, for: periodStart)?.count ?? 30; start = periodStart
        case .year:
            return (0..<12).compactMap { m in
                guard let s = calendar.date(byAdding: .month, value: m, to: periodStart),
                      let e = calendar.date(byAdding: .month, value: 1, to: s) else { return nil }
                return ReadingDurationTrendPoint(id: "m\(m)", date: s, seconds: seconds(in: s, e))
            }
        case .all:
            let keys = dailyTotals.keys.sorted()
            guard let first = keys.first, let firstDate = Self.dayFormatter.date(from: first) else { return [] }
            let count = max(calendar.dateComponents([.day], from: firstDate, to: Date()).day ?? 0, 0) + 1
            days = min(count, 90); start = calendar.date(byAdding: .day, value: -(days - 1), to: calendar.startOfDay(for: Date())) ?? firstDate
        }
        return (0..<days).compactMap { d in
            guard let date = calendar.date(byAdding: .day, value: d, to: start) else { return nil }
            let key = ReadingDurationService.dayKey(for: date)
            return ReadingDurationTrendPoint(id: key, date: date, seconds: dailyTotals[key] ?? 0)
        }
    }
    private var periodLabel: String {
        if range == .all { return "全部" }
        let f = DateFormatter(); f.locale = Locale(identifier: "zh_CN")
        switch range {
        case .day: f.dateFormat = "yyyy年M月d日"
        case .week: f.dateFormat = "M月d日"; return "\(f.string(from: periodStart)) 起一周"
        case .month: f.dateFormat = "yyyy年M月"
        case .year: f.dateFormat = "yyyy年"
        case .all: break
        }
        return f.string(from: periodStart)
    }
    private var rankedRecords: [(record: ReadingDurationRecord, period: TimeInterval)] {
        readingDuration.records.map { record in
            let value: TimeInterval
            if range == .all { value = record.totalSeconds }
            else if record.dailySeconds.isEmpty {
                value = (record.lastReadAt >= periodStart && record.lastReadAt < periodEnd) ? record.totalSeconds : 0
            } else {
                value = record.dailySeconds.reduce(0) { sum, pair in
                    guard let date = Self.dayFormatter.date(from: pair.key), date >= periodStart, date < periodEnd else { return sum }
                    return sum + pair.value
                }
            }
            return (record, value)
        }.filter { $0.period > 0 }.sorted { $0.period > $1.period }
    }

    var body: some View {
        List {
            Section {
                Picker("范围", selection: $range) {
                    ForEach(Range.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .onChange(of: range) { _ in offset = 0; selectedPointID = nil }
                if range != .all {
                    HStack {
                        Button { offset -= 1; selectedPointID = nil } label: { Image(systemName: "chevron.left") }
                        Spacer()
                        Text(periodLabel).font(.subheadline.weight(.semibold))
                        Spacer()
                        Button { offset += 1; selectedPointID = nil } label: { Image(systemName: "chevron.right") }
                            .disabled(offset >= 0)
                    }
                }
            }
            Section("总览") {
                LabeledContent("本期", value: ReadingDurationService.formattedDuration(periodSeconds))
                LabeledContent("累计", value: readingDuration.totalDurationText)
                LabeledContent("漫画", value: "\(rankedRecords.count) 部")
            }
            Section("趋势") {
                if let selected = chartPoints.first(where: { $0.id == selectedPointID }) {
                    Text("\(Self.dayFormatter.string(from: selected.date)) · \(selected.durationText)")
                        .font(.caption.weight(.semibold)).foregroundStyle(Color.accentColor)
                }
                ReadingDurationTrendChart(points: chartPoints, accentColor: .accentColor, selectedID: selectedPointID, weekdayLabels: range == .week, monthLabels: range == .year) { selectedPointID = $0 }
                    .frame(height: 180).padding(.vertical, 8)
            }
            if rankedRecords.isEmpty {
                ContentUnavailableView("本期暂无阅读时长", systemImage: "timer")
                    .listRowBackground(Color.clear)
            } else {
                Section("单书排行") {
                    ForEach(rankedRecords, id: \.record.id) { entry in
                        NavigationLink {
                            ReadingDurationDetailPage(record: entry.record, service: service).picaxHidesTabBar()
                        } label: {
                            ReadingDurationRow(record: entry.record, todayKey: readingDuration.todayKey, periodSeconds: entry.period, periodLabel: range == .all ? "累计" : "本期")
                        }
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) { readingDuration.remove(entry.record) } label: { Label("删除", systemImage: "trash") }
                        }
                    }
                }
            }
        }
        .picaxInsetGroupedListStyle()
        .background(AppColor.groupedBackground)
        .navigationTitle("阅读时长")
        .toolbar {
            ToolbarItem(placement: .picaxTopBarTrailing) {
                NavigationLink { ReadingDurationSettingsView() } label: { Image(systemName: "gearshape") }
                    .accessibilityLabel("阅读时长设置")
            }
        }
    }

    private static let dayFormatter: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "en_US_POSIX"); return f
    }()
}

struct ReadingDurationDetailPage: View {
    let record: ReadingDurationRecord
    let service: ComicContentService

    var body: some View {
        List {
            Section("漫画") {
                ComicDetailNavigationLink(item: record.item, service: service) {
                    ReadingDurationComicSummaryRow(record: record)
                }
            }

            Section("统计") {
                LabeledContent("累计", value: record.totalDurationText)
                LabeledContent("最近阅读", value: record.lastReadAtText)
            }

            Section("趋势") {
                ReadingDurationTrendChart(points: trendPoints, accentColor: record.item.accentColor)
                    .frame(height: 180)
                    .padding(.vertical, 8)
            }
        }
        .picaxInsetGroupedListStyle()
        .background(AppColor.groupedBackground)
        .picaxSensitiveImageContent(record.item.coverURL != nil)
        .navigationTitle("阅读时长")
        .picaxNavigationBarTitleDisplayModeInline()
    }

    private var trendPoints: [ReadingDurationTrendPoint] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        var points: [ReadingDurationTrendPoint] = (0..<14).reversed().compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let key = ReadingDurationService.dayKey(for: date, calendar: calendar)
            return ReadingDurationTrendPoint(
                id: key,
                date: date,
                seconds: max(record.dailySeconds[key] ?? 0, 0)
            )
        }

        if points.allSatisfy({ $0.seconds <= 0 }), record.totalSeconds > 0 {
            let fallbackKey = ReadingDurationService.dayKey(for: record.lastReadAt, calendar: calendar)
            let fallbackIndex = points.firstIndex { $0.id == fallbackKey } ?? points.indices.last
            if let fallbackIndex {
                points[fallbackIndex] = ReadingDurationTrendPoint(
                    id: points[fallbackIndex].id,
                    date: points[fallbackIndex].date,
                    seconds: record.totalSeconds
                )
            }
        }

        return points
    }
}

private struct ReadingDurationComicSummaryRow: View {
    let record: ReadingDurationRecord

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ComicCoverView(url: record.item.coverURL, accentColor: record.item.accentColor, width: 58, height: 78)

            VStack(alignment: .leading, spacing: 5) {
                ZestText(record.item.title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(2)

                if !record.item.subtitle.isEmpty {
                    ZestText(record.item.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Text(record.item.platformTitle)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(record.item.accentColor)
            }
        }
        .padding(.vertical, 4)
    }
}

private struct ReadingDurationTrendPoint: Identifiable {
    let id: String
    let date: Date
    let seconds: TimeInterval

    var durationText: String {
        ReadingDurationService.formattedDuration(seconds)
    }
}

private struct ReadingDurationTrendChart: View {
    let points: [ReadingDurationTrendPoint]
    let accentColor: Color
    var selectedID: String? = nil
    var weekdayLabels: Bool = false
    var monthLabels: Bool = false
    var onSelect: ((String) -> Void)? = nil

    private var maxSeconds: TimeInterval {
        max(points.map(\.seconds).max() ?? 0, 1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .bottom, spacing: 6) {
                ForEach(points) { point in
                    VStack(spacing: 5) {
                        GeometryReader { proxy in
                            VStack {
                                Spacer(minLength: 0)
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .fill(point.seconds > 0 ? accentColor : Color.secondary.opacity(0.18))
                                    .frame(height: barHeight(for: point, availableHeight: proxy.size.height))
                            }
                        }
                        .frame(height: 118)

                        Text(points.count > 14 && (points.firstIndex(where: { $0.id == point.id }) ?? 0) % 7 != 0 ? "" : label(for: point.date))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { onSelect?(point.id) }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(label(for: point.date)) \(point.durationText)")
                }
            }

            Text(points.count == 14 ? "近 14 天" : "")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func barHeight(for point: ReadingDurationTrendPoint, availableHeight: CGFloat) -> CGFloat {
        guard point.seconds > 0 else { return 3 }
        return max(6, availableHeight * CGFloat(point.seconds / maxSeconds))
    }

    private func label(for date: Date) -> String {
        if monthLabels {
            return "\(Calendar.current.component(.month, from: date))月"
        }
        if weekdayLabels {
            let names = ["周日","周一","周二","周三","周四","周五","周六"]
            return names[Calendar.current.component(.weekday, from: date) - 1]
        }
        return Self.labelFormatter.string(from: date)
    }

    private static let labelFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "d"
        return formatter
    }()
}

private struct ReadingDurationRow: View {
    let record: ReadingDurationRecord
    let todayKey: String
    var periodSeconds: TimeInterval? = nil
    var periodLabel: String = "今日"

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ComicCoverView(url: record.item.coverURL, accentColor: record.item.accentColor, width: 58, height: 78)

            VStack(alignment: .leading, spacing: 5) {
                ZestText(record.item.title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(2)

                if !record.item.subtitle.isEmpty {
                    ZestText(record.item.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Text("\(periodLabel) \(periodSeconds.map { ReadingDurationService.formattedDuration($0) } ?? record.durationText(for: todayKey)) · 累计 \(record.totalDurationText)")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(record.item.accentColor)
                    .lineLimit(1)

                Text("最近阅读 \(record.lastReadAtText)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
