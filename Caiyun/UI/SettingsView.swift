import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.dismiss) private var dismiss

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "--"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "--"
        return "\(version) (build \(build))"
    }

    private var unitSummary: String {
        "\(settings.temperatureUnit.shortTitle) · \(settings.windUnit.shortTitle) · \(settings.pressureUnit == .hpa ? "hPa" : settings.pressureUnit == .mmhg ? "mmHg" : "inHg")"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("外观与单位") {
                    Picker("主题", selection: $settings.appearance) {
                        ForEach(AppAppearance.allCases) { appearance in
                            Text(appearance.title).tag(appearance)
                        }
                    }
                    NavigationLink {
                        UnitsSettingsView()
                    } label: {
                        LabeledContent("显示单位", value: unitSummary)
                    }
                }

                Section("首页与卡片") {
                    NavigationLink {
                        HomeCustomizeView()
                    } label: {
                        LabeledContent {
                            Text("\(settings.visibleSections.count)/\(HomeSection.allCases.count) 张")
                        } label: {
                            Label("首页模块与排序", systemImage: "square.grid.2x2")
                        }
                    }
                    NavigationLink {
                        WeatherCardCustomizeView()
                    } label: {
                        Label("卡片内容与样式", systemImage: "slider.horizontal.3")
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

struct UnitsSettingsView: View {
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        Form {
            Section("温度") {
                Picker("温度单位", selection: $settings.temperatureUnit) {
                    ForEach(TemperatureUnit.allCases) { unit in
                        Text(unit.title).tag(unit)
                    }
                }
            }
            Section("风与气压") {
                Picker("风速单位", selection: $settings.windUnit) {
                    ForEach(WindSpeedUnit.allCases) { unit in
                        Text(unit.title).tag(unit)
                    }
                }
                Picker("气压单位", selection: $settings.pressureUnit) {
                    ForEach(PressureUnit.allCases) { unit in
                        Text(unit.title).tag(unit)
                    }
                }
            }
            Section("能见度与降水") {
                Picker("能见度单位", selection: $settings.distanceUnit) {
                    ForEach(DistanceUnit.allCases) { unit in
                        Text(unit.title).tag(unit)
                    }
                }
                Picker("降水单位", selection: $settings.precipitationUnit) {
                    ForEach(PrecipitationUnit.allCases) { unit in
                        Text(unit.title).tag(unit)
                    }
                }
            }
        }
        .navigationTitle("显示单位")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct WeatherCardCustomizeView: View {
    @EnvironmentObject private var settings: AppSettings

    private var isDefault: Bool {
        settings.hourlyFields == [.precipitationProbability]
            && settings.dailyFields == AppSettings.defaultDailyFields
            && settings.visibleRealtimeMetrics == AppSettings.defaultRealtimeMetrics
            && settings.defaultHourlyMetric == .temperature
            && settings.hourlyChartEnabled
            && settings.sunCardStyle == .compact
    }

    var body: some View {
        List {
            Section {
                NavigationLink {
                    RealtimeMetricsSettingsView()
                } label: {
                    LabeledContent {
                        Text("\(settings.visibleRealtimeMetrics.count) 项")
                    } label: {
                        Label("实况卡片指标", systemImage: "thermometer.sun")
                    }
                }
                NavigationLink {
                    HourlyCardSettingsView()
                } label: {
                    LabeledContent {
                        Text(settings.hourlyChartEnabled ? "曲线 · \(settings.hourlyFields.count) 项" : "\(settings.hourlyFields.count) 项")
                    } label: {
                        Label("逐小时卡片", systemImage: "clock")
                    }
                }
                NavigationLink {
                    DailyCardSettingsView()
                } label: {
                    LabeledContent {
                        Text("\(settings.dailyFields.count) 项")
                    } label: {
                        Label("逐日预报卡片", systemImage: "calendar")
                    }
                }
                NavigationLink {
                    HourlyDetailSettingsView()
                } label: {
                    LabeledContent {
                        Text(settings.defaultHourlyMetric.title)
                    } label: {
                        Label("逐小时详情默认指标", systemImage: "chart.xyaxis.line")
                    }
                }
            } header: {
                Text("卡片内容")
            } footer: {
                Text("每张卡片显示什么、是否显示曲线图，都在对应条目里单独设置。")
            }

            Section {
                Picker("卡片样式", selection: $settings.sunCardStyle) {
                    ForEach(CardDetailStyle.allCases) { style in
                        Text(style.title).tag(style)
                    }
                }
                .pickerStyle(.segmented)
            } header: {
                Text("日出日落卡片")
            } footer: {
                Text("简洁只显示今日日出、日照时长、日落与进度；详细额外显示未来三天小卡。")
            }

            Section {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        settings.resetWeatherCardPreferences()
                    }
                } label: {
                    Label("恢复默认卡片偏好", systemImage: "arrow.counterclockwise")
                }
                .disabled(isDefault)
            } footer: {
                Text("恢复各卡片的默认显示项与样式，不影响首页模块排序和单位设置。")
            }
        }
        .navigationTitle("卡片内容与样式")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct RealtimeMetricsSettingsView: View {
    @EnvironmentObject private var settings: AppSettings

    private func binding(_ metric: RealtimeMetric) -> Binding<Bool> {
        Binding(
            get: { settings.visibleRealtimeMetrics.contains(metric) },
            set: { settings.setRealtimeMetric(metric, enabled: $0) }
        )
    }

    var body: some View {
        List {
            Section {
                ForEach(RealtimeMetric.allCases) { metric in
                    Toggle(metric.title, isOn: binding(metric))
                }
            } footer: {
                Text("只控制顶部实况卡片里的指标格；默认已剔除与主信息重复的体感温度和次要的云量，点开详情始终显示全部数据。")
            }
        }
        .navigationTitle("实况卡片指标")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct HourlyCardSettingsView: View {
    @EnvironmentObject private var settings: AppSettings

    private func binding(_ field: HourlyCardField) -> Binding<Bool> {
        Binding(
            get: { settings.hourlyFields.contains(field) },
            set: { settings.setHourlyField(field, enabled: $0) }
        )
    }

    var body: some View {
        List {
            Section {
                Toggle("显示温度曲线", isOn: $settings.hourlyChartEnabled)
            } footer: {
                Text("曲线图与下方小时列共用同一套原生横向滑动；关闭后卡片只保留紧凑小时列。")
            }

            Section {
                ForEach(HourlyCardField.allCases) { field in
                    Toggle(field.title, isOn: binding(field))
                }
            } header: {
                Text("小时列附加指标")
            } footer: {
                Text("也可直接在首页逐小时卡片右上角的菜单里快速调整。")
            }
        }
        .navigationTitle("逐小时卡片")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct DailyCardSettingsView: View {
    @EnvironmentObject private var settings: AppSettings

    private func binding(_ field: DailyRowField) -> Binding<Bool> {
        Binding(
            get: { settings.dailyFields.contains(field) },
            set: { settings.setDailyField(field, enabled: $0) }
        )
    }

    var body: some View {
        List {
            Section {
                ForEach(DailyRowField.allCases) { field in
                    Toggle(field.title, isOn: binding(field))
                }
            } footer: {
                Text("默认不显示附加摘要，保持逐日行紧凑；开启后会在对应日期下方追加湿度、风、空气质量或日出日落信息。")
            }
        }
        .navigationTitle("逐日预报卡片")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct HourlyDetailSettingsView: View {
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        Form {
            Section {
                Picker("默认打开指标", selection: $settings.defaultHourlyMetric) {
                    ForEach(HourlyMetric.allCases) { metric in
                        Text(metric.title).tag(metric)
                    }
                }
            } footer: {
                Text("从首页“趋势”进入逐小时详情时默认选中的指标；进入后仍可随时切换。")
            }
        }
        .navigationTitle("逐小时详情")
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
                    Label("恢复默认首页布局", systemImage: "arrow.counterclockwise")
                }
                .disabled(isDefault)
            }
        }
        .environment(\.editMode, $editMode)
        .navigationTitle("首页模块与排序")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                EditButton()
            }
        }
    }
}