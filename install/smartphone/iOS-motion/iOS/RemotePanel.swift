import AVFoundation
import UIKit

@objc(SHCStandaloneLauncher)
final class StandaloneLauncher: UIViewController {
    @objc static func makeRoot() -> UIViewController {
        UINavigationController(rootViewController: StandaloneLauncher())
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Play"
        view.backgroundColor = .systemBackground
        let local = UIButton(type: .system)
        local.setTitle("Play on this iPhone or iPad", for: .normal)
        local.addTarget(self, action: #selector(playLocally), for: .touchUpInside)
        let remote = UIButton(type: .system)
        remote.setTitle("Remote Only", for: .normal)
        remote.addTarget(self, action: #selector(openRemote), for: .touchUpInside)
        let choices = UIStackView(arrangedSubviews: [local, remote])
        choices.axis = .vertical
        choices.spacing = 20
        choices.alignment = .center
        choices.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(choices)
        NSLayoutConstraint.activate([
            choices.centerXAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerXAnchor),
            choices.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor)
        ])
    }

    @objc private func playLocally() {
        guard let window = view.window,
              let instrument = UIStoryboard(name: "Main", bundle: nil).instantiateInitialViewController()
        else { return }
        window.rootViewController = instrument
    }

    @objc private func openRemote() {
        navigationController?.pushViewController(RemotePanel(), animated: true)
    }
}

private final class RemotePanel: UIViewController {
    private let status = UILabel()
    private let address = UITextField()
    private let surface = SHCRemoteSurface(frame: .zero)
    private var relay: RemoteRelay?
    private var receiveTask: Task<Void, Never>?
    private var lastWrite: Task<Void, Never>?
    private var controls: [String: RemoteControl] = [:]
    private var values: [String: Double] = [:]

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Remote Only"
        view.backgroundColor = .systemBackground
        NotificationCenter.default.addObserver(
            self, selector: #selector(didEnterBackground(_:)), name: UIApplication.didEnterBackgroundNotification, object: nil
        )
        status.text = "Remote Only • no local audio"
        status.numberOfLines = 0
        address.borderStyle = .roundedRect
        address.placeholder = "Paste a pairing link"
        address.keyboardType = .URL
        address.autocapitalizationType = .none
        address.autocorrectionType = .no
        address.isSecureTextEntry = true
        address.accessibilityIdentifier = "remotePairingLink"

        let actions = UIStackView(arrangedSubviews: [
            button("Scan QR", action: #selector(scan)),
            button("Connect", action: #selector(connectFromField)),
            button("Disconnect", action: #selector(disconnect))
        ])
        actions.distribution = .fillEqually
        let stack = UIStackView(arrangedSubviews: [status, address, actions, surface])
        stack.axis = .vertical
        stack.spacing = 12
        view.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            surface.heightAnchor.constraint(equalToConstant: 290)
        ])
        surface.writeGate = { [weak self] path, value in self?.send(path, value: value) }
        surface.stepNumber = { [weak self] path, direction in
            guard let self, let control = self.controls[path], let value = self.values[path],
                  let minimum = control.minimum, let maximum = control.maximum,
                  let step = control.step, step > 0 else { return }
            self.send(path, value: min(maximum, max(minimum, value + Double(direction) * step)))
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if isMovingFromParent { disconnect() }
    }

    @objc private func didEnterBackground(_ notification: Notification) {
        endSession(whileBackgrounding: true)
    }

    private func button(_ title: String, action: Selector) -> UIButton {
        let result = UIButton(type: .system)
        result.setTitle(title, for: .normal)
        result.addTarget(self, action: action, for: .touchUpInside)
        return result
    }

    @objc private func connectFromField() {
        let text = address.text ?? ""
        address.text = nil
        address.resignFirstResponder()
        connect(text)
    }

    @objc private func scan() {
        view.endEditing(true)
        disconnect()
        guard AVCaptureDevice.default(for: .video) != nil else {
            status.text = "Camera unavailable. Paste the pairing link."
            return
        }
        AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
            DispatchQueue.main.async { [weak self] in
                guard let self, self.view.window != nil,
                      self.navigationController?.topViewController === self else { return }
                guard granted else {
                    self.status.text = "Camera unavailable. Paste the pairing link."
                    return
                }
                let scanner = QRReader()
                scanner.result = { [weak self] code in self?.connect(code) }
                self.present(UINavigationController(rootViewController: scanner), animated: true)
            }
        }
    }

    private func connect(_ link: String) {
        disconnect()
        guard let pairing = try? RemotePairing(link) else {
            status.text = "Invalid HTTPS pairing link"
            return
        }
        let client = RemoteRelay()
        relay = client
        status.text = "Connecting… Allow Local Network if iOS asks."
        receiveTask = Task { [weak self] in
            do {
                let snapshot = try await client.connect(pairing)
                guard self?.relay === client else { return }
                self?.install(snapshot)
                while !Task.isCancelled {
                    let event = try await client.nextEvent()
                    guard let self, self.relay === client else { return }
                    switch event {
                    case let .parameter(path, value): self.update(path, value: value)
                    case let .meters(readings):
                        for (path, value) in readings { self.update(path, value: value) }
                    case .disconnected:
                        self.disconnect()
                        self.status.text = "Session ended. Scan a current pairing QR."
                        return
                    }
                }
            } catch {
                if let self, self.relay === client {
                    self.disconnect()
                    self.status.text = self.connectionMessage(error)
                }
            }
        }
    }

    private func connectionMessage(_ error: Error) -> String {
        if let urlError = error as? URLError {
            let cause: String
            switch urlError.code {
            case .serverCertificateUntrusted, .serverCertificateHasBadDate,
                 .serverCertificateHasUnknownRoot, .serverCertificateNotYetValid, .secureConnectionFailed:
                cause = "TLS failed. Check certificate trust on this device."
            case .notConnectedToInternet, .cannotConnectToHost, .cannotFindHost, .networkConnectionLost:
                cause = "Host unreachable. Allow Local Network for this app in Settings and check Wi-Fi."
            case .timedOut, .cancelled:
                cause = "Handshake timed out. Check that the Relay is running."
            default:
                cause = "Connection failed. Check the host and pairing link."
            }
            return "Session unavailable (\(urlError.code.rawValue)) · " + cause
        }
        switch error as? RemoteFailure {
        case .refused: return "Relay refused the session. Scan the latest host QR."
        case .handshakeTimedOut: return "Connection timed out. Check Local Network access, Wi-Fi, and the Relay host."
        case .incompatibleHost: return "The host description is incompatible with this prototype."
        case .invalidMessage: return "Invalid Relay message."
        default: return "Session unavailable. Check host and protocol version."
        }
    }

    private func install(_ snapshot: RemoteSnapshot) {
        status.text = snapshot.group.map { "Remote Only • " + $0 } ?? "Remote Only • connected"
        // The first Remote Only export renders one page of native SHCUI controls.
        var page: String?
        for control in snapshot.descriptor.controls where snapshot.group == nil || control.group == snapshot.group {
            let available = control.isMeter
                ? snapshot.meters[control.address] != nil
                : snapshot.values[control.address] != nil
            guard available, let metadata = control.shcui else { continue }
            let parts = metadata.split(whereSeparator: \.isWhitespace)
            guard parts.count == 10, ["button", "nentry", "hbargraph", "vbargraph"].contains(control.type),
                  parts[1] == control.type, page == nil || page == String(parts[0]) else { continue }
            let numbers = parts.dropFirst(2).compactMap { Int($0) }
            guard numbers.count == 8,
                  numbers[0...3].allSatisfy({ (0...100).contains($0) }),
                  numbers[2] > 0, numbers[3] > 0,
                  numbers[0] + numbers[2] <= 100, numbers[1] + numbers[3] <= 100,
                  numbers[4...7].allSatisfy({ (0...255).contains($0) })
            else { continue }
            page = String(parts[0])
            controls[control.address] = control
            let bounds = CGRect(x: CGFloat(numbers[0]) / 100, y: CGFloat(numbers[1]) / 100,
                                width: CGFloat(numbers[2]) / 100, height: CGFloat(numbers[3]) / 100)
            let color = UIColor(red: CGFloat(numbers[4]) / 255, green: CGFloat(numbers[5]) / 255,
                                blue: CGFloat(numbers[6]) / 255, alpha: CGFloat(numbers[7]) / 255)
            surface.addControl(type: control.type, label: control.label, address: control.address,
                               layout: bounds, color: color)
        }
        for (path, value) in snapshot.values.merging(snapshot.meters, uniquingKeysWith: { first, _ in first }) {
            update(path, value: value)
        }
        if controls.isEmpty { status.text = "Connected • no supported SHCUI controls" }
    }

    private func update(_ path: String, value: Double) {
        guard let control = controls[path] else { return }
        values[path] = value
        surface.showValue(value, minimum: control.minimum ?? 0, maximum: control.maximum ?? 1, address: path)
    }

    private func send(_ path: String, value: Double) {
        guard let relay else { return }
        update(path, value: value)
        let previous = lastWrite
        lastWrite = Task { [weak self] in
            await previous?.value
            guard !Task.isCancelled, self?.relay === relay else { return }
            do { try await relay.setParameter(path, to: value) }
            catch { if self?.relay === relay { self?.disconnect() } }
        }
    }

    @objc func disconnect() {
        endSession(whileBackgrounding: false)
    }

    private func endSession(whileBackgrounding: Bool) {
        let old = relay
        relay = nil
        receiveTask?.cancel()
        receiveTask = nil
        lastWrite?.cancel()
        lastWrite = nil
        if let old {
            let app = UIApplication.shared
            let allowance = whileBackgrounding
                ? app.beginBackgroundTask(withName: "Close Faust Remote session", expirationHandler: nil)
                : .invalid
            Task {
                await old.disconnect()
                if allowance != .invalid { app.endBackgroundTask(allowance) }
            }
        }
        controls.removeAll()
        values.removeAll()
        surface.clear()
        status.text = "Remote Only • no local audio"
    }
}

private final class QRReader: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
    var result: ((String) -> Void)?
    private let capture = AVCaptureSession()
    private let cameraQueue = DispatchQueue(label: "shc.remote.qr")
    private var preview: AVCaptureVideoPreviewLayer?

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Scan QR"
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .cancel, target: self, action: #selector(cancel)
        )
        view.backgroundColor = .black
        guard let camera = AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: camera),
              capture.canAddInput(input) else { cameraUnavailable(); return }
        capture.addInput(input)
        let output = AVCaptureMetadataOutput()
        guard capture.canAddOutput(output) else { cameraUnavailable(); return }
        capture.addOutput(output)
        guard output.availableMetadataObjectTypes.contains(.qr) else { cameraUnavailable(); return }
        output.setMetadataObjectsDelegate(self, queue: .main)
        output.metadataObjectTypes = [.qr]
        let layer = AVCaptureVideoPreviewLayer(session: capture)
        layer.videoGravity = .resizeAspectFill
        view.layer.addSublayer(layer)
        preview = layer
        cameraQueue.async { [capture] in capture.startRunning() }
    }

    @objc private func cancel() { dismiss(animated: true) }

    private func cameraUnavailable() {
        let message = UILabel()
        message.text = "Camera unavailable. Paste the pairing link."
        message.textColor = .white
        message.numberOfLines = 0
        message.textAlignment = .center
        message.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(message)
        NSLayoutConstraint.activate([
            message.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            message.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),
            message.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor)
        ])
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        preview?.frame = view.bounds
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        cameraQueue.async { [capture] in capture.stopRunning() }
    }

    func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) {
        guard let code = (metadataObjects.first as? AVMetadataMachineReadableCodeObject)?.stringValue,
              let result else { return }
        self.result = nil
        dismiss(animated: true) { result(code) }
    }
}
