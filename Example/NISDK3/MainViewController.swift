//
//  MainViewController.swift
//  NISDK3_Example
//
//  Created by NeoLAB on 2020/04/06.
//  Copyright © 2020 CocoaPods. All rights reserved.
//

import UIKit
import CoreBluetooth
import NISDK3

class MainViewController: UIViewController {
    
    static func instance() -> MainViewController {
        let vc = UIStoryboard.init(name: "Main", bundle: nil).instantiateViewController(withIdentifier: "MainViewController") as! MainViewController
        return vc
    }

    @IBOutlet weak var pencilConBtn: UIBarButtonItem!
    @IBOutlet weak var pencilSetBtn: UIBarButtonItem!
    @IBOutlet weak var scrollView: UIScrollView!
    @IBOutlet weak var noteCover: UIImageView!
    
    var centralManager: CBCentralManager!
    var drawingView : UIView!
    var pageStrokeView : PageStrokeView!
    var renderStrokeView : RenderStrokeView!
    var pageSymbolView : PageSymbolView!
    
    var backImageView : UIImageView!
    
    var pageInfo = PageInfo()
    var stroke: [Dot] = []
    var strokeRefresh: [Dot] = []
    var strokeRefreshArr: [[Dot]] = []
    var penConnectBool:Bool = false
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        // for testing backward compatibility quick
//        backwardCompatibilityTestAfterVer112()
        
        let frame = CGRect(origin: CGPoint.zero, size: scrollView.frame.size)
        drawingView = UIView(frame: frame)
        pageStrokeView = PageStrokeView(frame: frame)
        renderStrokeView = RenderStrokeView(frame: frame)
        backImageView = UIImageView(frame: frame)
        backImageView.backgroundColor = .white
        backImageView.layer.borderColor = UIColor.lightGray.cgColor
        backImageView.layer.borderWidth = 0.5
        backImageView.isHidden = true
        ScaleHelper.shared.onPageResize = { [weak self] in self?.layoutPage() }
        drawingView.addSubview(backImageView)
        drawingView.addSubview(renderStrokeView)
        drawingView.addSubview(pageStrokeView)
        pageSymbolView = PageSymbolView(frame: frame)
        scrollView.addSubview(pageSymbolView!)
        scrollView.addSubview(drawingView)
        
        scrollView.delegate = self
        ActionHelper.shared.delegate = self
        
        centralManager = CBCentralManager(delegate: self, queue: nil)
        
        pencilSetBtn.isEnabled = false
        pencilSetBtn.tintColor = UIColor.clear
        
//        noteUpdate(supportNote: .note261)
        symbolViewSet(supportNote: .note261)
        
        PenHelper.shared.connectDelegate = { [weak self] (success) -> () in
            if (success) {
                self?.penConnectBool = true
                self?.pencilSetBtn.isEnabled = true
                self?.pencilSetBtn.tintColor = UIColor.black
                if #available(iOS 13.0, *) {
                    self?.pencilConBtn.image = UIImage(systemName: "pencil")
                } else {
                    self?.pencilConBtn.image = UIImage(named: "")
                    self?.pencilConBtn.title = String(localized: "Connected")
                }
            }else{
                self?.penConnectBool = false
                self?.pencilSetBtn.isEnabled = false
                self?.pencilSetBtn.tintColor = UIColor.clear
                if #available(iOS 13.0, *) {
                    self?.pencilConBtn.image = UIImage(systemName: "pencil.slash")
                } else {
                    self?.pencilConBtn.image = UIImage(named: "")
                    self?.pencilConBtn.title = String(localized: "Disconnected")
                }
                
                if PenHelper.shared.connectingArr.count > 0{
                    PenFinder.shared.disConnect(PenHelper.shared.connectingArr[0].pen)
                }
            }
    
        }
        
        PenHelper.shared.dotDelegate = { [weak self] (dot)-> () in
            self?.stroke.append(dot)
            self?.strokeRefresh.append(dot)
            if dot.dotType == .Down{
                
                if !dot.pageInfo.isEqual(self!.pageInfo){
                    let noteChanged = self?.pageInfo.note != dot.pageInfo.note
                    // Set first: the updates below read it from the main queue
                    self?.pageInfo = dot.pageInfo
                    if noteChanged{
                        self?.strokeRefresh.removeAll()
                        switch dot.pageInfo.note {
                        case 234:
                            self!.noteUpdate(supportNote: .note234)
                            self!.symbolViewSet(supportNote: .note234)
                        case 261:
                            self!.noteUpdate(supportNote: .note261)
                            self!.symbolViewSet(supportNote: .note261)
                        default:
                            self!.noteUpdate(supportNote: .note261)
                            self!.symbolViewSet(supportNote: .note261)
                        }
                    }
                    DispatchQueue.main.async {
                        self?.navigationItem.title = String(localized: "Page \(String(self?.pageInfo.page ?? 0)) Note \(String(self?.pageInfo.note ?? 0))")
                        self?.renderStrokeView.clear()
                    }
                }
                
            }else if dot.dotType == .Up{
                ActionHelper.shared.symbolCheck(self!.stroke)
                self?.renderStrokeView.setStroke(self!.stroke)
                self?.strokeRefreshArr.append(self?.strokeRefresh ?? [])
                self?.strokeRefresh.removeAll()
                self?.stroke.removeAll()
            }else if dot.dotType == .Move{

            }else{

            }
            
            self?.pageStrokeView.addDot(dot)
        }
        
        PenHelper.shared.dotsDataDelegate = { [weak self] (linedata)-> () in
            for strokeArr in linedata.strokeArray{
                for dotArr in strokeArr.dotArray{
                    self?.strokeRefresh.append(contentsOf: [dotArr])
                }
                self?.renderStrokeView.clear()
                self?.renderStrokeView.setStroke(self!.strokeRefresh)
                self?.strokeRefresh.removeAll()
            }
        }
        
        //HoverMode
        PenHelper.shared.hoverDelegate = { (dot) -> () in
            self.pageStrokeView.addHoverLayout(dot)
        }
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        swipeToPop()
        
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        self.navigationController?.interactivePopGestureRecognizer?.isEnabled = true
        self.navigationController?.interactivePopGestureRecognizer?.delegate = nil
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        DispatchQueue.main.async {
            let frame = CGRect(origin: CGPoint.zero, size: self.scrollView.frame.size)
            self.drawingView.frame.size = frame.size
            self.pageStrokeView.frame.size  = frame.size
            self.renderStrokeView.frame.size  = frame.size
            self.pageSymbolView.frame.size = frame.size
            self.layoutPage()
        }
    }
    
    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
    }
    
    deinit {
        if penConnectBool {
            if PenHelper.shared.connectingArr.count > 0{
                PenFinder.shared.disConnect(PenHelper.shared.connectingArr[0].pen)
            }
        }
        print("deinit : MainViewController")
    }
    
    @IBAction func pencilConBtnClicked(_ sender: UIBarButtonItem) {
        if #available(iOS 13.0, *) {
            if centralManager.state == .poweredOff {
                centralManager = CBCentralManager(delegate: self, queue: (DispatchQueue(label: "nestudio.navicontroller")), options: [CBCentralManagerOptionShowPowerAlertKey: true])
            } else if (centralManager.authorization == .allowedAlways) {
                if penConnectBool {
                    penConnectBool = false
                    if PenHelper.shared.connectingArr.count > 0{
                        PenFinder.shared.disConnect(PenHelper.shared.connectingArr[0].pen)
                    }
                    PenHelper.shared.connectDelegate?(false)
                }else{
                    let vc = PenSearchViewController.instance()
                    present(vc, animated: true, completion: nil)
                }
            } else {
                
            }
        } else {
            // Fallback on earlier versions
        }
    }
    
    @IBAction func pencilSetBtnClicked(_ sender: UIBarButtonItem) {
        let vc = PenSettingViewController.instance()
        self.navigationController?.pushViewController(vc, animated: true)
    }
    
    private func backwardCompatibilityTestAfterVer112() {
        
        // Dot type conversion simulation
        let packet16Twist1Byte: [UInt8] = [
            5,          // d[0]  nTimeDelta
            0x00, 0x02, // d[1..2]  force (LE)
            0xD2, 0x04, // d[3..4]  x (LE)
            0x2E, 0x16, // d[5..6]  y (LE)
            37,         // d[7]     x fractional * 0.01
            99,         // d[8]     y fractional * 0.01
            100,        // d[9]     xtilt
            80,         // d[10]    ytilt
            0x2C, 0x00, // d[11..12] twist (LE)
            0x00, 0x00, // d[13..14] reserved
            0x00        // d[15] nCheckSum
        ]
        
        let packet16Twist2Byte: [UInt8] = [
            5,          // d[0]  nTimeDelta
            0x00, 0x02, // d[1..2]  force (LE)
            0xD2, 0x04, // d[3..4]  x (LE)
            0x2E, 0x16, // d[5..6]  y (LE)
            37,         // d[7]     x fractional * 0.01
            99,         // d[8]     y fractional * 0.01
            100,        // d[9]     xtilt
            80,         // d[10]    ytilt
            0x2C, 0x01, // d[11..12] twist (LE)
            0x00, 0x00, // d[13..14] reserved
            0x00        // d[15] nCheckSum
        ]

        let maxForce: Float = 1024 // your device max pressure
        
        let dot1Byte = Dot(packet16Twist1Byte, maxForce)
        let dot2Byte = Dot(packet16Twist2Byte, maxForce)
        
        // test
        // Encoded before Ver112 as 1Byte value to be decoded
        let dotA = Dot.init(dot1Byte.toUInt8Array(isForTestingBackwardCompatibility: true))
        let testResult1 = dot1Byte.twist == dotA.twist
        
        // for sanity check
        let isOtherPropertiesPreseved = dotA.x == dot1Byte.x &&
        dotA.y == dot1Byte.y &&
        dotA.nTimeDelta == dot1Byte.nTimeDelta &&
        dotA.force == dot1Byte.force &&
        dotA.xtilt == dot1Byte.xtilt &&
        dotA.ytilt == dot1Byte.ytilt
        
        // Encoded before Ver112 as 2Byte value to be decoded
        // app crashes. Encoding itself cannot happen
//        let dotB = Dot.init(dot2Byte.toUInt8Array(isForTestingBackwardCompatibility: true))
//        let testResult2 = dot2Byte.twist == dotB.twist
        
        // Encoded after Ver112 as 1Byte value to be decoded
        let dotC = Dot.init(dot1Byte.toUInt8Array())
        let testResult3 = dot1Byte.twist == dotC.twist
        
        // Encoded after Ver112 as 2Byte value to be decoded
        let dotD = Dot.init(dot2Byte.toUInt8Array())
        let testResult4 = dot2Byte.twist == dotD.twist
        
        let isTwistSuccessful = testResult1 && testResult3 && testResult4
        print(isTwistSuccessful)
        
        
        
    }
}

extension MainViewController: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch(central.state) {
        case .poweredOff:
            print("setting form")
        default:
            print("central.state", central.state.rawValue)
        }
    }
}

extension MainViewController {
    /// Places the page at its true proportions and redraws the ink to match.
    func layoutPage() {
        backImageView.isHidden = pageInfo.note == 0
        backImageView.frame = ScaleHelper.shared.pageRect(for: pageInfo, in: pageStrokeView.bounds.size)
        renderStrokeView.redraw()
        pageStrokeView.redraw()
    }
    
    func symbolViewSet(supportNote: SampleSupportNote) {
        DispatchQueue.main.async {
            self.pageSymbolView.clearSymbols()
            self.renderStrokeView.clear()
            
            var rect = CGRect.zero
            var symbollist:[SymbolData]?
            switch supportNote {
            case .note234:
                guard let note234Data = NProjParser.shared.getNoteData(note: .note234),
                  let page = note234Data.pageData(forPage: self.pageInfo.page) else {
                    print("note 234 data is nil")
                    return
                }
                symbollist = note234Data.symbolList
                rect = CGRect(x: CGFloat(page.x1 + page.crop_margin_left),
                              y: CGFloat(page.y1 + page.crop_margin_top),
                              width: CGFloat(page.x2 - (page.crop_margin_left + page.crop_margin_right)),
                              height: CGFloat(page.y2 - (page.crop_margin_top + page.crop_margin_bottom)))
            case .note261:
                guard let note261Data = NProjParser.shared.getNoteData(note: .note261),
                  let page = note261Data.pageData(forPage: self.pageInfo.page) else {
                    print("note 261 data is nil")
                    return
                }
                
                symbollist = note261Data.symbolList
                rect = CGRect(x: CGFloat(page.x1 + page.crop_margin_left),
                              y: CGFloat(page.y1 + page.crop_margin_top),
                              width: CGFloat(page.x2 - (page.crop_margin_left + page.crop_margin_right)),
                              height: CGFloat(page.y2 - (page.crop_margin_top + page.crop_margin_bottom)))
            }
            
            
            var imageName = "\(self.pageInfo.section)_\(self.pageInfo.owner)_\(self.pageInfo.note)_\(self.pageInfo.page)"
            var image = UIImage(named: imageName)
            if image == nil {
                print("image is nil")
                imageName = "\(self.pageInfo.section)_\(self.pageInfo.owner)_\(self.pageInfo.note)_\(self.pageInfo.page % 2)"
                image = UIImage(named: imageName)
            }
            self.backImageView.image = image
            self.layoutPage()
            
            self.pageSymbolView?.setSymbol(rect, symbollist!)
            ActivityIndicator.hideActivityIndicator(uiView: self.view)
        }
    }
    
    func noteUpdate(supportNote: SampleSupportNote){
        DispatchQueue.main.async {
            ActivityIndicator.showActivityIndicator(uiView: self.view)
        }
        
//        let image = UIImage(named: "note_\(pageInfo.note)")
        let image = UIImage(named: supportNote.rawValue)
        DispatchQueue.main.async {
            // Don't show another notebook's cover when this one has no layout
            self.noteCover.image = ScaleHelper.shared.sampleNote(for: self.pageInfo) == nil ? nil : image
        }
        
        pageUpdate(supportNote: supportNote)
    }
    
    func pageUpdate(supportNote: SampleSupportNote){
        switch supportNote {
        case .note234:            guard let note234Data = NProjParser.shared.getNoteData(note: .note234),
                  let page = note234Data.pageData(forPage: self.pageInfo.page) else {
                print("note 234 is nil")
                return
            }
            
            self.renderStrokeView.x = Double(page.x1)
            self.renderStrokeView.y = Double(page.y1)
            self.renderStrokeView.width = Double(page.x2)
            self.renderStrokeView.height = Double(page.y2)
            
            self.pageStrokeView.x = Double(page.x1)
            self.pageStrokeView.y = Double(page.y1)
            self.pageStrokeView.width = Double(page.x2)
            self.pageStrokeView.height = Double(page.y2)
        case .note261:
            guard let note261Data = NProjParser.shared.getNoteData(note: .note261),
                  let page = note261Data.pageData(forPage: self.pageInfo.page) else {
                print("note 261 is nil")
                return
            }
            
            self.renderStrokeView.x = Double(page.x1)
            self.renderStrokeView.y = Double(page.y1)
            self.renderStrokeView.width = Double(page.x2)
            self.renderStrokeView.height = Double(page.y2)
            
            self.pageStrokeView.x = Double(page.x1)
            self.pageStrokeView.y = Double(page.y1)
            self.pageStrokeView.width = Double(page.x2)
            self.pageStrokeView.height = Double(page.y2)
        }
        
        
        DispatchQueue.main.async {
//            self.renderStrokeView.refreshView(dot: self.strokeRefreshArr)
            self.renderStrokeView.clear()
            self.strokeRefresh.removeAll()
            
        }
        symbolViewSet(supportNote: supportNote)
    }
}

extension MainViewController : UIGestureRecognizerDelegate{
    
    func swipeToPop() {

        self.navigationController?.interactivePopGestureRecognizer?.isEnabled = true;
        self.navigationController?.interactivePopGestureRecognizer?.delegate = self
    }

    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {

        if gestureRecognizer == self.navigationController?.interactivePopGestureRecognizer {
            return false
        }
        return true
    }
    
}

extension MainViewController : UIScrollViewDelegate {
    func viewForZooming(in scrollView: UIScrollView) -> UIView? {
        return self.drawingView
    }
}

extension MainViewController : SymbolActionProtocol{
    func Event(symbol: SymbolData) {
        DispatchQueue.main.async {
            let title = String(localized: "Symbol Event")
            let ac = UIAlertController(title: title, message: String(localized: "make event what you want."), preferredStyle: .alert)
            let defaultAction = UIAlertAction(title: String(localized: "OK"), style: .default, handler: nil)
            ac.addAction(defaultAction)
            self.present(ac, animated: true, completion: nil)
        }
    }
}
