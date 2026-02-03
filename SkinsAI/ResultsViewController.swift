import UIKit

final class ResultsViewController: UIViewController {
    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()
    private let emptyLabel = UILabel()
    private var entries: [AnalysisEntry] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Результат"
        view.backgroundColor = Theme.screenBackground
        view.tintColor = Theme.accent
        setupLayout()
        refresh()

        NotificationCenter.default.addObserver(self, selector: #selector(handleStoreUpdate), name: .analysisStoreDidUpdate, object: nil)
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
        contentStack.spacing = 18
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentStack)
        NSLayoutConstraint.activate([
            contentStack.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: 20),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor, constant: 20),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor, constant: -20),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -30),
            contentStack.widthAnchor.constraint(equalTo: scrollView.widthAnchor, constant: -40)
        ])

        emptyLabel.text = "Пока нет результатов. Выполните анализ на главном экране."
        emptyLabel.textColor = Theme.secondaryText
        emptyLabel.font = Theme.body()
        emptyLabel.numberOfLines = 0
        contentStack.addArrangedSubview(emptyLabel)
    }

    @objc private func handleStoreUpdate() {
        refresh()
    }

    private func refresh() {
        contentStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        entries = AnalysisStore.shared.historyEntries
        if entries.isEmpty {
            contentStack.addArrangedSubview(makeSkeletonCard(height: 200))
            contentStack.addArrangedSubview(makeSkeletonRow())
            contentStack.addArrangedSubview(emptyLabel)
            return
        }
        for (index, entry) in entries.enumerated() {
            contentStack.addArrangedSubview(makeEntryRow(entry, index: index))
        }
    }

    private func makeEntryRow(_ entry: AnalysisEntry, index: Int) -> UIView {
        let container = UIStackView()
        container.axis = .vertical
        container.spacing = 12

        container.addArrangedSubview(makeHeader(title: "Результат", entry: entry))
        container.addArrangedSubview(makePhotoCard(entry))
        container.addArrangedSubview(makeMetricsRow(entry))
        container.addArrangedSubview(makeDetailsButton(index: index))
        return container
    }

    private func makeHeader(title: String, entry: AnalysisEntry) -> UIView {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 6

        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = Theme.h2()
        titleLabel.textColor = .label

        let dateLabel = UILabel()
        dateLabel.font = Theme.caption()
        dateLabel.textColor = Theme.secondaryText
        dateLabel.text = DateFormatter.localizedString(from: entry.date, dateStyle: .medium, timeStyle: .short)

        stack.addArrangedSubview(titleLabel)
        stack.addArrangedSubview(dateLabel)
        return stack
    }

    private func makePhotoCard(_ entry: AnalysisEntry) -> UIView {
        let container = UIView()
        container.backgroundColor = Theme.cardBackground
        container.layer.cornerRadius = 20
        container.layer.shadowColor = UIColor.black.withAlphaComponent(0.08).cgColor
        container.layer.shadowOpacity = 1
        container.layer.shadowRadius = 12
        container.layer.shadowOffset = CGSize(width: 0, height: 6)

        let imageView = UIImageView(image: entry.image)
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.layer.cornerRadius = 20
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

    private func makeMetricsRow(_ entry: AnalysisEntry) -> UIView {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 12
        stack.distribution = .fillEqually

        let redness = makeMetricCard(
            title: "Покраснение",
            value: entry.result.redness,
            status: severityLabel(for: entry.result.redness),
            color: severityColor(for: entry.result.redness)
        )
        let texture = makeMetricCard(
            title: "Текстура",
            value: entry.result.texture,
            status: severityLabel(for: entry.result.texture),
            color: severityColor(for: entry.result.texture)
        )

        stack.addArrangedSubview(redness)
        stack.addArrangedSubview(texture)
        return stack
    }

    private func makeMetricCard(title: String, value: CGFloat, status: String, color: UIColor) -> UIView {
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
        valueLabel.text = String(format: "%.3f", value)
        valueLabel.font = Theme.numberFont(size: 22)
        valueLabel.textColor = .label

        let statusLabel = UILabel()
        statusLabel.text = status
        statusLabel.font = Theme.caption()
        statusLabel.textColor = color

        container.addArrangedSubview(titleLabel)
        container.addArrangedSubview(valueLabel)
        container.addArrangedSubview(statusLabel)
        return container
    }


    private func makeDetailsButton(index: Int) -> UIView {
        let button = UIButton(type: .system)
        button.setTitle("Подробнее", for: .normal)
        button.tag = index
        button.addTarget(self, action: #selector(openDetails(_:)), for: .touchUpInside)
        button.backgroundColor = Theme.accentSoft
        button.setTitleColor(Theme.accent, for: .normal)
        button.layer.cornerRadius = 16
        button.titleLabel?.font = Theme.body()
        button.heightAnchor.constraint(equalToConstant: 48).isActive = true
        return button
    }

    private func makeSkeletonCard(height: CGFloat) -> UIView {
        let view = UIView()
        view.backgroundColor = Theme.skeleton
        view.layer.cornerRadius = 20
        view.heightAnchor.constraint(equalToConstant: height).isActive = true
        return view
    }

    private func makeSkeletonRow() -> UIView {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 12
        stack.distribution = .fillEqually
        stack.addArrangedSubview(makeSkeletonCard(height: 90))
        stack.addArrangedSubview(makeSkeletonCard(height: 90))
        return stack
    }

    @objc private func openDetails(_ sender: UIButton) {
        let index = sender.tag
        guard index >= 0, index < entries.count else { return }
        let entry = entries[index]
        let detail = ResultsDetailViewController(entry: entry)
        navigationController?.pushViewController(detail, animated: true)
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
}
