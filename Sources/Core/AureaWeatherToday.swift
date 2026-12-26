// 天気の実データ接続 (2026-12-26, 朝のまとめ,
// Android WeatherToday parity). Open-Meteo, no key
// and no contract; only for an already-granted
// location. Parse/URL logic here; any failure keeps
// the morning line 準備中（未接続）.
import Foundation

enum AureaWeatherToday {
    static func codeLabel(_ code: Int) -> String {
        switch code {
        case 0: return "快晴"
        case 1: return "晴れ"
        case 2: return "晴れ時々くもり"
        case 3: return "くもり"
        case 45, 48: return "霧"
        case 51, 53, 55: return "霧雨"
        case 56, 57: return "着氷性の霧雨"
        case 61: return "小雨"
        case 63: return "雨"
        case 65: return "大雨"
        case 66, 67: return "着氷性の雨"
        case 71: return "小雪"
        case 73: return "雪"
        case 75: return "大雪"
        case 77: return "霧雪"
        case 80, 81: return "にわか雨"
        case 82: return "激しいにわか雨"
        case 85, 86: return "にわか雪"
        case 95: return "雷雨"
        case 96, 99: return "雷雨（ひょう）"
        default: return "不明"
        }
    }

    static func forecastURL(
        lat: Double, lon: Double) -> String {
        let la = (lat * 100).rounded() / 100
        let lo = (lon * 100).rounded() / 100
        return "https://api.open-meteo.com/v1/forecast"
            + "?latitude=\(la)&longitude=\(lo)"
            + "&current=temperature_2m,weather_code"
            + "&daily=temperature_2m_max,"
            + "temperature_2m_min,"
            + "precipitation_probability_max"
            + "&forecast_days=1&timezone=auto"
    }

    static func parse(_ json: String) -> String? {
        guard let data = json.data(using: .utf8),
              let root = try? JSONSerialization
                .jsonObject(with: data)
                as? [String: Any],
              let cur = root["current"]
                as? [String: Any],
              let code = cur["weather_code"] as? Int
        else { return nil }
        let daily = root["daily"] as? [String: Any]
        func firstNum(_ key: String) -> Double? {
            (daily?[key] as? [Any])?.first as? Double
        }
        var out = codeLabel(code)
        if let temp = cur["temperature_2m"] as? Double {
            out += " \(Int(temp.rounded()))℃"
        }
        if let hi = firstNum("temperature_2m_max"),
           let lo = firstNum("temperature_2m_min") {
            out += "（最高\(Int(hi.rounded()))℃"
                + "／最低\(Int(lo.rounded()))℃）"
        }
        if let rain = (daily?[
            "precipitation_probability_max"]
            as? [Any])?.first as? Int {
            out += " 降水確率\(rain)%"
        }
        return out
    }
}
