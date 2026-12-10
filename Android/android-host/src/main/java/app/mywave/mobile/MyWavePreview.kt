package app.mywave.mobile

import android.annotation.SuppressLint
import android.content.Context
import android.webkit.JavascriptInterface
import android.webkit.WebResourceRequest
import android.webkit.WebView
import android.webkit.WebViewClient
import org.json.JSONArray

/** Own contract, to be implemented with verified upstream read-only calls.
 * Do not pass an access token or other credentials into JavaScript.
 * Methods run on a WebView bridge thread. Candidate fetch must be bounded and cancellable by provider.
 */
interface MyWaveReadProvider {
    fun accountId(): String
    fun candidates(account: String, requestJson: String): JSONArray
}

class ReadBridge(context: Context, private val provider: MyWaveReadProvider) {
    private val prefs = context.getSharedPreferences("mywave_mobile_preview_v1", Context.MODE_PRIVATE)
    private fun validate(account: String, key: String) {
        require(account.isNotBlank() && provider.accountId() == account) { "Account changed" }
        require(key == "mw-mobile-prefs-v1" || key.startsWith("my-wave-")) { "Invalid key" }
    }
    private fun slot(account: String, key: String): String = "${account.length}:$account:$key"
    @JavascriptInterface fun accountId(): String = provider.accountId()
    @JavascriptInterface fun getItem(account: String, key: String): String? {
        validate(account,key); return prefs.getString(slot(account,key),null)
    }
    @JavascriptInterface fun setItem(account: String, key: String, value: String) {
        validate(account,key); require(value.length <= 1_000_000); prefs.edit().putString(slot(account,key),value).apply()
    }
    @JavascriptInterface fun getCandidates(account: String, requestJson: String): String {
        require(account.isNotBlank() && provider.accountId() == account)
        require(requestJson.length <= 16_384)
        val result = provider.candidates(account,requestJson)
        require(provider.accountId() == account && result.length() <= 1000)
        return result.toString()
    }
}

/** Mount only inside a trusted native screen; never navigate to remote content.
 * Source template: Android SDK compilation and Spotify insertion not yet verified.
 */
@SuppressLint("SetJavaScriptEnabled")
fun createMyWavePreview(context: Context, provider: MyWaveReadProvider): WebView {
    val html = context.assets.open("mywave-preview.html").bufferedReader(Charsets.UTF_8).use { it.readText() }
    return WebView(context).apply {
        settings.javaScriptEnabled = true
        settings.domStorageEnabled = false
        settings.allowFileAccess = false
        settings.allowContentAccess = false
        settings.blockNetworkLoads = true
        webViewClient = object : WebViewClient() {
            override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest): Boolean = true
            @Deprecated("Legacy API")
            override fun shouldOverrideUrlLoading(view: WebView, url: String): Boolean = true
        }
        addJavascriptInterface(ReadBridge(context.applicationContext, provider), "MyWaveAndroid")
        loadDataWithBaseURL("https://mywave.invalid/", html, "text/html", "UTF-8", null)
    }
}

fun destroyMyWavePreview(view: WebView) {
    view.removeJavascriptInterface("MyWaveAndroid")
    view.stopLoading()
    view.destroy()
}
