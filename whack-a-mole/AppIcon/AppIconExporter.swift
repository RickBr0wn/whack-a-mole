#if DEBUG
import ImageIO
import SwiftUI
import UniformTypeIdentifiers

/// Renders the icon to the 1024-pixel PNGs the asset catalog wants. Debug
/// only: `scripts/render-app-icon.sh` launches the app with
/// `DEBUG_ICON_EXPORT` set to a folder, and copies the files from there.
@MainActor
enum AppIconExporter {
    static let pixelSize = 1024

    /// Opaque: the App Store rejects icons with an alpha channel, so the
    /// render is drawn onto a context with no alpha before encoding.
    static func render(_ variant: AppIconVariant) -> CGImage? {
        let renderer = ImageRenderer(content: AppIconView(variant: variant, size: CGFloat(pixelSize)))
        renderer.scale = 1
        guard let image = renderer.cgImage,
              let context = CGContext(
                data: nil, width: pixelSize, height: pixelSize, bitsPerComponent: 8, bytesPerRow: 0,
                space: CGColorSpace(name: CGColorSpace.sRGB)!,
                bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
              ) else { return nil }
        context.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: pixelSize, height: pixelSize))
        context.draw(image, in: CGRect(x: 0, y: 0, width: pixelSize, height: pixelSize))
        return context.makeImage()
    }

    static func pngData(_ image: CGImage) -> Data? {
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(destination, image, nil)
        return CGImageDestinationFinalize(destination) ? data as Data : nil
    }

    /// Writes every variant into `directory`; returns the files written.
    @discardableResult
    static func export(to directory: URL) -> [URL] {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return AppIconVariant.allCases.compactMap { variant in
            guard let image = render(variant), let data = pngData(image) else { return nil }
            let url = directory.appending(path: variant.fileName)
            return (try? data.write(to: url)) == nil ? nil : url
        }
    }
}

/// Debug-only: the three icon variants side by side, home-screen rounded
/// (`DEBUG_SCREEN=icon`).
struct AppIconPreviewScreen: View {
    var exportDirectory: URL?

    var body: some View {
        HStack(spacing: 28) {
            ForEach(AppIconVariant.allCases, id: \.self) { variant in
                VStack(spacing: 8) {
                    AppIconView(variant: variant, size: 220)
                        .clipShape(RoundedRectangle(cornerRadius: 50, style: .continuous))
                    Text(variant.rawValue.uppercased()).font(.carnival(14)).foregroundStyle(Theme.cream)
                }
            }
            VStack(spacing: 8) {
                AppIconView(size: 60)
                    .clipShape(RoundedRectangle(cornerRadius: 13.5, style: .continuous))
                Text("60 PT").font(.carnival(14)).foregroundStyle(Theme.cream)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.outline.ignoresSafeArea())
        .task {
            if let exportDirectory { AppIconExporter.export(to: exportDirectory) }
        }
    }
}

#Preview {
    AppIconPreviewScreen()
}
#endif
