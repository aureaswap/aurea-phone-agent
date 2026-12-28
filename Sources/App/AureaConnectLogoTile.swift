// AUREA Dive build 84: connector logo drawing.
#if !LAB_PAD
import SwiftUI

/// Minimal SVG path parser (M/L/H/V/C/S/Q/T/A/Z,
/// absolute + relative) producing a SwiftUI Path in a
/// 24x24 viewBox scaled into `rect`.
enum AureaSVGPath {
    static func path(_ data: String, in rect: CGRect) -> Path {
        var path = Path()
        let scale = min(rect.width, rect.height) / 24
        let ox = rect.minX + (rect.width - 24 * scale) / 2
        let oy = rect.minY + (rect.height - 24 * scale) / 2
        func pt(_ x: Double, _ y: Double) -> CGPoint {
            CGPoint(x: ox + x * scale, y: oy + y * scale)
        }
        let tokens = tokenize(data)
        var i = 0
        var cmd: Character = "M"
        var cur = (x: 0.0, y: 0.0)
        var start = (x: 0.0, y: 0.0)
        var prevC2: (x: Double, y: Double)?
        var prevQ: (x: Double, y: Double)?
        func num() -> Double {
            defer { i += 1 }
            return i < tokens.count ? tokens[i].value : 0
        }
        func hasNum() -> Bool {
            i < tokens.count && tokens[i].command == nil
        }
        while i < tokens.count {
            if let c = tokens[i].command {
                cmd = c
                i += 1
                if c == "Z" || c == "z" {
                    path.closeSubpath()
                    cur = start
                    prevC2 = nil; prevQ = nil
                    continue
                }
            }
            let rel = cmd.isLowercase
            switch Character(cmd.uppercased()) {
            case "M":
                var x = num(), y = num()
                if rel { x += cur.x; y += cur.y }
                cur = (x, y); start = cur
                path.move(to: pt(x, y))
                cmd = rel ? "l" : "L"
                prevC2 = nil; prevQ = nil
            case "L":
                var x = num(), y = num()
                if rel { x += cur.x; y += cur.y }
                cur = (x, y)
                path.addLine(to: pt(x, y))
                prevC2 = nil; prevQ = nil
            case "H":
                var x = num()
                if rel { x += cur.x }
                cur = (x, cur.y)
                path.addLine(to: pt(cur.x, cur.y))
                prevC2 = nil; prevQ = nil
            case "V":
                var y = num()
                if rel { y += cur.y }
                cur = (cur.x, y)
                path.addLine(to: pt(cur.x, cur.y))
                prevC2 = nil; prevQ = nil
            case "C":
                var x1 = num(), y1 = num(), x2 = num(), y2 = num()
                var x = num(), y = num()
                if rel {
                    x1 += cur.x; y1 += cur.y; x2 += cur.x
                    y2 += cur.y; x += cur.x; y += cur.y
                }
                path.addCurve(to: pt(x, y),
                              control1: pt(x1, y1),
                              control2: pt(x2, y2))
                prevC2 = (x2, y2); prevQ = nil
                cur = (x, y)
            case "S":
                var x2 = num(), y2 = num(), x = num(), y = num()
                if rel {
                    x2 += cur.x; y2 += cur.y; x += cur.x; y += cur.y
                }
                let x1 = prevC2.map { 2 * cur.x - $0.x } ?? cur.x
                let y1 = prevC2.map { 2 * cur.y - $0.y } ?? cur.y
                path.addCurve(to: pt(x, y),
                              control1: pt(x1, y1),
                              control2: pt(x2, y2))
                prevC2 = (x2, y2); prevQ = nil
                cur = (x, y)
            case "Q":
                var x1 = num(), y1 = num(), x = num(), y = num()
                if rel {
                    x1 += cur.x; y1 += cur.y; x += cur.x; y += cur.y
                }
                path.addQuadCurve(to: pt(x, y),
                                  control: pt(x1, y1))
                prevQ = (x1, y1); prevC2 = nil
                cur = (x, y)
            case "T":
                var x = num(), y = num()
                if rel { x += cur.x; y += cur.y }
                let x1 = prevQ.map { 2 * cur.x - $0.x } ?? cur.x
                let y1 = prevQ.map { 2 * cur.y - $0.y } ?? cur.y
                path.addQuadCurve(to: pt(x, y),
                                  control: pt(x1, y1))
                prevQ = (x1, y1); prevC2 = nil
                cur = (x, y)
            case "A":
                let rx = num(), ry = num(), rot = num()
                let large = num() != 0, sweep = num() != 0
                var x = num(), y = num()
                if rel { x += cur.x; y += cur.y }
                arc(&path, from: cur, to: (x, y), rx: rx, ry: ry,
                    rotation: rot, largeArc: large, sweep: sweep,
                    pt: pt)
                prevC2 = nil; prevQ = nil
                cur = (x, y)
            default:
                i += 1
            }
            if !hasNum() && i < tokens.count
                && tokens[i].command == nil {
                break
            }
        }
        return path
    }

    private struct Token {
        var command: Character?
        var value: Double = 0
    }

    private static func tokenize(_ data: String) -> [Token] {
        var out: [Token] = []
        var idx = data.startIndex
        while idx < data.endIndex {
            let ch = data[idx]
            if ch.isLetter {
                out.append(Token(command: ch))
                idx = data.index(after: idx)
            } else if ch.isNumber || ch == "-" || ch == "+"
                || ch == "." {
                var end = idx
                var seenDot = false
                var seenExp = false
                while end < data.endIndex {
                    let c = data[end]
                    if c.isNumber {
                        end = data.index(after: end)
                    } else if c == "." && !seenDot && !seenExp {
                        seenDot = true
                        end = data.index(after: end)
                    } else if (c == "e" || c == "E") && !seenExp {
                        seenExp = true
                        end = data.index(after: end)
                        if end < data.endIndex
                            && (data[end] == "-" || data[end] == "+") {
                            end = data.index(after: end)
                        }
                    } else if (c == "-" || c == "+")
                        && end == idx {
                        end = data.index(after: end)
                    } else {
                        break
                    }
                }
                let text = String(data[idx..<end])
                out.append(Token(command: nil,
                                 value: Double(text) ?? 0))
                idx = end
            } else {
                idx = data.index(after: idx)
            }
        }
        return out
    }

    /// Endpoint-to-center arc conversion (SVG spec F.6),
    /// approximated with cubic segments.
    private static func arc(
        _ path: inout Path,
        from p1: (x: Double, y: Double),
        to p2: (x: Double, y: Double),
        rx: Double, ry: Double, rotation: Double,
        largeArc: Bool, sweep: Bool,
        pt: (Double, Double) -> CGPoint
    ) {
        if p1 == p2 { return }
        var rx = abs(rx), ry = abs(ry)
        if rx == 0 || ry == 0 {
            path.addLine(to: pt(p2.x, p2.y))
            return
        }
        let phi = rotation * .pi / 180
        let cosP = cos(phi), sinP = sin(phi)
        let dx = (p1.x - p2.x) / 2, dy = (p1.y - p2.y) / 2
        let x1p = cosP * dx + sinP * dy
        let y1p = -sinP * dx + cosP * dy
        let lambda = x1p * x1p / (rx * rx)
            + y1p * y1p / (ry * ry)
        if lambda > 1 {
            rx *= sqrt(lambda); ry *= sqrt(lambda)
        }
        let sign: Double = (largeArc != sweep) ? 1 : -1
        let num = rx * rx * ry * ry
            - rx * rx * y1p * y1p - ry * ry * x1p * x1p
        let den = rx * rx * y1p * y1p + ry * ry * x1p * x1p
        let co = sign * sqrt(max(0, num / den))
        let cxp = co * rx * y1p / ry
        let cyp = -co * ry * x1p / rx
        let cx = cosP * cxp - sinP * cyp + (p1.x + p2.x) / 2
        let cy = sinP * cxp + cosP * cyp + (p1.y + p2.y) / 2
        func angle(_ ux: Double, _ uy: Double,
                   _ vx: Double, _ vy: Double) -> Double {
            let dot = ux * vx + uy * vy
            let len = sqrt((ux * ux + uy * uy)
                * (vx * vx + vy * vy))
            var a = acos(min(1, max(-1, dot / len)))
            if ux * vy - uy * vx < 0 { a = -a }
            return a
        }
        let ux = (x1p - cxp) / rx, uy = (y1p - cyp) / ry
        let vx = (-x1p - cxp) / rx, vy = (-y1p - cyp) / ry
        let theta1 = angle(1, 0, ux, uy)
        var dTheta = angle(ux, uy, vx, vy)
        if !sweep && dTheta > 0 { dTheta -= 2 * .pi }
        if sweep && dTheta < 0 { dTheta += 2 * .pi }
        let segments = max(1, Int(ceil(abs(dTheta)
            / (.pi / 2))))
        let delta = dTheta / Double(segments)
        let k = 4.0 / 3.0 * tan(delta / 4)
        var theta = theta1
        for _ in 0..<segments {
            let cosT = cos(theta), sinT = sin(theta)
            let cosT2 = cos(theta + delta)
            let sinT2 = sin(theta + delta)
            func point(_ c: Double, _ s: Double)
                -> (x: Double, y: Double) {
                (cx + rx * c * cosP - ry * s * sinP,
                 cy + rx * c * sinP + ry * s * cosP)
            }
            func deriv(_ c: Double, _ s: Double)
                -> (x: Double, y: Double) {
                (-rx * s * cosP - ry * c * sinP,
                 -rx * s * sinP + ry * c * cosP)
            }
            let end = point(cosT2, sinT2)
            let d1 = deriv(cosT, sinT)
            let d2 = deriv(cosT2, sinT2)
            let start = point(cosT, sinT)
            path.addCurve(
                to: pt(end.x, end.y),
                control1: pt(start.x + k * d1.x,
                             start.y + k * d1.y),
                control2: pt(end.x - k * d2.x,
                             end.y - k * d2.y))
            theta += delta
        }
    }
}

/// Brand logo tile content: real logo when available,
/// otherwise a category symbol (never a letter mark).
struct AureaConnectTile: View {
    let item: AureaConnectItem
    let size: CGFloat

    var body: some View {
        // Logo tiles sit on a light plate (same as
        // Android v117) so dark brand marks (X,
        // Threads, TikTok, note, GitHub, Notion,
        // OKX) stay readable on the navy screen,
        // and the whole tile is clipped to its
        // rounded frame so no logo spills outside.
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.25)
                .fill(
                    AureaConnectLogos.logo(for: item.id)
                        == nil
                        ? Aurea.navy
                        : Color(hex: "#F5F6FA"))
                .overlay(
                    RoundedRectangle(
                        cornerRadius: size * 0.25)
                        .strokeBorder(
                            Aurea.gold.opacity(0.55)))
            if let logo = AureaConnectLogos.logo(
                for: item.id) {
                AureaSVGPath.path(
                    logo.pathData,
                    in: CGRect(
                        x: size * 0.18, y: size * 0.18,
                        width: size * 0.64,
                        height: size * 0.64))
                    // X mark: inner diagonal is a cutout;
                    // even-odd keeps it hollow (2026-12-27
                    // user: Dive X logo looked wrong).
                    .fill(Color(hex: logo.fillHex),
                          style: FillStyle(
                            eoFill: item.id == "x"))
                if let fill2 = logo.fillHex2,
                   let path2 = logo.pathData2 {
                    AureaSVGPath.path(
                        path2,
                        in: CGRect(
                            x: size * 0.18,
                            y: size * 0.18,
                            width: size * 0.64,
                            height: size * 0.64))
                        .fill(Color(hex: fill2))
                }
            } else {
                Image(systemName: Self.symbol(
                    for: item.category))
                    .font(.system(
                        size: size * 0.42,
                        weight: .semibold))
                    .foregroundStyle(Aurea.gold)
            }
        }
        .frame(width: size, height: size)
        .clipShape(
            RoundedRectangle(cornerRadius: size * 0.25))
        .accessibilityHidden(true)
    }
    /// Category symbol for services whose real logo
    /// is not bundled (339 of 528 after the
    /// 2026-12-27 prune; 189 real logos).
    static func symbol(for category: String) -> String {
        let rules: [(String, String)] = [
            ("Google", "magnifyingglass"),
            ("SNS", "play.rectangle"),
            ("動画", "play.rectangle"),
            ("音楽", "music.note"),
            ("ゲーム", "gamecontroller"),
            ("お金", "yensign.circle"),
            ("金融", "yensign.circle"),
            ("決済", "creditcard"),
            ("会計", "creditcard"),
            ("ウォレット", "wallet.pass"),
            ("暗号資産", "wallet.pass"),
            ("買い物", "bag"),
            ("EC", "bag"),
            ("マーケット", "bag"),
            ("飲食", "fork.knife"),
            ("旅行", "airplane"),
            ("航空", "airplane"),
            ("交通", "tram.fill"),
            ("配車", "car.fill"),
            ("車", "car.fill"),
            ("地図", "map"),
            ("住まい", "house"),
            ("不動産", "house"),
            ("仕事", "briefcase"),
            ("求人", "briefcase"),
            ("HR", "person.2"),
            ("教育", "book"),
            ("学習", "book"),
            ("医療", "cross.case"),
            ("健康", "heart"),
            ("ニュース", "newspaper"),
            ("天気", "cloud.sun"),
            ("セキュリティ", "shield"),
            ("認証", "lock.shield"),
            ("クラウド", "cloud"),
            ("データ", "cylinder.split.1x2"),
            ("AI", "sparkles"),
            ("メール", "envelope"),
            ("通信", "antenna.radiowaves.left.and.right"),
            ("スポーツ", "sportscourt"),
            ("ペット", "pawprint"),
            ("行政", "building.columns"),
            ("AUREA", "link"),
        ]
        for (key, symbol) in rules
        where category.contains(key) {
            return symbol
        }
        return "link"
    }
}

extension Color {
    init(hex: String) {
        var text = hex
        if text.hasPrefix("#") { text.removeFirst() }
        let value = UInt64(text, radix: 16) ?? 0xFFFFFF
        self.init(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255)
    }
}
#endif
