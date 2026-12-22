import SwiftUI
import UIKit
import LiveBridgeCore

/// Step-by-step onboarding, live extension status detection, and `< 35 MB` RAM telemetry
/// tailored for iPhone 14 (`390×844 pt`).
public struct OnboardingView: View {
    @ObservedObject var settings: SettingsStore
    let onSelectTab: (LiveBridgeTab) -> Void

    @State private var isKeyboardDetected: Bool = false
    @State private var currentMemoryMB: Double = 0.0

    public init(
        settings: SettingsStore,
        onSelectTab: @escaping (LiveBridgeTab) -> Void
    ) {
        self.settings = settings
        self.onSelectTab = onSelectTab
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    heroHeaderCard
                    stepOneEnableKeyboardCard
                    stepTwoFullAccessPrivacyCard
                    stepThreeOfflinePackAndTestCard
                    completionActionCard
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Inicio / Guía")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                refreshLiveTelemetry()
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
                refreshLiveTelemetry()
            }
        }
    }

    // MARK: - Hero Header

    private var heroHeaderCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "keyboard.badge.ellipsis.fill")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 50, height: 50)
                    .background(
                        LinearGradient(
                            colors: [.blue, .indigo],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                    )

                VStack(alignment: .leading, spacing: 3) {
                    Text("LiveBridge Keyboard")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                    Text("100% Offline • $0 Costo • Sin API Keys")
                        .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(.blue)
                }
            }

            Text("Escribe en español con teclado QWERTY completo (Ñ y acentos) y traduce, sugiere palabras faltantes y escucha pronunciación en inglés al instante en cualquier app.")
                .font(.system(size: 13.5))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Divider()

            HStack(spacing: 8) {
                // Keyboard Active Detection Badge
                HStack(spacing: 5) {
                    Circle()
                        .fill(isKeyboardDetected ? Color.green : Color.orange)
                        .frame(width: 8, height: 8)
                    Text(isKeyboardDetected ? "Teclado detectado" : "Pendiente en Ajustes")
                        .font(.system(size: 11.5, weight: .semibold))
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(
                    (isKeyboardDetected ? Color.green : Color.orange).opacity(0.14),
                    in: Capsule()
                )
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("onboarding_keyboard_status_badge")

                Spacer(minLength: 4)

                // Live Memory Footprint Badge (< 35 MB verification)
                let withinBudget = currentMemoryMB == 0.0 || currentMemoryMB < MemoryFootprintMonitor.keyboardExtensionBudgetMB
                HStack(spacing: 4) {
                    Image(systemName: "memorychip")
                        .font(.system(size: 11, weight: .semibold))
                    Text(String(format: "%.1f / 35 MB", currentMemoryMB))
                        .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                }
                .foregroundStyle(withinBudget ? .teal : .red)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background((withinBudget ? Color.teal : Color.red).opacity(0.14), in: Capsule())
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("onboarding_ram_badge")
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    // MARK: - Paso 1: Activar Teclado

    private var stepOneEnableKeyboardCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            stepHeader(number: "1", title: "Activar LiveBridge ES→EN", icon: "gearshape.fill", tint: .blue)

            Text("Ve a **Ajustes → General → Teclado → Teclados → Añadir nuevo teclado…** y selecciona **LiveBridge ES→EN**.")
                .font(.system(size: 13.5))
                .foregroundStyle(.secondary)

            Button {
                if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(settingsURL)
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.up.forward.app.fill")
                    Text("Abrir Ajustes de iOS")
                        .fontWeight(.semibold)
                }
                .font(.system(size: 14))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Color.blue, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("onboarding_open_settings_button")
        }
        .padding(15)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
    }

    // MARK: - Paso 2: Acceso Completo & Privacidad

    private var stepTwoFullAccessPrivacyCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            stepHeader(number: "2", title: "Activar «Permitir acceso completo»", icon: "lock.shield.fill", tint: .green)

            Text("Toca **LiveBridge ES→EN** en la lista de teclados y activa **Permitir acceso completo** (`RequestsOpenAccess = YES`).")
                .font(.system(size: 13.5))
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 6) {
                privacyBullet(
                    icon: "airplane",
                    text: "0 servidores externos y 0 telemetría: todo corre en el chip A15 de tu iPhone."
                )
                privacyBullet(
                    icon: "speaker.wave.2.fill",
                    text: "Requerido por iOS únicamente para pronunciación (`AVSpeechSynthesizer`) y el motor local `Translation` de Apple."
                )
                privacyBullet(
                    icon: "key.fill",
                    text: "Protección total automática en contraseñas (`isSecureTextEntry`): pausa traducción/voz y purga memoria al instante."
                )
            }
            .padding(10)
            .background(Color.green.opacity(0.09), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .padding(15)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
    }

    // MARK: - Paso 3: Descargar Idioma Offline y Probar

    private var stepThreeOfflinePackAndTestCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            stepHeader(number: "3", title: "Descargar paquete ES ↔ EN y probar", icon: "arrow.down.circle.fill", tint: .indigo)

            Text("Verifica o descarga el modelo neuronal offline Español ↔ Inglés en la pestaña **Idiomas** y practica en **Pruebas**.")
                .font(.system(size: 13.5))
                .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                Button {
                    onSelectTab(.languages)
                } label: {
                    Label("Ir a Idiomas", systemImage: "arrow.down.circle")
                        .font(.system(size: 13, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(Color.indigo.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("onboarding_goto_languages_button")

                Button {
                    onSelectTab(.sandbox)
                } label: {
                    Label("Probar en Vivo", systemImage: "keyboard")
                        .font(.system(size: 13, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(Color.teal.opacity(0.15), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("onboarding_goto_sandbox_button")
            }
        }
        .padding(15)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
    }

    // MARK: - Completion CTA

    private var completionActionCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                settings.hasCompletedOnboarding.toggle()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: settings.hasCompletedOnboarding ? "checkmark.seal.fill" : "circle.dashed")
                        .font(.system(size: 17, weight: .bold))
                    Text(
                        settings.hasCompletedOnboarding
                            ? "Configuración completada ✓"
                            : "Marcar configuración completada"
                    )
                    .font(.system(size: 14.5, weight: .bold, design: .rounded))
                    Spacer()
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(
                    settings.hasCompletedOnboarding ? Color.green : Color.indigo,
                    in: RoundedRectangle(cornerRadius: 13, style: .continuous)
                )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("onboarding_complete_button")
        }
    }

    // MARK: - Helpers

    private func stepHeader(number: String, title: String, icon: String, tint: Color) -> some View {
        HStack(spacing: 9) {
            Text(number)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(tint, in: Circle())

            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(tint)

            Text(title)
                .font(.system(size: 15.5, weight: .bold, design: .rounded))
        }
    }

    private func privacyBullet(icon: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 7) {
            Image(systemName: icon)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(.green)
                .frame(width: 16)
                .padding(.top, 2)
            Text(text)
                .font(.system(size: 12))
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func refreshLiveTelemetry() {
        currentMemoryMB = MemoryFootprintMonitor.currentFootprintMB()
        isKeyboardDetected = Self.checkIfLiveBridgeKeyboardEnabled()
    }

    private static func checkIfLiveBridgeKeyboardEnabled() -> Bool {
        let hostBundleID = Bundle.main.bundleIdentifier ?? "com.livebridge.keyboard"
        let extensionBundleID = "\(hostBundleID).extension"

        if let enabledKeyboards = UserDefaults.standard.stringArray(forKey: "AppleKeyboards"),
           enabledKeyboards.contains(where: { $0.contains(extensionBundleID) || $0.contains("LiveBridgeKeyboard") }) {
            return true
        }

        for mode in UITextInputMode.activeInputModes {
            let description = String(describing: mode)
            if description.contains(extensionBundleID) || description.contains("LiveBridgeKeyboard") {
                return true
            }
        }
        return false
    }
}
