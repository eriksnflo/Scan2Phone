import SwiftUI
import AVFoundation

final class ScannerController: NSObject, ObservableObject, AVCaptureMetadataOutputObjectsDelegate {
    @Published var scannedCode = "Noch kein Barcode"
    @Published var status = "Kamera wird vorbereitet …"
    @Published var serverAddress = "192.168.178.56"
    @Published var port = "8765"
    @Published var sendStatus = ""

    let session = AVCaptureSession()
    private var configured = false

    func start() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            configureAndRun()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    if granted { self.configureAndRun() }
                    else { self.status = "Kamerazugriff wurde verweigert." }
                }
            }
        default:
            status = "Bitte Kamerazugriff in den iPhone-Einstellungen erlauben."
        }
    }

    private func configureAndRun() {
        guard !configured else {
            if !session.isRunning { DispatchQueue.global(qos: .userInitiated).async { self.session.startRunning() } }
            return
        }
        configured = true
        session.beginConfiguration()
        session.sessionPreset = .high

        guard let camera = AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: camera),
              session.canAddInput(input) else {
            status = "Kamera konnte nicht geöffnet werden."
            session.commitConfiguration()
            return
        }
        session.addInput(input)

        let output = AVCaptureMetadataOutput()
        guard session.canAddOutput(output) else {
            status = "Barcode-Scanner konnte nicht gestartet werden."
            session.commitConfiguration()
            return
        }
        session.addOutput(output)
        output.setMetadataObjectsDelegate(self, queue: DispatchQueue.main)
        if output.availableMetadataObjectTypes.contains(.code128) {
            output.metadataObjectTypes = [.code128]
        } else {
            status = "Code 128 wird von dieser Kamera nicht unterstützt."
            session.commitConfiguration()
            return
        }
        session.commitConfiguration()
        status = "Code 128 scannen"
        DispatchQueue.global(qos: .userInitiated).async { self.session.startRunning() }
    }

    func metadataOutput(_ output: AVCaptureMetadataOutput,
                        didOutput metadataObjects: [AVMetadataObject],
                        from connection: AVCaptureConnection) {
        guard let object = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
              object.type == .code128,
              let value = object.stringValue else { return }
        guard value != scannedCode else { return }
        scannedCode = value
        send(value)
    }

    func send(_ value: String) {
        let cleanHost = serverAddress.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanHost.isEmpty, let portNumber = Int(port), (1...65535).contains(portNumber) else {
            sendStatus = "IP-Adresse oder Port ungültig."
            return
        }
        guard let url = URL(string: "http://\(cleanHost):\(portNumber)/scan") else {
            sendStatus = "Serveradresse ungültig."
            return
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["barcode": value])
        URLSession.shared.dataTask(with: request) { _, response, error in
            DispatchQueue.main.async {
                if let error = error {
                    self.sendStatus = "Senden fehlgeschlagen: \(error.localizedDescription)"
                } else if let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) {
                    self.sendStatus = "An Windows-PC gesendet."
                } else {
                    self.sendStatus = "Server hat nicht erfolgreich geantwortet."
                }
            }
        }.resume()
    }
}

struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession
    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }
    func updateUIView(_ uiView: PreviewView, context: Context) {
        uiView.previewLayer.session = session
    }
}

final class PreviewView: UIView {
    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
    var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
}

struct ContentView: View {
    @StateObject private var scanner = ScannerController()

    var body: some View {
        NavigationView {
            VStack(spacing: 14) {
                CameraPreview(session: scanner.session)
                    .frame(height: 300)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.secondary, lineWidth: 1))

                Text(scanner.status).font(.headline)
                VStack(alignment: .leading, spacing: 6) {
                    Text("Letzter Code").font(.caption).foregroundColor(.secondary)
                    Text(scanner.scannedCode).font(.system(.title3, design: .monospaced)).textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding()
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 10))

                VStack(alignment: .leading, spacing: 8) {
                    Text("Windows-PC").font(.headline)
                    TextField("IP-Adresse, z. B. 192.168.178.56", text: $scanner.serverAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.numbersAndPunctuation)
                        .textFieldStyle(.roundedBorder)
                    TextField("Port", text: $scanner.port)
                        .keyboardType(.numberPad)
                        .textFieldStyle(.roundedBorder)
                }
                Text(scanner.sendStatus).font(.footnote).foregroundColor(.secondary)
                Button("Kamera erneut starten") { scanner.start() }
                    .buttonStyle(.borderedProminent)
                Spacer(minLength: 0)
            }
            .padding()
            .navigationTitle("Code 128 Scanner")
            .onAppear { scanner.start() }
        }
    }
}
