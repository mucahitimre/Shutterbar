import AppKit
import ShutterbarCore

/// Floating toolbar shown with the overlay, modeled on macOS's screenshot toolbar (⌘⇧5):
/// close · capture modes · Options · Capture. It never becomes key, so the overlay keeps the keyboard.
@MainActor
final class CaptureToolbar: NSPanel {
    struct Actions {
        var close: () -> Void
        var setMode: (CaptureMode) -> Void
        var toggleRectangle: () -> Void
        var setAnnotationColor: (Annotation.Color) -> Void
        var setAnnotationLineWidth: (Annotation.LineWidth) -> Void
        var undoAnnotation: () -> Void
        var capture: () -> Void
        /// Builds the Options menu each time it opens (reflects current preferences).
        var optionsMenu: () -> NSMenu
    }

    private let actions: Actions
    private var modeButtons: [CaptureMode: ToolbarToggleButton] = [:]
    private let annotationDivider = CaptureToolbar.divider()
    private let rectangleButton = ToolbarToggleButton(symbol: "rectangle", help: "Draw rectangle (D)")
    private let colorButton = NSButton()
    private let widthButton = NSButton()
    private let undoButton = NSButton()
    private let optionsButton = NSButton()
    private let stack = NSStackView()
    private var annotationColor: Annotation.Color
    private var annotationLineWidth: Annotation.LineWidth
    private var hasPresented = false

    init(mode: CaptureMode, annotationColor: Annotation.Color, annotationLineWidth: Annotation.LineWidth, actions: Actions) {
        self.actions = actions
        self.annotationColor = annotationColor
        self.annotationLineWidth = annotationLineWidth
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        level = NSWindow.Level(rawValue: NSWindow.Level.screenSaver.rawValue + 1)
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        isMovableByWindowBackground = true
        animationBehavior = .none
        // macOS's screenshot toolbar is always dark.
        appearance = NSAppearance(named: .darkAqua)

        let background = NSVisualEffectView()
        background.material = .hudWindow
        background.blendingMode = .behindWindow
        background.state = .active
        background.maskImage = Self.roundedMask(radius: 12)

        // A darker fill and a hairline edge keep the toolbar visible on any screenshot (the blur alone
        // blends into dark or busy content).
        let frameView = PassthroughView()
        frameView.wantsLayer = true
        frameView.layer?.backgroundColor = NSColor.black.withAlphaComponent(0.45).cgColor
        frameView.layer?.borderColor = NSColor.white.withAlphaComponent(0.22).cgColor
        frameView.layer?.borderWidth = 1
        frameView.layer?.cornerRadius = 12
        frameView.layer?.cornerCurve = .continuous
        frameView.translatesAutoresizingMaskIntoConstraints = false
        background.addSubview(frameView)

        let close = Self.iconButton(symbol: "xmark.circle.fill", size: 17, help: "Close (Esc)")
        close.contentTintColor = .secondaryLabelColor
        close.target = self
        close.action = #selector(closeClicked)

        var items: [NSView] = [close, Self.divider()]
        for mode in [CaptureMode.screen, .window, .selection, .scrolling] {
            let button = ToolbarToggleButton(symbol: mode.symbol, help: mode.title)
            button.target = self
            button.action = #selector(modeClicked(_:))
            button.tag = CaptureMode.allCases.firstIndex(of: mode) ?? 0
            modeButtons[mode] = button
            items.append(button)
        }
        items.append(annotationDivider)

        rectangleButton.target = self
        rectangleButton.action = #selector(rectangleClicked)
        items.append(rectangleButton)

        colorButton.image = NSImage.annotationSwatch(annotationColor, diameter: 14)
        colorButton.imagePosition = .imageOnly
        colorButton.isBordered = false
        colorButton.toolTip = "Rectangle color"
        colorButton.setAccessibilityLabel("Rectangle color")
        colorButton.target = self
        colorButton.action = #selector(colorClicked)
        Self.fixCompactButtonSize(colorButton)
        items.append(colorButton)

        widthButton.image = NSImage(systemSymbolName: "lineweight", accessibilityDescription: "Line width")?
            .withSymbolConfiguration(.init(pointSize: 15, weight: .regular))
        widthButton.imagePosition = .imageOnly
        widthButton.isBordered = false
        widthButton.contentTintColor = .labelColor
        widthButton.toolTip = "Line width"
        widthButton.setAccessibilityLabel("Line width")
        widthButton.target = self
        widthButton.action = #selector(widthClicked)
        Self.fixCompactButtonSize(widthButton)
        items.append(widthButton)

        undoButton.image = NSImage(systemSymbolName: "arrow.uturn.backward", accessibilityDescription: "Undo rectangle")?
            .withSymbolConfiguration(.init(pointSize: 14, weight: .regular))
        undoButton.imagePosition = .imageOnly
        undoButton.isBordered = false
        undoButton.contentTintColor = .labelColor
        undoButton.toolTip = "Undo rectangle (⌘Z)"
        undoButton.setAccessibilityLabel("Undo rectangle")
        undoButton.target = self
        undoButton.action = #selector(undoClicked)
        Self.fixCompactButtonSize(undoButton)
        items.append(undoButton)

        items.append(Self.divider())

        optionsButton.title = "Options"
        optionsButton.image = NSImage(systemSymbolName: "chevron.down", accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: 9, weight: .semibold))
        optionsButton.imagePosition = .imageTrailing
        optionsButton.isBordered = false
        optionsButton.font = .systemFont(ofSize: 13)
        optionsButton.contentTintColor = .labelColor
        optionsButton.target = self
        optionsButton.action = #selector(optionsClicked)
        items.append(optionsButton)

        let capture = NSButton(title: "Capture", target: self, action: #selector(captureClicked))
        capture.bezelStyle = .rounded
        capture.controlSize = .regular
        capture.font = .systemFont(ofSize: 13, weight: .semibold)
        capture.bezelColor = .controlAccentColor
        items.append(capture)

        items.forEach(stack.addArrangedSubview)
        stack.orientation = .horizontal
        stack.alignment = .centerY
        stack.spacing = 6
        stack.setCustomSpacing(10, after: close)
        stack.setCustomSpacing(12, after: optionsButton)
        stack.edgeInsets = NSEdgeInsets(top: 10, left: 14, bottom: 10, right: 12)
        stack.translatesAutoresizingMaskIntoConstraints = false
        background.addSubview(stack)
        NSLayoutConstraint.activate([
            frameView.leadingAnchor.constraint(equalTo: background.leadingAnchor),
            frameView.trailingAnchor.constraint(equalTo: background.trailingAnchor),
            frameView.topAnchor.constraint(equalTo: background.topAnchor),
            frameView.bottomAnchor.constraint(equalTo: background.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: background.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: background.trailingAnchor),
            stack.topAnchor.constraint(equalTo: background.topAnchor),
            stack.bottomAnchor.constraint(equalTo: background.bottomAnchor),
        ])
        contentView = background
        updateAnnotationControls(mode: mode, hasSelection: false, isRectangleActive: false, canUndo: false)
        setContentSize(stack.fittingSize)
        select(mode)
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    /// Bottom center of the screen, like the system toolbar.
    func present(on screen: NSScreen) {
        hasPresented = true
        let frame = screen.frame
        let origin = CGPoint(x: frame.midX - self.frame.width / 2, y: frame.minY + 96)
        // Rises into place so the eye catches it.
        let rise: CGFloat = Motion.reduced ? 0 : 12
        setFrameOrigin(CGPoint(x: origin.x, y: origin.y - rise))
        alphaValue = 0
        orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Motion.duration(0.22)
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            animator().alphaValue = 1
            animator().setFrameOrigin(origin)
        }
    }

    func select(_ mode: CaptureMode) {
        for (candidate, button) in modeButtons {
            button.isSelectedMode = candidate == mode
        }
    }

    func updateAnnotationControls(mode: CaptureMode, hasSelection: Bool, isRectangleActive: Bool, canUndo: Bool) {
        let isSelectionMode = mode == .selection
        annotationDivider.isHidden = !isSelectionMode
        rectangleButton.isHidden = !isSelectionMode
        rectangleButton.isEnabled = isSelectionMode && hasSelection
        rectangleButton.alphaValue = hasSelection ? 1 : 0.45
        rectangleButton.isSelectedMode = isRectangleActive

        let showStyleTools = isSelectionMode && isRectangleActive
        colorButton.isHidden = !showStyleTools
        widthButton.isHidden = !showStyleTools
        undoButton.isHidden = !showStyleTools
        undoButton.isEnabled = canUndo
        undoButton.alphaValue = canUndo ? 1 : 0.4

        resizeToFit()
    }

    private func resizeToFit() {
        stack.layoutSubtreeIfNeeded()
        let newSize = stack.fittingSize
        guard newSize != frame.size else { return }
        guard hasPresented else {
            setContentSize(newSize)
            return
        }
        var newOrigin = CGPoint(x: frame.midX - newSize.width / 2, y: frame.minY)
        if let screenFrame = screen?.frame {
            newOrigin.x = min(max(newOrigin.x, screenFrame.minX + 12), screenFrame.maxX - newSize.width - 12)
        }
        setFrame(CGRect(origin: newOrigin, size: newSize), display: true)
    }

    // MARK: Actions

    @objc private func closeClicked() { actions.close() }
    @objc private func captureClicked() { actions.capture() }
    @objc private func rectangleClicked() { actions.toggleRectangle() }
    @objc private func undoClicked() { actions.undoAnnotation() }

    @objc private func colorClicked() {
        let menu = NSMenu()
        menu.appearance = NSAppearance(named: .darkAqua)
        for entry in Annotation.Color.namedPalette {
            let item = ActionMenuItem(entry.title, checked: entry.color == annotationColor) { [weak self] in
                self?.annotationColor = entry.color
                self?.colorButton.image = NSImage.annotationSwatch(entry.color, diameter: 14)
                self?.actions.setAnnotationColor(entry.color)
            }
            item.image = NSImage.annotationSwatch(entry.color, diameter: 12)
            menu.addItem(item)
        }
        menu.popUp(positioning: nil, at: CGPoint(x: 0, y: colorButton.bounds.height + 6), in: colorButton)
    }

    @objc private func widthClicked() {
        let menu = NSMenu()
        menu.appearance = NSAppearance(named: .darkAqua)
        for width in Annotation.LineWidth.allCases {
            menu.addItem(ActionMenuItem(width.title, checked: width == annotationLineWidth) { [weak self] in
                self?.annotationLineWidth = width
                self?.actions.setAnnotationLineWidth(width)
            })
        }
        menu.popUp(positioning: nil, at: CGPoint(x: 0, y: widthButton.bounds.height + 6), in: widthButton)
    }

    @objc private func modeClicked(_ sender: NSButton) {
        let mode = CaptureMode.allCases[sender.tag]
        select(mode)
        actions.setMode(mode)
    }

    @objc private func optionsClicked() {
        let menu = actions.optionsMenu()
        menu.appearance = NSAppearance(named: .darkAqua)
        menu.popUp(positioning: nil, at: CGPoint(x: 0, y: optionsButton.bounds.height + 6), in: optionsButton)
    }

    // MARK: Building blocks

    private static func fixCompactButtonSize(_ button: NSButton) {
        button.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            button.widthAnchor.constraint(equalToConstant: 30),
            button.heightAnchor.constraint(equalToConstant: 32),
        ])
    }

    private static func iconButton(symbol: String, size: CGFloat, help: String) -> NSButton {
        let image = NSImage(systemSymbolName: symbol, accessibilityDescription: help)?
            .withSymbolConfiguration(.init(pointSize: size, weight: .regular))
        let button = NSButton(image: image ?? NSImage(), target: nil, action: nil)
        button.isBordered = false
        button.toolTip = help
        button.setAccessibilityLabel(help)
        return button
    }

    private static func divider() -> NSView {
        let line = NSBox()
        line.boxType = .custom
        line.borderWidth = 0
        line.fillColor = .separatorColor
        line.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            line.widthAnchor.constraint(equalToConstant: 1),
            line.heightAnchor.constraint(equalToConstant: 22),
        ])
        return line
    }

    private static func roundedMask(radius: CGFloat) -> NSImage {
        let edge = radius * 2 + 1
        let image = NSImage(size: CGSize(width: edge, height: edge), flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
            return true
        }
        image.capInsets = NSEdgeInsets(top: radius, left: radius, bottom: radius, right: radius)
        image.resizingMode = .stretch
        return image
    }
}

/// Icon button with a rounded highlight when its mode is selected (like the system toolbar).
final class ToolbarToggleButton: NSButton {
    var isSelectedMode = false {
        didSet {
            layer?.backgroundColor = isSelectedMode ? NSColor.white.withAlphaComponent(0.24).cgColor : nil
            contentTintColor = isSelectedMode ? .labelColor : .secondaryLabelColor
            setAccessibilityValue(isSelectedMode ? "selected" : nil)
        }
    }

    init(symbol: String, help: String) {
        super.init(frame: .zero)
        image = NSImage(systemSymbolName: symbol, accessibilityDescription: help)?
            .withSymbolConfiguration(.init(pointSize: 18, weight: .regular))
        imagePosition = .imageOnly
        isBordered = false
        toolTip = help
        setAccessibilityLabel(help)
        wantsLayer = true
        layer?.cornerRadius = 6
        layer?.cornerCurve = .continuous
        contentTintColor = .secondaryLabelColor
        translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: 40),
            heightAnchor.constraint(equalToConstant: 32),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }
}

/// Decoration that never takes clicks, so dragging the toolbar by its background still works.
private final class PassthroughView: NSView {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

extension NSImage {
    static func annotationSwatch(_ color: Annotation.Color, diameter: CGFloat) -> NSImage {
        let image = NSImage(size: CGSize(width: diameter, height: diameter), flipped: false) { rect in
            let circle = NSBezierPath(ovalIn: rect.insetBy(dx: 0.5, dy: 0.5))
            NSColor(srgbRed: color.red, green: color.green, blue: color.blue, alpha: color.alpha).setFill()
            circle.fill()
            NSColor.separatorColor.setStroke()
            circle.lineWidth = 1
            circle.stroke()
            return true
        }
        image.isTemplate = false
        return image
    }
}
