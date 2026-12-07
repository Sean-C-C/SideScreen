import Foundation

/// Which address the Mac puts in the pairing QR code.
enum PairingHostMode: String, CaseIterable, Codable {
    /// Tailscale address when Tailscale is running, otherwise the Wi-Fi address.
    case automatic
    /// Always the Tailscale address (100.x.y.z).
    case tailscale
    /// Always the home-network (Wi-Fi / Ethernet) address.
    case wifi
    /// A host typed by the user: an IP or a MagicDNS name such as my-mac.tailnet.ts.net.
    case custom

    var label: String {
        switch self {
        case .automatic: return "Auto"
        case .tailscale: return "Tailscale"
        case .wifi: return "Wi-Fi"
        case .custom: return "Custom"
        }
    }
}

enum PairingHost {
    /// Picks the host for the QR code. Returns nil when the chosen source has no address.
    static func choose(mode: PairingHostMode, customHost: String, tailscaleIP: String?, lanIP: String?) -> String? {
        switch mode {
        case .automatic: return tailscaleIP ?? lanIP
        case .tailscale: return tailscaleIP
        case .wifi: return lanIP
        case .custom: return normalizeCustom(customHost)
        }
    }

    /// The host the QR code should carry right now, from the live network state.
    static func current(mode: PairingHostMode, customHost: String) -> String? {
        choose(mode: mode,
               customHost: customHost,
               tailscaleIP: LANAddressResolver.tailscaleIPv4(),
               lanIP: LANAddressResolver.primaryIPv4())
    }

    /// Cleans up a typed host: trims spaces, drops a pasted "http://" or "sidescreen://",
    /// a trailing ":port", path or dot. Returns nil unless what is left is a plain
    /// hostname or IPv4 address (letters, digits, dots and hyphens only).
    static func normalizeCustom(_ raw: String) -> String? {
        var host = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if let schemeEnd = host.range(of: "://") {
            host = String(host[schemeEnd.upperBound...])
        }
        if let slash = host.firstIndex(of: "/") {
            host = String(host[..<slash])
        }
        if let colon = host.firstIndex(of: ":") {
            host = String(host[..<colon])
        }
        while host.hasSuffix(".") { host.removeLast() }
        host = host.lowercased()

        guard !host.isEmpty, host.count <= 253 else { return nil }
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789.-")
        guard host.unicodeScalars.allSatisfy({ allowed.contains($0) }) else { return nil }
        let labels = host.split(separator: ".", omittingEmptySubsequences: false)
        guard labels.allSatisfy({ !$0.isEmpty && $0.count <= 63 && !$0.hasPrefix("-") && !$0.hasSuffix("-") })
        else { return nil }
        return host
    }
}
