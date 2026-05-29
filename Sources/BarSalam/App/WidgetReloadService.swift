import BarSalamShared
import WidgetKit

@MainActor
protocol WidgetTimelineReloading {
    func reloadBarSalamTimelines()
}

struct WidgetReloadService: WidgetTimelineReloading {
    func reloadBarSalamTimelines() {
        WidgetCenter.shared.reloadTimelines(ofKind: BarSalamWidgetConstants.kind)
    }
}
