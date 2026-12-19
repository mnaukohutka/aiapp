#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

cat > "$TMP/main.swift" <<'SWIFT'
import Foundation

var failures = 0

func check(_ condition: Bool, _ message: String) {
    if !condition {
        failures += 1
        print("FAIL: \(message)")
    }
}

func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
    var components = DateComponents()
    components.year = year
    components.month = month
    components.day = day
    return DayMath.startOfDay(DayMath.calendar.date(from: components)!)
}

let monday = date(2026, 9, 7)
let nextMonday = date(2026, 9, 14)
let inTwoWeeks = date(2026, 9, 21)

check(LessonCycle.occurs(anchor: monday, weeks: 1, on: nextMonday), "every week occurs")
check(LessonCycle.occurs(anchor: monday, weeks: 2, on: inTwoWeeks), "two-week cycle occurs")
check(!LessonCycle.occurs(anchor: monday, weeks: 2, on: nextMonday), "two-week cycle skips odd week")
check(
    !LessonCycle.overlaps(newAnchor: monday, newWeeks: 2, candidateAnchor: nextMonday, candidateWeeks: 2),
    "opposite two-week cycles do not overlap"
)
check(
    LessonCycle.overlaps(newAnchor: monday, newWeeks: 2, candidateAnchor: monday, candidateWeeks: 2),
    "same two-week cycles overlap"
)
check(
    LessonCycle.overlaps(newAnchor: monday, newWeeks: 2, candidateAnchor: nextMonday, candidateWeeks: 1),
    "weekly cycle overlaps every two-week cycle"
)

let autumn = CzechHolidays.autumnBreak(2026)
check(autumn.start == date(2026, 10, 29), "autumn break starts 29 October 2026")
check(autumn.end == date(2026, 10, 30), "autumn break ends 30 October 2026")
check(CzechHolidays.christmasEnd(2026) == date(2027, 1, 3), "Christmas ends 3 January 2027")

let easterMonday = CzechHolidays.entries(year: 2026).first { $0.name == "Velikonoční pondělí" }
check(easterMonday?.start == date(2026, 4, 6), "Easter Monday 2026")

check(CzechPlural.lessons(1) == "1 hodina", "one lesson")
check(CzechPlural.lessons(3) == "3 hodiny", "three lessons")
check(CzechPlural.lessons(5) == "5 hodin", "five lessons")
check(CzechPlural.homework(5) == "5 úkolů", "five homework")
check(CzechPlural.exams(5) == "5 písemek", "five exams")
check(FocusLimits.minimumMinutes == 15, "focus minimum is 15 minutes")
check(FocusLimits.clamped(5) == 15, "focus shorter than 15 is raised")
check(FocusLimits.clamped(240) == 180, "focus longer than 180 is capped")

if failures > 0 {
    exit(1)
}
print("Logic tests passed")
SWIFT

swiftc \
    "$ROOT/Sources/Shared/Logic/DayMath.swift" \
    "$ROOT/Sources/Shared/Logic/LessonCycle.swift" \
    "$ROOT/Sources/Shared/Logic/CzechHolidays.swift" \
    "$ROOT/Sources/Shared/Logic/DaySummary.swift" \
    "$ROOT/Sources/Shared/Logic/FocusLimits.swift" \
    "$TMP/main.swift" \
    -o "$TMP/logic-tests"
"$TMP/logic-tests"
