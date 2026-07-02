import XCTest
@testable import WeatherJunior

final class WeatherTests: XCTestCase {
    func testClearWeatherPresentation() {
        let weather = Weather(city: "Москва", temperature: 20, windSpeed: 3, weatherCode: 0)
        XCTAssertEqual(weather.description, "Ясно")
        XCTAssertEqual(weather.symbol, "sun.max.fill")
    }
}
