import SwiftUI
import WebKit

final class WebViewModel: NSObject, ObservableObject {
    @Published var canGoBack = false
    @Published var canGoForward = false
    @Published var progress: Double = 0
    @Published var isLoading = false
    @Published var loadError: String?
    @Published var pageTitle: String = "逸乐Tool"

    let webView: WKWebView
    private var progressObservation: NSKeyValueObservation?
    private var titleObservation: NSKeyValueObservation?
    private var lastRequestedURL: URL?

    override init() {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.websiteDataStore = .default()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true

        webView = WKWebView(frame: .zero, configuration: configuration)
        super.init()

        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        webView.isOpaque = false
        webView.backgroundColor = .white
        webView.scrollView.backgroundColor = .white
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.scrollView.keyboardDismissMode = .interactive

        progressObservation = webView.observe(\.estimatedProgress, options: [.new]) { [weak self] webView, _ in
            let value = webView.estimatedProgress
            DispatchQueue.main.async { self?.progress = value }
        }
        titleObservation = webView.observe(\.title, options: [.new]) { [weak self] webView, _ in
            let value = webView.title
            DispatchQueue.main.async {
                guard let value, !value.isEmpty else { return }
                self?.pageTitle = value
            }
        }
    }

    deinit {
        progressObservation?.invalidate()
        titleObservation?.invalidate()
    }

    // MARK: - Public actions

    func openServer() {
        guard let url = AppConfig.serverURL else {
            loadError = "服务器地址无效，请到设置里修改"
            return
        }
        load(url: url)
    }

    func load(url: URL) {
        lastRequestedURL = url
        loadError = nil
        progress = 0
        isLoading = true
        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        request.cachePolicy = .useProtocolCachePolicy
        webView.load(request)
    }

    func reload() {
        if webView.url == nil, let url = lastRequestedURL {
            load(url: url)
        } else if webView.url == nil {
            openServer()
        } else {
            loadError = nil
            webView.reload()
        }
    }

    func goBack() {
        guard webView.canGoBack else { return }
        webView.goBack()
        syncState()
    }

    func goForward() {
        guard webView.canGoForward else { return }
        webView.goForward()
        syncState()
    }

    func goHome() {
        openServer()
    }

    func clearWebsiteData(completion: (() -> Void)? = nil) {
        let store = WKWebsiteDataStore.default()
        store.removeData(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(),
                         modifiedSince: Date(timeIntervalSince1970: 0)) { [weak self] in
            DispatchQueue.main.async {
                self?.openServer()
                completion?()
            }
        }
    }

    // MARK: - Helpers

    private func syncState() {
        canGoBack = webView.canGoBack
        canGoForward = webView.canGoForward
    }

    private func handleFailure(_ error: Error) {
        isLoading = false
        webView.scrollView.refreshControl?.endRefreshing()
        let nsError = error as NSError
        guard nsError.code != NSURLErrorCancelled else { return }
        syncState()
        if nsError.code == NSURLErrorSecureConnectionFailed || nsError.code == NSURLErrorServerCertificateUntrusted {
            loadError = "无法建立安全连接，请确认地址与证书设置"
        } else {
            loadError = nsError.localizedDescription
        }
    }
}

extension WebViewModel: WKNavigationDelegate {
    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        isLoading = true
        loadError = nil
        syncState()
    }

    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        isLoading = true
        loadError = nil
        syncState()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        isLoading = false
        progress = 1
        loadError = nil
        syncState()
        webView.scrollView.refreshControl?.endRefreshing()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        handleFailure(error)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        handleFailure(error)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        reload()
    }
}

extension WebViewModel: WKUIDelegate {
    func webView(_ webView: WKWebView,
                 createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction,
                 windowFeatures: WKWindowFeatures) -> WKWebView? {
        if navigationAction.targetFrame == nil {
            webView.load(navigationAction.request)
        }
        return nil
    }

    func webView(_ webView: WKWebView,
                 runJavaScriptAlertPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping () -> Void) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "好", style: .default) { _ in completionHandler() })
        UIApplication.shared.topMostViewController?.present(alert, animated: true)
    }

    func webView(_ webView: WKWebView,
                 runJavaScriptConfirmPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping (Bool) -> Void) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "取消", style: .cancel) { _ in completionHandler(false) })
        alert.addAction(UIAlertAction(title: "确定", style: .default) { _ in completionHandler(true) })
        UIApplication.shared.topMostViewController?.present(alert, animated: true)
    }

    func webView(_ webView: WKWebView,
                 runJavaScriptTextInputPanelWithPrompt prompt: String,
                 defaultText: String?,
                 initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping (String?) -> Void) {
        let alert = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
        alert.addTextField { $0.text = defaultText }
        alert.addAction(UIAlertAction(title: "取消", style: .cancel) { _ in completionHandler(nil) })
        alert.addAction(UIAlertAction(title: "确定", style: .default) { [weak alert] _ in
            completionHandler(alert?.textFields?.first?.text)
        })
        UIApplication.shared.topMostViewController?.present(alert, animated: true)
    }
}

struct WebViewContainer: UIViewRepresentable {
    @ObservedObject var model: WebViewModel

    func makeUIView(context: Context) -> WKWebView {
        let webView = model.webView
        if webView.scrollView.refreshControl == nil {
            let refreshControl = UIRefreshControl()
            refreshControl.tintColor = UIColor(red: 0.0, green: 0.678, blue: 0.710, alpha: 1.0)
            refreshControl.addTarget(context.coordinator,
                                     action: #selector(Coordinator.handleRefresh(_:)),
                                     for: .valueChanged)
            webView.scrollView.refreshControl = refreshControl
        }
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(model: model) }

    final class Coordinator: NSObject {
        private let model: WebViewModel
        init(model: WebViewModel) { self.model = model }

        @objc func handleRefresh(_ sender: UIRefreshControl) {
            model.reload()
            DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
                sender.endRefreshing()
            }
        }
    }
}

extension UIApplication {
    var topMostViewController: UIViewController? {
        let scene = connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
        guard var controller = scene?.windows.first(where: { $0.isKeyWindow })?.rootViewController else {
            return nil
        }
        while let presented = controller.presentedViewController {
            controller = presented
        }
        return controller
    }
}
