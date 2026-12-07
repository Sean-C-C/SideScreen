package com.sidescreen.app

import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class WifiBindingPolicyTest {
    @Test
    fun homeNetworkAddressesStayPinnedToWifi() {
        assertTrue(WifiBindingPolicy.shouldBindToWifi("192.168.1.20"))
        assertTrue(WifiBindingPolicy.shouldBindToWifi("10.0.0.5"))
        assertTrue(WifiBindingPolicy.shouldBindToWifi("172.16.0.9"))
        assertTrue(WifiBindingPolicy.shouldBindToWifi("172.31.255.1"))
    }

    @Test
    fun tailscaleAddressesUseNormalRouting() {
        assertFalse(WifiBindingPolicy.shouldBindToWifi("100.101.102.103"))
        assertFalse(WifiBindingPolicy.shouldBindToWifi("100.64.0.1"))
        assertFalse(WifiBindingPolicy.shouldBindToWifi("my-mac.tail1234.ts.net"))
        assertFalse(WifiBindingPolicy.shouldBindToWifi("my-mac"))
    }

    @Test
    fun otherAddressesUseNormalRouting() {
        assertFalse(WifiBindingPolicy.shouldBindToWifi("172.32.0.1"))
        assertFalse(WifiBindingPolicy.shouldBindToWifi("8.8.8.8"))
        assertFalse(WifiBindingPolicy.shouldBindToWifi(""))
    }

    @Test
    fun recognisesTailscaleHosts() {
        assertTrue(WifiBindingPolicy.isTailscaleHost("100.64.0.1"))
        assertTrue(WifiBindingPolicy.isTailscaleHost("100.127.255.254"))
        assertTrue(WifiBindingPolicy.isTailscaleHost("My-Mac.tail1234.TS.NET."))
        assertFalse(WifiBindingPolicy.isTailscaleHost("100.128.0.1"))
        assertFalse(WifiBindingPolicy.isTailscaleHost("100.63.0.1"))
        assertFalse(WifiBindingPolicy.isTailscaleHost("192.168.1.20"))
    }

    @Test
    fun rejectsMalformedIPv4() {
        assertNull(WifiBindingPolicy.parseIPv4("256.1.1.1"))
        assertNull(WifiBindingPolicy.parseIPv4("1.2.3"))
        assertNull(WifiBindingPolicy.parseIPv4("1.2.3.4.5"))
        assertNull(WifiBindingPolicy.parseIPv4("a.b.c.d"))
        assertNull(WifiBindingPolicy.parseIPv4("1..2.3"))
    }
}
