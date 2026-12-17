//
//  ScaleHelper.swift
//  NISDK3
//
//  Created by KIM SONGBONG on 2020/02/25.
//  Copyright © 2020 KIM SONGBONG. All rights reserved.
//

import Foundation
import UIKit
import NISDK3

/// Maps pen coordinates (ncode units) to view points. Use on the main thread only.
class ScaleHelper {
    static let shared = ScaleHelper()
    private init() { }
    
    /// Called when a notebook without a known layout turns out to be larger than assumed.
    var onPageResize: (() -> Void)?
    
    /// 1 ncode unit = 56 dots at 600 dpi = 6.72 pt = about 2.37 mm
    private let pointsPerUnit: CGFloat = 6.72
    /// Starting size for notebooks without a layout: 130 x 210 mm, with the usual 13 mm code margin.
    private let defaultPage = CGRect(x: 5.48, y: 5.48, width: 54.8, height: 88.6)
    /// Ignore misread dots outside this area (a little over A4) when growing a page.
    private let growthLimit = CGRect(x: 0, y: 0, width: 110, height: 140)
    
    /// Page area in ncode units, per notebook
    private var pages: [String: CGRect] = [:]
    
    /// The bundled layout for this notebook, if there is one.
    func sampleNote(for info: PageInfo) -> SampleSupportNote? {
        guard info.section == 3, info.owner == 27 else { return nil }
        return SampleSupportNote(rawValue: "note_\(info.note)")
    }
    
    /// The layout the user calibrated for this notebook, if there is one.
    func calibratedLayout(for info: PageInfo) -> NotebookLayout? {
        return LayoutStore.shared.layout(for: key(info))
    }
    
    func hasLayout(for info: PageInfo) -> Bool {
        return calibratedLayout(for: info) != nil || sampleNote(for: info) != nil
    }
    
    /// Forget the cached page so a newly calibrated layout is picked up.
    func reloadLayout(for info: PageInfo) {
        pages[key(info)] = nil
    }
    
    /// Notebook ID: section, owner and note
    func key(_ info: PageInfo) -> String {
        return "\(info.section)_\(info.owner)_\(info.note)"
    }
    
    private func page(for info: PageInfo) -> CGRect {
        if let page = pages[key(info)] { return page }
        var page = defaultPage
        // Every page in the bundled notebooks has the same size, so one lookup per notebook is enough.
        if let layout = calibratedLayout(for: info) {
            let unit = NotebookLayout.mmPerUnit
            page = CGRect(x: layout.page.minX / unit, y: layout.page.minY / unit,
                          width: layout.page.width / unit, height: layout.page.height / unit)
        } else if let note = sampleNote(for: info),
           let data = NProjParser.shared.getNoteData(note: note)?.pageData(forPage: info.page) {
            page = CGRect(x: CGFloat(data.x1 + data.crop_margin_left) / pointsPerUnit,
                          y: CGFloat(data.y1 + data.crop_margin_top) / pointsPerUnit,
                          width: CGFloat(data.x2 - data.x1 - data.crop_margin_left - data.crop_margin_right) / pointsPerUnit,
                          height: CGFloat(data.y2 - data.y1 - data.crop_margin_top - data.crop_margin_bottom) / pointsPerUnit)
        }
        pages[key(info)] = page
        return page
    }
    
    /// Where the page sits in a view of this size: centered, at its true proportions.
    func pageRect(for info: PageInfo, in size: CGSize) -> CGRect {
        let page = self.page(for: info)
        let scale = min(size.width / page.width, size.height / page.height)
        let fitted = CGSize(width: page.width * scale, height: page.height * scale)
        return CGRect(x: (size.width - fitted.width) / 2, y: (size.height - fitted.height) / 2,
                      width: fitted.width, height: fitted.height)
    }
    
    func getPoint(_ dot: Dot, _ size: CGSize) -> CGPoint {
        let page = self.page(for: dot.pageInfo)
        let rect = pageRect(for: dot.pageInfo, in: size)
        let scale = rect.width / page.width
        return CGPoint(x: rect.minX + (CGFloat(dot.x) - page.minX) * scale,
                       y: rect.minY + (CGFloat(dot.y) - page.minY) * scale)
    }
    
    /// Enlarges the page of a notebook without a known layout so these dots fit on it.
    func growPage(toFit dots: [Dot]) {
        var resized = false
        for dot in dots where !hasLayout(for: dot.pageInfo) {
            let point = CGPoint(x: CGFloat(dot.x), y: CGFloat(dot.y))
            let page = self.page(for: dot.pageInfo)
            guard growthLimit.contains(point), !page.contains(point) else { continue }
            // Leave some room so the page doesn't resize on every dot.
            let room = CGRect(origin: point, size: .zero).insetBy(dx: -2, dy: -2).intersection(growthLimit)
            pages[key(dot.pageInfo)] = page.union(room)
            resized = true
        }
        if resized { onPageResize?() }
    }
}
