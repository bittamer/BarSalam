import Testing
@testable import BarSalamShared

@Suite("BarSalam widget constants")
struct BarSalamWidgetConstantsTests {
    @Test("Widget constants expose stable identifiers")
    func widgetConstantsExposeStableIdentifiers() {
        #expect(BarSalamWidgetConstants.kind == "com.hubbi.BarSalam.nextPrayer")
        #expect(BarSalamWidgetConstants.appGroupIdentifier == "group.com.hubbi.BarSalam")
        #expect(BarSalamWidgetConstants.expectedDailyEntryCount == 6)
    }
}
