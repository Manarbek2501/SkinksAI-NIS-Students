import UIKit

final class HistoryProgressViewController: UIViewController {
    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()
    private let historyListStack = UIStackView()
    private let emptyLabel = UILabel()
    private let compareButton = UIButton(type: .system)

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "История"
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

        compareButton.setTitle("Сравнить последние два", for: .normal)
        compareButton.addTarget(self, action: #selector(compareLatest), for: .touchUpInside)
        compareButton.isEnabled = false
        compareButton.backgroundColor = Theme.accentSoft
        compareButton.setTitleColor(Theme.accent, for: .normal)
        compareButton.layer.cornerRadius = 16
        compareButton.titleLabel?.font = Theme.body()
        compareButton.heightAnchor.constraint(equalToConstant: 48).isActive = true

        historyListStack.axis = .vertical
        historyListStack.spacing = 12

        emptyLabel.text = "История анализов появится после выполнения анализа."
        emptyLabel.textColor = Theme.secondaryText
        emptyLabel.font = Theme.body()
        emptyLabel.numberOfLines = 0

        contentStack.addArrangedSubview(compareButton)
        contentStack.addArrangedSubview(historyListStack)
        contentStack.addArrangedSubview(emptyLabel)
    }

    @objc private func handleStoreUpdate() {
        refresh()
    }

    private func refresh() {
        historyListStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let entries = AnalysisStore.shared.historyEntries
        if entries.isEmpty {
            historyListStack.addArrangedSubview(makeSkeletonCard())
            historyListStack.addArrangedSubview(makeSkeletonCard())
        }
        entries.prefix(10).enumerated().forEach { index, entry in
            historyListStack.addArrangedSubview(makeHistoryCard(entry: entry, index: index))
        }
        let hasHistory = !entries.isEmpty
        emptyLabel.isHidden = hasHistory
        compareButton.isEnabled = entries.count >= 2
    }

    private func makeHistoryCard(entry: AnalysisEntry, index: Int) -> UIView {
        let container = UIStackView()
        container.axis = .vertical
        container.spacing = 8
        container.backgroundColor = Theme.cardBackground
        container.layer.cornerRadius = 16
        container.layoutMargins = UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
        container.isLayoutMarginsRelativeArrangement = true

        let topRow = UIStackView()
        topRow.axis = .horizontal
        topRow.spacing = 12
        topRow.alignment = .center

        let thumbnailView = UIImageView(image: entry.thumbnail)
        thumbnailView.layer.cornerRadius = 8
        thumbnailView.clipsToBounds = true
        thumbnailView.contentMode = .scaleAspectFill
        thumbnailView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            thumbnailView.widthAnchor.constraint(equalToConstant: 56),
            thumbnailView.heightAnchor.constraint(equalToConstant: 56)
        ])

        let infoStack = UIStackView()
        infoStack.axis = .vertical
        infoStack.spacing = 4

        let dateLabel = UILabel()
        dateLabel.font = Theme.body()
        dateLabel.text = DateFormatter.localizedString(from: entry.date, dateStyle: .medium, timeStyle: .short)

        let metricLabel = UILabel()
        metricLabel.font = Theme.caption()
        metricLabel.textColor = Theme.secondaryText
        metricLabel.text = "Покраснение: \(formatValue(entry.result.redness)) | Текстура: \(formatValue(entry.result.texture))"
        metricLabel.numberOfLines = 0

        infoStack.addArrangedSubview(dateLabel)
        infoStack.addArrangedSubview(metricLabel)

        topRow.addArrangedSubview(thumbnailView)
        topRow.addArrangedSubview(infoStack)

        let compareRow = UIStackView()
        compareRow.axis = .horizontal
        compareRow.distribution = .equalSpacing

        let compareLabel = UILabel()
        compareLabel.text = "Сравнить с предыдущим"
        compareLabel.font = Theme.caption()
        compareLabel.textColor = Theme.secondaryText

        let compareButton = UIButton(type: .system)
        compareButton.setTitle("Сравнить", for: .normal)
        compareButton.tag = index
        compareButton.addTarget(self, action: #selector(compareWithPrevious(_:)), for: .touchUpInside)
        compareButton.isEnabled = index + 1 < AnalysisStore.shared.historyEntries.count
        compareButton.setTitleColor(Theme.accent, for: .normal)
        compareButton.backgroundColor = Theme.accentSoft
        compareButton.layer.cornerRadius = 12
        compareButton.titleLabel?.font = Theme.caption()
        compareButton.contentEdgeInsets = UIEdgeInsets(top: 6, left: 12, bottom: 6, right: 12)

        compareRow.addArrangedSubview(compareLabel)
        compareRow.addArrangedSubview(compareButton)

        container.addArrangedSubview(topRow)
        container.addArrangedSubview(compareRow)
        return container
    }

    @objc private func compareLatest() {
        let entries = AnalysisStore.shared.historyEntries
        guard entries.count >= 2 else { return }
        presentComparison(left: entries[0], right: entries[1])
    }

    @objc private func compareWithPrevious(_ sender: UIButton) {
        let index = sender.tag
        let entries = AnalysisStore.shared.historyEntries
        guard index + 1 < entries.count else { return }
        presentComparison(left: entries[index], right: entries[index + 1])
    }

    private func presentComparison(left: AnalysisEntry, right: AnalysisEntry) {
        let viewController = UIViewController()
        viewController.view.backgroundColor = Theme.screenBackground

        let scrollView = UIScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        viewController.view.addSubview(scrollView)

        let contentStack = UIStackView()
        contentStack.axis = .vertical
        contentStack.spacing = 16
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentStack)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: viewController.view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: viewController.view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: viewController.view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: viewController.view.bottomAnchor),

            contentStack.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: 20),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor, constant: 20),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor, constant: -20),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -30),
            contentStack.widthAnchor.constraint(equalTo: scrollView.widthAnchor, constant: -40)
        ])

        let header = makeComparisonHeader(left: left, right: right)
        contentStack.addArrangedSubview(header)

        let cardsRow = UIStackView()
        cardsRow.axis = .horizontal
        cardsRow.spacing = 12
        cardsRow.distribution = .fillEqually

        cardsRow.addArrangedSubview(makeCompareCard(entry: left, title: "Последний"))
        cardsRow.addArrangedSubview(makeCompareCard(entry: right, title: "Предыдущий"))
        contentStack.addArrangedSubview(cardsRow)

        contentStack.addArrangedSubview(makeDeltaCard(left: left, right: right))

        viewController.modalPresentationStyle = .pageSheet
        present(viewController, animated: true)
    }

    private func makeComparisonHeader(left: AnalysisEntry, right: AnalysisEntry) -> UIView {
        let container = UIStackView()
        container.axis = .vertical
        container.spacing = 6

        let titleRow = UIStackView()
        titleRow.axis = .horizontal
        titleRow.distribution = .equalSpacing
        titleRow.alignment = .center

        let titleLabel = UILabel()
        titleLabel.text = "Сравнение последних"
        titleLabel.font = Theme.h2()
        titleLabel.textColor = .label

        let closeButton = UIButton(type: .system)
        closeButton.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
        closeButton.tintColor = Theme.secondaryText
        closeButton.addTarget(self, action: #selector(closeComparison), for: .touchUpInside)

        titleRow.addArrangedSubview(titleLabel)
        titleRow.addArrangedSubview(closeButton)

        let subtitle = UILabel()
        subtitle.font = Theme.caption()
        subtitle.textColor = Theme.secondaryText
        subtitle.numberOfLines = 0
        subtitle.text = "\(formatDate(left.date)) · \(formatDate(right.date))"

        container.addArrangedSubview(titleRow)
        container.addArrangedSubview(subtitle)
        return container
    }

    @objc private func closeComparison() {
        presentedViewController?.dismiss(animated: true)
    }

    private func makeCompareCard(entry: AnalysisEntry, title: String) -> UIView {
        let container = UIStackView()
        container.axis = .vertical
        container.spacing = 10
        container.backgroundColor = Theme.cardBackground
        container.layer.cornerRadius = 18
        container.layoutMargins = UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
        container.isLayoutMarginsRelativeArrangement = true

        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = Theme.caption()
        titleLabel.textColor = Theme.secondaryText

        let imageView = UIImageView(image: entry.image)
        imageView.contentMode = .scaleAspectFill
        imageView.layer.cornerRadius = 14
        imageView.clipsToBounds = true
        imageView.heightAnchor.constraint(equalToConstant: 180).isActive = true

        let metricsRow = UIStackView()
        metricsRow.axis = .horizontal
        metricsRow.spacing = 8
        metricsRow.distribution = .fillEqually

        metricsRow.addArrangedSubview(makeMetricMiniCard(title: "Покраснение", value: entry.result.redness))
        metricsRow.addArrangedSubview(makeMetricMiniCard(title: "Текстура", value: entry.result.texture))

        container.addArrangedSubview(titleLabel)
        container.addArrangedSubview(imageView)
        container.addArrangedSubview(metricsRow)
        return container
    }

    private func makeMetricMiniCard(title: String, value: CGFloat) -> UIView {
        let container = UIStackView()
        container.axis = .vertical
        container.spacing = 4
        container.backgroundColor = Theme.screenBackground
        container.layer.cornerRadius = 12
        container.layoutMargins = UIEdgeInsets(top: 8, left: 8, bottom: 8, right: 8)
        container.isLayoutMarginsRelativeArrangement = true

        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = Theme.caption()
        titleLabel.textColor = Theme.secondaryText

        let valueLabel = UILabel()
        valueLabel.text = formatValue(value)
        valueLabel.font = Theme.numberFont(size: 18)
        valueLabel.textColor = .label

        container.addArrangedSubview(titleLabel)
        container.addArrangedSubview(valueLabel)
        return container
    }

    private func makeDeltaCard(left: AnalysisEntry, right: AnalysisEntry) -> UIView {
        let container = UIStackView()
        container.axis = .vertical
        container.spacing = 8
        container.backgroundColor = Theme.cardBackground
        container.layer.cornerRadius = 18
        container.layoutMargins = UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
        container.isLayoutMarginsRelativeArrangement = true

        let titleLabel = UILabel()
        titleLabel.text = "Изменение"
        titleLabel.font = Theme.h2()
        titleLabel.textColor = .label

        let rednessDelta = left.result.redness - right.result.redness
        let textureDelta = left.result.texture - right.result.texture

        let deltaRow = UIStackView()
        deltaRow.axis = .horizontal
        deltaRow.spacing = 8
        deltaRow.distribution = .fillEqually

        deltaRow.addArrangedSubview(makeDeltaMetric(title: "Покраснение", value: rednessDelta))
        deltaRow.addArrangedSubview(makeDeltaMetric(title: "Текстура", value: textureDelta))

        container.addArrangedSubview(titleLabel)
        container.addArrangedSubview(deltaRow)
        return container
    }

    private func makeDeltaMetric(title: String, value: CGFloat) -> UIView {
        let container = UIStackView()
        container.axis = .vertical
        container.spacing = 4

        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = Theme.caption()
        titleLabel.textColor = Theme.secondaryText

        let valueLabel = UILabel()
        valueLabel.text = String(format: "%+.3f", value)
        valueLabel.font = Theme.numberFont(size: 18)
        valueLabel.textColor = value == 0 ? Theme.secondaryText : (value < 0 ? Theme.success : Theme.danger)

        container.addArrangedSubview(titleLabel)
        container.addArrangedSubview(valueLabel)
        return container
    }

    private func formatValue(_ value: CGFloat) -> String {
        String(format: "%.3f", value)
    }

    private func formatDate(_ date: Date) -> String {
        DateFormatter.localizedString(from: date, dateStyle: .medium, timeStyle: .short)
    }

    private func makeSkeletonCard() -> UIView {
        let view = UIView()
        view.backgroundColor = Theme.skeleton
        view.layer.cornerRadius = 16
        view.heightAnchor.constraint(equalToConstant: 96).isActive = true
        return view
    }
}
