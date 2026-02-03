import UIKit
import ARKit

final class FaceScanViewController: UIViewController, ARSCNViewDelegate {
    private let sceneView = ARSCNView()
    private let captureButton = UIButton(type: .system)
    private let closeButton = UIButton(type: .system)
    private let hintLabel = UILabel()
    private let statusStack = UIStackView()
    private let lightingStatusLabel = UILabel()
    private let distanceStatusLabel = UILabel()
    private let livenessStatusLabel = UILabel()
    private let ciContext = CIContext()

    var onCapture: ((UIImage) -> Void)?

    private var hasBlink = false
    private var hasTurned = false
    private var lastEyeBlinkValue: Float = 0
    private var isLightingOk = false
    private var isDistanceOk = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        setupLayout()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        guard ARFaceTrackingConfiguration.isSupported else { return }
        let configuration = ARFaceTrackingConfiguration()
        configuration.isLightEstimationEnabled = true
        resetChecks()
        sceneView.session.run(configuration, options: [.resetTracking, .removeExistingAnchors])
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        sceneView.session.pause()
    }

    private func setupLayout() {
        sceneView.delegate = self
        sceneView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(sceneView)

        hintLabel.text = "Следуйте подсказкам: моргните и поверните голову."
        hintLabel.textColor = .white
        hintLabel.numberOfLines = 0
        hintLabel.textAlignment = .center
        hintLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(hintLabel)

        statusStack.axis = .vertical
        statusStack.spacing = 6
        statusStack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(statusStack)

        configureStatusLabel(lightingStatusLabel, text: "Освещение: —")
        configureStatusLabel(distanceStatusLabel, text: "Расстояние: —")
        configureStatusLabel(livenessStatusLabel, text: "Живость: —")

        statusStack.addArrangedSubview(lightingStatusLabel)
        statusStack.addArrangedSubview(distanceStatusLabel)
        statusStack.addArrangedSubview(livenessStatusLabel)

        captureButton.setTitle("Сделать скан", for: .normal)
        captureButton.tintColor = .white
        captureButton.backgroundColor = Theme.accent.withAlphaComponent(0.9)
        captureButton.layer.cornerRadius = 16
        captureButton.addTarget(self, action: #selector(captureTapped), for: .touchUpInside)
        captureButton.isEnabled = false
        captureButton.alpha = 0.6
        captureButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(captureButton)

        closeButton.setTitle("Закрыть", for: .normal)
        closeButton.tintColor = .white
        closeButton.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(closeButton)

        NSLayoutConstraint.activate([
            sceneView.topAnchor.constraint(equalTo: view.topAnchor),
            sceneView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            sceneView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            sceneView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            hintLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            hintLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            hintLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),

            statusStack.topAnchor.constraint(equalTo: hintLabel.bottomAnchor, constant: 12),
            statusStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            statusStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),

            captureButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -20),
            captureButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            captureButton.widthAnchor.constraint(equalToConstant: 180),
            captureButton.heightAnchor.constraint(equalToConstant: 44),

            closeButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            closeButton.centerYAnchor.constraint(equalTo: captureButton.centerYAnchor)
        ])
    }

    @objc private func captureTapped() {
        guard captureButton.isEnabled else {
            hintLabel.text = "Завершите проверку: моргните и поверните голову."
            return
        }
        captureSnapshot()
    }

    @objc private func closeTapped() {
        dismiss(animated: true)
    }

    private func captureSnapshot() {
        if let image = captureCameraImage() {
            onCapture?(image)
        } else {
            onCapture?(sceneView.snapshot())
        }
        dismiss(animated: true)
    }

    private func captureCameraImage() -> UIImage? {
        guard let frame = sceneView.session.currentFrame else { return nil }
        let orientation = currentExifOrientation()
        let ciImage = CIImage(cvPixelBuffer: frame.capturedImage).oriented(orientation)
        guard let cgImage = ciContext.createCGImage(ciImage, from: ciImage.extent) else { return nil }
        return UIImage(cgImage: cgImage, scale: UIScreen.main.scale, orientation: .up)
    }

    private func currentExifOrientation() -> CGImagePropertyOrientation {
        let orientation = view.window?.windowScene?.interfaceOrientation ?? .portrait
        switch orientation {
        case .portrait:
            return .right
        case .portraitUpsideDown:
            return .left
        case .landscapeLeft:
            return .up
        case .landscapeRight:
            return .down
        default:
            return .right
        }
    }

    private func configureStatusLabel(_ label: UILabel, text: String) {
        label.text = text
        label.textColor = .white
        label.font = UIFont.preferredFont(forTextStyle: .footnote)
    }

    private func updateCaptureButton() {
        let ready = isLightingOk && isDistanceOk && hasBlink && hasTurned
        captureButton.isEnabled = ready
        captureButton.alpha = ready ? 1.0 : 0.6
        if ready {
            hintLabel.text = "Проверка пройдена. Нажмите «Сделать скан»."
        }
    }

    private func resetChecks() {
        hasBlink = false
        hasTurned = false
        lastEyeBlinkValue = 0
        isLightingOk = false
        isDistanceOk = false
        lightingStatusLabel.text = "Освещение: —"
        distanceStatusLabel.text = "Расстояние: —"
        livenessStatusLabel.text = "Живость: моргните и поверните голову."
        updateCaptureButton()
    }

    // MARK: - ARSCNViewDelegate

    func renderer(_ renderer: SCNSceneRenderer, nodeFor anchor: ARAnchor) -> SCNNode? {
        guard let device = sceneView.device,
              let geometry = ARSCNFaceGeometry(device: device) else {
            return nil
        }
        geometry.firstMaterial?.fillMode = .lines
        geometry.firstMaterial?.diffuse.contents = Theme.accent
        geometry.firstMaterial?.lightingModel = .constant
        geometry.firstMaterial?.transparency = 0.85
        let node = SCNNode(geometry: geometry)
        return node
    }

    func renderer(_ renderer: SCNSceneRenderer, didUpdate node: SCNNode, for anchor: ARAnchor) {
        guard let faceAnchor = anchor as? ARFaceAnchor,
              let geometry = node.geometry as? ARSCNFaceGeometry else {
            return
        }
        geometry.update(from: faceAnchor.geometry)
        updateStatus(faceAnchor: faceAnchor, node: node)
    }

    private func updateStatus(faceAnchor: ARFaceAnchor, node: SCNNode) {
        let blinkLeft = faceAnchor.blendShapes[.eyeBlinkLeft]?.floatValue ?? 0
        let blinkRight = faceAnchor.blendShapes[.eyeBlinkRight]?.floatValue ?? 0
        let blinkValue = min(blinkLeft, blinkRight)
        if blinkValue > 0.6 && lastEyeBlinkValue <= 0.3 {
            hasBlink = true
        }
        lastEyeBlinkValue = blinkValue

        let yaw = node.eulerAngles.y
        if abs(yaw) > 0.25 {
            hasTurned = true
        }

        let intensity = sceneView.session.currentFrame?.lightEstimate?.ambientIntensity
        let lightingOk = (intensity ?? 0) > 300
        let distanceZ = abs(faceAnchor.transform.columns.3.z)
        let distanceOk = (0.2...0.7).contains(distanceZ)

        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.isLightingOk = lightingOk
            self.isDistanceOk = distanceOk

            if let intensity {
                self.lightingStatusLabel.text = lightingOk ? "Освещение: OK" : "Освещение: мало света"
            } else {
                self.lightingStatusLabel.text = "Освещение: —"
            }

            if distanceZ < 0.2 {
                self.distanceStatusLabel.text = "Расстояние: слишком близко"
            } else if distanceZ > 0.7 {
                self.distanceStatusLabel.text = "Расстояние: слишком далеко"
            } else {
                self.distanceStatusLabel.text = "Расстояние: OK"
            }

            if self.hasBlink && self.hasTurned {
                self.livenessStatusLabel.text = "Живость: OK"
            } else if self.hasBlink {
                self.livenessStatusLabel.text = "Живость: поверните голову"
            } else if self.hasTurned {
                self.livenessStatusLabel.text = "Живость: моргните"
            } else {
                self.livenessStatusLabel.text = "Живость: моргните и поверните голову"
            }

            self.updateCaptureButton()
        }
    }
}
