import SwiftUI
import UIKit

// ====== НАСТРОЙКИ ======
let telegramChannel = "mtech2027"
let tiktokUser = "mtechap"
let tiktokIcon = ("IMG_7168", "png")
let telegramIcon = ("IMG_7169", "jpeg")
// =======================

func loadIcon(_ icon: (String, String)) -> UIImage? {
    if let path = Bundle.main.path(forResource: icon.0, ofType: icon.1) {
        return UIImage(contentsOfFile: path)
    }
    return UIImage(named: icon.0)
}

@main
struct MtechStatsApp: App {
    var body: some Scene {
        WindowGroup { ContentView().preferredColorScheme(.dark) }
    }
}

@MainActor
final class Model: ObservableObject {
    @Published var tiktok: Int?
    @Published var telegram: Int?
    @Published var loading = false

    func refresh() async {
        loading = true
        async let t = Model.fetchTikTok()
        async let g = Model.fetchTelegram()
        tiktok = await t
        telegram = await g
        loading = false
    }

    nonisolated static func html(_ url: String) async -> String? {
        guard let u = URL(string: url) else { return nil }
        var r = URLRequest(url: u)
        r.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15", forHTTPHeaderField: "User-Agent")
        r.setValue("en-US,en;q=0.9", forHTTPHeaderField: "Accept-Language")
        guard let (d, _) = try? await URLSession.shared.data(for: r) else { return nil }
        return String(data: d, encoding: .utf8)
    }

    nonisolated static func match(_ text: String, _ pattern: String) -> Int? {
        guard let re = try? NSRegularExpression(pattern: pattern),
              let m = re.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let r = Range(m.range(at: 1), in: text) else { return nil }
        return Int(text[r].filter { $0.isNumber })
    }

    nonisolated static func fetchTelegram() async -> Int? {
        guard let h = await html("https://t.me/\(telegramChannel)"),
              let re = try? NSRegularExpression(pattern: #"tgme_page_extra">\s*([^<]*)<"#),
              let m = re.firstMatch(in: h, range: NSRange(h.startIndex..., in: h)),
              let r = Range(m.range(at: 1), in: h) else { return nil }
        let text = String(h[r]).replacingOccurrences(of: "&nbsp;", with: " ")
        let digits = text.prefix { $0.isNumber || $0.isWhitespace }.filter { $0.isNumber }
        return Int(digits)
    }

    nonisolated static func fetchTikTok() async -> Int? {
        guard let h = await html("https://www.tiktok.com/@\(tiktokUser)") else { return nil }
        return match(h, #""followerCount":(\d+)"#)
    }
}

struct ContentView: View {
    @StateObject private var model = Model()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 16) {
                    Text("Mtech")
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .padding(.top, 24)
                    StatCard(title: "TikTok", subtitle: "@\(tiktokUser)",
                             icon: loadIcon(tiktokIcon),
                             value: model.tiktok, loading: model.loading)
                    StatCard(title: "Telegram", subtitle: "@\(telegramChannel)",
                             icon: loadIcon(telegramIcon),
                             value: model.telegram, loading: model.loading)
                }
                .padding(20)
            }
            .refreshable { await model.refresh() }
        }
        .task { await model.refresh() }
    }
}

struct StatCard: View {
    let title: String, subtitle: String
    let icon: UIImage?
    let value: Int?, loading: Bool

    var body: some View {
        HStack(spacing: 16) {
            Group {
                if let img = icon {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                        .scaleEffect(1.1)
                } else {
                    Color.gray.opacity(0.3)
                }
            }
            .frame(width: 56, height: 56)
            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(subtitle).font(.subheadline).foregroundColor(.secondary)
            }
            Spacer()
            if let v = value {
                Text(v.formatted())
                    .font(.system(size: 30, weight: .bold, design: .rounded))
            } else if loading {
                ProgressView()
            } else {
                Text("—").font(.title).foregroundColor(.secondary)
            }
        }
        .padding(20)
        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 24))
    }
}
