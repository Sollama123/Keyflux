// Keyflux — native macOS wrapper
// A tiny WKWebView shell that hosts app.html in a real app window.
// It serves the app's assets from an in-process HTTP server bound to 127.0.0.1
// so the page gets a normal, secure origin (localStorage + fetch + fonts all work).

import Cocoa
import WebKit
import Network

let selftest = ProcessInfo.processInfo.environment["KEYFLUX_SELFTEST"] == "1"
func log(_ s: String) { FileHandle.standardError.write(("keyflux: " + s + "\n").data(using: .utf8)!) }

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
        readRequest(conn, buffer: Data())
    }

    /// Read until the headers and the full Content-Length body have arrived.
    private func readRequest(_ conn: NWConnection, buffer: Data) {
        conn.receive(minimumIncompleteLength: 1, maximumLength: 1 << 16) { [weak self] data, _, isComplete, _ in
            guard let self = self else { conn.cancel(); return }
            var buf = buffer
            if let d = data { buf.append(d) }
            guard let sep = buf.range(of: Data("\r\n\r\n".utf8)) else {
                if !isComplete && buf.count < (1 << 20) { self.readRequest(conn, buffer: buf) } else { conn.cancel() }
                return
            }
            let head = String(data: buf[..<sep.lowerBound], encoding: .utf8) ?? ""
            let need = LocalServer.contentLength(head)
            let have = buf.count - sep.upperBound
            if have >= need || isComplete || buf.count > (4 << 20) {
                let body = Data(buf[sep.upperBound...].prefix(max(0, need)))
                self.route(conn, head: head, body: body)
            } else {
                self.readRequest(conn, buffer: buf)
            }
        }
    }

    static func contentLength(_ head: String) -> Int {
        for line in head.split(separator: "\r\n") {
            let lower = line.lowercased()
            if lower.hasPrefix("content-length:") {
                return Int(line.split(separator: ":")[1].trimmingCharacters(in: .whitespaces)) ?? 0
            }
        }
        return 0
    }

    static func requestLine(_ head: String) -> (method: String, path: String) {
        let line = head.split(separator: "\r\n").first.map(String.init) ?? ""
        let parts = line.split(separator: " ")
        guard parts.count >= 2 else { return ("GET", "/") }
        var p = String(parts[1])
        if let q = p.firstIndex(of: "?") { p = String(p[..<q]) }
        return (String(parts[0]), p.removingPercentEncoding ?? p)
    }

    private func route(_ conn: NWConnection, head: String, body: Data) {
        let (method, path) = LocalServer.requestLine(head)
        if path.hasPrefix("/local-ai/") {
            proxy(conn, method: method, path: path, body: body)
        } else {
            respond(conn, path: path)
        }
    }

    /// Same-origin proxy for the local AI gateway. Lets Keyflux talk to a gateway
    /// that sends no CORS headers, because the browser only ever sees 127.0.0.1:<app port>.
    private func proxy(_ conn: NWConnection, method: String, path: String, body: Data) {
        let rest = String(path.dropFirst("/local-ai".count))
        guard let url = URL(string: "http://127.0.0.1:8787" + rest) else {
            send(conn, status: "502 Bad Gateway", type: "application/json", body: Data("{\"error\":{\"message\":\"bad gateway url\"}}".utf8))
            return
        }
        var req = URLRequest(url: url)
        req.httpMethod = method
        if !body.isEmpty { req.httpBody = body }
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.timeoutInterval = 180
        URLSession.shared.dataTask(with: req) { [weak self] data, resp, err in
            guard let self = self else { conn.cancel(); return }
            if let err = err {
                let msg = "{\"error\":{\"message\":\"gateway unreachable: \(err.localizedDescription)\"}}"
                self.send(conn, status: "502 Bad Gateway", type: "application/json", body: Data(msg.utf8))
                return
            }
            let http = resp as? HTTPURLResponse
            let code = http?.statusCode ?? 502
            let type = http?.value(forHTTPHeaderField: "Content-Type") ?? "application/json"
            let reason = HTTPURLResponse.localizedString(forStatusCode: code).capitalized
            self.send(conn, status: "\(code) \(reason)", type: type, body: data ?? Data())
        }.resume()
    }

    private func send(_ conn: NWConnection, status: String, type: String, body: Data) {
        let head = "HTTP/1.1 \(status)\r\nContent-Type: \(type)\r\n" +
                   "Content-Length: \(body.count)\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n"
        conn.send(content: head.data(using: .utf8)! + body, completion: .contentProcessed { _ in conn.cancel() })
    }

    private func respond(_ conn: NWConnection, path: String) {
        var rel = path == "/" ? "/app.html" : path
        if rel.contains("..") { rel = "/app.html" }          // no path traversal
        let fileURL = root.appendingPathComponent(rel)
        if let d = try? Data(contentsOf: fileURL) {
            send(conn, status: "200 OK", type: LocalServer.mime(fileURL.pathExtension), body: d)
        } else {
            send(conn, status: "404 Not Found", type: "text/plain", body: Data("Not found".utf8))
        }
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

        guard let html = locateAppHTML() else { log("could not find app.html"); NSApp.terminate(nil); return }
        let root = html.deletingLastPathComponent()
        log("root = \(root.path)")

        var base = root
        let startPort = UInt16(ProcessInfo.processInfo.environment["KEYFLUX_PORT"] ?? "") ?? 8788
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
        window.title = "Keyflux"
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

        var comps = URLComponents(url: base.appendingPathComponent("app.html"), resolvingAgainstBaseURL: false)!
        comps.query = "app=1"
        webView.load(URLRequest(url: comps.url!))
        log("loading \(comps.url!.absoluteString)")
    }

    func locateAppHTML() -> URL? {
        if let p = ProcessInfo.processInfo.environment["KEYFLUX_HTML"] { return URL(fileURLWithPath: p) }
        if let r = Bundle.main.resourceURL?.appendingPathComponent("app.html"),
           FileManager.default.fileExists(atPath: r.path) { return r }
        let exeDir = URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent()
        for cand in [exeDir.appendingPathComponent("app.html"),
                     exeDir.deletingLastPathComponent().appendingPathComponent("app.html")] {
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
          try { localStorage.setItem('__keyflux_test','1'); out.localStorage = localStorage.getItem('__keyflux_test') === '1'; }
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
        appMenu.addItem(withTitle: "About Keyflux",
                        action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Hide Keyflux", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit Keyflux", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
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
