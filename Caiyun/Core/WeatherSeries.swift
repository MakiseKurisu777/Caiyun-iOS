import Foundation

struct HourlyPoint: Identifiable, Equatable {
    let id: Int
    let datetime: String
    let temperature: Double?
    let skycon: String?
    let precipitation: Double?
    let precipitationProbability: Double?
    let windSpeed: Double?
    let windDirection: Double?
    let humidity: Double?
    let cloudrate: Double?
    let pressure: Double?
    let visibility: Double?
    let aqiChn: Double?
    let aqiUsa: Double?
    let pm25: Double?

    var timeLabel: String { id == 0 ? "现在" : CYFormat.hourLabel(datetime) }
    var shortHour: String { CYFormat.hourShort(datetime) }
    var detailTime: String { CYFormat.hourDateTime(datetime) }
    var shortDate: String { CYFormat.shortDate(datetime) }

    /// 接口时间形如 "2026-12-18T00:00"，取其中的小时。
    var hour: Int? {
        guard let separator = datetime.firstIndex(of: "T") else { return nil }
        let tail = datetime[datetime.index(after: separator)...]
        guard tail.count >= 2 else { return nil }
        return Int(tail.prefix(2))
    }
}

extension CYHourly {
    /// 将接口返回的多个平行数组合并为按时间对齐的小时序列（最多 120 小时）。
    var hourlyPoints: [HourlyPoint] {
        let datetimes = (temperature ?? []).map(\.datetime)
        let fallback = (skycon ?? []).map(\.datetime)
        let source = datetimes.isEmpty ? fallback : datetimes
        guard !source.isEmpty else { return [] }

        var tempMap: [String: Double] = [:]
        for item in temperature ?? [] { tempMap[item.datetime] = item.value }
        var skyMap: [String: String] = [:]
        for item in skycon ?? [] { skyMap[item.datetime] = item.value }
        var precipMap: [String: Double] = [:]
        var probMap: [String: Double] = [:]
        for item in precipitation ?? [] {
            precipMap[item.datetime] = item.value
            if let probability = item.probability { probMap[item.datetime] = probability }
        }
        var windSpeedMap: [String: Double] = [:]
        var windDirMap: [String: Double] = [:]
        for item in wind ?? [] {
            if let speed = item.speed { windSpeedMap[item.datetime] = speed }
            if let direction = item.direction { windDirMap[item.datetime] = direction }
        }
        var humidityMap: [String: Double] = [:]
        for item in humidity ?? [] { humidityMap[item.datetime] = item.value }
        var cloudrateMap: [String: Double] = [:]
        for item in cloudrate ?? [] { cloudrateMap[item.datetime] = item.value }
        var pressureMap: [String: Double] = [:]
        for item in pressure ?? [] { pressureMap[item.datetime] = item.value }
        var visibilityMap: [String: Double] = [:]
        for item in visibility ?? [] { visibilityMap[item.datetime] = item.value }
        var aqiChnMap: [String: Double] = [:]
        var aqiUsaMap: [String: Double] = [:]
        for item in airQuality?.aqi ?? [] {
            if let chn = item.value.chn { aqiChnMap[item.datetime] = chn }
            if let usa = item.value.usa { aqiUsaMap[item.datetime] = usa }
        }
        var pm25Map: [String: Double] = [:]
        for item in airQuality?.pm25 ?? [] { pm25Map[item.datetime] = item.value }

        return source.prefix(120).enumerated().map { index, datetime in
            HourlyPoint(
                id: index,
                datetime: datetime,
                temperature: tempMap[datetime],
                skycon: skyMap[datetime],
                precipitation: precipMap[datetime],
                precipitationProbability: probMap[datetime],
                windSpeed: windSpeedMap[datetime],
                windDirection: windDirMap[datetime],
                humidity: humidityMap[datetime],
                cloudrate: cloudrateMap[datetime],
                pressure: pressureMap[datetime],
                visibility: visibilityMap[datetime],
                aqiChn: aqiChnMap[datetime],
                aqiUsa: aqiUsaMap[datetime],
                pm25: pm25Map[datetime]
            )
        }
    }
}

struct DailyPoint: Identifiable, Equatable {
    let id: String
    let date: String
    let label: String
    let shortDate: String
    let skycon: String?
    let min: Double
    let max: Double
    let precipitation: Double?
    let precipitationMin: Double?
    let precipitationMax: Double?
    let humidity: Double?
    let windSpeed: Double?
    let windDirection: Double?
    let windMaxSpeed: Double?
    let windMaxDirection: Double?
    let aqi: Double?
    let aqiMax: Double?
    let aqiMin: Double?
    let pm25: Double?
    let pressure: Double?
    let visibility: Double?
    let cloudrate: Double?
    let sunrise: String?
    let sunset: String?

    var accessibilityDescription: String {
        "\(label) \(SkyconStyle.name(skycon)) 最低 \(Int(min.rounded())) 度 最高 \(Int(max.rounded())) 度"
    }
}

extension CYDaily {
    /// 合并逐日温度、天气、降水、风、AQI、日出日落，最多 15 天。
    func dailyPoints(limit: Int = 15) -> [DailyPoint] {
        guard let temperatures = temperature, !temperatures.isEmpty else { return [] }
        return temperatures.prefix(limit).compactMap { item -> DailyPoint? in
            let date = item.date
            let dayKey = String(date.prefix(10))
            let low = item.min ?? item.avg
            let high = item.max ?? item.avg
            guard let low, let high else { return nil }
            let skycon = skycon?.first(where: { String($0.date.prefix(10)) == dayKey })?.value
            let precipRange = precipitation?.first(where: { String($0.date.prefix(10)) == dayKey })
            let humidity = humidity?.first(where: { String($0.date.prefix(10)) == dayKey })?.avg
            let windItem = wind?.first(where: { String($0.date.prefix(10)) == dayKey })
            let aqiItem = airQuality?.aqi?.first(where: { String($0.date.prefix(10)) == dayKey })
            let pm25 = airQuality?.pm25?.first(where: { String($0.date.prefix(10)) == dayKey })?.avg
            let pressure = pressure?.first(where: { String($0.date.prefix(10)) == dayKey })?.avg
            let visibility = visibility?.first(where: { String($0.date.prefix(10)) == dayKey })?.avg
            let cloudrate = cloudrate?.first(where: { String($0.date.prefix(10)) == dayKey })?.avg
            let astro = astro?.first(where: { String($0.date.prefix(10)) == dayKey })
            return DailyPoint(
                id: dayKey,
                date: date,
                label: CYFormat.dayLabel(date),
                shortDate: CYFormat.shortDate(date),
                skycon: skycon,
                min: low,
                max: high,
                precipitation: precipRange?.avg,
                precipitationMin: precipRange?.min,
                precipitationMax: precipRange?.max,
                humidity: humidity,
                windSpeed: windItem?.avg?.speed,
                windDirection: windItem?.avg?.direction,
                windMaxSpeed: windItem?.max?.speed,
                windMaxDirection: windItem?.max?.direction,
                aqi: aqiItem?.avg?.chn,
                aqiMax: aqiItem?.max?.chn,
                aqiMin: aqiItem?.min?.chn,
                pm25: pm25,
                pressure: pressure,
                visibility: visibility,
                cloudrate: cloudrate,
                sunrise: astro?.sunrise?.time,
                sunset: astro?.sunset?.time
            )
        }
    }
}