import WidgetKit
import SwiftUI

@main
struct OsaWidgetsBundle: WidgetBundle {
    var body: some Widget {
        TodayScheduleWidget()
        TasksWidget()
    }
}
