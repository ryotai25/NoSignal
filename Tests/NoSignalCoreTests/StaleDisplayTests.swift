import NoSignalCore
import Testing

private func stale(offline: [UInt32], online: [UInt32], _ identities: [String: String]) -> Set<UInt32> {
    Displays.staleIDs(offline: offline, online: online, identities: identities)
}

@Test func dropsTheOldIDOfAMonitorThatGotANewOne() {
    // macOS moved the monitor from ID 2 to ID 3
    #expect(stale(offline: [2], online: [3], ["2": "16652-2293-23257", "3": "16652-2293-23257"]) == [2])
}

@Test func keepsADisconnectedMonitorThatIsNotOnline() {
    #expect(stale(offline: [2], online: [3], ["2": "16652-2293-1", "3": "16652-2293-2"]).isEmpty)
    #expect(stale(offline: [2], online: [], ["2": "16652-2293-1"]).isEmpty)
}

@Test func keepsADisconnectedIDWithoutAStoredIdentity() {
    // Stored by an earlier version, or a monitor with no serial number: not known to be the same
    #expect(stale(offline: [2], online: [3], ["3": "16652-2293-23257"]).isEmpty)
    #expect(stale(offline: [2], online: [3], [:]).isEmpty)
}
