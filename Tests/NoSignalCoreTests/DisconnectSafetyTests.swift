import NoSignalCore
import Testing

private let builtin: UInt32 = 1
private let external: UInt32 = 2
private let other: UInt32 = 3

private func refusal(_ ids: [UInt32], _ online: [Displays.OnlineState]) -> DisplayError? {
    Displays.refusal(toDisconnect: ids, online: online)
}

@Test func disconnectsExternalsWhileTheBuiltInDisplayShows() {
    let online = [Displays.OnlineState(id: builtin, isBuiltin: true),
                  .init(id: external, isBuiltin: false), .init(id: other, isBuiltin: false)]
    #expect(refusal([external], online) == nil)
    #expect(refusal([external, other], online) == nil)
}

@Test func neverDisconnectsTheBuiltInDisplay() {
    let online = [Displays.OnlineState(id: builtin, isBuiltin: true), .init(id: external, isBuiltin: false)]
    #expect(refusal([builtin], online) == .builtinUnavailable)
    #expect(refusal([external, builtin], online) == .builtinUnavailable)
}

@Test func refusesWithTheLidClosed() {
    // With the lid closed the built-in display leaves the online list
    let online = [Displays.OnlineState(id: external, isBuiltin: false), .init(id: other, isBuiltin: false)]
    #expect(refusal([external], online) == .builtinUnavailable)
}

@Test func refusesWithoutABuiltInDisplay() {
    // A Mac mini has no built-in display, so NoSignal does nothing there
    let online = [Displays.OnlineState(id: external, isBuiltin: false)]
    #expect(refusal([external], online) == .builtinUnavailable)
}

@Test func refusesWhileTheBuiltInDisplaySleeps() {
    let online = [Displays.OnlineState(id: builtin, isBuiltin: true, isAsleep: true),
                  .init(id: external, isBuiltin: false)]
    #expect(refusal([external], online) == .builtinUnavailable)
}

@Test func refusesWhileTheBuiltInDisplayIsInactive() {
    let online = [Displays.OnlineState(id: builtin, isBuiltin: true, isActive: false),
                  .init(id: external, isBuiltin: false)]
    #expect(refusal([external], online) == .builtinUnavailable)
}

@Test func aMirroredBuiltInDisplayCountsAsShowing() {
    // In a mirror set only one display is active, but the built-in display still shows the desktop
    let online = [Displays.OnlineState(id: builtin, isBuiltin: true, isActive: false, isInMirrorSet: true),
                  .init(id: external, isBuiltin: false)]
    #expect(refusal([external], online) == nil)
}
