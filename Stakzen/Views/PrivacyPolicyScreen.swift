import SwiftUI
import WebKit
import UIKit

/// Only this static public document is opened in the in-app browser.
enum PrivacyPolicyDocument {
    static let online = URL(string:"https://youngkkid.github.io/ios-app-privacy-policies/slate-wing/")!
    static let externalLinks: Set<URL> = [
        URL(string:"https://docs.github.com/en/pages/getting-started-with-github-pages/what-is-github-pages")!,
        URL(string:"https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement")!,
        URL(string:"https://github.com/youngkkid/ios-app-privacy-policies/issues")!
    ]
    static var bundled: URL? { Bundle.main.url(forResource:"PrivacyPolicy",withExtension:"html") }
    static func permitsOnline(_ url: URL?) -> Bool { url == online }
    static func permitsExplicitExternalLink(_ url: URL) -> Bool { url.scheme == "https" && externalLinks.contains(url) }
}

enum PrivacyPolicyChoice: String, Identifiable {
    case online, offline
    var id: String { rawValue }
}

private struct PolicyRequest: Equatable {
    let source: PrivacyPolicyChoice
    let token = UUID()
}
private enum PolicyStatus: Equatable {
    case loadingOnline, loadingOffline, online, offline, offlineFallback, unavailable
    var text: String {
        switch self {
        case .loadingOnline: "Loading online policy…"
        case .loadingOffline: "Opening bundled policy…"
        case .online: "Online policy"
        case .offline: "Offline copy · no internet needed"
        case .offlineFallback: "Online policy unavailable. Showing the bundled copy."
        case .unavailable: "The document could not be displayed. Try again."
        }
    }
}

struct PrivacyPolicyScreen: View {
    @Environment(\.dismiss) private var dismiss
    @State private var request: PolicyRequest
    @State private var status: PolicyStatus
    init(startOnline: Bool = true) {
        _request = State(initialValue:PolicyRequest(source:startOnline ? .online:.offline))
        _status = State(initialValue:startOnline ? .loadingOnline:.loadingOffline)
    }
    var body: some View {
        NavigationStack {
            VStack(spacing:0) {
                VStack(alignment:.leading,spacing:9) {
                    HStack(alignment:.firstTextBaseline,spacing:8) {
                        if status == .loadingOnline || status == .loadingOffline {
                            ProgressView().accessibilityHidden(true)
                        }
                        Text(status.text).font(.subheadline)
                            .accessibilityIdentifier("privacyPolicyStatus")
                        Spacer(minLength:0)
                    }
                    if status == .online || status == .loadingOnline {
                        Button { select(.offline) } label: { Text("Read offline").frame(minHeight:44,alignment:.leading).contentShape(Rectangle()) }
                            .accessibilityIdentifier("privacyPolicyReadOffline")
                    } else {
                        Button { select(.online) } label: { Text(status == .offlineFallback || status == .unavailable ? "Retry online":"View online").frame(minHeight:44,alignment:.leading).contentShape(Rectangle()) }
                            .accessibilityIdentifier("privacyPolicyRetry")
                        if status == .unavailable {
                            Button { select(.offline) } label: { Text("Retry bundled copy").frame(minHeight:44,alignment:.leading).contentShape(Rectangle()) }
                        }
                    }
                }
                .padding(.horizontal,16).padding(.vertical,12)
                .frame(maxWidth:.infinity,alignment:.leading)
                .background(BoardPalette.panel)
                .foregroundStyle(BoardPalette.text)
                Divider()
                PolicyDocumentView(request:request,status:$status)
                    .accessibilityIdentifier("privacyPolicyWebView")
            }
            .navigationTitle("Privacy Policy").navigationBarTitleDisplayMode(.inline)
            .toolbar(.visible,for:.navigationBar)
            .toolbar {
                ToolbarItem(placement:.cancellationAction) {
                    Button("Close"){dismiss()}.accessibilityIdentifier("privacyPolicyClose")
                }
            }
        }
    }
    private func select(_ source:PrivacyPolicyChoice) {
        status = source == .online ? .loadingOnline:.loadingOffline
        request = PolicyRequest(source:source)
    }
}

private struct PolicyDocumentView: UIViewRepresentable {
    let request:PolicyRequest
    @Binding var status:PolicyStatus

    func makeCoordinator()->Coordinator { Coordinator(self) }
    func makeUIView(context:Context)->WKWebView {
        let config=WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.defaultWebpagePreferences.allowsContentJavaScript=false
        config.preferences.javaScriptCanOpenWindowsAutomatically=false
        let view=WKWebView(frame:.zero,configuration:config)
        view.navigationDelegate=context.coordinator
        view.allowsBackForwardNavigationGestures=false
        return view
    }
    func updateUIView(_ uiView:WKWebView,context:Context) {
        context.coordinator.parent=self
        context.coordinator.update(uiView,request:request)
    }
    static func dismantleUIView(_ uiView:WKWebView,coordinator:Coordinator) {
        uiView.stopLoading()
        uiView.navigationDelegate=nil
        coordinator.activeToken=nil
    }

    final class Coordinator:NSObject,WKNavigationDelegate {
        var parent:PolicyDocumentView
        var activeToken:UUID?
        private var source:PrivacyPolicyChoice = .offline
        private var activeNavigation:WKNavigation?
        private var fallback=false
        private var recoveredOfflineProcess=false
        init(_ parent:PolicyDocumentView){self.parent=parent}

        func update(_ view:WKWebView,request:PolicyRequest) {
            guard activeToken != request.token else{return}
            activeToken=request.token
            recoveredOfflineProcess=false
            load(view,source:request.source,isFallback:false)
        }
        private func publish(_ value:PolicyStatus) {
            let token=activeToken
            DispatchQueue.main.async { [weak self] in
                guard let self,let token,self.activeToken==token,self.parent.request.token==token else{return}
                self.parent.status=value
            }
        }
        private func load(_ view:WKWebView,source:PrivacyPolicyChoice,isFallback:Bool) {
            activeNavigation=nil
            view.stopLoading()
            self.source=source
            fallback=isFallback
            switch source {
            case .online:
                publish(.loadingOnline)
                var req=URLRequest(url:PrivacyPolicyDocument.online,cachePolicy:.reloadIgnoringLocalCacheData,timeoutInterval:15)
                req.httpShouldHandleCookies=false
                activeNavigation=view.load(req)
            case .offline:
                guard let file=PrivacyPolicyDocument.bundled else{publish(.unavailable);return}
                publish(isFallback ? .offlineFallback:.loadingOffline)
                activeNavigation=view.loadFileURL(file,allowingReadAccessTo:file)
            }
        }
        private func scheduleFallback(_ view:WKWebView) {
            let token=activeToken
            DispatchQueue.main.async { [weak self,weak view] in
                guard let self,let view,let token,self.activeToken==token,self.source == .online else{return}
                self.load(view,source:.offline,isFallback:true)
            }
        }
        private func local(_ url:URL?) -> Bool {
            guard let url,let file=PrivacyPolicyDocument.bundled,url.isFileURL else{return false}
            return url.standardizedFileURL==file.standardizedFileURL
        }
        func webView(_ webView:WKWebView,decidePolicyFor navigationAction:WKNavigationAction,decisionHandler:@escaping(WKNavigationActionPolicy)->Void) {
            let url=navigationAction.request.url
            if navigationAction.navigationType == .linkActivated,
               let url,PrivacyPolicyDocument.permitsExplicitExternalLink(url) {
                decisionHandler(.cancel)
                UIApplication.shared.open(url,options:[:],completionHandler:nil)
                return
            }
            let main=navigationAction.targetFrame?.isMainFrame == true
            let permitted=main && (source == .online ? PrivacyPolicyDocument.permitsOnline(url):local(url))
            decisionHandler(permitted ? .allow:.cancel)
            // Block redirects and all other automatic navigation away from the policy.
            if !permitted && main && navigationAction.navigationType != .linkActivated && source == .online {
                scheduleFallback(webView)
            }
        }
        func webView(_ webView:WKWebView,decidePolicyFor navigationResponse:WKNavigationResponse,decisionHandler:@escaping(WKNavigationResponsePolicy)->Void) {
            let url=navigationResponse.response.url
            if source == .offline {
                decisionHandler(navigationResponse.isForMainFrame && local(url) ? .allow:.cancel)
                return
            }
            let response=navigationResponse.response as? HTTPURLResponse
            let ok=navigationResponse.isForMainFrame && PrivacyPolicyDocument.permitsOnline(url) && response.map{(200..<300).contains($0.statusCode)} == true
            decisionHandler(ok ? .allow:.cancel)
            if !ok && navigationResponse.isForMainFrame {scheduleFallback(webView)}
        }
        func webView(_ webView:WKWebView,didReceiveServerRedirectForProvisionalNavigation navigation:WKNavigation!) {
            guard source == .online,navigation === activeNavigation else{return}
            webView.stopLoading()
            scheduleFallback(webView)
        }
        func webView(_ webView:WKWebView,didFinish navigation:WKNavigation!) {
            guard navigation === activeNavigation else{return}
            publish(source == .online ? .online:(fallback ? .offlineFallback:.offline))
        }
        private func failed(_ webView:WKWebView,navigation:WKNavigation?,error:Error) {
            guard navigation === activeNavigation,(error as NSError).code != NSURLErrorCancelled else{return}
            if source == .online {scheduleFallback(webView)}else{publish(.unavailable)}
        }
        func webView(_ webView:WKWebView,didFail navigation:WKNavigation!,withError error:Error) {failed(webView,navigation:navigation,error:error)}
        func webView(_ webView:WKWebView,didFailProvisionalNavigation navigation:WKNavigation!,withError error:Error) {failed(webView,navigation:navigation,error:error)}
        func webViewWebContentProcessDidTerminate(_ webView:WKWebView) {
            if source == .online {scheduleFallback(webView)}
            else if !recoveredOfflineProcess {
                recoveredOfflineProcess=true
                load(webView,source:.offline,isFallback:fallback)
            } else {publish(.unavailable)}
        }
    }
}
