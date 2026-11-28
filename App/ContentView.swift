import SwiftUI
import AVFoundation

struct ContentView: View {
    @AppStorage("pcAddress") private var pcAddress = "192.168.178.56"
    @AppStorage("autoEnter") private var autoEnter = true
    @State private var lastCode = "Noch nichts gescannt"
    @State private var status = "Windows-Empfänger starten und PC-IP eintragen"
    @State private var sending = false

    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                Image(systemName: "barcode.viewfinder")
                    .font(.system(size: 48))
                    .foregroundColor(.blue)
                Text("Code 128 Scanner")
                    .font(.largeTitle).bold()

                VStack(alignment: .leading, spacing: 8) {
                    Text("Windows-PC IP-Adresse").font(.headline)
                    TextField("192.168.178.56", text: $pcAddress)
                        .keyboardType(.decimalPad)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                    Toggle(isOn: $autoEnter) {
                        Text("Nach dem Scan Enter senden")
                    }
                }
                .padding()
                .background(Color(.secondarySystemBackground))
                .cornerRadius(14)

                BarcodeCameraView { code in
                    send(code)
                }
                .frame(height: 300)
                .clipShape(RoundedRectangle(cornerRadius: 16))

                VStack(alignment: .leading, spacing: 7) {
                    Text("Letzter Scan").font(.caption).foregroundColor(.secondary)
                    Text(lastCode)
                        .font(.title3).fontWeight(.medium)
                        .lineLimit(2)
                        .textSelection(.enabled)
                    Text(status)
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(Color(.secondarySystemBackground))
                .cornerRadius(14)

                Spacer(minLength: 0)
            }
            .padding()
            .navigationBarTitle("Scanner", displayMode: .inline)
        }
    }

    private func send(_ code: String) {
        guard !sending else { return }
        let host = pcAddress.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: "http://\(host):8765/scan") else {
            status = "Ungültige PC-IP-Adresse."
            return
        }

        sending = true
        lastCode = code
        status = "Sende an Windows …"

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("text/plain; charset=utf-8", forHTTPHeaderField: "Content-Type")
        request.setValue(autoEnter ? "1" : "0", forHTTPHeaderField: "X-Append-Enter")
        request.httpBody = code.data(using: .utf8)
        request.timeoutInterval = 5

        URLSession.shared.dataTask(with: request) { _, response, error in
            DispatchQueue.main.async {
                sending = false
                if let error = error {
                    status = "Verbindung fehlgeschlagen: \(error.localizedDescription)"
                } else if let http = response as? HTTPURLResponse,
                          (200...299).contains(http.statusCode) {
                    status = "An Windows übertragen ✓"
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                } else {
                    status = "Keine gültige Antwort vom Windows-PC."
                }
            }
        }.resume()
    }
}

struct BarcodeCameraView: UIViewControllerRepresentable {
    let onCode: (String) -> Void

    func makeUIViewController(context: Context) -> BarcodeCameraController {
        let controller = BarcodeCameraController()
        controller.onCode = onCode
        return controller
    }

    func updateUIViewController(_ uiViewController: BarcodeCameraController, context: Context) {
        uiViewController.onCode = onCode
    }
}

final class BarcodeCameraController: UIViewController,
                                     AVCaptureMetadataOutputObjectsDelegate {
    var onCode: ((String) -> Void)?
    private let session = AVCaptureSession()
    private let preview = AVCaptureVideoPreviewLayer()
    private var configured = false
    private var lastValue = ""
    private var lastScan = Date.distantPast
    private let message = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        preview.session = session
        preview.videoGravity = .resizeAspectFill
        view.layer.addSublayer(preview)

        message.text = "Code 128 vor die Kamera halten"
        message.textColor = .white
        message.backgroundColor = UIColor.black.withAlphaComponent(0.55)
        message.textAlignment = .center
        message.font = .systemFont(ofSize: 14, weight: .semibold)
        message.layer.cornerRadius = 9
        message.clipsToBounds = true
        view.addSubview(message)

        configureCamera()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        preview.frame = view.bounds
        message.frame = CGRect(x: 12, y: 12, width: view.bounds.width - 24, height: 38)
    }

    private func configureCamera() {
        guard !configured else { return }
        configured = true

        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            setupSession()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                if granted {
                    DispatchQueue.main.async { self.setupSession() }
                } else {
                    DispatchQueue.main.async { self.message.text = "Kamerazugriff erlauben" }
                }
            }
        default:
            message.text = "Kamerazugriff in Einstellungen erlauben"
        }
    }

    private func setupSession() {
        guard let camera = AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: camera),
              session.canAddInput(input) else {
            message.text = "Kamera nicht verfügbar"
            return
        }

        session.beginConfiguration()
        session.sessionPreset = .high
        session.addInput(input)

        let output = AVCaptureMetadataOutput()
        if session.canAddOutput(output) {
            session.addOutput(output)
            output.setMetadataObjectsDelegate(self, queue: DispatchQueue.main)
            if output.availableMetadataObjectTypes.contains(.code128) {
                output.metadataObjectTypes = [.code128]
            } else {
                message.text = "Code 128 wird nicht unterstützt"
            }
        }
        session.commitConfiguration()
        DispatchQueue.global(qos: .userInitiated).async {
            self.session.startRunning()
        }
    }

    func metadataOutput(_ output: AVCaptureMetadataOutput,
                        didOutput metadataObjects: [AVMetadataObject],
                        from connection: AVCaptureConnection) {
        for object in metadataObjects {
            guard let readable = object as? AVMetadataMachineReadableCodeObject,
                  readable.type == .code128,
                  let value = readable.stringValue,
                  !value.isEmpty else { continue }

            let now = Date()
            guard value != lastValue || now.timeIntervalSince(lastScan) > 2.0 else { return }
            lastValue = value
            lastScan = now
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            onCode?(value)
            message.text = "Erkannt: \(value)"
            return
        }
    }
}
