import UIKit
import WebKit
import NodeMobile

@objc class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        let win = UIWindow(frame: UIScreen.main.bounds)
        win.rootViewController = RootViewController()
        win.makeKeyAndVisible()
        window = win
        return true
    }
}

class RootViewController: UIViewController, WKNavigationDelegate, WKUIDelegate, UITextFieldDelegate {
    private let webView: WKWebView
    private let topBar = UIView()
    private let statusLabel = UILabel()
    private let reloadButton = UIButton(type: .system)
    private let spinner = UIActivityIndicatorView(style: .medium)
    private var nodeStarted = false
    private var didLoadApp = false
    private let port = 3000

    override init(nibName nibNameOrNil: String?, bundle nibBundleOrNil: Bundle?) {
        let cfg = WKWebViewConfiguration()
        cfg.allowsInlineMediaPlayback = true
        cfg.mediaTypesRequiringUserActionForPlayback = []
        cfg.websiteDataStore = .default()
        webView = WKWebView(frame: .zero, configuration: cfg)
        super.init(nibName: nibNameOrNil, bundle: nibBundleOrNil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        topBar.translatesAutoresizingMaskIntoConstraints = false
        topBar.backgroundColor = UIColor.secondarySystemBackground
        view.addSubview(topBar)

        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        statusLabel.text = "离线模式 · 正在启动本地服务…"
        statusLabel.font = UIFont.systemFont(ofSize: 13)
        statusLabel.textColor = .secondaryLabel
        topBar.addSubview(statusLabel)

        spinner.translatesAutoresizingMaskIntoConstraints = false
        spinner.hidesWhenStopped = true
        topBar.addSubview(spinner)

        reloadButton.translatesAutoresizingMaskIntoConstraints = false
        reloadButton.setTitle("刷新", for: .normal)
        reloadButton.titleLabel?.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        reloadButton.addTarget(self, action: #selector(reloadTapped), for: .touchUpInside)
        topBar.addSubview(reloadButton)

        webView.translatesAutoresizingMaskIntoConstraints = false
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        view.addSubview(webView)

        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            topBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            topBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            topBar.heightAnchor.constraint(equalToConstant: 40),

            statusLabel.leadingAnchor.constraint(equalTo: topBar.leadingAnchor, constant: 12),
            statusLabel.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),
            statusLabel.trailingAnchor.constraint(lessThanOrEqualTo: spinner.leadingAnchor, constant: -8),

            spinner.trailingAnchor.constraint(equalTo: reloadButton.leadingAnchor, constant: -6),
            spinner.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),
            spinner.widthAnchor.constraint(equalToConstant: 20),

            reloadButton.trailingAnchor.constraint(equalTo: topBar.trailingAnchor, constant: -10),
            reloadButton.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),
            reloadButton.widthAnchor.constraint(equalToConstant: 48),

            webView.topAnchor.constraint(equalTo: topBar.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        loadPlaceholder("正在准备离线词库与本地 Node 服务，请稍候…")
        startLocalServerAndLoad()
    }

    private func loadPlaceholder(_ message: String) {
        let html = """
        <!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
        <style>body{font-family:-apple-system,BlinkMacSystemFont,"PingFang SC",sans-serif;background:#f4f8ff;display:flex;align-items:center;justify-content:center;height:80vh;margin:0;color:#284269;text-align:center;padding:24px}
        div{background:#fff;padding:24px;border-radius:18px;box-shadow:0 8px 24px rgba(30,60,120,.10);font-size:16px;line-height:1.7}</style></head><body><div>\(message)</div></body></html>
        """
        webView.loadHTMLString(html, baseURL: nil)
    }

    @objc private func reloadTapped() {
        if didLoadApp {
            webView.reload()
        } else {
            waitForServerAndLoad()
        }
    }

    private func prepareDataDirectory() -> String? {
        guard let webappDir = Bundle.main.resourceURL?.appendingPathComponent("webapp", isDirectory: true) else {
            return nil
        }
        let fm = FileManager.default
        let docs = fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dataDir = docs.appendingPathComponent("wiseinlines_data", isDirectory: true)
        do {
            try fm.createDirectory(at: dataDir, withIntermediateDirectories: true)
            let seedDir = webappDir.appendingPathComponent("data", isDirectory: true)
            let files = try fm.contentsOfDirectory(at: seedDir, includingPropertiesForKeys: nil)
            for src in files {
                let name = src.lastPathComponent
                let dest = dataDir.appendingPathComponent(name)
                if name == "db.json" {
                    if !fm.fileExists(atPath: dest.path) {
                        try? fm.copyItem(at: src, to: dest)
                    }
                } else {
                    if fm.fileExists(atPath: dest.path) {
                        try? fm.removeItem(at: dest)
                    }
                    try? fm.copyItem(at: src, to: dest)
                }
            }
        } catch {
            return nil
        }
        return dataDir.path
    }

    private func startLocalServerAndLoad() {
        if !nodeStarted {
            guard let dataPath = prepareDataDirectory() else {
                loadPlaceholder("初始化数据目录失败。")
                return
            }
            let webappDir = Bundle.main.resourceURL!.appendingPathComponent("webapp", isDirectory: true).path
            nodeStarted = true
            setenv("WISE_DATA_DIR", dataPath, 1)
            setenv("PORT", "\(port)", 1)
            setenv("HOST", "127.0.0.1", 1)
            let scriptPath = (webappDir as NSString).appendingPathComponent("server.js")

            DispatchQueue.global(qos: .userInitiated).async {
                var cArgs: [UnsafeMutablePointer<Int8>?] = []
                "node".withCString { p0 in
                    if let s0 = strdup(p0) { cArgs.append(s0) }
                    scriptPath.withCString { p1 in
                        if let s1 = strdup(p1) { cArgs.append(s1) }
                    }
                }
                cArgs.append(nil)
                _ = node_start(2, &cArgs)
            }
        }
        waitForServerAndLoad()
    }

    private func waitForServerAndLoad() {
        spinner.startAnimating()
        statusLabel.text = "离线模式 · 正在连接本地服务…"
        let url = URL(string: "http://127.0.0.1:\(port)/api/books/catalog")!
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            var ok = false
            for _ in 0..<100 {
                if self == nil { return }
                let group = DispatchGroup()
                var success = false
                group.enter()
                var req = URLRequest(url: url)
                req.timeoutInterval = 2.0
                URLSession.shared.dataTask(with: req) { _, resp, _ in
                    if let http = resp as? HTTPURLResponse, http.statusCode == 200 { success = true }
                    group.leave()
                }.resume()
                _ = group.wait(timeout: .now() + 3)
                if success {
                    ok = true
                    break
                }
                usleep(300000)
            }
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.spinner.stopAnimating()
                if ok {
                    self.statusLabel.text = "离线模式 · 已加载本机词库"
                    self.didLoadApp = true
                    if let appURL = URL(string: "http://127.0.0.1:\(self.port)/") {
                        self.webView.load(URLRequest(url: appURL))
                    }
                } else {
                    self.statusLabel.text = "离线模式 · 服务启动超时，点刷新重试"
                    self.loadPlaceholder("本地服务启动超时。\n请点右上角「刷新」重试。")
                }
            }
        }
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        spinner.startAnimating()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        spinner.stopAnimating()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        spinner.stopAnimating()
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        spinner.stopAnimating()
        let code = (error as NSError).code
        if code == NSURLErrorCancelled { return }
        let alert = UIAlertController(title: "页面加载失败", message: error.localizedDescription, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "重试", style: .default) { [weak self] _ in
            self?.webView.reload()
        })
        alert.addAction(UIAlertAction(title: "取消", style: .cancel))
        present(alert, animated: true)
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if let scheme = navigationAction.request.url?.scheme?.lowercased(), ["http", "https", "about"].contains(scheme) {
            decisionHandler(.allow)
        } else {
            decisionHandler(.cancel)
        }
    }

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if navigationAction.targetFrame == nil, let url = navigationAction.request.url {
            webView.load(URLRequest(url: url))
        }
        return nil
    }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "好", style: .default) { _ in completionHandler() })
        present(alert, animated: true)
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "取消", style: .cancel) { _ in completionHandler(false) })
        alert.addAction(UIAlertAction(title: "确定", style: .default) { _ in completionHandler(true) })
        present(alert, animated: true)
    }

    func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (String?) -> Void) {
        let alert = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
        alert.addTextField { tf in tf.text = defaultText }
        alert.addAction(UIAlertAction(title: "取消", style: .cancel) { _ in completionHandler(nil) })
        alert.addAction(UIAlertAction(title: "确定", style: .default) { _ in completionHandler(alert.textFields?.first?.text) })
        present(alert, animated: true)
    }
}

UIApplicationMain(CommandLine.argc, CommandLine.unsafeArgv, nil, NSStringFromClass(AppDelegate.self))
