import SwiftUI
import WebKit
import WidgetKit

struct WebPetView: UIViewRepresentable {
    private let siteURL = URL(string: "https://ts7gs8wb89-hue.github.io/potato-cave/")!

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> WKWebView {
        let contentController = WKUserContentController()
        contentController.add(context.coordinator, name: "bulbaState")

        let configuration = WKWebViewConfiguration()
        configuration.userContentController = contentController

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.load(URLRequest(url: siteURL))
        context.coordinator.webView = webView
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKScriptMessageHandler {
        weak var webView: WKWebView?

        func userContentController(
            _ userContentController: WKUserContentController,
            didReceive message: WKScriptMessage
        ) {
            guard message.name == "bulbaState", let json = message.body as? String else {
                return
            }
            BulbaSharedStore.save(json: json)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
}
