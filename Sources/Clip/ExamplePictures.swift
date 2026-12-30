// The made-up screenshots that are entries in the pictures of `make preview`: the cart of a shop with a wrong
// total, the test that fails because of it, and a map. They look like what people really copy, not like a
// design template.
// Only in debug builds.

#if DEBUG

import SwiftUI

@MainActor
func picture(of view: some View) -> CGImage? {
    let renderer = ImageRenderer(content: view.environment(\.colorScheme, .light))
    renderer.scale = 2
    return renderer.cgImage
}

/// The total is wrong on purpose: it leaves out the shipping costs. `ExampleTest` finds the same mistake.
struct ExampleCart: View {
    private static let items = [
        ("Wood screws 4 × 40, box of 200", "2", "9.80"),
        ("Wood glue, waterproof, 750 g", "1", "8.40"),
        ("Sandpaper P120, 10 sheets", "1", "3.20"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 22) {
                Text("CORNER HARDWARE").font(sign(30, .heavy))
                Spacer()
                Text("Tools")
                Text("Screws")
                Text("Paint")
                Text("Cart (3)").underline()
            }
            .font(sign(18, .medium))
            .padding(.horizontal, 28)
            .frame(height: 66)
            .background(Color(0xFFD200))

            VStack(alignment: .leading, spacing: 0) {
                Text("Your cart").font(text(27, .bold)).padding(.bottom, 14)
                line(2)
                ForEach(Self.items, id: \.0) { name, count, price in
                    row(name, count, price)
                    line(1).opacity(0.2)
                }
                row("Shipping", "", "4.90")
                line(2)
                row("Total", "", "€21.40").font(text(21, .bold))
                HStack(spacing: 18) {
                    Text("Check out").font(text(16, .bold)).foregroundStyle(.white)
                        .padding(.horizontal, 24).padding(.vertical, 12)
                        .background(.black)
                    Text("At your door in 2 to 3 days").foregroundStyle(Color(0x5C5C5C))
                }
                .padding(.top, 12)
            }
            .padding(.horizontal, 28).padding(.top, 22)
            Spacer(minLength: 0)
        }
        .font(text(16))
        .foregroundStyle(.black)
        .frame(width: 640, height: 430)
        .background(.white)
    }

    private func row(_ name: String, _ count: String, _ price: String) -> some View {
        HStack(spacing: 0) {
            Text(name)
            Spacer()
            Text(count).frame(width: 60, alignment: .trailing)
            Text(price).monospacedDigit().frame(width: 110, alignment: .trailing)
        }
        .padding(.vertical, 9)
    }

    private func line(_ height: CGFloat) -> some View {
        Color.black.frame(height: height)
    }

    private func sign(_ size: CGFloat, _ weight: Font.Weight) -> Font {
        .custom("Avenir Next Condensed", size: size).weight(weight)
    }

    private func text(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .custom("Helvetica Neue", size: size).weight(weight)
    }
}

/// A terminal with a failed test.
struct ExampleTest: View {
    private let gray = Color(0x8B8B8B)
    private let red = Color(0xFF6B5E)
    private let green = Color(0x7BC96F)

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("\(Text("~/shop").foregroundStyle(Color(0x6CB6FF))) $ npm test")
            Text(" ")
            Text("\(Text("✓").foregroundStyle(green)) adds up the prices")
            Text("\(Text("✗").foregroundStyle(red)) adds the shipping costs")
            Text(" ")
            Text("  expected  \(Text("26.30").foregroundStyle(green))")
            Text("  received  \(Text("21.40").foregroundStyle(red))")
            Text(" ")
            Text("  12   cart.add(\"wood-screws\", 2)").foregroundStyle(gray)
            Text("  13   cart.ship(\"standard\")").foregroundStyle(gray)
            Text("\(Text(">").foregroundStyle(red)) 14   expect(cart.total).toBe(26.3)")
            Text(" ")
            Text("\(Text("1 failed").foregroundStyle(red)), 1 passed")
        }
        .font(.custom("Menlo", size: 17))
        .foregroundStyle(Color(0xE6E6E6))
        .padding(24)
        .frame(width: 600, height: 400, alignment: .topLeading)
        .background(Color(0x1B1B1B))
    }
}

/// A street map with a park and a river. The pin is at the north entrance of the park.
struct ExampleMap: View {
    private static let size = CGSize(width: 600, height: 370)

    var body: some View {
        Canvas { context, _ in
            context.fill(Path(CGRect(origin: .zero, size: Self.size)), with: .color(Color(0xF2EEE4)))
            context.stroke(river, with: .color(Color(0x9FD0E3)), lineWidth: 62)
            context.fill(park, with: .color(Color(0xBFE0A3)))
            for road in streets { context.stroke(road, with: .color(Color(0xD8D0C0)), lineWidth: 15) }
            context.stroke(mainRoad, with: .color(Color(0xDDA94B)), lineWidth: 25)
            for road in streets { context.stroke(road, with: .color(.white), lineWidth: 11) }
            context.stroke(mainRoad, with: .color(Color(0xFBD98A)), lineWidth: 20)
            context.draw(
                Text("North Park").font(.custom("Helvetica Neue", size: 19).weight(.medium))
                    .foregroundStyle(Color(0x3F7A33)), at: CGPoint(x: 236, y: 282))
            context.fill(pin, with: .color(Color(0xD93025)))
            context.fill(
                Path(ellipseIn: CGRect(x: 238, y: 95, width: 20, height: 20)), with: .color(.white))
        }
        .frame(width: Self.size.width, height: Self.size.height)
    }

    private var river: Path {
        Path {
            $0.move(to: CGPoint(x: 560, y: -40))
            $0.addCurve(
                to: CGPoint(x: 480, y: 210), control1: CGPoint(x: 470, y: 40),
                control2: CGPoint(x: 540, y: 130))
            $0.addCurve(
                to: CGPoint(x: 500, y: 420), control1: CGPoint(x: 440, y: 270),
                control2: CGPoint(x: 470, y: 340))
        }
    }

    private var park: Path {
        Path {
            $0.addLines([
                CGPoint(x: 112, y: 196), CGPoint(x: 376, y: 166), CGPoint(x: 398, y: 400),
                CGPoint(x: 134, y: 400),
            ])
            $0.closeSubpath()
        }
    }

    private var mainRoad: Path {
        Path {
            $0.move(to: CGPoint(x: -20, y: 206))
            $0.addCurve(
                to: CGPoint(x: 620, y: 128), control1: CGPoint(x: 180, y: 190),
                control2: CGPoint(x: 420, y: 150))
        }
    }

    private var streets: [Path] {
        let ends: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
            (92, -20, 134, 400), (222, -20, 246, 180), (352, -20, 398, 400), (-20, 92, 470, 44),
            (-20, 310, 122, 296), (560, 130, 590, 400), (430, 44, 442, 150),
        ]
        return ends.map { startX, startY, endX, endY in
            Path {
                $0.move(to: CGPoint(x: startX, y: startY))
                $0.addLine(to: CGPoint(x: endX, y: endY))
            }
        }
    }

    private var pin: Path {
        Path {
            $0.move(to: CGPoint(x: 248, y: 178))
            $0.addCurve(
                to: CGPoint(x: 214, y: 106), control1: CGPoint(x: 242, y: 150),
                control2: CGPoint(x: 214, y: 134))
            $0.addArc(
                center: CGPoint(x: 248, y: 106), radius: 34, startAngle: .degrees(180),
                endAngle: .degrees(0), clockwise: false)
            $0.addCurve(
                to: CGPoint(x: 248, y: 178), control1: CGPoint(x: 282, y: 134),
                control2: CGPoint(x: 254, y: 150))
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
