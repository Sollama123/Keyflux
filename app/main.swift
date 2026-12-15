// LockIn100 — native macOS wrapper
// A tiny WKWebView shell that hosts index.html in a real app window.
// It serves the app's assets from an in-process HTTP server bound to 127.0.0.1
// so the page gets a normal, secure origin (localStorage + fetch + fonts all work).

import Cocoa
import WebKit
import Network

let selftest = ProcessInfo.processInfo.environment["LOCKIN_SELFTEST"] == "1"
func log(_ s: String) { FileHandle.standardError.write(("lockin: " + s + "\n").data(using: .utf8)!) }

// MARK: - Minimal static file server

final class LocalServer {
    private var listener: NWListener?
    let port: UInt16
    private let root: URL

    init(root: URL, port: UInt16) { self.root = root; self.port = port }

    func start() throws {
        let params = NWParameters.tcp
        params.allowLocalEndpointReuse = true
        params.requiredLocalEndpoint = .hostPort(host: .ipv4(.loopback), port: NWEndpoint.Port(rawValue: port)!)
        let l = try NWListener(using: params)
        l.stateUpdateHandler = { st in if selftest { log("listener \(st)") } }
        l.newConnectionHandler = { [weak self] conn in self?.accept(conn) }
        l.start(queue: .global())
        listener = l
    }

    private func accept(_ conn: NWConnection) {
        conn.start(queue: .global())
        conn.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, _, _ in
            guard let self = self, let data = data, let text = String(data: data, encoding: .utf8) else {
                conn.cancel(); return
            }
            self.respond(conn, path: LocalServer.requestPath(text))
        }
    }

    static func requestPath(_ req: String) -> String {
        guard let line = req.split(separator: "\r\n").first else { return "/" }
        let parts = line.split(separator: " ")
        guard parts.count >= 2 else { return "/" }
        var p = String(parts[1])
        if let q = p.firstIndex(of: "?") { p = String(p[..<q]) }
        return p.removingPercentEncoding ?? p
    }

    private func respond(_ conn: NWConnection, path: String) {
        var rel = path == "/" ? "/index.html" : path
        if rel.contains("..") { rel = "/index.html" }          // no path traversal
        let fileURL = root.appendingPathComponent(rel)
        let head: String, body: Data
        if let d = try? Data(contentsOf: fileURL) {
            head = "HTTP/1.1 200 OK\r\nContent-Type: \(LocalServer.mime(fileURL.pathExtension))\r\n" +
                   "Content-Length: \(d.count)\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n"
            body = d
        } else {
            let d = "Not found".data(using: .utf8)!
            head = "HTTP/1.1 404 Not Found\r\nContent-Length: \(d.count)\r\nConnection: close\r\n\r\n"
            body = d
        }
        conn.send(content: head.data(using: .utf8)! + body, completion: .contentProcessed { _ in conn.cancel() })
    }

    static func mime(_ ext: String) -> String {
        switch ext.lowercased() {
        case "html", "htm": return "text/html; charset=utf-8"
        case "js", "mjs":   return "text/javascript; charset=utf-8"
        case "css":         return "text/css; charset=utf-8"
        case "json":        return "application/json"
        case "svg":         return "image/svg+xml"
        case "png":         return "image/png"
        case "woff2":       return "font/woff2"
        default:            return "application/octet-stream"
        }
    }
}

// MARK: - Draggable title strip (fullSizeContentView hides the real one)

final class DragStrip: NSView {
    override var mouseDownCanMoveWindow: Bool { true }
    override func mouseDown(with event: NSEvent) { window?.performDrag(with: event) }
}

// MARK: - App

final class AppDelegate: NSObject, NSApplicationDelegate, WKNavigationDelegate {
    var window: NSWindow!
    var webView: WKWebView!
    var server: LocalServer?

    func applicationDidFinishLaunching(_ note: Notification) {
        NSApp.appearance = NSAppearance(named: .darkAqua)

        guard let html = locateIndexHTML() else { log("could not find index.html"); NSApp.terminate(nil); return }
        let root = html.deletingLastPathComponent()
        log("root = \(root.path)")

        var base = root
        let startPort = UInt16(ProcessInfo.processInfo.environment["LOCKIN_PORT"] ?? "") ?? 8788
        for attempt in 0..<16 {
            let s = LocalServer(root: root, port: startPort + UInt16(attempt))
            do {
                try s.start()
                server = s
                base = URL(string: "http://127.0.0.1:\(s.port)/")!
                log("serving \(root.lastPathComponent) on 127.0.0.1:\(s.port)")
                break
            } catch { log("port \(startPort + UInt16(attempt)) unavailable, trying next") }
        }

        let cfg = WKWebViewConfiguration()
        cfg.websiteDataStore = .default()
        let shim = "document.addEventListener('DOMContentLoaded',function(){if(location.search.indexOf('app=1')>=0){document.documentElement.classList.add('app-mode');}});"
        cfg.userContentController.addUserScript(
            WKUserScript(source: shim, injectionTime: .atDocumentStart, forMainFrameOnly: true))

        let rect = NSRect(x: 0, y: 0, width: 1440, height: 920)
        webView = WKWebView(frame: rect, configuration: cfg)
        webView.navigationDelegate = self
        webView.underPageBackgroundColor = NSColor(calibratedRed: 0.051, green: 0.059, blue: 0.071, alpha: 1)
        webView.allowsBackForwardNavigationGestures = false

        window = NSWindow(contentRect: rect,
                          styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                          backing: .buffered, defer: false)
        window.title = "LockIn100"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.backgroundColor = NSColor(calibratedRed: 0.051, green: 0.059, blue: 0.071, alpha: 1)
        window.minSize = NSSize(width: 940, height: 640)
        window.contentView = webView
        window.center()
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(webView)
        NSApp.activate(ignoringOtherApps: true)

        // Let the user drag the window by the top strip (the real title bar is hidden),
        // while leaving the traffic-light cluster on the left untouched.
        let strip = DragStrip(frame: NSRect(x: 80, y: rect.height - 28, width: rect.width - 80, height: 28))
        strip.autoresizingMask = [.width, .minYMargin]
        window.contentView?.addSubview(strip)

        buildMenu()

        var comps = URLComponents(url: base.appendingPathComponent("index.html"), resolvingAgainstBaseURL: false)!
        comps.query = "app=1"
        webView.load(URLRequest(url: comps.url!))
        log("loading \(comps.url!.absoluteString)")
    }

    func locateIndexHTML() -> URL? {
        if let p = ProcessInfo.processInfo.environment["LOCKIN_HTML"] { return URL(fileURLWithPath: p) }
        if let r = Bundle.main.resourceURL?.appendingPathComponent("index.html"),
           FileManager.default.fileExists(atPath: r.path) { return r }
        let exeDir = URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent()
        for cand in [exeDir.appendingPathComponent("index.html"),
                     exeDir.deletingLastPathComponent().appendingPathComponent("index.html")] {
            if FileManager.default.fileExists(atPath: cand.path) { return cand }
        }
        return nil
    }

    @objc func reload() { webView.reload() }

    func applicationShouldTerminateAfterLastWindowClosed(_ app: NSApplication) -> Bool { true }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        log("didFinish")
        guard selftest else { return }
        let js = """
        (function(){
          var out = {};
          try { localStorage.setItem('__lockin_test','1'); out.localStorage = localStorage.getItem('__lockin_test') === '1'; }
          catch(e){ out.localStorage = 'ERR:' + e.message; }
          out.title = document.title;
          out.words = document.querySelectorAll('#words .word').length;
          var w = document.querySelectorAll('#words .word')[0];
          out.firstWord = w ? w.textContent : null;
          out.appMode = document.documentElement.classList.contains('app-mode');
          out.topbarPad = getComputedStyle(document.querySelector('.topbar')).paddingLeft;
          return JSON.stringify(out);
        })()
        """
        webView.evaluateJavaScript(js) { result, error in
            if let error = error { log("selftest error: \(error)") }
            if let r = result { log("selftest \(r)") }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { NSApp.terminate(nil) }
        }
    }

    func buildMenu() {
        let main = NSMenu()

        let appItem = NSMenuItem(); main.addItem(appItem)
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "About LockIn100",
                        action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Hide LockIn100", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit LockIn100", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu

        let editItem = NSMenuItem(); main.addItem(editItem)
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        edit.addItem(.separator())
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = edit

        let viewItem = NSMenuItem(); main.addItem(viewItem)
        let view = NSMenu(title: "View")
        view.addItem(withTitle: "Reload", action: #selector(AppDelegate.reload), keyEquivalent: "r")
        view.addItem(withTitle: "Toggle Full Screen", action: #selector(NSWindow.toggleFullScreen(_:)), keyEquivalent: "f")
        viewItem.submenu = view

        let winItem = NSMenuItem(); main.addItem(winItem)
        let win = NSMenu(title: "Window")
        win.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        win.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        winItem.submenu = win

        NSApp.mainMenu = main
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.regular)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
