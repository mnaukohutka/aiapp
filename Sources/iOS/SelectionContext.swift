import Foundation
import Observation

/// Drží vybranou hodinu pro rychlé akce z tlačítka +.
@Observable
final class SelectionContext {
    private(set) var selectedItem: DayItem?
    private(set) var selectedDate: Date?

    var prefillDate: Date? {
        selectedItem == nil ? nil : selectedDate
    }

    var prefillPeriod: Int? {
        selectedItem?.period
    }

    var prefillSubject: String? {
        selectedItem?.colorName
    }

    func select(_ item: DayItem, date: Date) {
        selectedItem = item
        selectedDate = date
    }

    func clear() {
        selectedItem = nil
        selectedDate = nil
    }
}
