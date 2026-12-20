// Renders the Slovo app icon (1024×1024 PNG) in its three appearances.
// Usage: swift tools/icon/make_icon.swift <output-folder>
//
// Design: a speech bubble (speaking, pronunciation) holding the stressed vowel of сло́во, "о́":
// the letter in Slovo teal, the stress mark in coral. Stress marks are what the app is built around.
import AppKit
import SwiftUI

let teal = Color(red: 0.06, green: 0.43, blue: 0.42)
let tealDeep = Color(red: 0.02, green: 0.27, blue: 0.29)
let tealLight = Color(red: 0.30, green: 0.72, blue: 0.69)
let coral = Color(red: 1.00, green: 0.48, blue: 0.35)
let amber = Color(red: 0.98, green: 0.66, blue: 0.25)

/// A rounded speech bubble with a short tail at the bottom left (one outline, so gradients run across both).
struct Bubble: Shape {
    func path(in r: CGRect) -> Path {
        let body = CGRect(x: r.minX, y: r.minY, width: r.width, height: r.height * 0.86)
        let round = Path(roundedRect: body, cornerSize: CGSize(width: r.width * 0.25, height: r.width * 0.25), style: .continuous)
        var tail = Path()
        tail.move(to: CGPoint(x: r.minX + r.width * 0.16, y: body.maxY - r.width * 0.12))
        tail.addLine(to: CGPoint(x: r.minX + r.width * 0.44, y: body.maxY - r.width * 0.12))
        tail.addQuadCurve(to: CGPoint(x: r.minX + r.width * 0.12, y: r.maxY),
                          control: CGPoint(x: r.minX + r.width * 0.30, y: r.maxY - r.height * 0.03))
        tail.addQuadCurve(to: CGPoint(x: r.minX + r.width * 0.16, y: body.maxY - r.width * 0.12),
                          control: CGPoint(x: r.minX + r.width * 0.20, y: r.maxY - r.height * 0.06))
        tail.closeSubpath()
        return round.union(tail)
    }
}

/// The stress mark: an acute accent, a wedge that is wide at the top right and narrow at the bottom left.
struct Accent: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX + r.width * 0.02, y: r.maxY - r.height * 0.10))
        p.addLine(to: CGPoint(x: r.minX + r.width * 0.22, y: r.maxY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY + r.height * 0.26))
        p.addLine(to: CGPoint(x: r.maxX - r.width * 0.46, y: r.minY))
        p.closeSubpath()
        return p
    }
}

enum Look { case light, dark, tinted }

struct Icon: View {
    let look: Look

    var body: some View {
        ZStack {
            background
            ZStack {
                Bubble()
                    .fill(bubbleFill)
                    .shadow(color: .black.opacity(look == .light ? 0.18 : 0.35), radius: 28, y: 18)
                    .frame(width: 640, height: 600)
                // The letter о, drawn as a ring so its weight is exact at every size.
                Ellipse()
                    .strokeBorder(letterColor, lineWidth: 62)
                    .frame(width: 292, height: 300)
                    .offset(y: 34)
                Accent()
                    .fill(accentColor)
                    .overlay(Accent().stroke(accentColor, style: StrokeStyle(lineWidth: 14, lineJoin: .round)))
                    .frame(width: 104, height: 112)
                    .offset(x: 34, y: -196)
            }
            .offset(y: -6)
        }
        .frame(width: 1024, height: 1024)
    }

    @ViewBuilder private var background: some View {
        switch look {
        case .light:
            ZStack {
                LinearGradient(colors: [tealLight, teal, tealDeep], startPoint: .topLeading, endPoint: .bottomTrailing)
                RadialGradient(colors: [.white.opacity(0.22), .clear], center: .init(x: 0.25, y: 0.15),
                               startRadius: 0, endRadius: 620)
            }
        case .dark:
            LinearGradient(colors: [Color(red: 0.06, green: 0.16, blue: 0.17), Color(red: 0.02, green: 0.06, blue: 0.07)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        case .tinted:
            Color.black
        }
    }

    private var bubbleFill: AnyShapeStyle {
        switch look {
        case .light: AnyShapeStyle(LinearGradient(colors: [.white, Color(white: 0.93)], startPoint: .top, endPoint: .bottom))
        case .dark: AnyShapeStyle(LinearGradient(colors: [tealLight, teal], startPoint: .top, endPoint: .bottom))
        case .tinted: AnyShapeStyle(Color(white: 0.92))
        }
    }

    private var letterColor: Color {
        switch look {
        case .light: teal
        case .dark: Color(red: 0.02, green: 0.10, blue: 0.11)
        case .tinted: Color(white: 0.25)
        }
    }

    private var accentColor: AnyShapeStyle {
        switch look {
        case .light, .dark: AnyShapeStyle(LinearGradient(colors: [amber, coral], startPoint: .top, endPoint: .bottom))
        case .tinted: AnyShapeStyle(Color(white: 0.55))
        }
    }
}

@MainActor
func render(_ look: Look, to url: URL) throws {
    let renderer = ImageRenderer(content: Icon(look: look))
    renderer.scale = 1
    guard let cg = renderer.cgImage else { throw NSError(domain: "icon", code: 1) }
    // App icons must be opaque: draw onto an RGB context without alpha.
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    let ctx = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    ctx.draw(cg, in: CGRect(x: 0, y: 0, width: 1024, height: 1024))
    let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
    try rep.representation(using: .png, properties: [:])!.write(to: url)
}

let out = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? ".")
MainActor.assumeIsolated {
    do {
        try render(.light, to: out.appendingPathComponent("AppIcon.png"))
        try render(.dark, to: out.appendingPathComponent("AppIcon-dark.png"))
        try render(.tinted, to: out.appendingPathComponent("AppIcon-tinted.png"))
        print("wrote 3 icons to \(out.path)")
    } catch {
        print("failed: \(error)")
        exit(1)
    }
}
