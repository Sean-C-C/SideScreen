package com.sidescreen.app

/**
 * Decides whether a wireless connection should be pinned to the Wi-Fi network.
 *
 * Pinning to Wi-Fi works around Android setups that route LAN traffic the wrong
 * way, but it also skips any VPN. Tailscale is a VPN on Android, so a pinned
 * socket can't reach a Tailscale address (100.64.0.0/10) or resolve a MagicDNS
 * name. We therefore pin only for plain home-network addresses, and let every
 * other host (Tailscale IPs, MagicDNS or any other name) use Android's normal
 * routing, which includes the VPN.
 */
object WifiBindingPolicy {
    fun shouldBindToWifi(host: String): Boolean {
        val octets = parseIPv4(host) ?: return false
        val (a, b) = octets
        return a == 10 ||
            (a == 172 && b in 16..31) ||
            (a == 192 && b == 168)
    }

    /** True for 100.64.0.0/10 (Tailscale IPs) or a *.ts.net MagicDNS name. */
    fun isTailscaleHost(host: String): Boolean {
        val h = host.trim().trimEnd('.').lowercase()
        if (h.endsWith(".ts.net")) return true
        val octets = parseIPv4(h) ?: return false
        return octets[0] == 100 && octets[1] in 64..127
    }

    /** Parses a dotted IPv4 literal without any DNS lookup; null if it isn't one. */
    internal fun parseIPv4(host: String): List<Int>? {
        val parts = host.trim().split('.')
        if (parts.size != 4) return null
        val octets =
            parts.map { part ->
                if (part.isEmpty() || part.length > 3 || !part.all { it in '0'..'9' }) return null
                part.toInt().takeIf { it <= 255 } ?: return null
            }
        return octets
    }
}
