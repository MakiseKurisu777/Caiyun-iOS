import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.dismiss) private var dismiss

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "--"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "--"
        return "\(version) (build \(build))"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("单位") {
                    Picker("温度", selection: $settings.temperatureUnit) {
                        ForEach(TemperatureUnit.allCases) { unit in
                            Text(unit.title).tag(unit)
                        }
                    }
                    Picker("风速", selection: $settings.windUnit) {
                        ForEach(WindSpeedUnit.allCases) { unit in
                            Text(unit.title).tag(unit)
                        }
                    }
                    Picker("气压", selection: $settings.pressureUnit) {
                        ForEach(PressureUnit.allCases) { unit in
                            Text(unit.title).tag(unit)
                        }
                    }
                    Picker("能见度", selection: $settings.distanceUnit) {
                        ForEach(DistanceUnit.allCases) { unit in
                            Text(unit.title).tag(unit)
                        }
                    }
                    Picker("降水", selection: $settings.precipitationUnit) {
                        ForEach(PrecipitationUnit.allCases) { unit in
                            Text(unit.title).tag(unit)
                        }
                    }
                }

                Section("外观") {
                    Picker("主题", selection: $settings.appearance) {
                        ForEach(AppAppearance.allCases) { appearance in
                            Text(appearance.title).tag(appearance)
                        }
                    }
                }

                Section("首页与卡片") {
                    NavigationLink {
                        HomeCustomizeView()
                    } label: {
                        LabeledContent {
                            Text("\(settings.visibleSections.count)/\(HomeSection.allCases.count) 张")
                        } label: {
                            Label("自定义首页模块", systemImage: "square.grid.2x2")
                        }
                    }
                    NavigationLink {
                        WeatherCardCustomizeView()
                    } label: {
                        Label("自定义天气卡片", systemImage: "slider.horizontal.3")
                    }
                }

                Section("关于") {
                    LabeledContent("数据来源", value: "彩云天气")
                    LabeledContent("版本", value: appVersion)
                    Text("数据仅请求于本机，不包含账号登录；接口来自客户端同源通道，仅供个人自用。")
                        .font(.footnote)
                        .foregroundStyle(CYTheme.secondaryText)
                }
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}

struct WeatherCardCustomizeView: View {
    @EnvironmentObject private var settings: AppSettings

    private func hourlyBinding(_ field: HourlyCardField) -> Binding<Bool> {
        Binding(
            get: { settings.hourlyFields.contains(field) },
            set: { settings.setHourlyField(field, enabled: $0) }
        )
    }

    private func dailyBinding(_ field: DailyRowField) -> Binding<Bool> {
        Binding(
            get: { settings.dailyFields.contains(field) },
            set: { settings.setDailyField(field, enabled: $0) }
        )
    }

    private func realtimeBinding(_ metric: RealtimeMetric) -> Binding<Bool> {
        Binding(
            get: { settings.visibleRealtimeMetrics.contains(metric) },
            set: { settings.setRealtimeMetric(metric, enabled: $0) }
        )
    }

    var body: some View {
        List {
            Section {
                ForEach(RealtimeMetric.allCases) { metric in
                    Toggle(metric.title, isOn: realtimeBinding(metric))
                }
            } header: {
                Text("首页实况指标")
            } footer: {
                Text("控制在顶部实况卡片中显示的指标；点开“完整实况与今日详情”始终显示全部数据。")
            }

            Section {
                ForEach(HourlyCardField.allCases) { field in
                    Toggle(field.title, isOn: hourlyBinding(field))
                }
            } header: {
                Text("逐小时预报卡片")
            } footer: {
                Text("控制在逐小时卡片下方滚动列表里显示的附加指标，也可直接在卡片右上角的自定义菜单中调整。")
            }

            Section {
                ForEach(DailyRowField.allCases) { field in
                    Toggle(field.title, isOn: dailyBinding(field))
                }
            } header: {
                Text("逐日预报卡片")
            } footer: {
                Text("控制在 7/15 天逐日预报每行下方摘要里显示的指标；点开每日详情始终显示完整数据。")
            }

            Section("逐小时详情") {
                Picker("默认打开指标", selection: $settings.defaultHourlyMetric) {
                    ForEach(HourlyMetric.allCases) { metric in
                        Text(metric.title).tag(metric)
                    }
                }
            }
        }
        .navigationTitle("自定义天气卡片")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct HomeCustomizeView: View {
    @EnvironmentObject private var settings: AppSettings
    @State private var editMode: EditMode = .inactive

    private func binding(for section: HomeSection) -> Binding<Bool> {
        Binding(
            get: { !settings.hiddenSections.contains(section) },
            set: { settings.setVisible($0, for: section) }
        )
    }

    private var isDefault: Bool {
        settings.sectionOrder == AppSettings.defaultOrder && settings.hiddenSections.isEmpty
    }

    var body: some View {
        List {
            Section {
                ForEach(settings.sectionOrder) { section in
                    Toggle(isOn: binding(for: section)) {
                        Label(section.title, systemImage: section.symbol)
                    }
                }
                .onMove { offsets, destination in
                    settings.moveSections(from: offsets, to: destination)
                }
            } header: {
                Text("首页卡片")
            } footer: {
                Text("关闭开关即可隐藏对应卡片；点右上角「编辑」后拖动右侧手柄可调整显示顺序，返回首页立即生效。")
            }

            Section {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        settings.resetSections()
                    }
                } label: {
                    Label("恢复默认顺序", systemImage: "arrow.counterclockwise")
                }
                .disabled(isDefault)
            }
        }
        .environment(\.editMode, $editMode)
        .navigationTitle("自定义首页")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                EditButton()
            }
        }
    }
}