//
//  RulingView.swift
//  NISDK3_Example
//

import UIKit

/// Draws a calibrated notebook's printed lines, grid or dots behind the ink.
class RulingView: UIView {
    
    override class var layerClass: AnyClass { CAShapeLayer.self }
    
    func show(_ layout: NotebookLayout?) {
        guard let shape = layer as? CAShapeLayer else { return }
        guard let layout else {
            shape.path = nil
            return
        }
        shape.path = layout.rulingPath(scale: bounds.width / layout.page.width)
        shape.lineWidth = 0.5
        shape.strokeColor = layout.ruling == .dotted ? nil : UIColor.systemGray3.cgColor
        shape.fillColor = layout.ruling == .dotted ? UIColor.systemGray2.cgColor : nil
    }
}
