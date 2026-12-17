import Foundation

/// 彩云 H5 匿名数据客户端：先取 ticket Cookie，再经同源 /api/ 网关转发官方 v2.5 综合天气接口。
/// 链路来源参考 MIT 许可的 weaming/caiyun-go（见 THIRD_PARTY_NOTICES.md）。
actor CaiyunClient {
    static let shared = CaiyunClient()

    struct Payload {
        let envelope: CYEnvelope
        let raw: Data
    }

    private let session: URLSession
    private let userAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36"
    private var ticket: String?
    private var ticketTime: Date?
    private let ticketLifetime: TimeInterval = 25 * 60

    init() {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 25
        config.httpShouldSetCookies = false
        config.httpCookieAcceptPolicy = .never
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        session = URLSession(configuration: config)
    }

    /// 获取指定坐标的完整天气数据（实况 + 分钟降水 + 120 小时 + 16 天 + 预警）。
    func fetchWeather(latitude: Double, longitude: Double) async throws -> Payload {
        let lng = Self.coordinateString(longitude)
        let lat = Self.coordinateString(latitude)
        let upstream = "https://api.caiyunapp.com/v2.5/<t2.5>/\(lng),\(lat)/weather?dailysteps=16&hourlysteps=120&alert=true&unit=metric&lang=zh_CN"

        var attempt = 0
        while true {
            let tk = try await ensureTicket(forceRefresh: attempt > 0)
            let (data, status) = try await postGateway(upstream: upstream, ticket: tk)
            if status == 401 && attempt == 0 {
                attempt += 1
                continue
            }
            guard (200..<300).contains(status) else {
                let text = String(data: data, encoding: .utf8) ?? ""
                throw CaiyunError.server("HTTP \(status) \(text.prefix(120))")
            }
            do {
                let envelope = try JSONDecoder().decode(CYEnvelope.self, from: data)
                if let err = envelope.error, !err.isEmpty {
                    throw CaiyunError.server(err)
                }
                guard envelope.result != nil else {
                    throw CaiyunError.server(envelope.error ?? "响应缺少 result")
                }
                return Payload(envelope: envelope, raw: data)
            } catch let error as CaiyunError {
                throw error
            } catch {
                throw CaiyunError.decoding(error.localizedDescription)
            }
        }
    }

    private func ensureTicket(forceRefresh: Bool) async throws -> String {
        if !forceRefresh,
           let cached = ticket,
           let time = ticketTime,
           Date().timeIntervalSince(time) < ticketLifetime {
            return cached
        }

        guard let url = URL(string: "https://h5.caiyunapp.com/h5") else {
            throw CaiyunError.invalidResponse
        }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")

        let result: (Data, URLResponse)
        do {
            result = try await session.data(for: request)
        } catch {
            throw CaiyunError.network(error.localizedDescription)
        }

        guard let http = result.1 as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw CaiyunError.network("取票失败")
        }

        var found: String?
        if let finalURL = http.url,
           let fields = http.allHeaderFields as? [String: String] {
            let cookies = HTTPCookie.cookies(withResponseHeaderFields: fields, for: finalURL)
            if let cookie = cookies.first(where: { $0.name == "ticket" }) {
                found = cookie.value
            }
        }
        if found == nil {
            let headerText = String(describing: http.allHeaderFields)
            if let range = headerText.range(of: "ticket=") {
                let tail = headerText[range.upperBound...]
                let value = tail.prefix { ch in
                    ch != ";" && ch != " " && ch != "\n" && ch != "," && ch != "\"" && ch != "\\"
                }
                if !value.isEmpty { found = String(value) }
            }
        }
        guard let resolved = found, !resolved.isEmpty else {
            throw CaiyunError.network("未取到 ticket")
        }
        ticket = resolved
        ticketTime = Date()
        return resolved
    }

    private func postGateway(upstream: String, ticket: String) async throws -> (Data, Int) {
        guard let url = URL(string: "https://h5.caiyunapp.com/api/") else {
            throw CaiyunError.invalidResponse
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json;charset=utf-8", forHTTPHeaderField: "Content-Type")
        request.setValue("https://h5.caiyunapp.com/h5", forHTTPHeaderField: "Referer")
        request.setValue("ticket=\(ticket)", forHTTPHeaderField: "Cookie")
        let payload: [String: String] = ["url": upstream, "method": "GET"]
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw CaiyunError.invalidResponse
            }
            return (data, http.statusCode)
        } catch let error as CaiyunError {
            throw error
        } catch {
            throw CaiyunError.network(error.localizedDescription)
        }
    }

    private static func coordinateString(_ value: Double) -> String {
        String(format: "%.4f", value)
    }
}

enum CaiyunError: LocalizedError {
    case network(String)
    case invalidResponse
    case server(String)
    case decoding(String)

    var errorDescription: String? {
        switch self {
        case .network(let message): return "网络请求失败：\(message)"
        case .invalidResponse: return "服务响应异常"
        case .server(let message): return "彩云数据返回错误：\(message)"
        case .decoding(let message): return "数据解析失败：\(message)"
        }
    }
}