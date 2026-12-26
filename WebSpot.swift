import UIKit
import WebKit

@main
final class App: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let w = UIWindow(frame: UIScreen.main.bounds)
        w.overrideUserInterfaceStyle = .dark
        w.rootViewController = Browser()
        window = w
        w.makeKeyAndVisible()
        return true
    }
}

final class Browser: UIViewController, WKNavigationDelegate, WKUIDelegate {
    private let home = URL(string: "https://open.spotify.com/")!
    private let web: WKWebView = {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.defaultWebpagePreferences.preferredContentMode = .desktop
        return WKWebView(frame: .zero, configuration: config)
    }()
    private let menu = UIButton(type: .system)
    private let titleLabel = UILabel()
    private var filtering = !UserDefaults.standard.bool(forKey: "filterOff")
    private var generation = 0

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(white: 0.06, alpha: 1)
        view.tintColor = .systemMint
        web.navigationDelegate = self
        web.uiDelegate = self
        web.allowsBackForwardNavigationGestures = true
        web.isOpaque = false
        let back = UIButton(type: .system)
        back.setImage(UIImage(systemName: "chevron.left"), for: .normal)
        back.addAction(UIAction { [weak self] _ in self?.web.goBack() }, for: .touchUpInside)
        menu.setImage(UIImage(systemName: "ellipsis.circle"), for: .normal)
        menu.showsMenuAsPrimaryAction = true
        titleLabel.textAlignment = .center
        titleLabel.font = .preferredFont(forTextStyle: .caption1)
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.text = "WebSpot"
        let bar = UIStackView(arrangedSubviews: [back, titleLabel, menu])
        for item in [web, bar] {
            item.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(item)
        }
        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            bar.topAnchor.constraint(equalTo: safe.topAnchor),
            bar.leadingAnchor.constraint(equalTo: safe.leadingAnchor),
            bar.trailingAnchor.constraint(equalTo: safe.trailingAnchor),
            bar.heightAnchor.constraint(equalToConstant: 44),
            back.widthAnchor.constraint(equalToConstant: 48),
            menu.widthAnchor.constraint(equalToConstant: 48),
            web.topAnchor.constraint(equalTo: bar.bottomAnchor),
            web.leadingAnchor.constraint(equalTo: safe.leadingAnchor),
            web.trailingAnchor.constraint(equalTo: safe.trailingAnchor),
            web.bottomAnchor.constraint(equalTo: safe.bottomAnchor)
        ])
        applyFilter()
    }

    private func refreshMenu() {
        menu.menu = UIMenu(children: [
            UIAction(title: "Фильтр рекламы", state: filtering ? .on : .off) { [weak self] _ in
                guard let self = self else { return }
                self.filtering.toggle()
                UserDefaults.standard.set(!self.filtering, forKey: "filterOff")
                self.applyFilter()
            },
            UIAction(title: "Обновить") { [weak self] _ in self?.reload() },
            UIAction(title: "На главную") { [weak self] _ in self?.start() },
            UIAction(title: "Очистить данные сайта", attributes: .destructive) { [weak self] _ in
                self?.confirmReset()
            }
        ])
    }

    private func start() { web.load(URLRequest(url: home)) }
    private func reload() {
        if web.url?.scheme == "https" { web.reloadFromOrigin() } else { start() }
    }

    private func applyFilter() {
        generation += 1
        let token = generation
        web.stopLoading()
        refreshMenu()
        let controller = web.configuration.userContentController
        controller.removeAllContentRuleLists()
        guard filtering else { reload(); return }
        let rules = #"""
        [{"trigger":{"url-filter":"^https://([^/]+\\.)?doubleclick\\.net/","load-type":["third-party"]},"action":{"type":"block"}},{"trigger":{"url-filter":"^https://([^/]+\\.)?googlesyndication\\.com/","load-type":["third-party"]},"action":{"type":"block"}},{"trigger":{"url-filter":"^https://([^/]+\\.)?googleadservices\\.com/","load-type":["third-party"]},"action":{"type":"block"}},{"trigger":{"url-filter":"^https://([^/]+\\.)?adnxs\\.com/","load-type":["third-party"]},"action":{"type":"block"}},{"trigger":{"url-filter":"^https://([^/]+\\.)?adsrvr\\.org/","load-type":["third-party"]},"action":{"type":"block"}}]
        """#
        WKContentRuleListStore.default().compileContentRuleList(forIdentifier: "AdDomains1",
                                                               encodedContentRuleList: rules) { [weak self] list, _ in
            guard let self = self, token == self.generation else { return }
            if let list = list {
                controller.add(list)
            } else {
                self.filtering = false
                self.refreshMenu()
                self.notice("Не удалось включить фильтр")
            }
            self.reload()
        }
    }

    private func notice(_ message: String) {
        guard presentedViewController == nil else { return }
        let alert = UIAlertController(title: "WebSpot", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "ОК", style: .default))
        present(alert, animated: true)
    }

    private func confirmReset() {
        let alert = UIAlertController(title: "Выйти из аккаунта?", message: "Данные сайтов в WebSpot будут удалены.", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Отмена", style: .cancel))
        alert.addAction(UIAlertAction(title: "Очистить", style: .destructive) { [weak self] _ in
            self?.web.stopLoading()
            WKWebsiteDataStore.default().removeData(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(),
                                                    modifiedSince: .distantPast) { self?.start() }
        })
        present(alert, animated: true)
    }

    func webView(_ view: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if action.targetFrame?.isMainFrame == false { decisionHandler(.allow); return }
        guard let url = action.request.url, url.scheme == "https", let host = url.host,
              host == "spotify.com" || host.hasSuffix(".spotify.com") else {
            decisionHandler(.cancel)
            if action.navigationType == .linkActivated { notice("Доступны только страницы Spotify") }
            return
        }
        if action.targetFrame == nil {
            decisionHandler(.cancel)
            view.load(action.request)
        } else { decisionHandler(.allow) }
    }

    func webView(_ view: WKWebView, didCommit navigation: WKNavigation!) {
        titleLabel.text = view.url?.host
    }
    func webView(_ view: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        if (error as NSError).code != NSURLErrorCancelled { notice("Ошибка загрузки. Повтори через меню.") }
    }
}
