import UIKit

final class ResultsDetailViewController: UIViewController {
    private let entry: AnalysisEntry
    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()

    init(entry: AnalysisEntry) {
        self.entry = entry
        super.init(nibName: nil, bundle: nil)
        title = "Детали"
    }

    required init?(coder: NSCoder) {
        return nil
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.screenBackground
        view.tintColor = Theme.accent
        setupLayout()
        renderContent()
    }

    private func setupLayout() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        contentStack.axis = .vertical
        contentStack.spacing = 16
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentStack)
        NSLayoutConstraint.activate([
            contentStack.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: 20),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor, constant: 20),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor, constant: -20),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -30),
            contentStack.widthAnchor.constraint(equalTo: scrollView.widthAnchor, constant: -40)
        ])
    }

    private func renderContent() {
        let dateLabel = UILabel()
        dateLabel.font = Theme.h2()
        dateLabel.textColor = .label
        dateLabel.text = DateFormatter.localizedString(from: entry.date, dateStyle: .medium, timeStyle: .short)

        let imageCard = makeImageCard(entry.image)

        let aiNotesLabel = UILabel()
        aiNotesLabel.font = Theme.caption()
        aiNotesLabel.textColor = Theme.secondaryText
        aiNotesLabel.numberOfLines = 0
        aiNotesLabel.text = aiSummaryText(notes: entry.result.aiNotes)

        contentStack.addArrangedSubview(dateLabel)
        contentStack.addArrangedSubview(imageCard)
        contentStack.addArrangedSubview(makeMetricsRow(entry.result))
        contentStack.addArrangedSubview(aiNotesLabel)
        contentStack.addArrangedSubview(makeRecommendationsSection(entry.result.recommendations))
        contentStack.addArrangedSubview(makeEducationSection())
        contentStack.addArrangedSubview(makePreview3DSection())
    }

    private func makeRecommendationsSection(_ recommendations: Recommendations) -> UIView {
        let section = UIStackView()
        section.axis = .vertical
        section.spacing = 8

        let title = UILabel()
        title.text = "Рекомендации"
        title.font = Theme.h2()

        section.addArrangedSubview(title)
        section.addArrangedSubview(makeRecommendationCard(title: "Срочно", items: recommendations.immediate, color: Theme.danger))
        section.addArrangedSubview(makeRecommendationCard(title: "Ежедневно", items: recommendations.daily, color: Theme.warning))
        section.addArrangedSubview(makeRecommendationCard(title: "Еженедельно", items: recommendations.weekly, color: Theme.warning))
        section.addArrangedSubview(makeRecommendationCard(title: "Образ жизни", items: recommendations.lifestyle, color: Theme.success))
        return section
    }

    private func makeImageCard(_ image: UIImage) -> UIView {
        let container = UIView()
        container.backgroundColor = Theme.cardBackground
        container.layer.cornerRadius = 20
        container.layer.shadowColor = UIColor.black.withAlphaComponent(0.08).cgColor
        container.layer.shadowOpacity = 1
        container.layer.shadowRadius = 12
        container.layer.shadowOffset = CGSize(width: 0, height: 6)

        let imageView = UIImageView(image: image)
        imageView.contentMode = .scaleAspectFill
        imageView.layer.cornerRadius = 20
        imageView.clipsToBounds = true
        imageView.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(imageView)
        NSLayoutConstraint.activate([
            imageView.topAnchor.constraint(equalTo: container.topAnchor),
            imageView.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            imageView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            imageView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            container.heightAnchor.constraint(equalToConstant: 220)
        ])
        return container
    }

    private func makeMetricsRow(_ result: AnalysisResult) -> UIView {
        let row = UIStackView()
        row.axis = .horizontal
        row.spacing = 12
        row.distribution = .fillEqually
        row.addArrangedSubview(makeMetricCard(title: "Покраснение", value: result.redness))
        row.addArrangedSubview(makeMetricCard(title: "Текстура", value: result.texture))
        return row
    }

    private func makeMetricCard(title: String, value: CGFloat) -> UIView {
        let container = UIStackView()
        container.axis = .vertical
        container.spacing = 6
        container.backgroundColor = Theme.cardBackground
        container.layer.cornerRadius = 16
        container.layoutMargins = UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
        container.isLayoutMarginsRelativeArrangement = true

        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = Theme.caption()
        titleLabel.textColor = Theme.secondaryText

        let valueLabel = UILabel()
        valueLabel.text = formatValue(value)
        valueLabel.font = Theme.numberFont(size: 22)
        valueLabel.textColor = .label

        let statusLabel = UILabel()
        statusLabel.text = severityLabel(for: value)
        statusLabel.font = Theme.caption()
        statusLabel.textColor = severityColor(for: value)

        container.addArrangedSubview(titleLabel)
        container.addArrangedSubview(valueLabel)
        container.addArrangedSubview(statusLabel)
        return container
    }

    private func makeRecommendationCard(title: String, items: [String], color: UIColor) -> UIView {
        let container = UIStackView()
        container.axis = .vertical
        container.spacing = 6
        container.backgroundColor = Theme.cardBackground
        container.layer.cornerRadius = 16
        container.layoutMargins = UIEdgeInsets(top: 10, left: 12, bottom: 10, right: 12)
        container.isLayoutMarginsRelativeArrangement = true

        let titleRow = UIStackView()
        titleRow.axis = .horizontal
        titleRow.spacing = 8
        titleRow.alignment = .center

        let badge = makeBadge(text: title, color: color)
        titleRow.addArrangedSubview(badge)
        container.addArrangedSubview(titleRow)

        if items.isEmpty {
            let empty = UILabel()
            empty.text = "Нет рекомендаций."
            empty.textColor = Theme.secondaryText
            empty.font = Theme.caption()
            container.addArrangedSubview(empty)
        } else {
            items.forEach { text in
                container.addArrangedSubview(makeBullet(text))
            }
        }
        return container
    }

    private func makeEducationSection() -> UIView {
        let section = UIStackView()
        section.axis = .vertical
        section.spacing = 6

        let title = UILabel()
        title.text = "Обучение"
        title.font = Theme.h2()

        section.addArrangedSubview(title)
        section.addArrangedSubview(makeBullet("Очищение 2 раза в день мягким средством."))
        section.addArrangedSubview(makeBullet("Увлажнение после каждого умывания."))
        section.addArrangedSubview(makeBullet("Защита от солнца для профилактики рубцевания."))
        return section
    }

    private func makePreview3DSection() -> UIView {
        let section = UIStackView()
        section.axis = .vertical
        section.spacing = 6

        let title = UILabel()
        title.text = "3D‑предпросмотр"
        title.font = Theme.h2()

        let info = UILabel()
        info.text = "3D‑карта лица и AR‑режим будут добавлены в следующих версиях."
        info.textColor = Theme.secondaryText
        info.numberOfLines = 0

        let button = UIButton(type: .system)
        button.setTitle("Открыть 3D‑предпросмотр", for: .normal)
        button.addTarget(self, action: #selector(show3DPreview), for: .touchUpInside)
        button.backgroundColor = Theme.accentSoft
        button.setTitleColor(Theme.accent, for: .normal)
        button.layer.cornerRadius = 16
        button.titleLabel?.font = Theme.body()
        button.heightAnchor.constraint(equalToConstant: 48).isActive = true

        section.addArrangedSubview(title)
        section.addArrangedSubview(info)
        section.addArrangedSubview(button)
        return section
    }

    private func makeBullet(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = "• \(text)"
        label.numberOfLines = 0
        label.font = Theme.body()
        return label
    }

    private func makeBadge(text: String, color: UIColor) -> UIView {
        let container = UIView()
        container.backgroundColor = color.withAlphaComponent(0.16)
        container.layer.cornerRadius = 10

        let label = UILabel()
        label.text = text
        label.font = Theme.caption()
        label.textColor = color
        label.translatesAutoresizingMaskIntoConstraints = false

        container.addSubview(label)
        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: container.topAnchor, constant: 4),
            label.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -4),
            label.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 10),
            label.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -10)
        ])
        return container
    }

    private func severityLabel(for value: CGFloat) -> String {
        switch value {
        case ..<0.33:
            return "Низкий"
        case ..<0.66:
            return "Средний"
        default:
            return "Высокий"
        }
    }

    private func severityColor(for value: CGFloat) -> UIColor {
        switch value {
        case ..<0.33:
            return Theme.success
        case ..<0.66:
            return Theme.warning
        default:
            return Theme.danger
        }
    }

    private func formatValue(_ value: CGFloat) -> String {
        String(format: "%.3f", value)
    }

    private func aiSummaryText(notes: [String]) -> String {
        let base = "Образовательный формат анализа."
        guard !notes.isEmpty else {
            return "\(base) Качество снимка: хорошее."
        }
        return "\(base) Замечания к снимку: \(notes.joined(separator: " "))"
    }

    @objc private func show3DPreview() {
        let alert = UIAlertController(
            title: "3D‑предпросмотр",
            message: "Функция в разработке и появится в следующих версиях.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}
