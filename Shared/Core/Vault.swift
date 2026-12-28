import Foundation
import Security

/// Storage shared by the app and the widget without an App Group.
///
/// Fuad Sign installs with Xcode's free account from the command line, and there App Groups come out empty. Every free
/// profile does allow a shared keychain group, so the two JSON files live there instead. Fuad Sign writes the group's
/// full name (with the team id) to Info.plist as `FSKeychainGroup`.
enum Vault {
    static let group = Bundle.main.object(forInfoDictionaryKey: "FSKeychainGroup") as? String

    enum Read {
        case data(Data)
        case missing
        case unavailable // e.g. the phone was restarted and not unlocked yet: never write over what may be there
    }

    private static func query(_ name: String) -> [CFString: Any] {
        [kSecClass: kSecClassGenericPassword, kSecAttrService: "slovo.store", kSecAttrAccount: name, kSecAttrAccessGroup: group ?? ""]
    }

    static func read(_ name: String) -> Read {
        var q = query(name)
        q[kSecReturnData] = true
        q[kSecMatchLimit] = kSecMatchLimitOne
        var out: CFTypeRef?
        switch SecItemCopyMatching(q as CFDictionary, &out) {
        case errSecSuccess:
            guard let packed = out as? Data, let data = try? (packed as NSData).decompressed(using: .lzfse) as Data else { return .unavailable }
            return .data(data)
        case errSecItemNotFound: return .missing
        default: return .unavailable
        }
    }

    @discardableResult
    static func write(_ data: Data, _ name: String) -> Bool {
        guard let packed = try? (data as NSData).compressed(using: .lzfse) as Data else { return false }
        let status = SecItemUpdate(query(name) as CFDictionary, [kSecValueData: packed] as CFDictionary)
        guard status == errSecItemNotFound else { return status == errSecSuccess }
        var q = query(name)
        q[kSecValueData] = packed
        q[kSecAttrAccessible] = kSecAttrAccessibleAfterFirstUnlock // the widget also draws on a locked phone
        return SecItemAdd(q as CFDictionary, nil) == errSecSuccess
    }
}
