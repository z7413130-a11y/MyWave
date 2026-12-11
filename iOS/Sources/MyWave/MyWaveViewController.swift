import UIKit
import WebKit
import libroot

private struct MyWaveFailure: Error {
    let message: String
    let status: Int
    init(_ message: String, _ status: Int = 0) { self.message = message; self.status = status }
}

private final class MyWaveNoRedirect: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) { completionHandler(nil) }
}

private final class MyWaveResponseBox: @unchecked Sendable {
    private let lock = NSLock()
    private var result: Result<(Int, Data), Error>?
    func store(_ value: Result<(Int, Data), Error>) { lock.lock(); defer { lock.unlock() }; result=value }
    func read() -> Result<(Int, Data), Error>? { lock.lock(); defer { lock.unlock() }; return result }
}

private final class MyWaveAITransport {
    private let session: URLSession
    init() {
        let c = URLSessionConfiguration.ephemeral; c.timeoutIntervalForRequest = 12; c.timeoutIntervalForResource = 20; c.httpShouldSetCookies = false
        session = URLSession(configuration: c, delegate: MyWaveNoRedirect(), delegateQueue: nil)
    }
    deinit { session.invalidateAndCancel() }
    private func request(_ url: URL, _ method: String, _ headers: [String: String], _ body: Data?) throws -> (Int, Data) {
        var r = URLRequest(url: url); r.httpMethod = method; r.httpBody = body; for (k,v) in headers { r.setValue(v, forHTTPHeaderField: k) }
        let sem = DispatchSemaphore(value: 0); let box = MyWaveResponseBox()
        let task = session.dataTask(with: r) { data,response,error in
            defer { sem.signal() }; if let e = error { box.store(.failure(e)); return }
            guard let http = response as? HTTPURLResponse, let data = data, data.count <= 8_000_000 else { box.store(.failure(MyWaveFailure("Invalid server response"))); return }
            box.store(.success((http.statusCode,data)))
        }; task.resume()
        guard sem.wait(timeout: .now()+23) == .success else { task.cancel(); throw MyWaveFailure("Network timeout") }
        guard let result = box.read() else { throw MyWaveFailure("Empty server response") }; return try result.get()
    }
    func perform(_ op: String, _ args: [String: Any]) throws -> Any {
        switch op {
        case "http":
            guard let raw=args["url"] as? String, let u=URL(string:raw), u.scheme=="https", let host=u.host, !host.isEmpty, u.user==nil,u.password==nil, u.query==nil, u.fragment==nil,u.path.hasSuffix("/chat/completions"),host != "api.spotify.com", args["method"] as? String == "POST", let text=args["body"] as? String, text.utf8.count<200_000 else { throw MyWaveFailure("Only explicit HTTPS AI chat-completions requests are supported") }
            let supplied=args["headers"] as? [String:String] ?? [:]; var headers=["Content-Type":"application/json"]
            for (k,v) in supplied where k.lowercased()=="authorization" { guard !v.contains("\n"), !v.contains("\r") else { throw MyWaveFailure("Invalid header") }; headers["Authorization"]=v }
            let (status,data)=try request(u,"POST",headers,Data(text.utf8)); return ["status":status,"body":String(data:data,encoding:.utf8) ?? ""]
        default: throw MyWaveFailure("Unsupported bridge operation: \(op)")
        }
    }
}

private final class MyWaveWeakHandler: NSObject, WKScriptMessageHandler {
    weak var owner: MyWaveViewController?
    init(_ owner: MyWaveViewController) { self.owner=owner }
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) { owner?.receive(message) }
}

private final class MyWaveAssetHandler: NSObject, WKURLSchemeHandler {
    let folder: URL
    init(_ folder: URL) { self.folder=folder }
    func webView(_ webView: WKWebView, start urlSchemeTask: WKURLSchemeTask) {
        guard let url=urlSchemeTask.request.url,url.host=="app" else { urlSchemeTask.didFailWithError(MyWaveFailure("Invalid asset URL"));return }
        let file=url.lastPathComponent; let allowed=["index.html","mywave.css","ios.css","react.production.min.js","react-dom.production.min.js","artwork-cache.js","ios-transport.js","ios-adapter.js","mobile-gestures.js","mywave-core.js","ios-settings.js"]
        guard allowed.contains(file),url.path=="/"+file,let data=try? Data(contentsOf:folder.appendingPathComponent(file)) else { urlSchemeTask.didFailWithError(MyWaveFailure("Asset not found"));return }
        let type=file.hasSuffix(".html") ? "text/html" : file.hasSuffix(".css") ? "text/css":"application/javascript"
        urlSchemeTask.didReceive(URLResponse(url:url,mimeType:type,expectedContentLength:data.count,textEncodingName:"utf-8"));urlSchemeTask.didReceive(data);urlSchemeTask.didFinish()
    }
    func webView(_ webView: WKWebView, stop urlSchemeTask: WKURLSchemeTask) {}
}

final class MyWaveViewController: MyWavePageViewController, WKNavigationDelegate {
    var openPreferencesOnLoad = false
    private var web: WKWebView!
    private let ai = MyWaveAITransport()
    private var generation = UUID()
    private let worker = DispatchQueue(label:"MyWave.iOS.bridge", qos:.userInitiated)
    private var resources: URL? {
        let injected=Bundle.main.url(forResource:"MyWave",withExtension:"bundle")
        let installed=URL(fileURLWithPath:jbRootPath("/Library/Application Support/MyWave.bundle"))
        let candidates = [injected, Optional(installed), URL(fileURLWithPath: "/var/jb/Library/Application Support/MyWave.bundle"), URL(fileURLWithPath: "/Library/Application Support/MyWave.bundle")].compactMap { $0 }
        return candidates.map { $0.appendingPathComponent("MyWave", isDirectory: true) }.first { FileManager.default.fileExists(atPath: $0.appendingPathComponent("index.html").path) }
    }
    override func viewDidLoad() {
        super.viewDidLoad(); title="Моя волна"; view.backgroundColor=UIColor(white:0.07,alpha:1)
        navigationItem.rightBarButtonItem=UIBarButtonItem(image:UIImage(systemName:"gearshape"),style:.plain,target:self,action:#selector(settings))
        loadPage()
    }
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if MyWaveNativeSpotify.shared.identity.isEmpty { notice("Нативный адаптер Spotify ещё не подключён. OAuth не требуется.") }
    }
    private func loadPage() {
        generation=UUID(); web?.removeFromSuperview(); web?.configuration.userContentController.removeScriptMessageHandler(forName:"mywave")
        guard let folder=resources, FileManager.default.fileExists(atPath:folder.appendingPathComponent("index.html").path) else {
            let label=UILabel(); label.text="MyWave assets missing. Run the asset builder.";label.textColor = .white;label.numberOfLines=0;label.frame=view.bounds.insetBy(dx:24,dy:24);label.autoresizingMask=[.flexibleWidth,.flexibleHeight];view.addSubview(label);return
        }
        let c=WKWebViewConfiguration();c.websiteDataStore = .default();c.setURLSchemeHandler(MyWaveAssetHandler(folder),forURLScheme:"mywave-local")
        c.userContentController.add(MyWaveWeakHandler(self),name:"mywave")
        let id=MyWaveNativeSpotify.shared.identity
        c.userContentController.addUserScript(WKUserScript(source:"window.__mwIOSIdentity='\(id)';",injectionTime:.atDocumentStart,forMainFrameOnly:true))
        let w=WKWebView(frame:.zero,configuration:c);web=w;w.navigationDelegate=self;w.isOpaque=false;w.backgroundColor=view.backgroundColor;w.scrollView.backgroundColor=view.backgroundColor;w.translatesAutoresizingMaskIntoConstraints=false;view.addSubview(w)
        NSLayoutConstraint.activate([w.leadingAnchor.constraint(equalTo:view.safeAreaLayoutGuide.leadingAnchor),w.trailingAnchor.constraint(equalTo:view.safeAreaLayoutGuide.trailingAnchor),w.topAnchor.constraint(equalTo:view.safeAreaLayoutGuide.topAnchor),w.bottomAnchor.constraint(equalTo:view.safeAreaLayoutGuide.bottomAnchor)])
        w.load(URLRequest(url:URL(string:"mywave-local://app/index.html")!))
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard openPreferencesOnLoad else { return }
        openPreferencesOnLoad = false
        settings()
    }
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy)->Void) {
        let u=navigationAction.request.url; decisionHandler(u?.scheme=="mywave-local" && u?.host=="app" && u?.path=="/index.html" ? .allow:.cancel)
    }
    @objc private func settings() { web?.evaluateJavaScript("window.__mwIOSSettings && window.__mwIOSSettings()",completionHandler:nil) }
    private func notice(_ message:String) { guard presentedViewController==nil,viewIfLoaded?.window != nil else { return };let a=UIAlertController(title:"MyWave",message:String(message.prefix(300)),preferredStyle:.alert);a.addAction(UIAlertAction(title:"OK",style:.default));present(a,animated:true) }
    fileprivate func receive(_ message:WKScriptMessage) {
        guard message.frameInfo.isMainFrame,message.webView===web,let b=message.body as? [String:Any],let kind=b["kind"] as? String else { return }
        if kind=="notify" { if let m=b["message"] as? String { notice(m) };return };if kind=="reload" { loadPage();return }
        guard kind=="rpc",let id=b["id"] as? String,id.range(of:"^[0-9]{1,15}$",options:.regularExpression) != nil,let op=b["op"] as? String,let raw=b["raw"] as? String,raw.utf8.count<300_000,let d=raw.data(using:.utf8),let args=(try? JSONSerialization.jsonObject(with:d)) as? [String:Any] else { return }
        let ai=self.ai,gen=generation
        let work: () -> Void = { [weak self] in
            guard self != nil else { return }
            let reply:[String:Any]
            do { reply=["ok":true,"value":try (op == "http" ? ai.perform(op,args) : MyWaveNativeSpotify.shared.perform(op,args))] }
            catch let e as MyWaveFailure { reply=["ok":false,"error":e.message,"status":e.status] }
            catch let e as MyWaveNativeError { reply=["ok":false,"error":e.message,"status":0] }
            catch { reply=["ok":false,"error":"Native bridge or network error","status":0] }
            guard let data=try? JSONSerialization.data(withJSONObject:reply),let raw=String(data:data,encoding:.utf8),let payload=try? JSONSerialization.data(withJSONObject:[id,raw]),let json=String(data:payload,encoding:.utf8) else { return }
            DispatchQueue.main.async { [weak self] in guard let self=self,self.generation==gen else { return };self.web?.evaluateJavaScript("window.__mwReply.apply(null,\(json))",completionHandler:nil) }
        }
        if op == "http" { worker.async(execute:work) } else { work() }
    }
}
