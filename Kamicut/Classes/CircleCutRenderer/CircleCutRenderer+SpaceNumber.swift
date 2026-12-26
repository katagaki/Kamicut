import SwiftUI

// MARK: - Space Number Drawing

extension CircleCutRenderer {

    func drawSpaceNumber(
        _ info: SpaceNumberInfo, in rect: CGRect,
        alignment: NSTextAlignment = .center, verticalAlignment: VerticalAlignment = .center
    ) {
        let font = UIFont(name: info.fontName, size: info.fontSize) ?? UIFont.boldSystemFont(ofSize: info.fontSize)
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: info.color.uiColor
        ]
        let str = info.text as NSString
        let size = str.size(withAttributes: attrs)
        let xPos: CGFloat
        switch alignment {
        case .left:
            xPos = rect.minX
        case .right:
            xPos = rect.maxX - size.width
        default:
            xPos = rect.minX + (rect.width - size.width) / 2
        }
        let yPos: CGFloat
        switch verticalAlignment {
        case .top:
            yPos = rect.minY
        case .bottom:
            yPos = rect.maxY - size.height
        default:
            yPos = rect.minY + (rect.height - size.height) / 2
        }
        str.draw(at: CGPoint(x: xPos, y: yPos), withAttributes: attrs)
    }
}
