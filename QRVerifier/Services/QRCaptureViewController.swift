import UIKit
import AVFoundation

protocol QRCaptureDelegate: AnyObject {
    func qrCapture(_ controller: QRCaptureViewController, didScan code: String)
}

final class QRCaptureViewController: UIViewController {

    weak var delegate: QRCaptureDelegate?

    private let captureSession = AVCaptureSession()
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private let metadataQueue = DispatchQueue(label: "qr.metadata.queue")
    private var errorLabel: UILabel?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        configureSession()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        startSessionIfNeeded()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if captureSession.isRunning {
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                self?.captureSession.stopRunning()
            }
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.layer.bounds
    }

    private func configureSession() {
        guard let device = AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: device),
              captureSession.canAddInput(input) else {
            showError(Strings.Camera.unavailable)
            return
        }
        captureSession.addInput(input)

        let metadataOutput = AVCaptureMetadataOutput()
        guard captureSession.canAddOutput(metadataOutput) else {
            showError(Strings.Camera.scannerInitFailed)
            return
        }
        captureSession.addOutput(metadataOutput)

        metadataOutput.setMetadataObjectsDelegate(self, queue: metadataQueue)

        let desiredTypes: [AVMetadataObject.ObjectType] = [
            .qr,
            .ean13,
            .ean8,
            .upce,
            .code128,
            .code39,
            .code93,
            .pdf417,
            .dataMatrix,
            .itf14
        ]
        let supported = Set(metadataOutput.availableMetadataObjectTypes)
        metadataOutput.metadataObjectTypes = desiredTypes.filter(supported.contains)

        let preview = AVCaptureVideoPreviewLayer(session: captureSession)
        preview.videoGravity = .resizeAspectFill
        preview.frame = view.layer.bounds
        view.layer.addSublayer(preview)
        self.previewLayer = preview
    }

    private func startSessionIfNeeded() {
        guard !captureSession.isRunning else { return }

        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                self?.captureSession.startRunning()
            }
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                guard granted else {
                    DispatchQueue.main.async {
                        self?.showError(Strings.Camera.permissionDenied)
                    }
                    return
                }
                DispatchQueue.global(qos: .userInitiated).async {
                    self?.captureSession.startRunning()
                }
            }
        case .denied, .restricted:
            showError(Strings.Camera.permissionEnableInSettings)
        @unknown default:
            showError(Strings.Camera.unknownAuthState)
        }
    }

    func resume() {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self, !self.captureSession.isRunning else { return }
            self.captureSession.startRunning()
        }
    }

    private func showError(_ message: String) {
        if let errorLabel {
            errorLabel.text = message
            return
        }
        let label = UILabel()
        label.text = message
        label.textColor = .white
        label.textAlignment = .center
        label.numberOfLines = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            label.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            label.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
        ])
        errorLabel = label
    }
}

extension QRCaptureViewController: AVCaptureMetadataOutputObjectsDelegate {
    func metadataOutput(_ output: AVCaptureMetadataOutput,
                        didOutput metadataObjects: [AVMetadataObject],
                        from connection: AVCaptureConnection) {
        guard let first = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
              let value = first.stringValue else { return }

        captureSession.stopRunning()

        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            self.delegate?.qrCapture(self, didScan: value)
        }
    }
}
