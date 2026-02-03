//
//  ViewController.swift
//  SkinsAI
//
//  Created by Manarbek Bibit on 02.02.2026.
//

import UIKit
import CoreImage
import CoreImage.CIFilterBuiltins
import Vision
import ARKit

final class ViewController: UIViewController, UIImagePickerControllerDelegate, UINavigationControllerDelegate {

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()

    private let headerLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let disclaimerLabel = UILabel()

    private let heroCard = UIView()
    private let heroStack = UIStackView()
    private let heroIconBadge = UIView()
    private let heroIcon = UIImageView()

    private let choosePhotoButton = UIButton(type: .system)
    private let scanFaceButton = UIButton(type: .system)
    private let requirementsLabel = UILabel()
    private let previewContainer = UIView()
    private let imagePreview = UIImageView()

    private let analyzeButton = UIButton(type: .system)
    private let progressSection = UIStackView()
    private let progressIndicator = CircularProgressView()
    private let progressStepsStack = UIStackView()
    private let aiSummaryLabel = UILabel()
    private let infoButton = UIButton(type: .system)
    private let resultsButton = UIButton(type: .system)
    private let analysisStatusLabel = UILabel()
    private let analysisActivity = UIActivityIndicatorView(style: .medium)
    private let progressTitles = [
        "Загрузка изображения",
        "Детекция лица",
        "Анализ покраснений",
        "Анализ текстуры",
        "Формирование рекомендаций"
    ]
    private var progressRows: [(UILabel, UIImageView)] = []

    private let analysisQueue = DispatchQueue(label: "skinsai.analysis", qos: .userInitiated)
    private let ciContext = CIContext()
    private var analysisTimer: Timer?
    private var analysisStep: Int = 0
    private var analysisToken: UUID?
    private var analysisResult: AnalysisResult?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.screenBackground
        view.tintColor = Theme.accent
        setupLayout()
        configureStaticContent()
    }
}

private extension ViewController {
    func setupLayout() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        contentStack.axis = .vertical
        contentStack.spacing = 24
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentStack)
        NSLayoutConstraint.activate([
            contentStack.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: 20),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor, constant: 20),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor, constant: -20),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -30),
            contentStack.widthAnchor.constraint(equalTo: scrollView.widthAnchor, constant: -40)
        ])

        let headerStack = UIStackView(arrangedSubviews: [headerLabel, subtitleLabel, disclaimerLabel])
        headerStack.axis = .vertical
        headerStack.spacing = 6
        contentStack.addArrangedSubview(headerStack)

        heroStack.axis = .vertical
        heroStack.spacing = 12
        heroStack.alignment = .center
        heroStack.translatesAutoresizingMaskIntoConstraints = false

        heroCard.addSubview(heroStack)
        contentStack.addArrangedSubview(heroCard)

        NSLayoutConstraint.activate([
            heroStack.topAnchor.constraint(equalTo: heroCard.topAnchor, constant: 20),
            heroStack.leadingAnchor.constraint(equalTo: heroCard.leadingAnchor, constant: 16),
            heroStack.trailingAnchor.constraint(equalTo: heroCard.trailingAnchor, constant: -16),
            heroStack.bottomAnchor.constraint(equalTo: heroCard.bottomAnchor, constant: -20)
        ])

        let photoButtonsStack = UIStackView(arrangedSubviews: [scanFaceButton, choosePhotoButton])
        photoButtonsStack.axis = .vertical
        photoButtonsStack.spacing = 10
        photoButtonsStack.distribution = .fillEqually

        heroStack.addArrangedSubview(heroIconBadge)
        heroStack.addArrangedSubview(photoButtonsStack)
        heroStack.addArrangedSubview(requirementsLabel)

        NSLayoutConstraint.activate([
            photoButtonsStack.widthAnchor.constraint(equalTo: heroStack.widthAnchor),
            requirementsLabel.widthAnchor.constraint(equalTo: heroStack.widthAnchor)
        ])

        contentStack.addArrangedSubview(previewContainer)

        let analysisStatusStack = UIStackView(arrangedSubviews: [analysisActivity, analysisStatusLabel])
        analysisStatusStack.axis = .horizontal
        analysisStatusStack.spacing = 8
        analysisStatusStack.alignment = .center

        let aiSummaryStack = UIStackView(arrangedSubviews: [aiSummaryLabel, infoButton])
        aiSummaryStack.axis = .horizontal
        aiSummaryStack.spacing = 6
        aiSummaryStack.alignment = .firstBaseline

        let analysisSection = UIStackView(arrangedSubviews: [analyzeButton, analysisStatusStack, progressSection, aiSummaryStack, resultsButton])
        analysisSection.axis = .vertical
        analysisSection.spacing = 12
        contentStack.addArrangedSubview(makeSection(title: "Анализ", content: analysisSection))
    }

    func configureStaticContent() {
        headerLabel.text = "SkinsAI"
        headerLabel.font = Theme.h1()
        headerLabel.textColor = .label

        subtitleLabel.text = "Анализ кожи на основе фото · образовательный формат"
        subtitleLabel.font = Theme.body()
        subtitleLabel.textColor = Theme.secondaryText
        subtitleLabel.numberOfLines = 0

        disclaimerLabel.text = "Сервис не ставит медицинский диагноз и не заменяет консультацию дерматолога."
        disclaimerLabel.font = Theme.caption()
        disclaimerLabel.textColor = Theme.secondaryText
        disclaimerLabel.numberOfLines = 0

        heroCard.backgroundColor = Theme.cardBackground
        heroCard.layer.cornerRadius = 20
        heroCard.layer.shadowColor = UIColor.black.withAlphaComponent(0.08).cgColor
        heroCard.layer.shadowOpacity = 1
        heroCard.layer.shadowRadius = 12
        heroCard.layer.shadowOffset = CGSize(width: 0, height: 6)

        heroIconBadge.backgroundColor = Theme.accentSoft
        heroIconBadge.layer.cornerRadius = 28
        heroIconBadge.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            heroIconBadge.widthAnchor.constraint(equalToConstant: 56),
            heroIconBadge.heightAnchor.constraint(equalToConstant: 56)
        ])

        heroIcon.image = UIImage(systemName: "faceid")
        heroIcon.tintColor = Theme.accent
        heroIcon.contentMode = .scaleAspectFit
        heroIcon.translatesAutoresizingMaskIntoConstraints = false
        heroIconBadge.addSubview(heroIcon)
        NSLayoutConstraint.activate([
            heroIcon.centerXAnchor.constraint(equalTo: heroIconBadge.centerXAnchor),
            heroIcon.centerYAnchor.constraint(equalTo: heroIconBadge.centerYAnchor),
            heroIcon.widthAnchor.constraint(equalToConstant: 28),
            heroIcon.heightAnchor.constraint(equalToConstant: 28)
        ])

        scanFaceButton.setTitle("Сканировать лицо", for: .normal)
        scanFaceButton.addTarget(self, action: #selector(scanFace), for: .touchUpInside)
        stylePrimaryButton(scanFaceButton)

        choosePhotoButton.setTitle("Выбрать фото", for: .normal)
        choosePhotoButton.addTarget(self, action: #selector(selectPhoto), for: .touchUpInside)
        styleSecondaryButton(choosePhotoButton)

        requirementsLabel.text = "Хорошее освещение · лицо в кадре · до 10 МБ"
        requirementsLabel.font = Theme.caption()
        requirementsLabel.textColor = Theme.secondaryText
        requirementsLabel.numberOfLines = 0
        requirementsLabel.textAlignment = .center

        previewContainer.backgroundColor = Theme.cardBackground
        previewContainer.layer.cornerRadius = 20
        previewContainer.layer.shadowColor = UIColor.black.withAlphaComponent(0.08).cgColor
        previewContainer.layer.shadowOpacity = 1
        previewContainer.layer.shadowRadius = 12
        previewContainer.layer.shadowOffset = CGSize(width: 0, height: 6)
        previewContainer.translatesAutoresizingMaskIntoConstraints = false
        previewContainer.heightAnchor.constraint(equalToConstant: 220).isActive = true
        previewContainer.isHidden = true

        imagePreview.backgroundColor = UIColor.systemGray6
        imagePreview.layer.cornerRadius = 20
        imagePreview.clipsToBounds = true
        imagePreview.contentMode = .scaleAspectFill
        imagePreview.translatesAutoresizingMaskIntoConstraints = false
        imagePreview.isHidden = true
        previewContainer.addSubview(imagePreview)
        NSLayoutConstraint.activate([
            imagePreview.topAnchor.constraint(equalTo: previewContainer.topAnchor),
            imagePreview.bottomAnchor.constraint(equalTo: previewContainer.bottomAnchor),
            imagePreview.leadingAnchor.constraint(equalTo: previewContainer.leadingAnchor),
            imagePreview.trailingAnchor.constraint(equalTo: previewContainer.trailingAnchor)
        ])

        analyzeButton.setTitle("Запустить анализ", for: .normal)
        analyzeButton.addTarget(self, action: #selector(startAnalysis), for: .touchUpInside)
        analyzeButton.isEnabled = false
        stylePrimaryButton(analyzeButton)

        aiSummaryLabel.font = Theme.caption()
        aiSummaryLabel.textColor = Theme.secondaryText
        aiSummaryLabel.numberOfLines = 0
        aiSummaryLabel.text = "Образовательный формат. Подробнее в справке."

        infoButton.setImage(UIImage(systemName: "info.circle"), for: .normal)
        infoButton.tintColor = Theme.secondaryText
        infoButton.addTarget(self, action: #selector(showInfo), for: .touchUpInside)

        resultsButton.setTitle("Посмотреть результаты", for: .normal)
        resultsButton.addTarget(self, action: #selector(showResults), for: .touchUpInside)
        resultsButton.isEnabled = false
        resultsButton.isHidden = true
        styleSecondaryButton(resultsButton)

        analysisStatusLabel.text = "Готово к анализу"
        analysisStatusLabel.font = Theme.caption()
        analysisStatusLabel.textColor = Theme.secondaryText
        analysisActivity.hidesWhenStopped = true

        progressSection.axis = .vertical
        progressSection.spacing = 12
        progressSection.alignment = .center

        progressIndicator.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            progressIndicator.widthAnchor.constraint(equalToConstant: 90),
            progressIndicator.heightAnchor.constraint(equalToConstant: 90)
        ])

        progressStepsStack.axis = .vertical
        progressStepsStack.spacing = 8
        progressStepsStack.alignment = .leading

        let progressContainer = UIStackView(arrangedSubviews: [progressIndicator, progressStepsStack])
        progressContainer.axis = .horizontal
        progressContainer.spacing = 16
        progressContainer.alignment = .center
        progressSection.addArrangedSubview(progressContainer)

        progressRows = progressTitles.map { title in
            let label = UILabel()
            label.text = title
            label.font = Theme.body()
            label.textColor = Theme.secondaryText

            let icon = UIImageView(image: UIImage(systemName: "circle"))
            icon.tintColor = Theme.line
            icon.setContentHuggingPriority(.required, for: .horizontal)

            let row = UIStackView(arrangedSubviews: [icon, label])
            row.axis = .horizontal
            row.spacing = 8
            progressStepsStack.addArrangedSubview(row)
            return (label, icon)
        }

    }
}

private extension ViewController {
    @objc func selectPhoto() {
        let picker = UIImagePickerController()
        picker.delegate = self
        picker.sourceType = .photoLibrary
        present(picker, animated: true)
    }

    @objc func scanFace() {
        if ARFaceTrackingConfiguration.isSupported {
            let controller = FaceScanViewController()
            controller.modalPresentationStyle = .fullScreen
            controller.onCapture = { [weak self] image in
                self?.applySelectedImage(image)
            }
            present(controller, animated: true)
            return
        }

        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            presentAlert(title: "Камера недоступна", message: "На этом устройстве нельзя открыть камеру.")
            return
        }
        let picker = UIImagePickerController()
        picker.delegate = self
        picker.sourceType = .camera
        picker.cameraDevice = .front
        present(picker, animated: true)
    }

    @objc func startAnalysis() {
        guard let image = imagePreview.image else { return }
        analyzeButton.isEnabled = false
        resultsButton.isEnabled = false
        resultsButton.isHidden = true
        analysisStatusLabel.text = "Подготовка анализа..."
        analysisActivity.startAnimating()
        analysisResult = nil
        analysisStep = 0
        progressIndicator.setProgress(0, animated: false)
        progressRows.forEach { row in
            row.1.image = UIImage(systemName: "circle")
            row.1.tintColor = Theme.line
            row.0.textColor = Theme.secondaryText
            row.0.font = Theme.body()
        }
        analysisTimer?.invalidate()
        triggerHaptic(style: .soft)

        let token = UUID()
        analysisToken = token

        analysisQueue.async { [weak self] in
            guard let self else { return }
            let prep = self.prepareImageForAI(image)
            DispatchQueue.main.async {
                guard self.analysisToken == token else { return }
                guard let prep else {
                    self.resetAnalysisUI()
                    self.presentAlert(title: "Лицо не найдено", message: "Пожалуйста, сделайте снимок с полностью видимым лицом.")
                    return
                }
                if !prep.warnings.isEmpty {
                    self.presentAlert(title: "Качество снимка", message: prep.warnings.joined(separator: " "))
                }
            }

            guard let prep else { return }
            let result = self.computeAnalysis(for: prep.image, aiNotes: prep.warnings)
            DispatchQueue.main.async {
                guard self.analysisToken == token else { return }
                self.analysisResult = result
                if self.analysisStep >= self.progressRows.count {
                    self.applyAnalysisResult(result, image: image)
                }
            }
        }

        analysisTimer = Timer.scheduledTimer(withTimeInterval: 0.8, repeats: true) { [weak self] timer in
            self?.advanceAnalysis(timer: timer, image: image)
        }
    }

    @objc func showResults() {
        tabBarController?.selectedIndex = 1
        clearCurrentScan()
    }

    func advanceAnalysis(timer: Timer, image: UIImage) {
        guard analysisStep < progressRows.count else {
            timer.invalidate()
            analysisTimer = nil
            if let result = analysisResult {
                applyAnalysisResult(result, image: image)
            }
            return
        }
        analysisStatusLabel.text = "Шаг: \(progressTitles[analysisStep])"
        let label = progressRows[analysisStep].0
        let icon = progressRows[analysisStep].1
        label.textColor = Theme.accent
        label.font = UIFont.systemFont(ofSize: 16, weight: .semibold)
        icon.image = UIImage(systemName: "checkmark.circle.fill")
        icon.tintColor = Theme.accent
        let progressValue = Float(analysisStep + 1) / Float(max(progressRows.count, 1))
        progressIndicator.setProgress(progressValue, animated: true)
        analysisStep += 1
    }

    private func applyAnalysisResult(_ result: AnalysisResult, image: UIImage) {
        aiSummaryLabel.text = aiSummaryText(notes: result.aiNotes)
        analyzeButton.isEnabled = true
        resultsButton.isHidden = false
        resultsButton.isEnabled = true
        analysisStatusLabel.text = "Анализ завершён"
        analysisActivity.stopAnimating()
        triggerHaptic(notification: .success)

        let entry = AnalysisEntry(date: Date(), image: image, thumbnail: makeThumbnail(from: image), result: result)
        AnalysisStore.shared.addEntry(entry)
    }
}

private extension ViewController {
    private func computeAnalysis(for image: UIImage, aiNotes: [String]) -> AnalysisResult {
        guard let ciImage = CIImage(image: image) else {
            return AnalysisResult(redness: 0.0, texture: 0.0, heatmap: nil, recommendations: defaultRecommendations(), aiNotes: aiNotes)
        }

        let mean = meanColor(from: ciImage)
        let rednessValue = rednessScore(red: mean.r, green: mean.g, blue: mean.b)
        let edges = edgeImage(from: ciImage)
        let textureValue = meanIntensity(from: edges)
        let heatmap = heatmapImage(from: edges, originalSize: image.size, scale: image.scale)

        let recommendations = buildRecommendations(redness: rednessValue, texture: textureValue)
        return AnalysisResult(redness: rednessValue, texture: textureValue, heatmap: heatmap, recommendations: recommendations, aiNotes: aiNotes)
    }

    func meanColor(from image: CIImage) -> (r: CGFloat, g: CGFloat, b: CGFloat) {
        let extent = image.extent
        let filter = CIFilter.areaAverage()
        filter.inputImage = image
        filter.extent = extent
        guard let output = filter.outputImage else { return (0, 0, 0) }

        var pixel = [UInt8](repeating: 0, count: 4)
        ciContext.render(output,
                         toBitmap: &pixel,
                         rowBytes: 4,
                         bounds: CGRect(x: 0, y: 0, width: 1, height: 1),
                         format: .RGBA8,
                         colorSpace: CGColorSpaceCreateDeviceRGB())

        return (CGFloat(pixel[0]) / 255.0, CGFloat(pixel[1]) / 255.0, CGFloat(pixel[2]) / 255.0)
    }

    func edgeImage(from image: CIImage) -> CIImage {
        let filter = CIFilter.edges()
        filter.inputImage = image
        filter.intensity = 6.0
        return filter.outputImage ?? image
    }

    func meanIntensity(from image: CIImage) -> CGFloat {
        let filter = CIFilter.areaAverage()
        filter.inputImage = image
        filter.extent = image.extent
        guard let output = filter.outputImage else { return 0 }

        var pixel = [UInt8](repeating: 0, count: 4)
        ciContext.render(output,
                         toBitmap: &pixel,
                         rowBytes: 4,
                         bounds: CGRect(x: 0, y: 0, width: 1, height: 1),
                         format: .RGBA8,
                         colorSpace: CGColorSpaceCreateDeviceRGB())
        let intensity = (CGFloat(pixel[0]) + CGFloat(pixel[1]) + CGFloat(pixel[2])) / (3.0 * 255.0)
        return min(max(intensity, 0), 1)
    }

    func heatmapImage(from edges: CIImage, originalSize: CGSize, scale: CGFloat) -> UIImage? {
        let filter = CIFilter.falseColor()
        filter.inputImage = edges
        filter.color0 = CIColor(red: 0.2, green: 0.6, blue: 0.2)
        filter.color1 = CIColor(red: 0.9, green: 0.2, blue: 0.1)

        guard let output = filter.outputImage,
              let cgImage = ciContext.createCGImage(output, from: output.extent) else {
            return nil
        }
        return UIImage(cgImage: cgImage, scale: scale, orientation: .up)
    }

    func prepareImageForAI(_ image: UIImage) -> (image: UIImage, warnings: [String])? {
        guard let cgImage = image.cgImage else { return nil }
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        let request = VNDetectFaceRectanglesRequest()
        do {
            try handler.perform([request])
        } catch {
            return nil
        }

        guard let observations = request.results, !observations.isEmpty else { return nil }
        let largest = observations.max {
            ($0.boundingBox.width * $0.boundingBox.height) < ($1.boundingBox.width * $1.boundingBox.height)
        }
        guard let faceRect = largest?.boundingBox else { return nil }

        let cropRect = expandedRect(faceRect, in: image.size, expansion: 0.2)
        guard let cropped = cropImage(image, to: cropRect) else { return nil }

        var warnings: [String] = []
        if let ciImage = CIImage(image: cropped) {
            let sharpness = meanIntensity(from: edgeImage(from: ciImage))
            if sharpness < 0.05 {
                warnings.append("Снимок может быть размытым. Для точности используйте хорошее освещение.")
            }
        }
        return (cropped, warnings)
    }

    func expandedRect(_ boundingBox: CGRect, in imageSize: CGSize, expansion: CGFloat) -> CGRect {
        let width = boundingBox.width * imageSize.width
        let height = boundingBox.height * imageSize.height
        let x = boundingBox.minX * imageSize.width
        let y = (1 - boundingBox.maxY) * imageSize.height

        var rect = CGRect(x: x, y: y, width: width, height: height)
        let expandW = rect.width * expansion
        let expandH = rect.height * expansion
        rect = rect.insetBy(dx: -expandW, dy: -expandH)

        rect.origin.x = max(rect.origin.x, 0)
        rect.origin.y = max(rect.origin.y, 0)
        rect.size.width = min(rect.size.width, imageSize.width - rect.origin.x)
        rect.size.height = min(rect.size.height, imageSize.height - rect.origin.y)
        return rect
    }

    func cropImage(_ image: UIImage, to rect: CGRect) -> UIImage? {
        guard let cgImage = image.cgImage else { return nil }
        let scale = image.scale
        let scaledRect = CGRect(
            x: rect.origin.x * scale,
            y: rect.origin.y * scale,
            width: rect.size.width * scale,
            height: rect.size.height * scale
        )
        guard let cropped = cgImage.cropping(to: scaledRect) else { return nil }
        return UIImage(cgImage: cropped, scale: image.scale, orientation: image.imageOrientation)
    }

    func rednessScore(red: CGFloat, green: CGFloat, blue: CGFloat) -> CGFloat {
        let dominance = red - (green + blue) / 2.0
        let normalized = (dominance + 0.15) * 1.4
        return min(max(normalized, 0), 1)
    }

    private func buildRecommendations(redness: CGFloat, texture: CGFloat) -> Recommendations {
        var immediate: [String] = []
        var daily: [String] = []
        var weekly: [String] = []
        var lifestyle: [String] = []

        if redness > 0.65 {
            immediate.append("При выраженном воспалении обратитесь к дерматологу.")
            immediate.append("Избегайте агрессивных скрабов и спиртовых лосьонов.")
        } else if redness > 0.35 {
            immediate.append("При усилении воспалений запишитесь к специалисту.")
        }

        daily.append("Используйте мягкое очищающее средство утром и вечером.")
        daily.append("Наносите увлажняющий крем после умывания.")
        if redness > 0.5 {
            daily.append("Добавьте средство с ниацинамидом для снижения покраснений.")
        }

        weekly.append("Добавьте мягкое AHA/BHA‑отшелушивание 1 раз в неделю.")
        if texture > 0.55 {
            weekly.append("Следите за регулярностью смены наволочки и полотенец.")
        }

        lifestyle.append("Старайтесь не трогать лицо руками в течение дня.")
        lifestyle.append("Следите за режимом сна и уровнем стресса.")
        lifestyle.append("При появлении боли или резкого ухудшения обратитесь к врачу.")

        return Recommendations(immediate: immediate, daily: daily, weekly: weekly, lifestyle: lifestyle)
    }

    private func defaultRecommendations() -> Recommendations {
        Recommendations(
            immediate: ["При выраженном воспалении обратитесь к дерматологу."],
            daily: ["Используйте мягкое очищающее средство утром и вечером."],
            weekly: ["Добавьте мягкое AHA/BHA‑отшелушивание 1 раз в неделю."],
            lifestyle: ["Следите за режимом сна и уровнем стресса."]
        )
    }
}

private extension ViewController {
    func makeThumbnail(from image: UIImage) -> UIImage {
        let targetSize = CGSize(width: 56, height: 56)
        let renderer = UIGraphicsImageRenderer(size: targetSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }
    }

    func normalizedImage(_ image: UIImage) -> UIImage {
        guard image.imageOrientation != .up else { return image }
        let renderer = UIGraphicsImageRenderer(size: image.size)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
    }
}

private extension ViewController {
    func makeSection(title: String, content: UIView) -> UIView {
        let container = UIStackView()
        container.axis = .vertical
        container.spacing = 12

        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = Theme.h2()
        titleLabel.textColor = .label
        container.addArrangedSubview(titleLabel)
        container.addArrangedSubview(content)
        return container
    }

    func stylePrimaryButton(_ button: UIButton) {
        button.backgroundColor = Theme.accent
        button.setTitleColor(.white, for: .normal)
        button.layer.cornerRadius = 16
        button.titleLabel?.font = Theme.body()
        button.heightAnchor.constraint(equalToConstant: 48).isActive = true
    }

    func styleSecondaryButton(_ button: UIButton) {
        button.backgroundColor = Theme.accentSoft
        button.setTitleColor(Theme.accent, for: .normal)
        button.layer.cornerRadius = 16
        button.titleLabel?.font = Theme.body()
        button.heightAnchor.constraint(equalToConstant: 48).isActive = true
    }

    func aiSummaryText(notes: [String]) -> String {
        let base = "Образовательный формат анализа."
        guard !notes.isEmpty else {
            return "\(base) Качество снимка: хорошее."
        }
        return "\(base) Замечания к снимку: \(notes.joined(separator: " "))"
    }

    func presentAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    @objc func showInfo() {
        presentAlert(
            title: "Как работает анализ",
            message: "Используем Apple Vision для детекции лица и Core Image для оценки покраснений и текстуры. Результаты предназначены для образовательного формата."
        )
    }

    func triggerHaptic(style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.prepare()
        generator.impactOccurred()
    }

    func triggerHaptic(notification: UINotificationFeedbackGenerator.FeedbackType) {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(notification)
    }

    func resetAnalysisUI() {
        analysisTimer?.invalidate()
        analysisTimer = nil
        analysisStep = 0
        progressIndicator.setProgress(0, animated: false)
        progressRows.forEach { row in
            row.1.image = UIImage(systemName: "circle")
            row.1.tintColor = Theme.line
            row.0.textColor = Theme.secondaryText
            row.0.font = Theme.body()
        }
        analyzeButton.isEnabled = true
        analysisStatusLabel.text = "Готово к анализу"
        analysisActivity.stopAnimating()
    }

    func clearCurrentScan() {
        imagePreview.image = nil
        imagePreview.isHidden = true
        previewContainer.isHidden = true
        analyzeButton.isEnabled = false
        resultsButton.isEnabled = false
        resultsButton.isHidden = true
        analysisResult = nil
        aiSummaryLabel.text = aiSummaryText(notes: [])
        progressIndicator.setProgress(0, animated: false)
        progressRows.forEach { row in
            row.1.image = UIImage(systemName: "circle")
            row.1.tintColor = Theme.line
            row.0.textColor = Theme.secondaryText
            row.0.font = Theme.body()
        }
        analysisStatusLabel.text = "Готово к анализу"
        analysisActivity.stopAnimating()
    }
}

extension ViewController {
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
        if let image = info[.originalImage] as? UIImage {
            applySelectedImage(image)
        }
        picker.dismiss(animated: true)
    }

    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }
}

private extension ViewController {
    func applySelectedImage(_ image: UIImage) {
        imagePreview.image = normalizedImage(image)
        imagePreview.isHidden = false
        previewContainer.isHidden = false
        analyzeButton.isEnabled = true
        aiSummaryLabel.text = aiSummaryText(notes: [])
        analysisResult = nil
        resultsButton.isEnabled = false
        resultsButton.isHidden = true
    }
}

final class CircularProgressView: UIView {
    private let trackLayer = CAShapeLayer()
    private let progressLayer = CAShapeLayer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        configureLayers()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        configureLayers()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        updatePath()
    }

    func setProgress(_ progress: Float, animated: Bool) {
        let clamped = max(0, min(1, progress))
        if animated {
            let animation = CABasicAnimation(keyPath: "strokeEnd")
            animation.fromValue = progressLayer.strokeEnd
            animation.toValue = clamped
            animation.duration = 0.45
            animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            progressLayer.strokeEnd = CGFloat(clamped)
            progressLayer.add(animation, forKey: "progress")
        } else {
            progressLayer.strokeEnd = CGFloat(clamped)
        }
    }

    private func configureLayers() {
        trackLayer.strokeColor = Theme.line.cgColor
        trackLayer.fillColor = UIColor.clear.cgColor
        trackLayer.lineWidth = 8
        trackLayer.lineCap = .round
        layer.addSublayer(trackLayer)

        progressLayer.strokeColor = Theme.accent.cgColor
        progressLayer.fillColor = UIColor.clear.cgColor
        progressLayer.lineWidth = 8
        progressLayer.lineCap = .round
        progressLayer.strokeEnd = 0
        layer.addSublayer(progressLayer)
    }

    private func updatePath() {
        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        let radius = min(bounds.width, bounds.height) / 2 - 6
        let startAngle = -CGFloat.pi / 2
        let endAngle = startAngle + CGFloat.pi * 2
        let path = UIBezierPath(arcCenter: center, radius: radius, startAngle: startAngle, endAngle: endAngle, clockwise: true)
        trackLayer.path = path.cgPath
        progressLayer.path = path.cgPath
    }
}
