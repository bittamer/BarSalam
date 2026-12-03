import Testing
@testable import BarSalamShared

@Suite("BarSalam widget constants")
struct BarSalamWidgetConstantsTests {
    @Test("Widget constants expose stable identifiers")
    func widgetConstantsExposeStableIdentifiers() {
        #expect(BarSalamWidgetConstants.kind == "com.hubbi.BarSalam.nextPrayer")
        #expect(BarSalamWidgetConstants.appGroupSuffix == "com.hubbi.BarSalam")
        #expect(BarSalamWidgetConstants.expectedDailyEntryCount == 6)
    }

    @Test("App group is the signed team-prefixed identifier")
    func appGroupIsSignedTeamPrefixedIdentifier() {
        #expect(
            BarSalamWidgetConstants.appGroupIdentifier(
                in: ["ABCDE12345.com.example.Other", "ABCDE12345.com.hubbi.BarSalam"]
            ) == "ABCDE12345.com.hubbi.BarSalam"
        )
        #expect(BarSalamWidgetConstants.appGroupIdentifier(in: ["ABCDE12345.com.example.Other"]) == nil)
        #expect(BarSalamWidgetConstants.appGroupIdentifier(in: []) == nil)
    }

    @Test("Store reports a missing app group entitlement")
    func storeReportsMissingAppGroupEntitlement() {
        #expect(throws: BarSalamWidgetSnapshotStoreError.appGroupEntitlementMissing) {
            _ = try BarSalamWidgetSnapshotStore(appGroupIdentifier: nil)
        }
    }
}
