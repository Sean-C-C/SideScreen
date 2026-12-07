import Foundation
import Darwin

enum LANAddressResolver {
    /// Every up, non-loopback, non-link-local IPv4 address with its interface name.
    static func ipv4Candidates() -> [(name: String, ip: String)] {
        var ifaddrPtr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddrPtr) == 0, let first = ifaddrPtr else { return [] }
        defer { freeifaddrs(ifaddrPtr) }

        var candidates: [(name: String, ip: String)] = []
        var ptr: UnsafeMutablePointer<ifaddrs>? = first
        while let cur = ptr {
            let flags = Int32(cur.pointee.ifa_flags)
            if let addr = cur.pointee.ifa_addr {
                let family = addr.pointee.sa_family
                if (flags & IFF_UP) != 0,
                   (flags & IFF_LOOPBACK) == 0,
                   family == sa_family_t(AF_INET) {
                    var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                    let rc = getnameinfo(
                        addr,
                        socklen_t(addr.pointee.sa_len),
                        &host, socklen_t(host.count),
                        nil, 0,
                        NI_NUMERICHOST
                    )
                    if rc == 0, let ip = String(validatingUTF8: host),
                       !isLoopback(ip), !isLinkLocal(ip) {
                        let name = String(cString: cur.pointee.ifa_name)
                        candidates.append((name, ip))
                    }
                }
            }
            ptr = cur.pointee.ifa_next
        }
        return candidates
    }

    /// Returns the Mac's home-network (LAN) IPv4 address, preferring `en0`
    /// (typical Wi-Fi / Ethernet). Tailscale addresses are left out: see
    /// `tailscaleIPv4()` for those.
    static func primaryIPv4() -> String? {
        pickLAN(from: ipv4Candidates())
    }

    /// Returns the Mac's Tailscale IPv4 address (100.64.0.0/10), if Tailscale is up.
    static func tailscaleIPv4() -> String? {
        ipv4Candidates().first(where: { isTailscale($0.ip) })?.ip
    }

    static func pickLAN(from candidates: [(name: String, ip: String)]) -> String? {
        let lan = candidates.filter { !isTailscale($0.ip) }
        if let en0 = lan.first(where: { $0.name == "en0" }) { return en0.ip }
        if let enN = lan.first(where: { $0.name.hasPrefix("en") }) { return enN.ip }
        return lan.first?.ip
    }

    /// True for Tailscale's address range, 100.64.0.0/10 (100.64.x.x to 100.127.x.x).
    static func isTailscale(_ ip: String) -> Bool {
        let parts = ip.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 4,
              let a = Int(parts[0]), let b = Int(parts[1]),
              parts.allSatisfy({ !$0.isEmpty && $0.allSatisfy(\.isNumber) && (Int($0) ?? 256) <= 255 })
        else { return false }
        return a == 100 && (64...127).contains(b)
    }

    static func isLoopback(_ ip: String) -> Bool {
        ip == "127.0.0.1" || ip == "::1" || ip.hasPrefix("127.")
    }

    static func isLinkLocal(_ ip: String) -> Bool {
        ip.hasPrefix("169.254.")
    }
}
