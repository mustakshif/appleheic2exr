import CoreGraphics
import CoreImage
import Foundation
import ImageIO

@main
struct UltraHDRWriterRegression {
    static func main() throws {
        let width = 64
        let height = 16
        let p3 = CGColorSpace(name: CGColorSpace.displayP3)!
        let linearP3 = CGColorSpace(name: CGColorSpace.extendedLinearDisplayP3)!
        let size = CGSize(width: width, height: height)
        let extent = CGRect(origin: .zero, size: size)
        let sdrImage = CIImage(
            color: CIColor(red: 1, green: 1, blue: 1, alpha: 1, colorSpace: p3)!
        ).cropped(to: extent)
        let rawHDRImage = CIImage(
            color: CIColor(red: 1.5, green: 1.5, blue: 1.5, alpha: 1, colorSpace: linearP3)!
        ).cropped(to: extent)
        guard #available(macOS 26.0, *) else {
            fatalError("This synthetic regression fixture requires macOS 26 or later")
        }
        let hdrImage = rawHDRImage.settingContentHeadroom(1.5)

        let output = URL(fileURLWithPath: "/private/tmp/appleheic2exr-regression.jpg")
        try JpegGainMapWriter().write(
            sdrImage: sdrImage,
            hdrImage: hdrImage,
            contentHeadroom: 1.5,
            quality: 1,
            to: output
        )

        guard let source = CGImageSourceCreateWithURL(output as CFURL, nil),
              let decoded = CGImageSourceCreateImageAtIndex(
                source,
                0,
                [kCGImageSourceDecodeRequest: kCGImageSourceDecodeToHDR] as CFDictionary
              ) else {
            fatalError("Unable to decode the regression output")
        }

        var pixels = [Float](repeating: 0, count: width * height * 4)
        pixels.withUnsafeMutableBytes { buffer in
            let info = CGBitmapInfo.byteOrder32Little.rawValue
                | CGBitmapInfo.floatComponents.rawValue
                | CGImageAlphaInfo.premultipliedLast.rawValue
            let context = CGContext(
                data: buffer.baseAddress,
                width: width,
                height: height,
                bitsPerComponent: 32,
                bytesPerRow: width * 16,
                space: linearP3,
                bitmapInfo: info
            )!
            _ = context.setEDRTargetHeadroom(decoded.contentHeadroom)
            context.draw(decoded, in: CGRect(origin: .zero, size: size))
        }

        let maximum = stride(from: 0, to: pixels.count, by: 4)
            .map { max(pixels[$0], pixels[$0 + 1], pixels[$0 + 2]) }
            .max()!
        guard abs(maximum - 1.5) < 0.03 else {
            fatalError("HDR reconstruction max was \(maximum), expected 1.5 ± 0.03")
        }
        print("PASS: valid Ultra HDR, reconstructed max=\(maximum)")
    }
}
