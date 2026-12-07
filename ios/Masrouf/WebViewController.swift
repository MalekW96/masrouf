import UIKit
import WebKit

final class WebViewController: UIViewController, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandlerWithReply {
    static let startURL = URL(string: "masrouf://app/index.html")!
    private(set) var web: WKWebView!

    override func loadView() {
        let cfg = WKWebViewConfiguration()
        cfg.setURLSchemeHandler(AppSchemeHandler(), forURLScheme: "masrouf")
        cfg.userContentController.addScriptMessageHandler(self, contentWorld: .page, name: "masrouf")
        cfg.allowsInlineMediaPlayback = true
        web = WKWebView(frame: .zero, configuration: cfg)
        web.navigationDelegate = self
        web.uiDelegate = self
        web.scrollView.contentInsetAdjustmentBehavior = .never   // the page handles safe areas with env()
        web.isOpaque = false
        web.backgroundColor = UIColor(red: 1, green: 0.973, blue: 0.925, alpha: 1)
        view = web
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        web.load(URLRequest(url: Self.startURL))
    }

    func reloadApp() {
        web.load(URLRequest(url: Self.startURL, cachePolicy: .reloadIgnoringLocalCacheData))
    }

    // Open outside links in Safari, keep app pages inside.
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else { decisionHandler(.cancel); return }
        if url.scheme == "masrouf" || url.scheme == "blob" || url.scheme == "data" || url.scheme == "about" {
            decisionHandler(.allow)
        } else {
            if navigationAction.navigationType == .linkActivated || navigationAction.targetFrame == nil {
                UIApplication.shared.open(url)
            }
            decisionHandler(.cancel)
        }
    }

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = navigationAction.request.url, url.scheme == "https" { UIApplication.shared.open(url) }
        return nil
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        reloadApp()
    }

    // window.webkit.messageHandlers.masrouf.postMessage({cmd, args}) -> JSON string
    func userContentController(_ userContentController: WKUserContentController,
                               didReceive message: WKScriptMessage,
                               replyHandler: @escaping (Any?, String?) -> Void) {
        guard let body = message.body as? [String: Any], let cmd = body["cmd"] as? String else {
            replyHandler(Bridge.encode(["ok": false, "error": "Bad message"]), nil)
            return
        }
        let args = body["args"] as? [String: Any] ?? [:]
        Bridge.handle(cmd: cmd, args: args, vc: self) { result in
            let out: [String: Any]
            switch result {
            case .success(let value): out = ["ok": true, "value": value ?? NSNull()]
            case .failure(let error): out = ["ok": false, "error": error.localizedDescription]
            }
            DispatchQueue.main.async { replyHandler(Bridge.encode(out), nil) }
        }
    }
}

/// Serves masrouf://app/index.html (downloaded update or built-in page) and masrouf://app/photos/<name>.
final class AppSchemeHandler: NSObject, WKURLSchemeHandler {
    func webView(_ webView: WKWebView, start urlSchemeTask: WKURLSchemeTask) {
        guard let url = urlSchemeTask.request.url else { return }
        var path = url.path
        if path.hasPrefix("/") { path.removeFirst() }
        var data: Data?
        var mime = "text/html; charset=utf-8"
        if path.isEmpty || path == "index.html" {
            data = WebUpdates.indexHTML()
        } else if path.hasPrefix("photos/"), let name = try? Storage.safeName(String(path.dropFirst(7))) {
            data = try? Data(contentsOf: Storage.photosDir.appendingPathComponent(name))
            mime = "image/jpeg"
        }
        guard let body = data,
              let resp = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1",
                                         headerFields: ["Content-Type": mime, "Cache-Control": "no-cache",
                                                        "Content-Length": String(body.count)]) else {
            urlSchemeTask.didFailWithError(NSError(domain: "Masrouf", code: 404,
                                                   userInfo: [NSLocalizedDescriptionKey: "Not found"]))
            return
        }
        urlSchemeTask.didReceive(resp)
        urlSchemeTask.didReceive(body)
        urlSchemeTask.didFinish()
    }

    func webView(_ webView: WKWebView, stop urlSchemeTask: WKURLSchemeTask) {}
}
