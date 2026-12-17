//
//  CalibrationView.swift
//  NISDK3_Example
//

import SwiftUI
import UIKit
import AVFoundation
import os

extension CalibrationSession {
    /// What to do now. Shown in large type and spoken.
    var instruction: String {
        switch step {
        case .corner(0): return String(localized: "Tap the top left corner")
        case .corner(1): return String(localized: "Tap the top right corner")
        case .corner(2): return String(localized: "Tap the bottom right corner")
        case .corner: return String(localized: "Tap the bottom left corner")
        case .ruling: return String(localized: "What kind of paper is it?")
        case .row(let index):
            switch (layout?.ruling ?? .lined, index) {
            case (.lined, 0): return String(localized: "Tap the top line")
            case (.lined, 1): return String(localized: "Tap the next line down")
            case (.lined, 2): return String(localized: "Skip a few, then tap a line")
            case (.lined, 3): return String(localized: "Tap a line near the middle")
            case (.lined, 4): return String(localized: "Tap the bottom line")
            case (.lined, _): return String(localized: "Tap any other line")
            case (.dotted, 0): return String(localized: "Tap the top left printed dot")
            case (.dotted, 1): return String(localized: "Tap the next dot down")
            case (.dotted, 2): return String(localized: "Skip a few, then tap a dot")
            case (.dotted, 3): return String(localized: "Tap a dot near the middle")
            case (.dotted, 4): return String(localized: "Tap a dot in the bottom row")
            case (.dotted, _): return String(localized: "Tap any other dot")
            case (_, 0): return String(localized: "Tap the top left line crossing")
            case (_, 1): return String(localized: "Tap the next crossing down")
            case (_, 2): return String(localized: "Skip a few, then tap a crossing")
            case (_, 3): return String(localized: "Tap a crossing near the middle")
            case (_, 4): return String(localized: "Tap a crossing on the bottom line")
            case (_, _): return String(localized: "Tap any other crossing")
            }
        case .lastColumn: return String(localized: "Tap the last one in the top row")
        case .check:
            return layout?.ruling == .plain
                ? String(localized: "Tap the top left corner again")
                : String(localized: "Last step. Trace along a printed row")
        case .done: return String(localized: "All set. Start writing.")
        }
    }
    
    var detail: String {
        switch step {
        case .corner(0): return String(localized: "Use your pen on the paper. One small dot, as close to the corner as you can.")
        case .ruling: return String(localized: "Tap that quarter of your page: plain at the top, then lined, grid and dotted.")
        case .row(let index) where index >= Self.rowTapCount: return String(localized: "One more to be sure of the spacing.")
        case .check where layout?.ruling != .plain: return String(localized: "Draw about the length of your thumb, somewhere you haven't tapped.")
        case .done where !isSaved: return String(localized: "The layout couldn't be saved, so it will be forgotten when you close the app.")
        default: return ""
        }
    }
    
    /// 0 corners, 1 paper type, 2 spacing, 3 check, 4 finished
    var phase: Int {
        switch step {
        case .corner: return 0
        case .ruling: return 1
        case .row, .lastColumn: return 2
        case .check: return 3
        case .done: return 4
        }
    }
}

/// Speaks instructions. Works on its own queue because loading a voice for the first time can take seconds.
private final class Speaker {
    private let queue = DispatchQueue(label: "calibration.speech")
    private lazy var synthesizer = AVSpeechSynthesizer()
    private let latest = OSAllocatedUnfairLock(initialState: 0)
    
    func say(_ text: String) {
        let number = latest.withLock { $0 += 1; return $0 }
        queue.async { [self] in
            // Skip instructions that went out of date while waiting
            guard latest.withLock({ $0 }) == number else { return }
            synthesizer.stopSpeaking(at: .immediate)
            let utterance = AVSpeechUtterance(string: text)
            utterance.voice = AVSpeechSynthesisVoice(language: Bundle.main.preferredLocalizations.first ?? "en")
            synthesizer.speak(utterance)
        }
    }
    
    func stop() {
        latest.withLock { $0 += 1 }
        queue.async { [self] in _ = synthesizer.stopSpeaking(at: .immediate) }
    }
}

struct CalibrationView: View {
    @ObservedObject var session: CalibrationSession
    let close: () -> Void
    
    @AppStorage("calibrationMuted") private var isMuted = false
    @State private var speaker = Speaker()
    @State private var isEditingSize = false
    @State private var width = ""
    @State private var height = ""
    
    var body: some View {
        VStack(spacing: 14) {
            HStack {
                Button("Not Now", action: close)
                Spacer()
                Button {
                    isMuted.toggle()
                    if isMuted { speaker.stop() } else { announce() }
                } label: {
                    Image(systemName: isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                }
                .accessibilityLabel(isMuted ? Text("Turn voice on") : Text("Turn voice off"))
            }
            
            HStack(spacing: 6) {
                ForEach(0..<4) { index in
                    Capsule()
                        .fill(index < session.phase ? Color.green : index == session.phase ? Color.accentColor : Color(.systemGray5))
                        .frame(height: 5)
                }
            }
            .accessibilityHidden(true)
            
            VStack(spacing: 6) {
                Text(session.instruction)
                    .font(.title.bold())
                    .minimumScaleFactor(0.6)
                if let problem = session.problem {
                    Label(problem, systemImage: "exclamationmark.triangle.fill")
                        .font(.headline)
                        .foregroundStyle(.orange)
                } else {
                    Text(session.detail)
                        .foregroundStyle(.secondary)
                }
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 118, alignment: .top)
            
            CalibrationPage(session: session)
            
            HStack {
                if let page = session.layout?.page {
                    Button {
                        width = String(Int(page.width.rounded()))
                        height = String(Int(page.height.rounded()))
                        isEditingSize = true
                    } label: {
                        Label(sizeText(page), systemImage: "pencil")
                    }
                }
                Spacer()
                if session.step != .corner(0) && session.step != .done {
                    Button("Start Over") { session.restart() }
                }
            }
            .font(.subheadline)
            .frame(minHeight: 30)
        }
        .padding()
        .alert("Page size in millimeters", isPresented: $isEditingSize) {
            TextField("Width", text: $width).keyboardType(.decimalPad)
            TextField("Height", text: $height).keyboardType(.decimalPad)
            Button("Save") {
                if let w = number(width), let h = number(height), (40...400).contains(w), (40...400).contains(h) {
                    session.setSize(width: w, height: h)
                }
            }
            Button("Cancel", role: .cancel) { }
        }
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            announce()
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            speaker.stop()
        }
        .onChange(of: session.step) { _, step in
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            announce()
            if step == .done {
                DispatchQueue.main.asyncAfter(deadline: .now() + (session.isSaved ? 2 : 6), execute: close)
            }
        }
        .onChange(of: session.problemCount) {
            guard let problem = session.problem else { return }
            UINotificationFeedbackGenerator().notificationOccurred(.error)
            say(problem + " " + session.instruction)
        }
    }
    
    private func sizeText(_ page: CGRect) -> String {
        let size = "\(Int(page.width.rounded())) × \(Int(page.height.rounded())) mm"
        return session.sizeName.map { "\($0) · \(size)" } ?? size
    }
    
    private func number(_ text: String) -> CGFloat? {
        Double(text.replacingOccurrences(of: ",", with: ".")).map { CGFloat($0) }
    }
    
    private func announce() {
        guard session.problem == nil else { return }
        say(session.instruction + ". " + session.detail)
    }
    
    private func say(_ text: String) {
        guard !isMuted else { return }
        speaker.say(text)
    }
}

/// A picture of the page that shows where to tap, and then what has been worked out.
private struct CalibrationPage: View {
    @ObservedObject var session: CalibrationSession
    @State private var isPulsing = false
    
    private var page: CGRect { session.layout?.page ?? CGRect(x: 0, y: 0, width: 130, height: 210) }
    private var showsResult: Bool { session.step == .check || session.step == .done }
    
    var body: some View {
        GeometryReader { geometry in
            let scale = min(geometry.size.width / page.width, geometry.size.height / page.height)
            let size = CGSize(width: page.width * scale, height: page.height * scale)
            ZStack(alignment: .topLeading) {
                Rectangle().fill(.white).border(Color.gray.opacity(0.6))
                
                if session.step == .ruling {
                    choices
                } else {
                    ruling(scale: scale, size: size)
                }
                
                Path { path in
                    path.addLines(session.stroke.map { place($0, scale) })
                }
                .stroke(.blue, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                
                if let target = target(size) {
                    Circle()
                        .stroke(Color.accentColor, lineWidth: 4)
                        .background(Circle().fill(Color.accentColor.opacity(0.25)))
                        .frame(width: 34, height: 34)
                        .scaleEffect(isPulsing ? 1.25 : 0.85)
                        .animation(.easeInOut(duration: 0.7).repeatForever(), value: isPulsing)
                        .position(target)
                }
                
                if session.step == .done {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 90))
                        .foregroundStyle(.white, .green)
                        .position(x: size.width / 2, y: size.height / 2)
                }
            }
            .frame(width: size.width, height: size.height)
            .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
        }
        .padding(18)
        .onAppear { isPulsing = true }
    }
    
    private var choices: some View {
        VStack(spacing: 0) {
            ForEach(NotebookLayout.Ruling.allCases, id: \.self) { ruling in
                Button { session.choose(ruling) } label: {
                    ZStack {
                        sample(ruling)
                        Text(ruling.title)
                            .font(.title2.bold())
                            .foregroundStyle(.black)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 6)
                            .background(.white, in: Capsule())
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(Rectangle())
                }
                .border(Color.gray.opacity(0.4), width: 0.5)
            }
        }
    }
    
    private func sample(_ ruling: NotebookLayout.Ruling) -> some View {
        GeometryReader { geometry in
            var layout = NotebookLayout(page: CGRect(origin: .zero, size: geometry.size))
            let _ = {
                layout.ruling = ruling
                layout.spacing = 16
                layout.firstRow = 8
                layout.firstColumn = 8
                layout.rowCount = max(Int((geometry.size.height - 8) / 16) + 1, 0)
                layout.columnCount = max(Int((geometry.size.width - 8) / 16) + 1, 0)
            }()
            draw(layout, scale: 1)
        }
    }
    
    @ViewBuilder
    private func ruling(scale: CGFloat, size: CGSize) -> some View {
        if showsResult, let layout = session.layout {
            draw(layout, scale: scale)
        } else if session.phase == 2, let ruling = session.layout?.ruling {
            // A simplified picture: the real spacing isn't known yet
            draw(example(ruling, size), scale: 1)
        }
    }
    
    private func example(_ ruling: NotebookLayout.Ruling, _ size: CGSize) -> NotebookLayout {
        var layout = NotebookLayout(page: CGRect(origin: .zero, size: size))
        layout.ruling = ruling
        layout.rowCount = 13
        layout.spacing = size.height * 0.84 / 12
        layout.firstRow = size.height * 0.1
        layout.columnCount = Int(size.width * 0.86 / layout.spacing) + 1
        layout.firstColumn = (size.width - CGFloat(layout.columnCount - 1) * layout.spacing) / 2
        return layout
    }
    
    @ViewBuilder
    private func draw(_ layout: NotebookLayout, scale: CGFloat) -> some View {
        let path = Path(layout.rulingPath(scale: scale))
        if layout.ruling == .dotted {
            path.fill(.gray)
        } else {
            path.stroke(.gray.opacity(0.6), lineWidth: 1)
        }
    }
    
    private func place(_ point: CGPoint, _ scale: CGFloat) -> CGPoint {
        CGPoint(x: (point.x - page.minX) * scale, y: (point.y - page.minY) * scale)
    }
    
    private func target(_ size: CGSize) -> CGPoint? {
        let corners = [CGPoint.zero, CGPoint(x: size.width, y: 0), CGPoint(x: size.width, y: size.height), CGPoint(x: 0, y: size.height)]
        switch session.step {
        case .corner(let index): return corners[index]
        case .check where session.layout?.ruling == .plain: return corners[0]
        case .row(let index) where index < CalibrationSession.rowTapCount:
            guard let ruling = session.layout?.ruling else { return nil }
            let example = example(ruling, size)
            return CGPoint(x: ruling == .lined ? size.width * 0.3 : example.firstColumn,
                           y: example.firstRow + CGFloat([0, 1, 4, 7, 12][index]) * example.spacing)
        case .lastColumn:
            let example = example(.dotted, size)
            return CGPoint(x: example.firstColumn + CGFloat(example.columnCount - 1) * example.spacing, y: example.firstRow)
        default: return nil
        }
    }
}
