//
//  NotebookLayout.swift
//  NISDK3_Example
//

import Foundation
import CoreGraphics

/// The printed layout of one kind of notebook, in millimeters from the pen's origin.
struct NotebookLayout: Codable, Equatable {
    
    enum Ruling: String, Codable, CaseIterable {
        case plain, lined, grid, dotted
        
        var title: String {
            switch self {
            case .plain: return String(localized: "Plain")
            case .lined: return String(localized: "Lined")
            case .grid: return String(localized: "Grid")
            case .dotted: return String(localized: "Dotted")
            }
        }
    }
    
    /// 1 ncode unit = 56 dots at 600 dpi
    static let mmPerUnit: CGFloat = 56.0 / 600.0 * 25.4
    
    var page: CGRect
    var ruling: Ruling = .plain
    /// Distance between lines, or between dots
    var spacing: CGFloat = 0
    var firstRow: CGFloat = 0
    var rowCount = 0
    var firstColumn: CGFloat = 0
    var columnCount = 0
    
    /// How far a height on the page is from the closest printed row.
    func distanceToNearestRow(_ y: CGFloat) -> CGFloat {
        guard spacing > 0, rowCount > 0 else { return .infinity }
        let row = min(max(((y - firstRow) / spacing).rounded(), 0), CGFloat(rowCount - 1))
        return abs(y - (firstRow + row * spacing))
    }
    
    /// The ruling, drawn for a page whose top-left corner is at zero. Dots are meant to be filled, lines stroked.
    func rulingPath(scale: CGFloat) -> CGPath {
        let path = CGMutablePath()
        guard ruling != .plain, spacing > 0 else { return path }
        let rows = (0..<rowCount).map { (firstRow + CGFloat($0) * spacing - page.minY) * scale }
        let columns = (0..<columnCount).map { (firstColumn + CGFloat($0) * spacing - page.minX) * scale }
        
        switch ruling {
        case .plain:
            break
        case .lined:
            for y in rows {
                path.move(to: CGPoint(x: 0, y: y))
                path.addLine(to: CGPoint(x: page.width * scale, y: y))
            }
        case .grid:
            guard let left = columns.first, let right = columns.last, let top = rows.first, let bottom = rows.last else { break }
            for y in rows {
                path.move(to: CGPoint(x: left, y: y))
                path.addLine(to: CGPoint(x: right, y: y))
            }
            for x in columns {
                path.move(to: CGPoint(x: x, y: top))
                path.addLine(to: CGPoint(x: x, y: bottom))
            }
        case .dotted:
            let radius = max(0.25 * scale, 0.5)
            for y in rows {
                for x in columns {
                    path.addEllipse(in: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
                }
            }
        }
        return path
    }
}

/// Saves calibrated layouts on this device, by notebook ID. Safe to use from any thread.
final class LayoutStore {
    static let shared = LayoutStore()
    
    private let lock = NSLock()
    private var layouts: [String: NotebookLayout] = [:]
    private var skipped: Set<String> = []
    private let file = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("NotebookLayouts.json")
    
    private init() {
        if let data = try? Data(contentsOf: file),
           let saved = try? JSONDecoder().decode([String: NotebookLayout].self, from: data) {
            layouts = saved
        }
    }
    
    func layout(for key: String) -> NotebookLayout? {
        lock.lock(); defer { lock.unlock() }
        return layouts[key]
    }
    
    /// Returns false if the layout could not be written to disk. It still applies until the app quits.
    func save(_ layout: NotebookLayout, for key: String) -> Bool {
        lock.lock(); defer { lock.unlock() }
        layouts[key] = layout
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(layouts).write(to: file, options: .atomic)
            return true
        } catch {
            print("Could not save notebook layout: \(error)")
            return false
        }
    }
    
    /// Don't offer setup for this notebook again until the app restarts.
    func skip(_ key: String) {
        lock.lock(); defer { lock.unlock() }
        skipped.insert(key)
    }
    
    func isSkipped(_ key: String) -> Bool {
        lock.lock(); defer { lock.unlock() }
        return skipped.contains(key)
    }
}
