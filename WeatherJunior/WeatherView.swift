import SwiftUI

@MainActor
final class WeatherViewModel: ObservableObject {
    @Published var query = "Москва"
    @Published private(set) var weather: Weather?
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?
    private let service = WeatherService()

    func search() async {
        let city = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !city.isEmpty else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            weather = try await service.weather(for: city)
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}

struct WeatherView: View {
    @StateObject private var viewModel = WeatherViewModel()

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                HStack {
                    TextField("Введите город", text: $viewModel.query)
                        .textFieldStyle(.roundedBorder)
                        .submitLabel(.search)
                        .onSubmit { Task { await viewModel.search() } }
                    Button("Найти") {
                        Task { await viewModel.search() }
                    }
                    .buttonStyle(.borderedProminent)
                }

                if viewModel.isLoading {
                    ProgressView("Загружаем погоду…")
                        .frame(maxHeight: .infinity)
                } else if let weather = viewModel.weather {
                    VStack(spacing: 16) {
                        Text(weather.city)
                            .font(.largeTitle.bold())
                        Image(systemName: weather.symbol)
                            .font(.system(size: 80))
                            .symbolRenderingMode(.multicolor)
                        Text("\(weather.temperature, specifier: "%.0f")°")
                            .font(.system(size: 64, weight: .medium))
                        Text(weather.description)
                            .font(.title2)
                        Label(
                            "Ветер \(weather.windSpeed, specifier: "%.1f") км/ч",
                            systemImage: "wind"
                        )
                        .foregroundStyle(.secondary)
                    }
                    .frame(maxHeight: .infinity)
                } else {
                    ContentUnavailableView(
                        "Узнайте погоду",
                        systemImage: "cloud.sun",
                        description: Text("Введите название города")
                    )
                }
            }
            .padding()
            .navigationTitle("Weather Junior")
            .alert("Ошибка", isPresented: errorBinding) {
                Button("Ок", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
            .task { await viewModel.search() }
        }
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )
    }
}

#Preview {
    WeatherView()
}
