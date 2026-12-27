#if !SWIFT_PACKAGE
import Foundation
import Testing
@testable import Aevora

struct DayPlannerTests {
    private let base = Date(timeIntervalSinceReferenceDate: 0)

    private func window(hours: Double) -> DateInterval {
        DateInterval(start: base, duration: hours * 3600)
    }

    @Test func fillsGapsAroundBusyTimeInOrder() {
        let blocks = DayPlanner.fill(
            [(nil, nil, "A", 50), (nil, nil, "B", 25)],
            busy: [DateInterval(start: base.addingTimeInterval(1800), duration: 1800)],
            window: window(hours: 4)
        )
        #expect(blocks.map(\.title) == ["A", "B"])
        #expect(blocks[0].start == base.addingTimeInterval(3900))
        #expect(blocks[1].start == base)
    }

    @Test func skipsWhatDoesNotFit() {
        let blocks = DayPlanner.fill([(nil, nil, "long", 90), (nil, nil, "short", 30)], busy: [], window: window(hours: 1))
        #expect(blocks.map(\.title) == ["short"])
    }
}
#endif
