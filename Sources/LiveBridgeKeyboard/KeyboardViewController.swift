import UIKit
import SwiftUI
import Combine
import LiveBridgeCore

/// Principal `UIInputViewController` for `LiveBridgeKeyboard` (`APPLICATION_EXTENSION_API_ONLY = YES`).
/// Enforces `< 35 MB` dirty RAM budget and zero-leakage privacy protection on `isSecureTextEntry`.
public final class KeyboardViewController: UIInputViewController {
    private static let normalHeight: CGFloat = 316
    private static let accentExpandedHeight: CGFloat = 344
    private static let inspectorExpandedHeight: CGFloat = 376
    private static let fullExpandedHeight: CGFloat = 404

    public let viewModel = KeyboardViewModel()

    private var hostingController: UIHostingController<KeyboardRootView>?
    private var heightConstraint: NSLayoutConstraint?
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Lifecycle

    public override func viewDidLoad() {
        super.viewDidLoad()
        configureViewModelCallbacks()
        embedHostingController()
        observeDynamicHeightChanges()
    }

    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        SettingsStore.shared.reloadFromBackingStore()
        syncWithTextDocumentProxy()
    }

    public override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        if viewModel.needsGlobeKey != needsInputModeSwitchKey {
            viewModel.needsGlobeKey = needsInputModeSwitchKey
        }
    }

    public override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        viewModel.tearDown()
    }

    public override func textWillChange(_ textInput: UITextInput?) {
        super.textWillChange(textInput)
        if Self.isProxySecure(textDocumentProxy) {
            viewModel.syncDocumentContext(
                beforeInput: nil,
                afterInput: nil,
                isSecure: true,
                hasFullAccess: hasFullAccess
            )
        }
    }

    public override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        syncWithTextDocumentProxy()
    }

    public override func didReceiveMemoryWarning() {
        super.didReceiveMemoryWarning()
        viewModel.handleMemoryWarning()
    }

    // MARK: - Setup & Auto Layout

    private func configureViewModelCallbacks() {
        viewModel.onInsertText = { [weak self] text in
            guard let self else { return }
            self.textDocumentProxy.insertText(text)
            self.syncWithTextDocumentProxy()
        }

        viewModel.onDeleteBackward = { [weak self] count in
            guard let self, count > 0 else { return }
            for _ in 0..<count {
                self.textDocumentProxy.deleteBackward()
            }
            self.syncWithTextDocumentProxy()
        }

        viewModel.onAdvanceInputMode = { [weak self] in
            self?.advanceToNextInputMode()
        }
    }

    private func embedHostingController() {
        let rootView = KeyboardRootView(viewModel: viewModel)
        let hosting = UIHostingController(rootView: rootView)
        hosting.view.translatesAutoresizingMaskIntoConstraints = false
        hosting.view.backgroundColor = .clear

        addChild(hosting)
        view.addSubview(hosting.view)

        let dynamicHeight = view.heightAnchor.constraint(equalToConstant: Self.normalHeight)
        dynamicHeight.priority = UILayoutPriority(999)
        self.heightConstraint = dynamicHeight

        NSLayoutConstraint.activate([
            hosting.view.topAnchor.constraint(equalTo: view.topAnchor),
            hosting.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            hosting.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            hosting.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            dynamicHeight
        ])

        hosting.didMove(toParent: self)
        self.hostingController = hosting
    }

    private func observeDynamicHeightChanges() {
        Publishers.CombineLatest4(
            viewModel.$inspectedEntry,
            viewModel.$showAccentStrip,
            viewModel.$activeAccentPopupKey,
            viewModel.$isSecureFieldLocked
        )
        .receive(on: RunLoop.main)
        .sink { [weak self] inspected, showAccents, popupKey, isLocked in
            guard let self else { return }
            let hasInspector = (!isLocked && inspected != nil)
            let hasAccentBar = (showAccents || popupKey != nil)

            let targetHeight: CGFloat
            switch (hasInspector, hasAccentBar) {
            case (true, true):
                targetHeight = Self.fullExpandedHeight
            case (true, false):
                targetHeight = Self.inspectorExpandedHeight
            case (false, true):
                targetHeight = Self.accentExpandedHeight
            case (false, false):
                targetHeight = Self.normalHeight
            }

            if self.heightConstraint?.constant != targetHeight {
                self.heightConstraint?.constant = targetHeight
                self.view.setNeedsLayout()
            }
        }
        .store(in: &cancellables)
    }

    // MARK: - Strict Privacy Gate (`isSecureTextEntry`)

    private func syncWithTextDocumentProxy() {
        let proxy = textDocumentProxy
        let isSecure = Self.isProxySecure(proxy)

        if isSecure {
            // Never read `documentContextBeforeInput` or `documentContextAfterInput` on secure fields
            viewModel.syncDocumentContext(
                beforeInput: nil,
                afterInput: nil,
                isSecure: true,
                hasFullAccess: hasFullAccess
            )
            return
        }

        viewModel.syncDocumentContext(
            beforeInput: proxy.documentContextBeforeInput,
            afterInput: proxy.documentContextAfterInput,
            isSecure: false,
            hasFullAccess: hasFullAccess
        )
    }

    private static func isProxySecure(_ proxy: UITextDocumentProxy) -> Bool {
        if proxy.isSecureTextEntry == true {
            return true
        }
        if let contentType = proxy.textContentType {
            if contentType == .password || contentType == .newPassword || contentType == .oneTimeCode {
                return true
            }
        }
        return false
    }
}

