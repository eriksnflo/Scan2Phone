import Foundation

/// Schickt einen gescannten Code per HTTP-POST an den Windows-Empfänger.
func sendScan(_ code: String, host: String, port: Int, token: String) async -> Result<Void, Error> {
    guard let url = URL(string: "http://\(host):\(port)/scan") else {
        return .failure(URLError(.badURL))
    }
    var req = URLRequest(url: url, timeoutInterval: 5)
    req.httpMethod = "POST"
    req.setValue("text/plain; charset=utf-8", forHTTPHeaderField: "Content-Type")
    req.setValue(token, forHTTPHeaderField: "X-Token")
    req.httpBody = code.data(using: .utf8)
    do {
        let (_, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, http.statusCode == 200 else {
            return .failure(URLError(.badServerResponse))
        }
        return .success(())
    } catch {
        return .failure(error)
    }
}
