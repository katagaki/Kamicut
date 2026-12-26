import UIKit
import CoreImage
import CoreImage.CIFilterBuiltins
import ImageIO
import UniformTypeIdentifiers

// MARK: - Post Processing

extension CircleCutRenderer {

    func convertToBlackAndWhite(_ image: UIImage) -> UIImage? {
        guard let ciImage = CIImage(image: image) else { return nil }
        let filter = CIFilter.photoEffectMono()
        filter.inputImage = ciImage
        guard let output = filter.outputImage else { return nil }
        let context = CIContext()
        guard let cgImage = context.createCGImage(output, from: output.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }

    func applyFormat(_ image: UIImage, settings: ExportSettings) -> UIImage {
        if settings.format == .jpg {
            guard let data = image.jpegData(compressionQuality: settings.jpegQuality),
                  let reloaded = UIImage(data: data) else { return image }
            return reloaded
        }
        return image
    }

    /// The resolution is written as metadata only, because templates fix the pixel size.
    func encodedData(for image: UIImage, settings: ExportSettings) throws -> Data {
        let type: UTType = settings.format == .jpg ? .jpeg : .png
        let data = NSMutableData()
        guard let cgImage = image.cgImage,
              let destination = CGImageDestinationCreateWithData(data, type.identifier as CFString, 1, nil) else {
            throw CocoaError(.fileWriteUnknown)
        }
        let properties: [CFString: Any] = [
            kCGImagePropertyDPIWidth: settings.resolution.rawValue,
            kCGImagePropertyDPIHeight: settings.resolution.rawValue,
            kCGImageDestinationLossyCompressionQuality: settings.jpegQuality
        ]
        CGImageDestinationAddImage(destination, cgImage, properties as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { throw CocoaError(.fileWriteUnknown) }
        return data as Data
    }
}
