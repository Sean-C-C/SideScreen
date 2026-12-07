import XCTest
@testable import SideScreen

final class PairingHostTests: XCTestCase {
    func testAutomaticPrefersTailscale() {
        XCTAssertEqual(PairingHost.choose(mode: .automatic, customHost: "", tailscaleIP: "100.101.1.2", lanIP: "192.168.1.5"), "100.101.1.2")
        XCTAssertEqual(PairingHost.choose(mode: .automatic, customHost: "", tailscaleIP: nil, lanIP: "192.168.1.5"), "192.168.1.5")
        XCTAssertNil(PairingHost.choose(mode: .automatic, customHost: "", tailscaleIP: nil, lanIP: nil))
    }

    func testFixedModes() {
        XCTAssertEqual(PairingHost.choose(mode: .tailscale, customHost: "", tailscaleIP: "100.64.0.1", lanIP: "10.0.0.2"), "100.64.0.1")
        XCTAssertNil(PairingHost.choose(mode: .tailscale, customHost: "", tailscaleIP: nil, lanIP: "10.0.0.2"))
        XCTAssertEqual(PairingHost.choose(mode: .wifi, customHost: "", tailscaleIP: "100.64.0.1", lanIP: "10.0.0.2"), "10.0.0.2")
        XCTAssertEqual(PairingHost.choose(mode: .custom, customHost: " My-Mac.tail1234.ts.net ", tailscaleIP: "100.64.0.1", lanIP: nil), "my-mac.tail1234.ts.net")
    }

    func testNormalizeCustomCleansPastedValues() {
        XCTAssertEqual(PairingHost.normalizeCustom("my-mac.tail1234.ts.net."), "my-mac.tail1234.ts.net")
        XCTAssertEqual(PairingHost.normalizeCustom("http://my-mac:54321/"), "my-mac")
        XCTAssertEqual(PairingHost.normalizeCustom("100.101.1.2:54321"), "100.101.1.2")
    }

    func testNormalizeCustomRejectsGarbage() {
        XCTAssertNil(PairingHost.normalizeCustom(""))
        XCTAssertNil(PairingHost.normalizeCustom("   "))
        XCTAssertNil(PairingHost.normalizeCustom("my mac"))
        XCTAssertNil(PairingHost.normalizeCustom("a..b"))
        XCTAssertNil(PairingHost.normalizeCustom("-bad.host"))
        XCTAssertNil(PairingHost.normalizeCustom("mac?x=1"))
    }

    func testTailscaleRange() {
        XCTAssertTrue(LANAddressResolver.isTailscale("100.64.0.1"))
        XCTAssertTrue(LANAddressResolver.isTailscale("100.127.255.254"))
        XCTAssertFalse(LANAddressResolver.isTailscale("100.63.255.255"))
        XCTAssertFalse(LANAddressResolver.isTailscale("100.128.0.1"))
        XCTAssertFalse(LANAddressResolver.isTailscale("192.168.1.5"))
        XCTAssertFalse(LANAddressResolver.isTailscale("100.64.0"))
    }

    func testPickLANSkipsTailscale() {
        let candidates = [(name: "utun4", ip: "100.101.1.2"), (name: "en0", ip: "192.168.1.5")]
        XCTAssertEqual(LANAddressResolver.pickLAN(from: candidates), "192.168.1.5")
        XCTAssertNil(LANAddressResolver.pickLAN(from: [(name: "utun4", ip: "100.101.1.2")]))
        XCTAssertEqual(LANAddressResolver.pickLAN(from: [(name: "bridge0", ip: "10.0.0.2")]), "10.0.0.2")
    }
}
