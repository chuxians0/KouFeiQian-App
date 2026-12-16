import Foundation
import Security

/// 完整银行卡号只存 Keychain，读取时系统要求面容 ID / 密码验证。
/// 不存支付密码和 CVV，不上传任何服务器。
enum KeychainStore {
    private static let service = "com.haoping.koufeiqian.cardnumbers"

    static func saveCardNumber(_ number: String, forCardID id: String) -> Bool {
        deleteCardNumber(forCardID: id)
        var accessError: Unmanaged<CFError>?
        guard let access = SecAccessControlCreateWithFlags(
            nil,
            kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly,
            [.biometryCurrentSet, .or, .devicePasscode],
            &accessError
        ) else { return false }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: id,
            kSecValueData as String: Data(number.utf8),
            kSecAttrAccessControl as String: access
        ]
        return SecItemAdd(query as CFDictionary, nil) == errSecSuccess
    }

    /// 读取会触发系统面容 ID 验证，验证不过返回 nil。
    static func loadCardNumber(forCardID id: String, reason: String = "查看完整银行卡号") -> String? {
        let context = LAContextBox(reason: reason)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: id,
            kSecReturnData as String: true,
            kSecUseAuthenticationContext as String: context.context
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func deleteCardNumber(forCardID id: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: id
        ]
        SecItemDelete(query as CFDictionary)
    }
}

import LocalAuthentication

private struct LAContextBox {
    let context = LAContext()
    init(reason: String) {
        context.localizedReason = reason
    }
}
