import SwiftUI
import LiveBridgeCore

/// Authentic iOS-styled Spanish QWERTY keyboard tuned for iPhone 14 (`390 pt` portrait width)
/// with dedicated `ñ/Ñ`, quick accents (`áéí` & long-press vowels/punctuation), continuous `⌫` backspace,
/// double-space `". "`, `🌐` globe key, and full `123` / `#+=` symbol layers.
public struct SpanishQWERTYView: View {
    @ObservedObject var viewModel: KeyboardViewModel
    @Environment(\.colorScheme) private var colorScheme

    private static let lettersRow1 = ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"]
    private static let lettersRow2 = ["a", "s", "d", "f", "g", "h", "j", "k", "l", "ñ"]
    private static let lettersRow3 = ["z", "x", "c", "v", "b", "n", "m"]

    private static let numbersRow1 = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]
    private static let numbersRow2 = ["-", "/", ":", ";", "(", ")", "€", "&", "@", "\""]
    private static let numbersRow3 = ["¿", "?", "¡", "!", ".", ",", "'"]

    private static let symbolsRow1 = ["[", "]", "{", "}", "#", "%", "^", "*", "+", "="]
    private static let symbolsRow2 = ["_", "\\", "|", "~", "<", ">", "$", "£", "¥", "•"]
    private static let symbolsRow3 = ["¿", "?", "¡", "!", ".", ",", "€"]

    public init(viewModel: KeyboardViewModel) {
        self.viewModel = viewModel
    }

    private var keyHeight: CGFloat {
        viewModel.inspectedEntry == nil ? 41 : 37
    }

    private var rowSpacing: CGFloat {
        viewModel.inspectedEntry == nil ? 7 : 5.5
    }

    public var body: some View {
        VStack(spacing: rowSpacing) {
            if let popupKey = viewModel.activeAccentPopupKey {
                longPressAccentCalloutBar(for: popupKey)
            } else if viewModel.showAccentStrip {
                quickAccentStripBar
            }

            switch viewModel.layer {
            case .letters:
                lettersLayerRows
            case .numbers:
                numbersLayerRows
            case .symbols:
                symbolsLayerRows
            }

            bottomSystemRow
        }
        .padding(.horizontal, 3)
        .padding(.vertical, 5)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("spanish_qwerty_container")
    }

    // MARK: - Quick Spanish Accent & Long-Press Variant Bars

    private var quickAccentStripBar: some View {
        HStack(spacing: 5) {
            ForEach(KeyboardViewModel.quickSpanishAccents, id: \.self) { accent in
                let label = formattedKeyLabel(accent)
                Button {
                    viewModel.handleAccentVariantSelection(accent)
                } label: {
                    Text(label)
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 28)
                        .background(accentPillBackground, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("key_accent_\(accent)")
            }
        }
        .padding(.horizontal, 2)
    }

    private func longPressAccentCalloutBar(for baseKey: String) -> some View {
        let variants = viewModel.accentVariantsForActivePopup()
        return HStack(spacing: 6) {
            Text("Variantes «\(formattedKeyLabel(baseKey))»:")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)

            ForEach(variants, id: \.self) { variant in
                Button {
                    viewModel.handleAccentVariantSelection(variant)
                } label: {
                    Text(variant)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 11)
                        .frame(height: 28)
                        .background(Color.blue, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("key_popup_variant_\(variant)")
            }

            Spacer(minLength: 4)

            Button {
                viewModel.activeAccentPopupKey = nil
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 15))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Cerrar variantes")
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 2)
        .background(specialKeyColor.opacity(0.85), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    // MARK: - Letters Layer (`QWERTY ES` + `Ñ`)

    private var lettersLayerRows: some View {
        Group {
            // Row 1: q w e r t y u i o p
            HStack(spacing: 4.5) {
                ForEach(Self.lettersRow1, id: \.self) { key in
                    characterKeyView(key)
                }
            }

            // Row 2: a s d f g h j k l ñ
            HStack(spacing: 4.5) {
                ForEach(Self.lettersRow2, id: \.self) { key in
                    characterKeyView(key)
                }
            }

            // Row 3: ⇧ + z x c v b n m + ⌫
            HStack(spacing: 5) {
                shiftKeyButton

                HStack(spacing: 4.5) {
                    ForEach(Self.lettersRow3, id: \.self) { key in
                        characterKeyView(key)
                    }
                }

                ContinuousBackspaceKey(
                    height: keyHeight,
                    backgroundColor: specialKeyColor,
                    shadowColor: keyShadowColor
                ) { tick in
                    viewModel.handleBackspaceTick(tickIndex: tick)
                }
            }
        }
    }

    // MARK: - Numbers Layer (`123` + Spanish `¿ ? ¡ !`)

    private var numbersLayerRows: some View {
        Group {
            HStack(spacing: 4.5) {
                ForEach(Self.numbersRow1, id: \.self) { key in
                    characterKeyView(key)
                }
            }

            HStack(spacing: 4.5) {
                ForEach(Self.numbersRow2, id: \.self) { key in
                    characterKeyView(key)
                }
            }

            HStack(spacing: 5) {
                systemActionKey(
                    title: "#+=",
                    width: 43,
                    isHighlighted: false,
                    identifier: "key_symbols_toggle",
                    action: viewModel.toggleSymbolsSubLayer
                )

                HStack(spacing: 4.5) {
                    ForEach(Self.numbersRow3, id: \.self) { key in
                        characterKeyView(key)
                    }
                }

                ContinuousBackspaceKey(
                    height: keyHeight,
                    backgroundColor: specialKeyColor,
                    shadowColor: keyShadowColor
                ) { tick in
                    viewModel.handleBackspaceTick(tickIndex: tick)
                }
            }
        }
    }

    // MARK: - Symbols Layer (`#+=`)

    private var symbolsLayerRows: some View {
        Group {
            HStack(spacing: 4.5) {
                ForEach(Self.symbolsRow1, id: \.self) { key in
                    characterKeyView(key)
                }
            }

            HStack(spacing: 4.5) {
                ForEach(Self.symbolsRow2, id: \.self) { key in
                    characterKeyView(key)
                }
            }

            HStack(spacing: 5) {
                systemActionKey(
                    title: "123",
                    width: 43,
                    isHighlighted: false,
                    identifier: "key_numbers_sublayer",
                    action: viewModel.toggleSymbolsSubLayer
                )

                HStack(spacing: 4.5) {
                    ForEach(Self.symbolsRow3, id: \.self) { key in
                        characterKeyView(key)
                    }
                }

                ContinuousBackspaceKey(
                    height: keyHeight,
                    backgroundColor: specialKeyColor,
                    shadowColor: keyShadowColor
                ) { tick in
                    viewModel.handleBackspaceTick(tickIndex: tick)
                }
            }
        }
    }

    // MARK: - Row 4: `123`/`ABC` + `🌐` + `áéí` + `espacio (LiveBridge ES→EN)` + `intro`

    private var bottomSystemRow: some View {
        HStack(spacing: 5) {
            systemActionKey(
                title: viewModel.layer == .letters ? "123" : "ABC",
                width: 44,
                isHighlighted: false,
                identifier: "key_layer_toggle",
                action: viewModel.toggleNumericLayer
            )

            // `🌐` Globe Key (advanceToNextInputMode)
            if viewModel.needsGlobeKey {
                Button(action: viewModel.onAdvanceInputMode) {
                    Image(systemName: "globe")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(.primary)
                        .frame(width: 38, height: keyHeight)
                        .background(specialKeyColor, in: RoundedRectangle(cornerRadius: 5.5, style: .continuous))
                        .shadow(color: keyShadowColor, radius: 0, x: 0, y: 1)
                }
                .buttonStyle(TactileKeyStyle())
                .accessibilityLabel("Siguiente teclado")
                .accessibilityIdentifier("key_globe")
            }

            // `áéí` Quick Spanish Accents Toggle
            systemActionKey(
                title: "áéí",
                width: 40,
                isHighlighted: viewModel.showAccentStrip,
                identifier: "key_accents_toggle",
                action: viewModel.toggleAccentStrip
            )

            // Spacebar (`LiveBridge ES→EN`, double-space inserts `". "`)
            Button(action: viewModel.handleSpaceTap) {
                HStack(spacing: 4) {
                    Text("LiveBridge")
                        .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                    Text("ES→EN")
                        .font(.system(size: 10.5, weight: .bold, design: .rounded))
                        .foregroundStyle(.blue)
                }
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity)
                .frame(height: keyHeight)
                .background(letterKeyColor, in: RoundedRectangle(cornerRadius: 5.5, style: .continuous))
                .shadow(color: keyShadowColor, radius: 0, x: 0, y: 1)
            }
            .buttonStyle(TactileKeyStyle())
            .accessibilityLabel("espacio")
            .accessibilityIdentifier("key_space")

            // `intro` Return Key
            Button(action: viewModel.handleReturnTap) {
                Text("intro")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 68, height: keyHeight)
                    .background(Color.blue, in: RoundedRectangle(cornerRadius: 5.5, style: .continuous))
                    .shadow(color: keyShadowColor, radius: 0, x: 0, y: 1)
            }
            .buttonStyle(TactileKeyStyle())
            .accessibilityLabel("intro")
            .accessibilityIdentifier("key_return")
        }
    }

    // MARK: - Individual Key Components

    private var shiftKeyButton: some View {
        let iconName: String
        switch viewModel.shiftState {
        case .lower:
            iconName = "shift"
        case .shifted:
            iconName = "shift.fill"
        case .capsLocked:
            iconName = "capslock.fill"
        }

        let isActive = viewModel.shiftState != .lower
        let bgColor: Color = isActive
            ? (colorScheme == .dark ? Color.white : Color.white)
            : specialKeyColor
        let fgColor: Color = isActive ? .black : .primary

        return Button(action: viewModel.handleShiftTap) {
            Image(systemName: iconName)
                .font(.system(size: 15.5, weight: .semibold))
                .foregroundStyle(fgColor)
                .frame(width: 42, height: keyHeight)
                .background(bgColor, in: RoundedRectangle(cornerRadius: 5.5, style: .continuous))
                .shadow(color: keyShadowColor, radius: 0, x: 0, y: 1)
        }
        .buttonStyle(TactileKeyStyle())
        .accessibilityLabel("Mayúsculas")
        .accessibilityIdentifier("key_shift")
    }

    @ViewBuilder
    private func characterKeyView(_ rawKey: String) -> some View {
        let label = formattedKeyLabel(rawKey)
        let supportsLongPress = KeyboardViewModel.keyAccentVariants[rawKey.lowercased()] != nil

        if supportsLongPress {
            Text(label)
                .font(.system(size: 20, weight: .regular))
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity)
                .frame(height: keyHeight)
                .background(letterKeyColor, in: RoundedRectangle(cornerRadius: 5.5, style: .continuous))
                .shadow(color: keyShadowColor, radius: 0, x: 0, y: 1)
                .contentShape(RoundedRectangle(cornerRadius: 5.5, style: .continuous))
                .onTapGesture {
                    viewModel.handleKeyPress(rawKey)
                }
                .onLongPressGesture(minimumDuration: 0.34) {
                    viewModel.presentAccentPopupIfSupported(for: rawKey)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel(label)
                .accessibilityIdentifier("key_\(rawKey)")
        } else {
            Button {
                viewModel.handleKeyPress(rawKey)
            } label: {
                Text(label)
                    .font(.system(size: 20, weight: .regular))
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity)
                    .frame(height: keyHeight)
                    .background(letterKeyColor, in: RoundedRectangle(cornerRadius: 5.5, style: .continuous))
                    .shadow(color: keyShadowColor, radius: 0, x: 0, y: 1)
            }
            .buttonStyle(TactileKeyStyle())
            .accessibilityLabel(label)
            .accessibilityIdentifier("key_\(rawKey)")
        }
    }

    private func systemActionKey(
        title: String,
        width: CGFloat,
        isHighlighted: Bool,
        identifier: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                .foregroundStyle(isHighlighted ? Color.white : Color.primary)
                .frame(width: width, height: keyHeight)
                .background(
                    isHighlighted ? Color.blue : specialKeyColor,
                    in: RoundedRectangle(cornerRadius: 5.5, style: .continuous)
                )
                .shadow(color: keyShadowColor, radius: 0, x: 0, y: 1)
        }
        .buttonStyle(TactileKeyStyle())
        .accessibilityIdentifier(identifier)
    }

    private func formattedKeyLabel(_ key: String) -> String {
        if viewModel.layer == .letters && viewModel.shiftState.isUppercase {
            return key.uppercased(with: Locale(identifier: "es_ES"))
        }
        return key
    }

    // MARK: - iOS System Keyboard Color Palette (Light & Dark Mode)

    private var letterKeyColor: Color {
        colorScheme == .dark
            ? Color(white: 0.34)
            : Color.white
    }

    private var specialKeyColor: Color {
        colorScheme == .dark
            ? Color(white: 0.22)
            : Color(red: 0.68, green: 0.70, blue: 0.74).opacity(0.65)
    }

    private var accentPillBackground: Color {
        colorScheme == .dark
            ? Color(white: 0.27)
            : Color.white.opacity(0.95)
    }

    private var keyShadowColor: Color {
        colorScheme == .dark
            ? Color.black.opacity(0.48)
            : Color.black.opacity(0.24)
    }
}

// MARK: - Continuous Repeating Backspace Key (`⌫` 90ms + Word Acceleration)

private struct ContinuousBackspaceKey: View {
    let height: CGFloat
    let backgroundColor: Color
    let shadowColor: Color
    let onTick: (Int) -> Void

    @State private var isPressing = false
    @State private var repeatTask: Task<Void, Never>?

    var body: some View {
        Image(systemName: isPressing ? "delete.left.fill" : "delete.left")
            .font(.system(size: 16.5, weight: .medium))
            .foregroundStyle(.primary)
            .frame(width: 42, height: height)
            .background(
                isPressing ? backgroundColor.opacity(0.65) : backgroundColor,
                in: RoundedRectangle(cornerRadius: 5.5, style: .continuous)
            )
            .shadow(color: shadowColor, radius: 0, x: 0, y: 1)
            .contentShape(RoundedRectangle(cornerRadius: 5.5, style: .continuous))
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        guard !isPressing else { return }
                        isPressing = true
                        onTick(0)
                        startRepeatTimer()
                    }
                    .onEnded { _ in
                        stopRepeatTimer()
                    }
            )
            .onDisappear {
                stopRepeatTimer()
            }
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel("Borrar")
            .accessibilityIdentifier("key_backspace")
            .accessibilityAction {
                onTick(0)
            }
    }

    private func startRepeatTimer() {
        repeatTask?.cancel()
        repeatTask = Task { @MainActor in
            do {
                try await Task.sleep(nanoseconds: 320_000_000)
            } catch {
                return
            }

            var tick = 1
            while !Task.isCancelled {
                onTick(tick)
                tick += 1
                do {
                    try await Task.sleep(nanoseconds: 90_000_000)
                } catch {
                    break
                }
            }
        }
    }

    private func stopRepeatTimer() {
        isPressing = false
        repeatTask?.cancel()
        repeatTask = nil
    }
}

private struct TactileKeyStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .opacity(configuration.isPressed ? 0.82 : 1.0)
            .animation(.easeOut(duration: 0.06), value: configuration.isPressed)
    }
}
