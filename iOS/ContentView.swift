import SwiftUI
import AudioToolbox

struct ScanEntry: Identifiable {
    let id = UUID()
    let code: String
    let time = Date()
    var sent: Bool
}

struct ContentView: View {
    @AppStorage("host") private var host = ""
    @AppStorage("port") private var port = 8765
    @AppStorage("token") private var token = ""

    @State private var history: [ScanEntry] = []
    @State private var status = "Bereit"
    @State private var lastCode = ""
    @State private var lastTime = Date.distantPast
    @State private var showSettings = false

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                ZStack {
                    ScannerView(onCode: handle)
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.green, lineWidth: 3)
                        .frame(width: 300, height: 120)
                }
                .frame(height: 320)

                Text(status)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 6)

                List(history) { entry in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(entry.code).font(.system(.body, design: .monospaced))
                            Text(entry.time, style: .time).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: entry.sent ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(entry.sent ? .green : .orange)
                    }
                }
                .listStyle(.plain)
            }
            .navigationTitle("Code 128 Scanner")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showSettings = true } label: { Image(systemName: "gearshape") }
                }
            }
            .sheet(isPresented: $showSettings) { settings }
            .onAppear { if host.isEmpty { showSettings = true } }
        }
        .navigationViewStyle(.stack)
    }

    private var settings: some View {
        NavigationView {
            Form {
                Section("Windows-PC") {
                    TextField("IP-Adresse (z. B. 192.168.1.20)", text: $host)
                        .keyboardType(.numbersAndPunctuation)
                        .disableAutocorrection(true)
                        .textInputAutocapitalization(.never)
                    TextField("Port", value: $port, format: .number.grouping(.never))
                        .keyboardType(.numberPad)
                    TextField("Token (optional)", text: $token)
                        .disableAutocorrection(true)
                        .textInputAutocapitalization(.never)
                }
                Section {
                    Button("Verlauf löschen", role: .destructive) { history.removeAll() }
                }
            }
            .navigationTitle("Einstellungen")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Fertig") { showSettings = false }
                }
            }
        }
        .navigationViewStyle(.stack)
    }

    private func handle(_ code: String) {
        // Doppelte Erkennung desselben Codes innerhalb von 2 s ignorieren
        if code == lastCode, Date().timeIntervalSince(lastTime) < 2 { return }
        lastCode = code
        lastTime = Date()

        AudioServicesPlaySystemSound(1057)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()

        let entry = ScanEntry(code: code, sent: false)
        history.insert(entry, at: 0)
        status = "Sende …"

        Task {
            let result = await sendScan(code, host: host, port: port, token: token)
            await MainActor.run {
                switch result {
                case .success:
                    status = "Gesendet: \(code)"
                    if let i = history.firstIndex(where: { $0.id == entry.id }) { history[i].sent = true }
                case .failure(let error):
                    status = "Fehler: \(error.localizedDescription)"
                }
            }
        }
    }
}
