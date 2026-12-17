import SwiftUI

struct CitySearchView: View {
    @EnvironmentObject private var store: WeatherStore
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var suggestions: [CitySuggestion] = []
    @State private var searching = false
    @State private var searchTask: Task<Void, Never>?

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            List {
                if suggestions.isEmpty && !trimmedQuery.isEmpty && !searching {
                    Text("未找到匹配的城市")
                        .foregroundStyle(CYTheme.secondaryText)
                }
                ForEach(suggestions) { suggestion in
                    Button {
                        addAndClose(suggestion)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(suggestion.name)
                                .foregroundStyle(.primary)
                            if let subtitle = suggestion.subtitle, !subtitle.isEmpty {
                                Text(subtitle)
                                    .font(.caption)
                                    .foregroundStyle(CYTheme.secondaryText)
                                    .lineLimit(1)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .navigationTitle("添加城市")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("取消") { dismiss() }
                }
            }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "搜索城市名称")
            .onChange(of: query) { _, newValue in
                scheduleSearch(newValue)
            }
            .overlay {
                if searching {
                    ProgressView()
                        .padding(14)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
            .onDisappear {
                searchTask?.cancel()
            }
            .task {
                #if DEBUG
                if let preset = DebugLaunch.searchQuery, query.isEmpty {
                    query = preset
                    scheduleSearch(preset)
                }
                #endif
            }
        }
    }

    private func addAndClose(_ suggestion: CitySuggestion) {
        store.addCity(name: suggestion.name, latitude: suggestion.latitude, longitude: suggestion.longitude)
        dismiss()
    }

    private func scheduleSearch(_ text: String) {
        searchTask?.cancel()
        let keyword = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if keyword.isEmpty {
            suggestions = []
            searching = false
            return
        }
        searching = false
        suggestions = []
        searchTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 300_000_000)
            if Task.isCancelled { return }
            searching = true
            let results = await CityResolver.search(keyword)
            if Task.isCancelled { return }
            suggestions = results
            searching = false
        }
    }
}