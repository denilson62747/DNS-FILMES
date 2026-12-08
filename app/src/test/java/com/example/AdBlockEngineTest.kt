package com.example

import com.example.adblock.AdBlockEngine
import com.example.adblock.NavigationDecision
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class AdBlockEngineTest {

    @Test
    fun `blocks known ad networks and trackers`() {
        assertTrue(AdBlockEngine.shouldBlockRequest("https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js"))
        assertTrue(AdBlockEngine.shouldBlockRequest("https://cdn.popads.net/pop.js"))
        assertTrue(AdBlockEngine.shouldBlockRequest("https://www.highperformanceformat.com/12345/invoke.js"))
        assertTrue(AdBlockEngine.shouldBlockRequest("https://www.pobreflixtv.now/wp-content/banners/ad_banner.png"))
    }

    @Test
    fun `allows first party site assets and video streams`() {
        assertFalse(AdBlockEngine.shouldBlockRequest("https://www.pobreflixtv.now/"))
        assertFalse(AdBlockEngine.shouldBlockRequest("https://www.pobreflixtv.now/assets/style.css"))
        assertFalse(AdBlockEngine.shouldBlockRequest("https://cdn.example-stream.com/movie/master.m3u8"))
        assertFalse(AdBlockEngine.shouldBlockRequest("https://cdn.example-stream.com/movie/segment01.ts"))
    }

    @Test
    fun `blocks external ad redirects and intent schemes`() {
        val intentDecision = AdBlockEngine.evaluateNavigation(
            targetUrl = "intent://open#Intent;scheme=http;end",
            currentPageUrl = AdBlockEngine.HOME_URL,
            hasUserGesture = true,
            adBlockEnabled = true,
            strictRedirectBlock = true,
        )
        assertTrue(intentDecision is NavigationDecision.Block)

        val autoRedirectDecision = AdBlockEngine.evaluateNavigation(
            targetUrl = "https://random-promo-site.xyz/offer",
            currentPageUrl = AdBlockEngine.HOME_URL,
            hasUserGesture = false,
            adBlockEnabled = true,
            strictRedirectBlock = true,
        )
        assertTrue(autoRedirectDecision is NavigationDecision.Block)

        val siteNavDecision = AdBlockEngine.evaluateNavigation(
            targetUrl = "https://www.pobreflixtv.now/filmes/",
            currentPageUrl = AdBlockEngine.HOME_URL,
            hasUserGesture = true,
            adBlockEnabled = true,
            strictRedirectBlock = true,
        )
        assertTrue(siteNavDecision is NavigationDecision.Allow)
    }
}
