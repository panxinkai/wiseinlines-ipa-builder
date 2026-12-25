import UIKit
import WebKit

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

class RootViewController: UIViewController, WKNavigationDelegate, WKUIDelegate {
    private let webView: WKWebView
    private let topBar = UIView()
    private let addressField = UITextField()
    private let goButton = UIButton(type: .system)
    private let reloadButton = UIButton(type: .system)
    private let spinner = UIActivityIndicatorView(style: .medium)
    private let urlKey = "wiseinlines_server_url"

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

        addressField.translatesAutoresizingMaskIntoConstraints = false
        addressField.borderStyle = .roundedRect
        addressField.keyboardType = .URL
        addressField.autocapitalizationType = .none
        addressField.autocorrectionType = .no
        addressField.spellCheckingType = .no
        addressField.clearButtonMode = .whileEditing
        addressField.returnKeyType = .go
        addressField.placeholder = "http://192.168.1.100:3000"
        addressField.font = UIFont.systemFont(ofSize: 14)
        addressField.delegate = self
        topBar.addSubview(addressField)

        goButton.translatesAutoresizingMaskIntoConstraints = false
        goButton.setTitle("连接", for: .normal)
        goButton.titleLabel?.font = UIFont.systemFont(ofSize: 14, weight: .semibold)
        goButton.addTarget(self, action: #selector(connectTapped), for: .touchUpInside)
        topBar.addSubview(goButton)

        reloadButton.translatesAutoresizingMaskIntoConstraints = false
        reloadButton.setTitle("↻", for: .normal)
        reloadButton.titleLabel?.font = UIFont.systemFont(ofSize: 20)
        reloadButton.addTarget(self, action: #selector(reloadTapped), for: .touchUpInside)
        topBar.addSubview(reloadButton)

        webView.translatesAutoresizingMaskIntoConstraints = false
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        view.addSubview(webView)

        spinner.translatesAutoresizingMaskIntoConstraints = false
        spinner.hidesWhenStopped = true
        topBar.addSubview(spinner)

        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            topBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            topBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            topBar.heightAnchor.constraint(equalToConstant: 46),

            addressField.leadingAnchor.constraint(equalTo: topBar.leadingAnchor, constant: 8),
            addressField.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),
            addressField.heightAnchor.constraint(equalToConstant: 32),
            addressField.trailingAnchor.constraint(equalTo: spinner.leadingAnchor, constant: -6),

            spinner.trailingAnchor.constraint(equalTo: goButton.leadingAnchor, constant: -4),
            spinner.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),
            spinner.widthAnchor.constraint(equalToConstant: 20),

            goButton.trailingAnchor.constraint(equalTo: reloadButton.leadingAnchor, constant: -2),
            goButton.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),
            goButton.widthAnchor.constraint(equalToConstant: 46),

            reloadButton.trailingAnchor.constraint(equalTo: topBar.trailingAnchor, constant: -6),
            reloadButton.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),
            reloadButton.widthAnchor.constraint(equalToConstant: 34),

            webView.topAnchor.constraint(equalTo: topBar.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        let saved = UserDefaults.standard.string(forKey: urlKey) ?? ""
        addressField.text = saved.isEmpty ? "http://192.168.1.100:3000" : saved
        if saved.isEmpty {
            showWelcomeHint()
        } else {
            loadCurrentAddress()
        }
    }

    private func showWelcomeHint() {
        let html = """
        <!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
        <style>body{font-family:-apple-system,BlinkMacSystemFont,"PingFang SC",sans-serif;padding:28px 22px;color:#23324d;background:#f5f9ff;line-height:1.7}
        h1{font-size:22px;margin:10px 0 14px}p{font-size:15px;margin:8px 0}code{background:#e8f1ff;padding:2px 6px;border-radius:6px}
        .box{background:#fff;border-radius:16px;padding:18px 18px 10px;box-shadow:0 6px 20px rgba(35,50,77,.08)}</style></head><body>
        <div class="box"><h1>英语乐园 · 本地版</h1>
        <p>请在顶部地址栏输入运行本地服务器的电脑地址，例如：</p>
        <p><code>http://192.168.1.100:3000</code></p>
        <p>手机与电脑需要连接同一个 Wi-Fi；电脑上需先双击 <b>start.bat</b> 启动服务，并在防火墙提示中允许访问。</p>
        <p>输入后点击右上角「连接」即可进入大厅。</p></div></body></html>
        """
        webView.loadHTMLString(html, baseURL: nil)
    }

    @objc private func connectTapped() {
        loadCurrentAddress()
    }

    @objc private func reloadTapped() {
        if webView.url == nil {
            loadCurrentAddress()
        } else {
            webView.reload()
        }
    }

    private func normalizedURL(from raw: String) -> URL? {
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.isEmpty { return nil }
        if !s.lowercased().hasPrefix("http://") && !s.lowercased().hasPrefix("https://") {
            s = "http://" + s
        }
        guard var comps = URLComponents(string: s), let host = comps.host, !host.isEmpty else { return nil }
        if comps.scheme?.lowercased() == "http" && comps.port == nil {
            comps.port = 3000
        }
        return comps.url
    }

    private func loadCurrentAddress() {
        guard let url = normalizedURL(from: addressField.text ?? "") else {
            let alert = UIAlertController(title: "地址格式不正确", message: "请输入类似 http://192.168.1.100:3000 的地址", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "好", style: .default))
            present(alert, animated: true)
            return
        }
        addressField.text = url.absoluteString
        UserDefaults.standard.set(url.absoluteString, forKey: urlKey)
        addressField.resignFirstResponder()
        webView.load(URLRequest(url: url))
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        spinner.startAnimating()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        spinner.stopAnimating()
        if let u = webView.url?.absoluteString, !u.hasPrefix("about:") {
            addressField.text = u
            UserDefaults.standard.set(u, forKey: urlKey)
        }
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        spinner.stopAnimating()
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        spinner.stopAnimating()
        let code = (error as NSError).code
        if code == NSURLErrorCancelled { return }
        let alert = UIAlertController(title: "连接失败", message: "无法打开该地址：\(error.localizedDescription)\n请确认电脑已启动 start.bat、手机与电脑在同一 Wi-Fi，且地址与端口正确。", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "重试", style: .default) { [weak self] _ in self?.loadCurrentAddress() })
        alert.addAction(UIAlertAction(title: "修改地址", style: .cancel) { [weak self] _ in self?.addressField.becomeFirstResponder() })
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

extension RootViewController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        loadCurrentAddress()
        return true
    }
}

UIApplicationMain(CommandLine.argc, CommandLine.unsafeArgv, nil, NSStringFromClass(AppDelegate.self))
