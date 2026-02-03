import UIKit

struct Recommendations {
    let immediate: [String]
    let daily: [String]
    let weekly: [String]
    let lifestyle: [String]
}

struct AnalysisResult {
    let redness: CGFloat
    let texture: CGFloat
    let heatmap: UIImage?
    let recommendations: Recommendations
    let aiNotes: [String]
}

struct AnalysisEntry {
    let date: Date
    let image: UIImage
    let thumbnail: UIImage
    let result: AnalysisResult
}

extension Notification.Name {
    static let analysisStoreDidUpdate = Notification.Name("analysisStoreDidUpdate")
}

final class AnalysisStore {
    static let shared = AnalysisStore()

    private(set) var historyEntries: [AnalysisEntry] = []
    private(set) var latestEntry: AnalysisEntry?

    func addEntry(_ entry: AnalysisEntry) {
        historyEntries.insert(entry, at: 0)
        latestEntry = entry
        NotificationCenter.default.post(name: .analysisStoreDidUpdate, object: nil)
    }

    func setLatest(_ entry: AnalysisEntry) {
        latestEntry = entry
        NotificationCenter.default.post(name: .analysisStoreDidUpdate, object: nil)
    }
}
