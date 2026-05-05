import SwiftUI
import WebKit
import Foundation

struct WebViewManager: UIViewRepresentable, Identifiable {
    @State var webView: WKWebView
    let configuration: WKWebViewConfiguration
    let id = UUID()
    var openInNewTabHandler: ((WebViewManager) -> Void)?
    var closeWebViewHandler: (() -> Void)?
    var coordinator: Coordinator?
    
    init(configuration: WKWebViewConfiguration? = nil, wkWebView: WKWebView? = nil) {
        self.configuration = configuration ?? WKWebViewConfiguration()
        self.configuration.allowsInlineMediaPlayback = true
        self.configuration.allowsPictureInPictureMediaPlayback = true
        self.configuration.allowsAirPlayForMediaPlayback = true
        self.configuration.mediaTypesRequiringUserActionForPlayback = []
        
        let userContentController = WKUserContentController()
        self.configuration.userContentController = userContentController
        
        let preferences = WKWebpagePreferences()
        preferences.allowsContentJavaScript = true
        self.configuration.defaultWebpagePreferences = preferences
        self.configuration.preferences.javaScriptCanOpenWindowsAutomatically = true
        
        webView = wkWebView ?? WKWebView(frame: .zero, configuration: self.configuration)
        coordinator = Coordinator(self)
    }
    
    func makeUIView(context: Context) -> WKWebView {
        context.coordinator.parent = self
        configure(webView, with: context.coordinator)
        return webView
    }
    
    func makeCoordinator() -> Coordinator {
        coordinator ?? Coordinator(self)
    }
    
    func updateUIView(_ uiView: WKWebView, context: Context) {}
    
    func configure(_ webView: WKWebView, with coordinator: Coordinator) {
        webView.navigationDelegate = coordinator
        webView.allowsBackForwardNavigationGestures = true
        webView.allowsLinkPreview = true
        webView.scrollView.showsHorizontalScrollIndicator = false
        webView.scrollView.bounces = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.scrollView.contentInset = .zero
        webView.scrollView.scrollIndicatorInsets = .zero
        webView.isInspectable = true
        webView.configuration.preferences.setValue(true, forKey: "allowFileAccessFromFileURLs")
        webView.uiDelegate = coordinator
        
        webView.gestureRecognizers?
            .filter { $0 is EdgePanWithWebRef }
            .forEach { webView.removeGestureRecognizer($0) }
        
        let edgePan = EdgePanWithWebRef(target: coordinator, action: #selector(Coordinator.handleBackEdgePan(_:)))
        edgePan.webView = webView
        edgePan.edges = .left
        edgePan.delegate = coordinator
        webView.addGestureRecognizer(edgePan)
        
        webView.customUserAgent = "Version/17.2 Mobile/15E148 Safari/604.1"
    }

    func loadURL(url: URL) {
        webView.load(URLRequest(url: url))
    }
}

class DocumentPickerDelegate: NSObject, UIDocumentPickerDelegate {
    private let onComplete: ([URL]?) -> Void

    init(onComplete: @escaping ([URL]?) -> Void) {
        self.onComplete = onComplete
        super.init()
    }

    func documentPicker(
        _ controller: UIDocumentPickerViewController,
        didPickDocumentsAt urls: [URL]
    ) {
        controller.presentingViewController?.dismiss(animated: true)
        onComplete(urls)
    }

    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
        controller.presentingViewController?.dismiss(animated: true)
        onComplete(nil)
    }
}

// MARK: - UIApplication modern keyWindow

extension UIApplication {
    var activeKeyWindow: UIWindow? {
        connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }?
            .windows
            .first { $0.isKeyWindow }
    }
}

class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, UIGestureRecognizerDelegate {
    var parent: WebViewManager
    
    init(_ parent: WebViewManager) {
        self.parent = parent
        super.init()
    }
    
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {}
    
    // ✅ FIXED (no deprecated API)
    func topViewController(
        from root: UIViewController? = UIApplication.shared.activeKeyWindow?.rootViewController
    ) -> UIViewController? {
        
        guard let root = root else { return nil }

        var top = root
        while let presented = top.presentedViewController {
            top = presented
        }

        if let nav = top as? UINavigationController {
            return topViewController(from: nav.visibleViewController)
        }
        
        if let tab = top as? UITabBarController {
            return topViewController(from: tab.selectedViewController)
        }
        
        return top
    }
}

// MARK: - Navigation

extension Coordinator {
    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        guard navigationAction.targetFrame?.isMainFrame != false else {
            decisionHandler(.allow)
            return
        }
        
        if let url = navigationAction.request.url,
           let scheme = url.scheme?.lowercased() {
            
            let inAppSchemes: Set<String> = ["http", "https", "about", "data", "file", "blob"]
            
            if !inAppSchemes.contains(scheme) {
                UIApplication.shared.open(url)
                decisionHandler(.cancel)
                return
            }
        }
        
        decisionHandler(.allow)
    }
    
    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        
        let childManager = WebViewManager(configuration: configuration)
        childManager.configure(childManager.webView, with: self)
        parent.openInNewTabHandler?(childManager)
        return childManager.webView
    }
}

// MARK: - Alerts

extension Coordinator {
    func webView(
        _ webView: WKWebView,
        runJavaScriptAlertPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping () -> Void
    ) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Ok", style: .default) { _ in completionHandler() })
        topViewController()?.present(alert, animated: true)
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptConfirmPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping (Bool) -> Void
    ) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)

        alert.addAction(UIAlertAction(title: "Ok", style: .default) { _ in completionHandler(true) })
        alert.addAction(UIAlertAction(title: "Cancel", style: .default) { _ in completionHandler(false) })

        topViewController()?.present(alert, animated: true)
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptTextInputPanelWithPrompt prompt: String,
        defaultText: String?,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping (String?) -> Void
    ) {
        let alert = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)

        alert.addTextField { $0.text = defaultText }

        alert.addAction(UIAlertAction(title: "Ok", style: .default) { _ in
            completionHandler(alert.textFields?.first?.text)
        })
        
        alert.addAction(UIAlertAction(title: "Cancel", style: .default) { _ in
            completionHandler(nil)
        })

        topViewController()?.present(alert, animated: true)
    }
}

// MARK: - Gesture

extension Coordinator {
    @objc func handleBackEdgePan(_ gesture: UIScreenEdgePanGestureRecognizer) {
        guard let edgePan = gesture as? EdgePanWithWebRef,
              let web = edgePan.webView,
              !web.canGoBack else { return }

        if gesture.state == .ended {
            let translation = gesture.translation(in: gesture.view)
            if translation.x > 20 {
                parent.closeWebViewHandler?()
            }
        }
    }

    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let edgePan = gestureRecognizer as? EdgePanWithWebRef,
              let web = edgePan.webView else { return false }
        return !web.canGoBack
    }
}

private class EdgePanWithWebRef: UIScreenEdgePanGestureRecognizer {
    weak var webView: WKWebView?
}
