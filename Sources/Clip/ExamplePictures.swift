// The made-up screenshots that are entries in the pictures of `make preview`: a web page as it should look and
// as it looks now, and a chart. The colors are soft, so that people look at Clip and not at them.
// Only in debug builds.

#if DEBUG

import SwiftUI

@MainActor
func picture(of view: some View) -> CGImage? {
    let renderer = ImageRenderer(content: view.environment(\.colorScheme, .light))
    renderer.scale = 2
    return renderer.cgImage
}

struct ExamplePage: View {
    /// In the finished page, all cards have the same height.
    let isFinished: Bool

    var body: some View {
        VStack(spacing: 0) {
            top.frame(height: 262)
            HStack(alignment: .top, spacing: 16) {
                card(.forest, "Forest house", "Norway", height: 150)
                card(.lake, "Lake cabin", "Finland", height: isFinished ? 150 : 96)
                card(.dunes, "Beach hut", "Denmark", height: isFinished ? 150 : 178)
            }
            .padding([.horizontal, .top], 24)
            Spacer(minLength: 0)
        }
        .foregroundStyle(Color(0x33434C))
        .frame(width: 640, height: 460)
        .background(Color(0xFBFCFC))
    }

    private var top: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 22) {
                Text("Cabins").font(.system(size: 17, weight: .semibold))
                Spacer()
                Text("Places")
                Text("Journal")
                Text("Sign in")
            }
            .font(.system(size: 12))
            Text("Quiet places for\na slow weekend").font(.system(size: 32, weight: .semibold))
                .padding(.top, 26)
            HStack {
                Text("Forest, lake or beach?").foregroundStyle(Color(0x8A989F))
                Spacer()
                Text("Search").foregroundStyle(.white)
                    .padding(.horizontal, 16).padding(.vertical, 7)
                    .background(Color(0x6E8592), in: Capsule())
            }
            .font(.system(size: 13))
            .padding(.leading, 16).padding(5)
            .frame(width: 300)
            .background(.white, in: Capsule())
            Spacer()
        }
        .padding(.horizontal, 24).padding(.top, 16)
        .background { Landscape.fog }
    }

    private func card(
        _ landscape: Landscape, _ name: String, _ country: String, height: CGFloat
    ) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            landscape
            VStack(alignment: .leading, spacing: 3) {
                Text(name).font(.system(size: 13, weight: .medium))
                Text(country).font(.system(size: 11)).foregroundStyle(Color(0x8A989F))
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(height: height)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color(0xE3E9EB)))
    }
}

struct ExampleChart: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Bookings").font(.system(size: 26, weight: .semibold)).foregroundStyle(Color(0x33434C))
            HStack(alignment: .bottom, spacing: 16) {
                ForEach([120, 150, 138, 190, 226, 214, 270], id: \.self) { height in
                    RoundedRectangle(cornerRadius: 8)
                        .fill(height == 270 ? Color(0x8FA5B3) : Color(0xD3DCE1))
                        .frame(height: height)
                }
            }
        }
        .padding(30)
        .frame(width: 600, height: 370, alignment: .bottomLeading)
        .background(Color(0xFBFCFC))
    }
}

/// A sky and soft hills in several layers.
struct Landscape: View {
    static let fog = Landscape(
        sky: [0xD5DEE2, 0xEFF2F2], hills: [0xC3CFD5, 0xA3B4BD, 0x8297A3, 0x647C8A], start: 0.4)
    static let forest = Landscape(
        sky: [0xDEE7E1, 0xF1F4F0], hills: [0xBFCEC4, 0x9DB2A5, 0x7E9688], start: 2.2)
    static let lake = Landscape(
        sky: [0xD9E2E8, 0xEFF3F5], hills: [0xB9C8D2, 0x97ACBA, 0x778FA0], start: 4.1)
    static let dunes = Landscape(
        sky: [0xEDE7DE, 0xF7F4EE], hills: [0xDDD2C2, 0xC9BAA6, 0xB0A08B], start: 5.6)

    let sky: [Int]
    /// The far ones first.
    let hills: [Int]
    /// Other numbers give other hills.
    let start: Double

    var body: some View {
        Canvas { context, size in
            context.fill(
                Path(CGRect(origin: .zero, size: size)),
                with: .linearGradient(
                    Gradient(colors: sky.map { Color($0) }), startPoint: .zero,
                    endPoint: CGPoint(x: 0, y: size.height * 0.7)))
            for (index, color) in hills.enumerated() {
                let layer = Double(index)
                let middle = size.height * (0.5 + 0.44 * layer / Double(hills.count))
                var path = Path()
                path.move(to: CGPoint(x: 0, y: size.height))
                for x in stride(from: 0, through: size.width + 2, by: 2) {
                    let place = x / size.width * 5 + start + layer * 2.3
                    let wave = 0.7 * sin(place) + 0.3 * sin(place * 2.3 + 1)
                    path.addLine(to: CGPoint(x: x, y: middle - wave * size.height * 0.07))
                }
                path.addLine(to: CGPoint(x: size.width, y: size.height))
                context.fill(path, with: .color(Color(color)))
            }
        }
    }
}

extension Color {
    init(_ hex: Int) {
        self.init(
            .sRGB, red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255,
            blue: Double(hex & 255) / 255)
    }
}

#endif
