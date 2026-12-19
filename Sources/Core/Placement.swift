import CoreGraphics
import Foundation

enum Placement: Equatable {
    case fill, back, left, right, topLeft, topRight, bottomLeft, bottomRight, center
    static func target(_ x: Double, _ y: Double) -> Placement? {
        guard hypot(x, y) >= 36 else { return nil }
        if abs(x) < abs(y) * 0.45 { return y > 0 ? .fill : .back }
        if abs(y) < abs(x) * 0.45 { return x > 0 ? .right : .left }
        return y > 0 ? (x > 0 ? .topRight : .topLeft) : (x > 0 ? .bottomRight : .bottomLeft)
    }
    func frame(_ area: CGRect, original: CGRect) -> CGRect {
        switch self {
        case .back: return original
        case .center:
            return CGRect(
                x: area.midX - original.width / 2, y: area.midY - original.height / 2,
                width: original.width, height: original.height)
        case .fill: return area
        default:
            let half = self == .left || self == .right
            let left = self == .left || self == .topLeft || self == .bottomLeft
            let top = self == .topLeft || self == .topRight
            // Adjacent tiles share exactly one boundary even with odd display sizes.
            let splitX = area.midX.rounded()
            let splitY = area.midY.rounded()
            let x = left ? area.minX : splitX
            let y = half || top ? area.minY : splitY
            return CGRect(
                x: x, y: y, width: (left ? splitX : area.maxX) - x,
                height: (!half && top ? splitY : area.maxY) - y)
        }
    }
}
