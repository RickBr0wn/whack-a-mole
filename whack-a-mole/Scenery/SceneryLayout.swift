import CoreGraphics
import Foundation

/// Bunting hangs from both edges and sags in a parabola; flags hang from
/// evenly spaced points along it.
nonisolated enum BuntingLayout {
    struct Flag: Equatable {
        let x: CGFloat
        let y: CGFloat
        /// Slope of the string at this flag, in radians, so flags tilt with it.
        let angle: Double
    }

    static func sagY(atX x: CGFloat, width: CGFloat, sag: CGFloat) -> CGFloat {
        guard width > 0 else { return 0 }
        let t = x / width
        return 4 * sag * t * (1 - t)
    }

    static func flags(width: CGFloat, sag: CGFloat, count: Int) -> [Flag] {
        guard count > 0, width > 0 else { return [] }
        let spacing = width / CGFloat(count + 1)
        return (1...count).map { index in
            let x = spacing * CGFloat(index)
            let slope = 4 * sag * (1 - 2 * x / width) / width
            return Flag(x: x, y: sagY(atX: x, width: width, sag: sag), angle: atan(Double(slope)))
        }
    }
}

/// Clouds drift right at a steady speed and wrap around once fully off-screen.
nonisolated enum CloudDrift {
    static func x(at elapsed: TimeInterval, startX: CGFloat, speed: CGFloat, sceneWidth: CGFloat, cloudWidth: CGFloat) -> CGFloat {
        let track = sceneWidth + cloudWidth * 2
        guard track > 0 else { return startX }
        let travelled = (startX + cloudWidth + speed * CGFloat(elapsed)).truncatingRemainder(dividingBy: track)
        let wrapped = travelled < 0 ? travelled + track : travelled
        return wrapped - cloudWidth
    }
}
