//
//  CalibrationSession.swift
//  NISDK3_Example
//

import Foundation
import CoreGraphics
import Combine

/// Works out a notebook's layout from pen strokes, one step at a time.
/// Every step is answered with the pen, so the phone never has to be touched. Points are in millimeters.
final class CalibrationSession: ObservableObject {
    
    enum Step: Equatable {
        /// Top left, top right, bottom right, bottom left
        case corner(Int)
        case ruling
        /// The top row, the next one, a few down, the middle and the bottom, then extra rows if still unsure
        case row(Int)
        case lastColumn
        case check
        case done
    }
    
    @Published private(set) var step = Step.corner(0)
    @Published private(set) var problem: String? {
        didSet { if problem != nil { problemCount += 1 } }
    }
    /// Goes up with every problem, so the same one can be announced twice
    @Published private(set) var problemCount = 0
    @Published private(set) var layout: NotebookLayout?
    @Published private(set) var sizeName: String?
    /// Accepted taps in the current phase, and the stroke being drawn now
    @Published private(set) var taps: [CGPoint] = []
    @Published private(set) var stroke: [CGPoint] = []
    @Published private(set) var isSaved = true
    
    /// Stores the finished layout and returns whether it was written to disk.
    var onFinish: ((NotebookLayout) -> Bool)?
    
    static let rowTapCount = 5
    private static let maxRowTapCount = 9
    
    private var firstCorner: CGPoint?
    private var pageNumber: Int?
    private var failures = 0
    private var lastTap: (point: CGPoint, time: Date)?
    
    // MARK: Pen input
    
    func addPoint(_ point: CGPoint) {
        stroke.append(point)
    }
    
    func endStroke(page: Int, at time: Date = Date()) {
        let points = stroke
        stroke = []
        guard !points.isEmpty, step != .done else { return }
        
        if step == .corner(0) {
            pageNumber = page
        } else if let pageNumber, page != pageNumber {
            problem = String(localized: "Please stay on page \(String(pageNumber)).")
            return
        }
        
        if step == .check, layout?.ruling != .plain {
            checkTrace(points)
            return
        }
        
        let tap = CGPoint(x: median(points.map(\.x)), y: median(points.map(\.y)))
        // A pen can bounce and report one tap twice
        if let last = lastTap, time.timeIntervalSince(last.time) < 0.6, distance(tap, last.point) < 4 { return }
        lastTap = (tap, time)
        
        guard spread(points.map(\.x)) < 6, spread(points.map(\.y)) < 6 else {
            fail(String(localized: "That was a line. Just tap once."))
            return
        }
        
        switch step {
        case .corner(let index): addCorner(tap, index)
        case .ruling: pickRuling(at: tap)
        case .row(let index): addRow(tap, index)
        case .lastColumn: addLastColumn(tap)
        case .check: checkCorner(tap)
        case .done: break
        }
    }
    
    func wrongNotebook() {
        stroke = []
        problem = String(localized: "That's a different notebook.")
    }
    
    // MARK: Phone input (optional)
    
    func choose(_ ruling: NotebookLayout.Ruling) {
        guard step == .ruling else { return }
        layout?.ruling = ruling
        taps = []
        advance(to: ruling == .plain ? .check : .row(0))
    }
    
    func setSize(width: CGFloat, height: CGFloat) {
        guard var page = layout?.page else { return }
        page = page.insetBy(dx: (page.width - width) / 2, dy: (page.height - height) / 2)
        layout?.page = page
        sizeName = nil
    }
    
    func restart(because problem: String? = nil) {
        layout = nil
        sizeName = nil
        taps = []
        pageNumber = nil
        advance(to: .corner(0))
        self.problem = problem
    }
    
    // MARK: Steps
    
    private func advance(to next: Step) {
        failures = 0
        problem = nil
        step = next
    }
    
    /// Asks again, and after three misses in a row goes back to redo the taps this step depends on.
    private func fail(_ message: String) {
        failures += 1
        guard failures >= 3 else {
            problem = message
            return
        }
        switch step {
        case .corner:
            restart(because: String(localized: "Let's start the corners again."))
        case .check where layout?.ruling == .plain:
            restart(because: String(localized: "Let's start the corners again."))
        case .row, .lastColumn, .check:
            taps = []
            advance(to: .row(0))
            problem = String(localized: "Let's do the spacing again.")
        case .ruling, .done:
            problem = message
        }
    }
    
    private func addCorner(_ tap: CGPoint, _ index: Int) {
        let fits: Bool
        switch index {
        case 0: fits = true
        case 1: fits = tap.x - taps[0].x > 40 && abs(tap.y - taps[0].y) < 10
        case 2: fits = tap.y - taps[1].y > 40 && abs(tap.x - taps[1].x) < 10
        default: fits = abs(tap.x - taps[0].x) < 10 && abs(tap.y - taps[2].y) < 10
        }
        guard fits else {
            fail(String(localized: "That doesn't line up with the other corners."))
            return
        }
        taps.append(tap)
        guard index == 3 else {
            advance(to: .corner(index + 1))
            return
        }
        
        let left = (taps[0].x + taps[3].x) / 2, right = (taps[1].x + taps[2].x) / 2
        let top = (taps[0].y + taps[1].y) / 2, bottom = (taps[2].y + taps[3].y) / 2
        firstCorner = taps[0]
        layout = NotebookLayout(page: CGRect(x: left, y: top, width: right - left, height: bottom - top))
        matchCommonSize()
        advance(to: .ruling)
    }
    
    /// The pen can't read at the very edge of the paper, so taps land slightly inside it.
    /// If that fits a common paper size, use the real size.
    private func matchCommonSize() {
        guard let page = layout?.page else { return }
        let sizes: [(String, CGFloat, CGFloat)] = [
            ("A4", 210, 297), ("A5", 148, 210), ("A6", 105, 148), ("B5", 176, 250), ("B5 (JIS)", 182, 257),
            ("Letter", 216, 279), ("Half Letter", 140, 216),
            ("Pocket", 90, 140), ("Medium", 115, 180), ("Large", 130, 210), ("Extra Large", 190, 250)
        ]
        let range: ClosedRange<CGFloat> = -2...7
        let match = sizes
            .filter { range.contains($0.1 - page.width) && range.contains($0.2 - page.height) }
            .min { abs($0.1 - page.width) + abs($0.2 - page.height) < abs($1.1 - page.width) + abs($1.2 - page.height) }
        if let match {
            setSize(width: match.1, height: match.2)
            sizeName = match.0
        }
    }
    
    /// The page itself is the menu: its four quarters, top to bottom, are the four choices.
    private func pickRuling(at tap: CGPoint) {
        guard let page = layout?.page else { return }
        let position = (tap.y - page.minY) / page.height * 4
        guard position > -0.2, position < 4.2, abs(position - position.rounded()) > 0.1 || position < 0.5 || position > 3.5 else {
            fail(String(localized: "Tap closer to the middle of a section."))
            return
        }
        choose(NotebookLayout.Ruling.allCases[min(max(Int(position), 0), 3)])
    }
    
    private func addRow(_ tap: CGPoint, _ index: Int) {
        switch index {
        case 0:
            taps = [tap]
            advance(to: .row(1))
            return
        case 1:
            guard (3...16).contains(tap.y - taps[0].y) else {
                fail(String(localized: "That isn't the next one down."))
                return
            }
        case 2..<Self.rowTapCount:
            guard tap.y - taps[index - 1].y > 3 else {
                fail(String(localized: "Tap further down the page."))
                return
            }
        default:
            guard tap.y > taps[0].y, taps.allSatisfy({ abs($0.y - tap.y) > 2 }) else {
                fail(String(localized: "Tap one you haven't tapped yet."))
                return
            }
        }
        taps.append(tap)
        
        guard taps.count >= Self.rowTapCount else {
            advance(to: .row(index + 1))
            return
        }
        if let fit = fitRows() {
            layout?.spacing = fit.spacing
            layout?.firstRow = fit.first
            layout?.rowCount = fit.count
            advance(to: layout?.ruling == .lined ? .check : .lastColumn)
        } else if taps.count < Self.maxRowTapCount {
            advance(to: .row(index + 1))
        } else {
            taps = []
            advance(to: .row(0))
            problem = String(localized: "Let's do the spacing again.")
        }
    }
    
    /// Finds the even spacing that explains all the taps, without knowing which rows were tapped.
    /// Returns nil if no spacing fits well, or if another one fits almost as well.
    private func fitRows() -> (first: CGFloat, spacing: CGFloat, count: Int)? {
        let ys = taps.map(\.y)
        let n = CGFloat(ys.count), meanY = ys.reduce(0, +) / n
        let guess = ys[1] - ys[0]
        var fits: [[CGFloat]: (first: CGFloat, spacing: CGFloat, error: CGFloat)] = [:]
        
        for step in stride(from: max(guess - 1.2, 2.5), through: guess + 1.2, by: 0.005) {
            let rows = ys.map { (($0 - ys[0]) / step).rounded() }
            guard rows[1] == 1, fits[rows] == nil else { continue }
            let meanRow = rows.reduce(0, +) / n
            let spacing = zip(rows, ys).reduce(0) { $0 + ($1.0 - meanRow) * ($1.1 - meanY) }
                / rows.reduce(0) { $0 + ($1 - meanRow) * ($1 - meanRow) }
            let first = meanY - spacing * meanRow
            let squares = zip(rows, ys).reduce(0) { $0 + pow($1.1 - first - $1.0 * spacing, 2) }
            fits[rows] = (first, spacing, (squares / (n - 2)).squareRoot())
        }
        
        let ranked = fits.sorted { $0.value.error < $1.value.error }
        guard let best = ranked.first, best.value.error < best.value.spacing * 0.2 else { return nil }
        // Even careful taps are off by about 0.25 mm
        if ranked.count > 1, ranked[1].value.error < max(best.value.error, 0.25) * 1.8 { return nil }
        return (best.value.first, best.value.spacing, Int(best.key.max() ?? 0) + 1)
    }
    
    private func addLastColumn(_ tap: CGPoint) {
        guard let spacing = layout?.spacing else { return }
        let columns = (tap.x - taps[0].x) / spacing
        guard columns > 2, abs(columns - columns.rounded()) < 0.35, abs(tap.y - taps[0].y) < spacing / 2 else {
            fail(String(localized: "Tap the last one in the top row."))
            return
        }
        // Split the leftover between both ends
        layout?.firstColumn = (taps[0].x + tap.x - columns.rounded() * spacing) / 2
        layout?.columnCount = Int(columns.rounded()) + 1
        advance(to: .check)
    }
    
    private func checkTrace(_ points: [CGPoint]) {
        guard let layout else { return }
        guard spread(points.map(\.x)) > 15 else {
            fail(String(localized: "Draw a longer line, about the length of your thumb."))
            return
        }
        guard spread(points.map(\.y)) < 4 else {
            fail(String(localized: "Follow the printed row straight across."))
            return
        }
        let offset = layout.distanceToNearestRow(points.map(\.y).reduce(0, +) / CGFloat(points.count))
        guard offset < 1 else {
            fail(String(localized: "That's a little off. Try again, following the row closely."))
            return
        }
        finish()
    }
    
    private func checkCorner(_ tap: CGPoint) {
        guard let firstCorner, distance(tap, firstCorner) < 4 else {
            fail(String(localized: "That doesn't match the first corner. Try again."))
            return
        }
        finish()
    }
    
    private func finish() {
        guard let layout else { return }
        isSaved = onFinish?(layout) ?? false
        advance(to: .done)
    }
    
    // MARK: Helpers
    
    private func median(_ values: [CGFloat]) -> CGFloat { values.sorted()[values.count / 2] }
    private func spread(_ values: [CGFloat]) -> CGFloat { (values.max() ?? 0) - (values.min() ?? 0) }
    private func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat { hypot(a.x - b.x, a.y - b.y) }
}
