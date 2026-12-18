public import AppKit

public struct ExternalDisplay: Identifiable, Sendable {
    public let id: CGDirectDisplayID
    public let name: String
    public let isConnected: Bool
}

public enum DisplayError: Error, Equatable {
    /// A private API symbol is missing (for example, removed by an OS update)
    case apiUnavailable
    /// Refused to disconnect because the built-in display is not usable
    case builtinUnavailable
    case configurationFailed(CGError)
}

/// Logically disconnects and reconnects external displays, using private SkyLight functions.
public enum Displays {
    private typealias SetEnabledFn = @convention(c) (CGDisplayConfigRef?, CGDirectDisplayID, Bool) -> CGError
    private typealias ListFn = @convention(c) (UInt32, UnsafeMutablePointer<CGDirectDisplayID>?, UnsafeMutablePointer<UInt32>?) -> CGError

    private static func symbol<T>(_ name: String, as type: T.Type) -> T? {
        let skyLight = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_NOW)
        return dlsym(skyLight, name).map { unsafeBitCast($0, to: type) }
    }

    private static let setEnabledFn = symbol("CGSConfigureDisplayEnabled", as: SetEnabledFn.self)
    private static let allListFn = symbol("CGSGetDisplayList", as: ListFn.self)

    /// A disconnected display has no readable name, so names seen while connected are stored by ID
    private static let namesKey = "knownExternalDisplayNames"
    /// Likewise its vendor, model and serial number, stored by ID while connected
    private static let identitiesKey = "knownExternalDisplayIdentities"

    private static func list(_ fn: ListFn) -> [CGDirectDisplayID] {
        var count: UInt32 = 0
        var ids = [CGDirectDisplayID](repeating: 0, count: 32)
        guard fn(UInt32(ids.count), &ids, &count) == .success else { return [] }
        return Array(ids.prefix(Int(count)))
    }

    private static func stored(_ key: String) -> [String: String] {
        UserDefaults.standard.dictionary(forKey: key) as? [String: String] ?? [:]
    }

    private static func store(_ value: [String: String], _ key: String) {
        if value != stored(key) { UserDefaults.standard.set(value, forKey: key) }
    }

    /// What tells one monitor from another across display IDs, or nil when the monitor reports
    /// no serial number: then two monitors of the same model look the same
    private static func identity(_ id: CGDirectDisplayID) -> String? {
        let serial = CGDisplaySerialNumber(id)
        guard serial != 0 else { return nil }
        return "\(CGDisplayVendorNumber(id))-\(CGDisplayModelNumber(id))-\(serial)"
    }

    /// Disconnected IDs that are an old ID of a monitor now online under another ID. macOS can
    /// give a monitor a new ID (after an OS update, for example), and the old one stays in the
    /// private list. Only a stored identity counts, since a disconnected ID reports none
    public static func staleIDs(offline: [CGDirectDisplayID], online: [CGDirectDisplayID],
                                identities: [String: String]) -> Set<CGDirectDisplayID> {
        let onlineIdentities = Set(online.compactMap { identities[String($0)] })
        return Set(offline.filter { identities[String($0)].map(onlineIdentities.contains) ?? false })
    }

    /// Connected external displays, plus disconnected ones this app has seen before
    public static func externals() -> [ExternalDisplay] {
        let online = list(CGGetOnlineDisplayList).filter { CGDisplayIsBuiltin($0) == 0 }
        var names = stored(namesKey)
        var identities = stored(identitiesKey)
        for screen in NSScreen.screens {
            guard let id = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID,
                  online.contains(id) else { continue }
            names[String(id)] = screen.localizedName
        }
        for id in online {
            // A mirrored external display is not in NSScreen. Without a name it would drop out of
            // the list once disconnected and could not be reconnected, so store a placeholder name
            if names[String(id)] == nil { names[String(id)] = "Display \(id)" }
            identities[String(id)] = identity(id)
        }

        // The private list keeps disconnected IDs but also contains unidentified ones, so only
        // IDs seen before as external displays count as disconnected
        var offline = (allListFn.map(list) ?? []).filter {
            !online.contains($0) && CGDisplayIsBuiltin($0) == 0 && names[String($0)] != nil
        }
        let stale = staleIDs(offline: offline, online: online, identities: identities)
        offline.removeAll(where: stale.contains)
        for id in stale {
            names[String(id)] = nil
            identities[String(id)] = nil
        }
        store(names, namesKey)
        store(identities, identitiesKey)

        return (online.map { ($0, true) } + offline.map { ($0, false) })
            .map { ExternalDisplay(id: $0.0, name: names[String($0.0)] ?? "Display \($0.0)", isConnected: $0.1) }
            .sorted { $0.id < $1.id }
    }

    /// The state of an online display that decides whether disconnecting is safe
    public struct OnlineState: Sendable {
        public var id: CGDirectDisplayID
        public var isBuiltin: Bool
        public var isAsleep = false
        public var isActive = true
        public var isInMirrorSet = false

        public init(id: CGDirectDisplayID, isBuiltin: Bool, isAsleep: Bool = false,
                    isActive: Bool = true, isInMirrorSet: Bool = false) {
            self.id = id
            self.isBuiltin = isBuiltin
            self.isAsleep = isAsleep
            self.isActive = isActive
            self.isInMirrorSet = isInMirrorSet
        }

        /// A mirrored display is not active but still shows the desktop
        var isShowing: Bool { !isAsleep && (isActive || isInMirrorSet) }
    }

    private static func onlineStates() -> [OnlineState] {
        list(CGGetOnlineDisplayList).map {
            OnlineState(id: $0, isBuiltin: CGDisplayIsBuiltin($0) != 0, isAsleep: CGDisplayIsAsleep($0) != 0,
                        isActive: CGDisplayIsActive($0) != 0, isInMirrorSet: CGDisplayIsInMirrorSet($0) != 0)
        }
    }

    /// Why disconnecting `ids` is refused, or nil when it is safe. Never disconnect the
    /// built-in display. If it is not showing (no built-in display, the lid closed, or asleep),
    /// disconnect nothing, because that could lose the last screen
    public static func refusal(toDisconnect ids: [CGDirectDisplayID], online: [OnlineState]) -> DisplayError? {
        let builtins = online.filter(\.isBuiltin)
        guard builtins.contains(where: \.isShowing),
              !ids.contains(where: { id in builtins.contains { $0.id == id } }) else {
            return .builtinUnavailable
        }
        return nil
    }

    public static func setConnected(_ connected: Bool, ids: [CGDirectDisplayID]) throws {
        guard !ids.isEmpty else { return }
        guard let setEnabledFn else { throw DisplayError.apiUnavailable }
        if !connected, let refusal = refusal(toDisconnect: ids, online: onlineStates()) {
            throw refusal
        }
        var config: CGDisplayConfigRef?
        var error = CGBeginDisplayConfiguration(&config)
        guard error == .success else { throw DisplayError.configurationFailed(error) }
        for id in ids {
            error = setEnabledFn(config, id, connected)
            guard error == .success else {
                CGCancelDisplayConfiguration(config)
                throw DisplayError.configurationFailed(error)
            }
        }
        error = CGCompleteDisplayConfiguration(config, .forSession)
        guard error == .success else { throw DisplayError.configurationFailed(error) }
    }

    public static func disconnectAll() throws {
        try setConnected(false, ids: externals().filter(\.isConnected).map(\.id))
    }

    public static func connectAll() throws {
        try setConnected(true, ids: externals().filter { !$0.isConnected }.map(\.id))
    }
}
