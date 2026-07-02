import Foundation

struct Weather: Equatable {
    let city: String
    let temperature: Double
    let windSpeed: Double
    let weatherCode: Int

    var description: String {
        switch weatherCode {
        case 0: "Ясно"
        case 1...3: "Облачно"
        case 45, 48: "Туман"
        case 51...67, 80...82: "Дождь"
        case 71...77, 85, 86: "Снег"
        default: "Переменная погода"
        }
    }

    var symbol: String {
        switch weatherCode {
        case 0: "sun.max.fill"
        case 1...3: "cloud.sun.fill"
        case 71...77, 85, 86: "snowflake"
        case 51...67, 80...82: "cloud.rain.fill"
        default: "cloud.fill"
        }
    }
}

enum WeatherError: LocalizedError {
    case cityNotFound
    case badResponse

    var errorDescription: String? {
        switch self {
        case .cityNotFound: "Город не найден"
        case .badResponse: "Не удалось получить погоду"
        }
    }
}

struct WeatherService {
    private struct GeocodingResponse: Decodable {
        let results: [Place]?
    }

    private struct Place: Decodable {
        let name: String
        let latitude: Double
        let longitude: Double
    }

    private struct ForecastResponse: Decodable {
        let current: Current
    }

    private struct Current: Decodable {
        let temperature_2m: Double
        let wind_speed_10m: Double
        let weather_code: Int
    }

    func weather(for city: String) async throws -> Weather {
        guard var components = URLComponents(
            string: "https://geocoding-api.open-meteo.com/v1/search"
        ) else { throw WeatherError.badResponse }
        components.queryItems = [
            URLQueryItem(name: "name", value: city),
            URLQueryItem(name: "count", value: "1"),
            URLQueryItem(name: "language", value: "ru")
        ]
        guard let geoURL = components.url else { throw WeatherError.badResponse }
        let (geoData, _) = try await URLSession.shared.data(from: geoURL)
        let geo = try JSONDecoder().decode(GeocodingResponse.self, from: geoData)
        guard let place = geo.results?.first else { throw WeatherError.cityNotFound }

        guard var forecast = URLComponents(string: "https://api.open-meteo.com/v1/forecast")
        else { throw WeatherError.badResponse }
        forecast.queryItems = [
            URLQueryItem(name: "latitude", value: "\(place.latitude)"),
            URLQueryItem(name: "longitude", value: "\(place.longitude)"),
            URLQueryItem(
                name: "current",
                value: "temperature_2m,wind_speed_10m,weather_code"
            )
        ]
        guard let weatherURL = forecast.url else { throw WeatherError.badResponse }
        let (weatherData, _) = try await URLSession.shared.data(from: weatherURL)
        let response = try JSONDecoder().decode(ForecastResponse.self, from: weatherData)
        return Weather(
            city: place.name,
            temperature: response.current.temperature_2m,
            windSpeed: response.current.wind_speed_10m,
            weatherCode: response.current.weather_code
        )
    }
}
