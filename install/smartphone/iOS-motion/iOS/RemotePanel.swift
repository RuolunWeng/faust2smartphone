import AVFoundation
import CoreMotion
import UIKit

@objc(SHCStandaloneLauncher)
final class StandaloneLauncher: UIViewController {
    @objc static func makeRoot() -> UIViewController {
        UINavigationController(rootViewController: StandaloneLauncher())
    }

    @objc(presentSettingsFrom:onMatchingMode:onOpen:onClose:)
    static func presentSettings(from presenter: UIViewController,
                                onMatchingMode: @escaping (Bool) -> Void,
                                onOpen: @escaping () -> Void, onClose: @escaping () -> Void) {
        let choices = UIAlertController(title: "Remote", message: nil, preferredStyle: .alert)
        func addOtherInstrument(_ title: String) {
            choices.addAction(UIAlertAction(title: title, style: .default) { [weak presenter] _ in
                guard let presenter else { return }
                onOpen()
                let panel = RemotePanel()
                panel.onClose = onClose
                panel.navigationItem.leftBarButtonItem = UIBarButtonItem(
                    barButtonSystemItem: .done, target: panel, action: #selector(RemotePanel.dismissSettings))
                let navigation = UINavigationController(rootViewController: panel)
                navigation.modalPresentationStyle = .fullScreen
                presenter.present(navigation, animated: true)
            })
        }
        if Bundle.main.object(forInfoDictionaryKey: "SHCInstrumentRevision") is String {
            choices.addAction(UIAlertAction(title: "Remote Only", style: .default) { _ in onMatchingMode(true) })
            choices.addAction(UIAlertAction(title: "Local + Remote", style: .default) { _ in onMatchingMode(false) })
            addOtherInstrument("Remote Only · Other instrument")
        } else {
            addOtherInstrument("Remote Only")
        }
        choices.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        presenter.present(choices, animated: true)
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
        if Bundle.main.object(forInfoDictionaryKey: "SHCInstrumentRevision") is String {
            let both = UIButton(type: .system)
            both.setTitle("Local + Remote", for: .normal)
            both.addTarget(self, action: #selector(openLocalRemote), for: .touchUpInside)
            choices.addArrangedSubview(both)
        }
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

    @objc private func openLocalRemote() {
        guard let revision = Bundle.main.object(forInfoDictionaryKey: "SHCInstrumentRevision") as? String
        else { return }
        navigationController?.pushViewController(RemotePanel(localRevision: revision), animated: true)
    }
}

@objc protocol SHCActiveRelayDelegate: AnyObject {
    func activeRelayApply(_ path: String, value: Double)
    func activeRelayStatus(_ message: String)
    func activeRelayJoinedGroup(_ group: String)
    func activeRelayRemoteOnlyChanged(_ enabled: Bool)
}

@MainActor @objc(SHCActiveRelay)
final class ActiveShcuiRelay: NSObject {
    private final class Session {
        let relay = RemoteRelay()
        let remoteOnly: Bool
        var values: [String: Double] = [:]
        var scope: RemoteSnapshot?
        var controls: [String: RemoteControl] = [:]
        var meters: [String: Double] = [:]
        var pending: [(String, Double)] = []
        var receiver: Task<Void, Never>?
        var sender: Task<Void, Never>?
        var motion: Task<Void, Never>?
        var axes = Set<Int>()
        var lastMotion: TimeInterval = 0
        var quiet = RemoteIdleWindow()
        var muted = false

        init(remoteOnly: Bool) { self.remoteOnly = remoteOnly }
    }

    @objc weak var delegate: SHCActiveRelayDelegate?
    private var active: Session?

    @objc var isOpen: Bool { active != nil }
    @objc private(set) var sessionStatus: String?

    @objc func pair(from presenter: UIViewController, json: String, metadata: String, remoteOnly: Bool) {
        guard let revision = Bundle.main.object(forInfoDictionaryKey: "SHCInstrumentRevision") as? String,
              RemoteDescriptor.instrumentRevision(metadata: metadata) == revision,
              let local = try? RemoteDescriptor(json: json) else {
            delegate?.activeRelayStatus("Instrument revision differs")
            return
        }
        showPairing(from: presenter, revision: revision, local: local, remoteOnly: remoteOnly, share: false)
    }

    private func showPairing(from presenter: UIViewController, revision: String,
                             local: RemoteDescriptor, remoteOnly: Bool, share: Bool) {
        let prompt = UIAlertController(title: remoteOnly ? "Remote Only" : "Local + Remote", message: nil, preferredStyle: .alert)
        prompt.addTextField {
            $0.placeholder = "HTTPS pairing link"
            $0.isSecureTextEntry = true
            $0.keyboardType = .URL
            $0.autocapitalizationType = .none
            $0.autocorrectionType = .no
        }
        prompt.addAction(UIAlertAction(title: "Share accelerometer: " + (share ? "On" : "Off"), style: .default) {
            [weak self, weak presenter] _ in
            if let presenter { self?.showPairing(from: presenter, revision: revision, local: local, remoteOnly: remoteOnly, share: !share) }
        })
        addPairingActions(to: prompt, presenter: presenter, revision: revision, local: local, remoteOnly: remoteOnly, share: share)
        presenter.present(prompt, animated: true)
    }

    private func addPairingActions(to prompt: UIAlertController, presenter: UIViewController,
                                   revision: String, local: RemoteDescriptor, remoteOnly: Bool, share: Bool) {
        prompt.addAction(UIAlertAction(title: "Connect", style: .default) { [weak self, weak prompt] _ in
            let link = prompt?.textFields?.first?.text ?? ""
            prompt?.textFields?.first?.text = nil
            self?.connect(link, revision: revision, local: local, remoteOnly: remoteOnly, share: share)
        })
        prompt.addAction(UIAlertAction(title: "Scan QR", style: .default) { [weak self, weak presenter] _ in
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    guard let self, let presenter, presenter.viewIfLoaded?.window != nil else { return }
                    guard granted else {
                        self.delegate?.activeRelayStatus("Camera unavailable. Paste the pairing link.")
                        return
                    }
                    let scanner = QRReader()
                    scanner.result = { [weak self] code in self?.connect(code, revision: revision, local: local, remoteOnly: remoteOnly, share: share) }
                    presenter.present(UINavigationController(rootViewController: scanner), animated: true)
                }
            }
        })
        prompt.addAction(UIAlertAction(title: "Cancel", style: .cancel))
    }

    private func connect(_ link: String, revision: String, local: RemoteDescriptor, remoteOnly: Bool, share: Bool) {
        close()
        guard let pairing = try? RemotePairing(link.trimmingCharacters(in: .whitespacesAndNewlines)) else {
            delegate?.activeRelayStatus("Invalid HTTPS pairing link")
            return
        }
        begin(pairing, revision: revision, local: local, remoteOnly: remoteOnly, share: share)
    }

    private func begin(_ pairing: RemotePairing, revision: String, local: RemoteDescriptor,
                       remoteOnly: Bool, share: Bool, expectedSession: String? = nil) {
        let next = Session(remoteOnly: remoteOnly)
        let retry = expectedSession != nil
        let optIn = !retry && remoteOnly && !share && pairing.publicKeyPin != nil
        next.muted = retry
        active = next
        let progress = retry ? "Reconnecting… (1/1)" : "Connecting…"
        sessionStatus = progress
        delegate?.activeRelayStatus(progress)
        next.receiver = Task { [weak self, weak next] in
            guard let next else { return }
            do {
                if retry {
                    try await Task.sleep(nanoseconds: 1_500_000_000)
                    guard self?.active === next, UIApplication.shared.applicationState == .active,
                          !Task.isCancelled else { throw CancellationError() }
                }
                let snapshot = try await next.relay.connect(pairing, requestIdleRetry: optIn)
                let hostSession = await next.relay.hostSession
                guard let self, self.active === next, !Task.isCancelled else { return }
                guard (!retry || expectedSession == hostSession),
                      snapshot.descriptor.revision == revision, local.matchesControls(snapshot.descriptor) else {
                    self.end(next, message: "Remote instrument revision or controls differ")
                    return
                }
                if next.remoteOnly {
                    next.muted = true
                    self.delegate?.activeRelayRemoteOnlyChanged(true)
                }
                next.quiet.ready(at: ProcessInfo.processInfo.systemUptime)
                next.scope = snapshot
                next.controls = Dictionary(uniqueKeysWithValues: snapshot.descriptor.controls.map { ($0.address, $0) })
                next.meters = snapshot.meters
                if share { next.axes = Set(snapshot.assignedAcceleration.values) }
                for (path, value) in snapshot.values { self.receive(next, path, value) }
                let mode = next.remoteOnly ? "Remote Only" : "Local + Remote"
                let status = mode + " connected" + (snapshot.group.map { " · " + $0 } ?? "")
                if let group = snapshot.group { self.delegate?.activeRelayJoinedGroup(group) }
                self.sessionStatus = status
                self.delegate?.activeRelayStatus(status)
                while !Task.isCancelled, self.active === next {
                    switch try await next.relay.nextEvent() {
                    case let .parameter(path, value): self.receive(next, path, value)
                    case let .meters(values):
                        if self.active === next { next.meters.merge(values) { _, latest in latest } }
                    case .disconnected:
                        let invited = await next.relay.idleInvitation
                        guard self.active === next, !Task.isCancelled else { return }
                        if optIn, invited, let hostSession, !hostSession.isEmpty,
                           UIApplication.shared.applicationState == .active,
                           next.pending.isEmpty, next.sender == nil,
                           next.quiet.eligible(at: ProcessInfo.processInfo.systemUptime) {
                            self.begin(pairing, revision: revision, local: local, remoteOnly: true,
                                       share: false, expectedSession: hostSession)
                        } else {
                            self.end(next, message: "Remote disconnected")
                        }
                        return
                    }
                }
            } catch { self?.end(next, message: connectionMessage(error)) }
        }
    }

    private func allowed(_ session: Session, _ path: String) -> RemoteControl? {
        guard let scope = session.scope, scope.values[path] != nil, let control = session.controls[path],
              control.remoteEnabled, !control.motionMapped, scope.group == nil || scope.group == control.group
        else { return nil }
        return control
    }

    private func receive(_ session: Session, _ path: String, _ value: Double) {
        guard active === session, let control = session.controls[path], Float(value).isFinite else { return }
        let bounded = min(control.maximum ?? value, max(control.minimum ?? value, value))
        if session.remoteOnly {
            session.values[path] = bounded
            return
        }
        if let group = session.scope?.group, group != control.group, control.remoteEnabled {
            session.values[path] = bounded
        }
        let pad = path.hasSuffix("_X") || path.hasSuffix("_Y")
            ? session.controls[String(path.dropLast(2))] : control
        if let pad, pad.padLayout != nil {
            if control.remoteEnabled && pad.remoteEnabled { session.values[path] = bounded }
            return
        }
        guard allowed(session, path) != nil, control.type != "button" else { return }
        delegate?.activeRelayApply(path, value: bounded)
    }

    @objc func value(_ path: String) -> NSNumber? {
        active?.values[path].map { NSNumber(value: $0) }
    }

    @objc func meter(_ path: String) -> NSNumber? {
        active?.meters[path].map { NSNumber(value: $0) }
    }

    @objc func gesture(_ path: String, value: Double) {
        guard let session = active, let control = allowed(session, path), Float(value).isFinite else { return }
        let gate = control.type == "button" || (control.type == "checkbox" && control.padLayout != nil)
        session.quiet.changed(path, gate: gate, value: value, at: ProcessInfo.processInfo.systemUptime)
        guard session.pending.count < 256 else { end(session, message: "Remote connection could not keep up"); return }
        if session.remoteOnly || session.values[path] != nil { session.values[path] = value }
        session.pending.append((path, value))
        guard session.sender == nil else { return }
        session.sender = Task { [weak self, weak session] in
            guard let session else { return }
            defer { session.sender = nil }
            do {
                while !Task.isCancelled, self?.active === session, !session.pending.isEmpty {
                    let (path, value) = session.pending.removeFirst()
                    try await session.relay.setParameter(path, to: value)
                }
            } catch { self?.end(session, message: "Remote disconnected") }
        }
    }

    @objc func acceleration(x: Double, y: Double, z: Double) {
        let now = ProcessInfo.processInfo.systemUptime
        guard let session = active, !session.axes.isEmpty, session.motion == nil, now - session.lastMotion >= 0.034 else { return }
        session.lastMotion = now
        let axes = session.axes
        session.motion = Task { [weak self, weak session] in
            guard let session else { return }
            defer { session.motion = nil }
            guard self?.active === session, !Task.isCancelled else { return }
            do { try await session.relay.acceleration(x: axes.contains(0) ? x : 0,
                                                       y: axes.contains(1) ? y : 0, z: axes.contains(2) ? z : 0) }
            catch { self?.end(session, message: "Remote disconnected") }
        }
    }

    @objc func close() {
        guard let session = active else { return }
        end(session, message: session.scope == nil ? "Pairing cancelled" : "Remote disconnected", explicit: true)
    }

    private func end(_ session: Session, message: String?, explicit: Bool = false) {
        guard active === session else { return }
        active = nil
        sessionStatus = nil
        session.receiver?.cancel()
        session.sender?.cancel()
        session.motion?.cancel()
        let app = UIApplication.shared
        let allowance = app.applicationState == .active ? UIBackgroundTaskIdentifier.invalid
            : app.beginBackgroundTask(withName: "Close Faust Remote session", expirationHandler: nil)
        Task {
            await session.relay.disconnect()
            if allowance != .invalid { app.endBackgroundTask(allowance) }
        }
        if session.muted && !explicit {
            let silent = Session(remoteOnly: true)
            silent.muted = true
            active = silent
            let status = (message ?? "Remote disconnected") + " · Remote muted"
            sessionStatus = status
            delegate?.activeRelayStatus(status)
            return
        }
        if session.muted { delegate?.activeRelayRemoteOnlyChanged(false) }
        if let message { delegate?.activeRelayStatus(message) }
    }
}

private func connectionMessage(_ error: Error) -> String {
    if let urlError = error as? URLError {
        let cause: String
        switch urlError.code {
        case .serverCertificateUntrusted, .serverCertificateHasBadDate,
             .serverCertificateHasUnknownRoot, .serverCertificateNotYetValid, .secureConnectionFailed:
            return "Certificate not trusted. Rescan QR."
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
    case .fingerprintMismatch: return "Wrong fingerprint. Rescan host QR."
    case .certificateRejected: return "Host certificate rejected. Rescan QR."
    case .refused: return "Relay refused the session. Scan the latest host QR."
    case .handshakeTimedOut: return "Timed out. Check Wi-Fi and retry."
    case .incompatibleHost: return "The host description is incompatible with this prototype."
    case .invalidMessage: return "Invalid Relay message."
    default: return "Session unavailable. Check host and protocol version."
    }
}

private final class RemotePanel: UIViewController {
    var onClose: (() -> Void)?

    @objc func dismissSettings() {
        disconnect()
        dismiss(animated: true, completion: onClose)
        onClose = nil
    }
    private let localRevision: String?
    private let localMeter = UILabel()
    private var audio: SHCLocalInstrument?
    private var meterTimer: Timer?
    private var localPeak: Float = 0
    private var localPeakTime: TimeInterval = 0
    private let status = UILabel()
    private let address = UITextField()
    private let shareAcceleration = UISwitch()
    private let motion = CMMotionManager()
    private var motionTimer: Timer?
    private var motionWrite: Task<Void, Never>?
    private var lastMotionReading: TimeInterval?
    private var assignedAcceleration: [String: Int] = [:]
    private let surface = SHCRemoteSurface(frame: .zero)
    private let pageButton = UIButton(type: .system)
    private var pageOrder: [String] = []
    private var pageAddresses: [String: Set<String>] = [:]
    private var selectedPage: String?
    private var heldGates: Set<String> = []
    private var knobPaths: Set<String> = []
    private weak var menuPrompt: UIAlertController?
    private var relay: RemoteRelay?
    private var receiveTask: Task<Void, Never>?
    private var joinDeadline: Task<Void, Never>?
    private var lastWrite: Task<Void, Never>?
    private var controls: [String: RemoteControl] = [:]
    private var values: [String: Double] = [:]
    private var padAxes: [String: (RemoteControl, RemoteControl)] = [:]
    private var padByPath: [String: String] = [:]

    init(localRevision: String? = nil) {
        self.localRevision = localRevision
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { nil }

    private var mode: String { localRevision == nil ? "Remote Only" : "Local + Remote" }
    private var idleStatus: String {
        localRevision == nil ? "Remote Only • no local audio" : "Local + Remote • pair a matching instrument"
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = mode
        view.backgroundColor = .systemBackground
        NotificationCenter.default.addObserver(
            self, selector: #selector(didEnterBackground(_:)), name: UIApplication.didEnterBackgroundNotification, object: nil
        )
        NotificationCenter.default.addObserver(
            self, selector: #selector(audioInterrupted(_:)), name: AVAudioSession.interruptionNotification, object: nil
        )
        status.text = idleStatus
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
        localMeter.isHidden = true
        localMeter.accessibilityIdentifier = "localDSPMeter"
        let motionLabel = UILabel()
        motionLabel.text = "Share accelerometer"
        shareAcceleration.accessibilityLabel = motionLabel.text
        let motionOption = UIStackView(arrangedSubviews: [motionLabel, shareAcceleration])
        motionOption.spacing = 8
        pageButton.accessibilityIdentifier = "remoteSHCUIPage"
        pageButton.showsMenuAsPrimaryAction = true
        pageButton.isHidden = true
        let stack = UIStackView(arrangedSubviews: [status, address, motionOption, actions, localMeter, pageButton, surface])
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
        surface.writeGate = { [weak self] path, value in
            guard let self, self.isControlVisible(self.padByPath[path] ?? path) else { return }
            if let control = self.controls[path], self.padByPath[path] == nil,
               self.knobPaths.contains(path) || ["hslider", "vslider"].contains(control.type) {
                guard control.remoteEnabled, let minimum = control.minimum, let maximum = control.maximum,
                      minimum.isFinite, maximum.isFinite, maximum > minimum else { return }
                let normalized = min(1, max(0, Double(value)))
                var target = minimum + (maximum - minimum) * normalized
                if let step = control.step, step.isFinite, step > 0, normalized > 0, normalized < 1 {
                    target = minimum + ((target - minimum) / step).rounded() * step
                }
                self.send(path, value: min(maximum, max(minimum, target)))
            } else if let gate = self.padByPath[path], gate != path,
                      let axis = self.controls[path], let min = axis.minimum, let max = axis.maximum {
                self.send(path, value: min + (max - min) * value)
            } else {
                if self.controls[path]?.type == "button" || self.padAxes[path] != nil {
                    if value == 0 { self.heldGates.remove(path) }
                    else { self.heldGates.insert(path) }
                }
                self.send(path, value: value)
            }
        }
        surface.openMenu = { [weak self] path, labels, options in
            self?.openControlMenu(path: path, labels: labels, options: options)
        }
        surface.stepNumber = { [weak self] path, direction in
            guard let self, self.isControlVisible(path),
                  let control = self.controls[path], let value = self.values[path],
                  let minimum = control.minimum, let maximum = control.maximum,
                  let step = control.step, step > 0 else { return }
            self.send(path, value: min(maximum, max(minimum, value + Double(direction) * step)))
        }
    }

    private func openControlMenu(path: String, labels: [String], options: [NSNumber]) {
        guard let relay, isControlVisible(path), let control = controls[path], control.remoteEnabled,
              labels.count == options.count, presentedViewController == nil else { return }
        let prompt = UIAlertController(title: control.label, message: nil, preferredStyle: .alert)
        for (label, option) in zip(labels, options) {
            prompt.addAction(UIAlertAction(title: label, style: .default) { [weak self] _ in
                guard let self, self.relay === relay, self.isControlVisible(path) else { return }
                self.send(path, value: option.doubleValue)
            })
        }
        prompt.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        menuPrompt = prompt
        present(prompt, animated: true)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if isMovingFromParent { disconnect() }
    }

    @objc private func didEnterBackground(_ notification: Notification) {
        endSession(whileBackgrounding: true)
    }

    @objc private func audioInterrupted(_ notification: Notification) {
        guard notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt ==
                AVAudioSession.InterruptionType.began.rawValue else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self, self.audio != nil else { return }
            self.disconnect()
        }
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
        shareAcceleration.isEnabled = false
        status.text = "Connecting… Allow Local Network if iOS asks."
        setJoinDeadline(seconds: 10, on: client,
                        message: "Relay connection timed out. Check Local Network access and Wi-Fi.")
        receiveTask = Task { [weak self] in
            do {
                let snapshot = try await client.connect(pairing)
                guard self?.relay === client else { return }
                try await self?.activate(snapshot, on: client)
                while !Task.isCancelled {
                    let event = try await client.nextEvent()
                    guard let self, self.relay === client else { return }
                    switch event {
                    case let .parameter(path, value): self.receiveParameter(path, value: value)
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
                    self.status.text = (error as? LocalInstrumentError)?.message ?? connectionMessage(error)
                }
            }
        }
    }

    private func setJoinDeadline(seconds: UInt64, on client: RemoteRelay, message: String) {
        joinDeadline?.cancel()
        joinDeadline = Task { [weak self] in
            do { try await Task.sleep(nanoseconds: seconds * 1_000_000_000) }
            catch { return }
            guard let self, self.relay === client else { return }
            self.disconnect()
            self.status.text = message
        }
    }

    private enum LocalInstrumentError: Error {
        case revision, audio
        var message: String {
            switch self {
            case .revision: return "Instrument revision differs. Republish the matching DSP or choose Remote Only."
            case .audio: return "Could not start local audio."
            }
        }
    }

    private func activate(_ snapshot: RemoteSnapshot, on client: RemoteRelay) async throws {
        guard let localRevision else {
            install(snapshot, inputs: snapshot.values)
            startMotion(on: client)
            return
        }
        guard snapshot.descriptor.revision == localRevision else { throw LocalInstrumentError.revision }
        status.text = "Connected • preparing local instrument…"
        setJoinDeadline(seconds: 10, on: client,
                        message: "Connected • local instrument preparation timed out.")
        let engine = SHCLocalInstrument()
        audio = engine
        let (description, metadata): (String?, String?) = await withCheckedContinuation { continuation in
            engine.prepare { continuation.resume(returning: ($0, $1)) }
        }
        guard relay === client, !Task.isCancelled else { return }
        guard let description, let metadata,
              let local = try? RemoteDescriptor(json: description) else { throw LocalInstrumentError.audio }
        guard RemoteDescriptor.instrumentRevision(metadata: metadata) == localRevision,
              local.matchesControls(snapshot.descriptor) else { throw LocalInstrumentError.revision }
        status.text = "Connected • starting local audio…"
        setJoinDeadline(seconds: 10, on: client,
                        message: "Connected • local audio startup timed out.")
        let inputs: [String: NSNumber]? = await withCheckedContinuation { continuation in
            engine.start(inputs: Array(snapshot.values.keys)) { continuation.resume(returning: $0) }
        }
        guard relay === client, !Task.isCancelled else { return }
        guard let inputs else { throw LocalInstrumentError.audio }
        install(snapshot, inputs: inputs.mapValues(\.doubleValue))
        for (path, value) in snapshot.values { receiveParameter(path, value: value) }
        startMotion(on: client)
        if let path = controls.values.first(where: \.isMeter)?.address {
            localMeter.isHidden = false
            localMeter.text = "Phone DSP level 0.000 · peak 0.000"
            meterTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self, weak engine] _ in
                engine?.readMeter(path) { [weak self, weak engine] level in
                    guard let self, let engine, self.audio === engine, level.isFinite else { return }
                    let now = ProcessInfo.processInfo.systemUptime
                    if level >= self.localPeak || now - self.localPeakTime > 2 {
                        self.localPeak = level
                        self.localPeakTime = now
                    }
                    self.localMeter.text = String(format: "Phone DSP level %.3f · peak %.3f", level, self.localPeak)
                }
            }
        }
    }

    private func install(_ snapshot: RemoteSnapshot, inputs: [String: Double]) {
        joinDeadline?.cancel()
        joinDeadline = nil
        assignedAcceleration = snapshot.assignedAcceleration
        status.text = snapshot.group.map { mode + " • " + $0 } ?? mode + " • connected"
        for control in snapshot.descriptor.controls where snapshot.group == nil || control.group == snapshot.group {
            let available = control.isMeter
                ? snapshot.meters[control.address] != nil
                : snapshot.values[control.address] != nil
            guard available, control.isMeter || control.remoteEnabled, let metadata = control.shcui else { continue }
            let parts = metadata.split(whereSeparator: \.isWhitespace)
            guard parts.count == 10 else { continue }
            let type = String(parts[1])
            let axes = type == "pad" ? snapshot.descriptor.padAxes(for: control) : nil
            if type == "pad" {
                guard let (x, y) = axes, snapshot.values[x.address] != nil, snapshot.values[y.address] != nil
                else { continue }
            } else if type == "knob" || type == "menu" {
                guard ["nentry", "hslider", "vslider"].contains(control.type) else { continue }
            } else {
                guard type == control.type,
                      ["button", "checkbox", "nentry", "hslider", "vslider", "hbargraph", "vbargraph"].contains(type) else { continue }
            }
            if ["knob", "hslider", "vslider"].contains(type) {
                guard control.remoteEnabled, let minimum = control.minimum, let maximum = control.maximum,
                      minimum.isFinite, maximum.isFinite, maximum > minimum else { continue }
            }
            let numbers = parts.dropFirst(2).compactMap { Int($0) }
            guard numbers.count == 8,
                  numbers[0...3].allSatisfy({ (0...100).contains($0) }),
                  numbers[2] > 0, numbers[3] > 0,
                  numbers[0] + numbers[2] <= 100, numbers[1] + numbers[3] <= 100,
                  numbers[4...7].allSatisfy({ (0...255).contains($0) })
            else { continue }
            let bounds = CGRect(x: CGFloat(numbers[0]) / 100, y: CGFloat(numbers[1]) / 100,
                                width: CGFloat(numbers[2]) / 100, height: CGFloat(numbers[3]) / 100)
            let color = UIColor(red: CGFloat(numbers[4]) / 255, green: CGFloat(numbers[5]) / 255,
                                blue: CGFloat(numbers[6]) / 255, alpha: CGFloat(numbers[7]) / 255)
            let style = control.style?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let wantsMenu = type == "menu" || (["hslider", "vslider", "nentry"].contains(type) && style.hasPrefix("menu"))
            let addedMenu = wantsMenu && surface.addMenu(style: style, parameterType: control.type,
                minimum: control.minimum ?? .nan, maximum: control.maximum ?? .nan,
                label: control.label, address: control.address, layout: bounds, color: color)
            if type == "menu" && !addedMenu { continue }
            let page = String(parts[0])
            if pageAddresses[page] == nil { pageOrder.append(page) }
            pageAddresses[page, default: []].insert(control.address)
            if type == "knob" { knobPaths.insert(control.address) }
            controls[control.address] = control
            if let (x, y) = axes {
                padAxes[control.address] = (x, y)
                for member in [control, x, y] {
                    controls[member.address] = member
                    padByPath[member.address] = control.address
                }
            }
            if !addedMenu {
                surface.addControl(type: type, label: control.label, address: control.address,
                                   layout: bounds, color: color)
            }
        }
        if let first = pageOrder.first { showPage(first) }
        for (path, value) in inputs.merging(snapshot.meters, uniquingKeysWith: { first, _ in first }) {
            update(path, value: value)
        }
        if controls.isEmpty { status.text = "Connected • no supported SHCUI controls" }
    }

    private func isControlVisible(_ address: String) -> Bool {
        guard let selectedPage else { return false }
        return pageAddresses[selectedPage]?.contains(address) == true
    }

    private func showPage(_ page: String) {
        guard let addresses = pageAddresses[page], selectedPage != page else { return }
        // Release touches that started on this phone before hiding their controls.
        for path in heldGates { send(path, value: 0) }
        heldGates.removeAll()
        selectedPage = page
        surface.showControls(addresses: addresses)
        pageButton.isHidden = pageOrder.count < 2
        pageButton.setTitle(page, for: .normal)
        pageButton.menu = UIMenu(children: pageOrder.map { name in
            UIAction(title: name, state: name == page ? .on : .off) { [weak self] _ in
                self?.showPage(name)
            }
        })
    }

    private func startMotion(on client: RemoteRelay) {
        guard shareAcceleration.isOn else { return }
        let axes = Set(assignedAcceleration.values)
        let message = status.text ?? mode
        guard !axes.isEmpty else {
            status.text = message + " • no assigned accelerometer controls"
            return
        }
        guard motion.isAccelerometerAvailable else {
            status.text = message + " • accelerometer unavailable"
            return
        }
        status.text = message + " • sharing accelerometer"
        let interval = 0.034
        let gravity = 9.81
        motion.accelerometerUpdateInterval = interval
        motion.startAccelerometerUpdates()
        motionTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            guard let self, self.relay === client, self.motionWrite == nil,
                  let data = self.motion.accelerometerData, self.lastMotionReading != data.timestamp else { return }
            self.lastMotionReading = data.timestamp
            let raw = data.acceleration
            let x = axes.contains(0) ? raw.x * gravity : 0
            let y = axes.contains(1) ? raw.y * gravity : 0
            let z = axes.contains(2) ? raw.z * gravity : 0
            self.motionWrite = Task { [weak self] in
                guard !Task.isCancelled, self?.relay === client else { return }
                defer { if self?.relay === client { self?.motionWrite = nil } }
                try? await client.acceleration(x: x, y: y, z: z)
            }
        }
    }

    private func update(_ path: String, value: Double) {
        guard let control = controls[path] else { return }
        values[path] = value
        surface.showValue(value, minimum: control.minimum ?? 0, maximum: control.maximum ?? 1, address: path)
        if let gate = padByPath[path], let (x, y) = padAxes[gate], let gateValue = values[gate],
           let xValue = normalized(x), let yValue = normalized(y) {
            surface.showPad(gate: gateValue, x: xValue, y: yValue, address: gate)
        }
    }

    private func normalized(_ control: RemoteControl) -> Double? {
        guard let raw = values[control.address], let min = control.minimum, let max = control.maximum else { return nil }
        return Swift.min(1, Swift.max(0, (raw - min) / (max - min)))
    }

    private func receiveParameter(_ path: String, value: Double) {
        guard Float(value).isFinite else { return }
        if assignedAcceleration[path] != nil {
            audio?.write(Float(value), address: path)
            update(path, value: value)
            return
        }
        guard let control = controls[path] else { return }
        // Shared numeric settings follow the host. Remote gates never trigger phone audio.
        if ["nentry", "hslider", "vslider"].contains(control.type), padByPath[path] == nil, values[path] != value {
            audio?.write(Float(value), address: path)
        }
        update(path, value: value)
    }

    private func send(_ path: String, value: Double) {
        guard let relay, assignedAcceleration[path] == nil,
              let control = controls[path], control.remoteEnabled, !control.isMeter, Float(value).isFinite else { return }
        audio?.write(Float(value), address: path)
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
        joinDeadline?.cancel()
        joinDeadline = nil
        lastWrite?.cancel()
        lastWrite = nil
        motionTimer?.invalidate()
        motionTimer = nil
        motion.stopAccelerometerUpdates()
        motionWrite?.cancel()
        motionWrite = nil
        lastMotionReading = nil
        assignedAcceleration.removeAll()
        shareAcceleration.isEnabled = true
        meterTimer?.invalidate()
        meterTimer = nil
        localPeak = 0
        localPeakTime = 0
        localMeter.isHidden = true
        audio?.stop()
        audio = nil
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
        padAxes.removeAll()
        padByPath.removeAll()
        heldGates.removeAll()
        pageAddresses.removeAll()
        pageOrder.removeAll()
        knobPaths.removeAll()
        selectedPage = nil
        menuPrompt?.dismiss(animated: false)
        menuPrompt = nil
        pageButton.menu = nil
        pageButton.isHidden = true
        surface.clear()
        status.text = idleStatus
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
