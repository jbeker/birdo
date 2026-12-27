// Rewrites a PNG without its alpha channel, which App Store Connect rejects.
// Usage: xcrun swift remove_alpha.swift <file.png>

import CoreGraphics
import Foundation
import ImageIO

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("remove_alpha: \(message)\n".utf8))
    exit(1)
}

guard CommandLine.arguments.count == 2 else { fail("expected one file") }
let url = URL(fileURLWithPath: CommandLine.arguments[1])

guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
      let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
      let space = image.colorSpace,
      let context = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8,
                              bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
else { fail("cannot read \(url.path)") }
context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))

let output = NSMutableData()
guard let opaque = context.makeImage(),
      let destination = CGImageDestinationCreateWithData(output, "public.png" as CFString, 1, nil)
else { fail("cannot convert \(url.path)") }
CGImageDestinationAddImage(destination, opaque, nil)
guard CGImageDestinationFinalize(destination) else { fail("cannot encode \(url.path)") }
do {
    try output.write(to: url, options: .atomic)
} catch {
    fail(error.localizedDescription)
}
