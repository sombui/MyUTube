import UIKit
import WebKit

class ViewController: UIViewController, WKNavigationDelegate, WKUIDelegate {

    private var webView: WKWebView!
    private let toolbar = UIToolbar()
    private let homeURL = URL(string: "https://m.youtube.com")!
    private var backButton: UIBarButtonItem!
    private var forwardButton: UIBarButtonItem!
    private var observers: [NSKeyValueObservation] = []

    // เปิดได้เฉพาะเว็บ YouTube/Google ลิงก์อื่นส่งไปเปิดใน Safari
    private let allowedDomains = ["youtube.com", "youtu.be", "google.com", "google.co.th",
                                  "googlevideo.com", "ytimg.com", "gstatic.com",
                                  "googleusercontent.com", "accounts.google.com"]

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black

        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.allowsPictureInPictureMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.websiteDataStore = .default()   // จำการล็อกอิน

        webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        webView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(webView)

        let refresh = UIRefreshControl()
        refresh.addTarget(self, action: #selector(reloadPage), for: .valueChanged)
        webView.scrollView.refreshControl = refresh

        toolbar.translatesAutoresizingMaskIntoConstraints = false
        toolbar.barStyle = .black
        toolbar.tintColor = .white
        view.addSubview(toolbar)

        backButton = UIBarButtonItem(title: "◀", style: .plain, target: self, action: #selector(goBack))
        forwardButton = UIBarButtonItem(title: "▶", style: .plain, target: self, action: #selector(goForward))
        let home = UIBarButtonItem(title: "หน้าแรก", style: .plain, target: self, action: #selector(goHome))
        let reload = UIBarButtonItem(title: "↻", style: .plain, target: self, action: #selector(reloadPage))
        let space = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
        toolbar.items = [backButton, space, forwardButton, space, home, space, reload]

        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: toolbar.topAnchor),
            toolbar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            toolbar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            toolbar.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)
        ])

        observers.append(webView.observe(\.canGoBack, options: [.initial, .new]) { [weak self] wv, _ in
            self?.backButton.isEnabled = wv.canGoBack
        })
        observers.append(webView.observe(\.canGoForward, options: [.initial, .new]) { [weak self] wv, _ in
            self?.forwardButton.isEnabled = wv.canGoForward
        })

        webView.load(URLRequest(url: homeURL))
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { return .lightContent }

    @objc private func goBack() { if webView.canGoBack { webView.goBack() } }
    @objc private func goForward() { if webView.canGoForward { webView.goForward() } }
    @objc private func goHome() { webView.load(URLRequest(url: homeURL)) }
    @objc private func reloadPage() {
        webView.reload()
        webView.scrollView.refreshControl?.endRefreshing()
    }

    private func isAllowed(_ url: URL) -> Bool {
        guard let host = url.host?.lowercased() else { return true }
        return allowedDomains.contains { host == $0 || host.hasSuffix("." + $0) }
    }

    func webView(_ webView: WKWebView,
                 decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url,
              navigationAction.targetFrame?.isMainFrame ?? true,
              url.scheme == "http" || url.scheme == "https" else {
            decisionHandler(.allow); return
        }
        if isAllowed(url) {
            decisionHandler(.allow)
        } else {
            UIApplication.shared.open(url)
            decisionHandler(.cancel)
        }
    }

    func webView(_ webView: WKWebView,
                 createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction,
                 windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = navigationAction.request.url { webView.load(URLRequest(url: url)) }
        return nil
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        let alert = UIAlertController(title: "โหลดไม่สำเร็จ", message: error.localizedDescription, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "ลองใหม่", style: .default) { _ in self.reloadPage() })
        alert.addAction(UIAlertAction(title: "ปิด", style: .cancel))
        present(alert, animated: true)
    }
}
