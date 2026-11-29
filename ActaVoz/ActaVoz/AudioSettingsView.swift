import AppKit
import SwiftUI

struct AudioSettingsView: View {
    @State private var configuration = AppConfiguration.current
    @State private var devices: [AudioDevice] = []
    @State private var errorMessage: String?

    private let store = SettingsStore(fileURL: StorageLocations.production().settingsFile)
    private let driver = SystemCaptureDriver()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                section("Micrófono por defecto") {
                    Toggle("Usar micrófono al iniciar una nota", isOn: $configuration.microphoneEnabledByDefault)
                        .toggleStyle(.switch)
                    Divider()
                    HStack {
                        Text("Micrófono")
                        Spacer()
                        Picker("", selection: $configuration.defaultMicrophoneDeviceID) {
                            Text("Predeterminado del sistema").tag(String?.none)
                            ForEach(devices) { device in
                                Text(device.name).tag(Optional(device.id))
                            }
                            if let selected = configuration.defaultMicrophoneDeviceID,
                               !devices.contains(where: { $0.id == selected }) {
                                Text("Dispositivo no disponible").tag(Optional(selected))
                            }
                        }
                        .labelsHidden()
                        .frame(width: 220)
                    }
                    .disabled(!configuration.microphoneEnabledByDefault)
                    Button("Actualizar dispositivos") { refreshDevices() }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    Text("Se usará este micrófono al abrir Nueva nota; puedes cambiarlo en cada sesión.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                section("Fuentes y sesión") {
                    Toggle("Incluir audio del sistema al iniciar", isOn: $configuration.systemAudioEnabledByDefault)
                        .toggleStyle(.switch)
                    Divider()
                    HStack {
                        Text("Idioma por defecto")
                        Spacer()
                        Picker("", selection: $configuration.defaultLanguage) {
                            ForEach(SessionLanguage.allCases, id: \.self) { language in
                                Text(language.displayName).tag(language)
                            }
                        }
                        .labelsHidden()
                        .frame(width: 220)
                    }
                    Divider()
                    Toggle("Etiquetar el micrófono como «Yo»", isOn: $configuration.labelsMicrophoneAsMeByDefault)
                        .toggleStyle(.switch)
                    Toggle("Guardar perfiles de voz al confirmar nombres", isOn: $configuration.savesVoiceProfilesByDefault)
                        .toggleStyle(.switch)
                }

                section("Audio conservado") {
                    HStack {
                        Text("Conservación")
                        Spacer()
                        Picker("", selection: $configuration.audioRetentionPolicy) {
                            ForEach(AudioRetentionPolicy.allCases, id: \.self) { policy in
                                Text(policy.displayName).tag(policy)
                            }
                        }
                        .labelsHidden()
                        .frame(width: 220)
                    }
                    Text("Estos valores se aplican a las nuevas notas; la sesión puede cambiarlos antes de empezar.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if let errorMessage {
                    Text(errorMessage)
                        .foregroundStyle(.orange)
                        .font(.callout)
                }
            }
            .padding(20)
        }
        .scrollIndicators(.never)
        .task {
            load()
            refreshDevices()
        }
        .onChange(of: configuration) { _, newValue in
            save(newValue)
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .padding(.horizontal, 4)
            VStack(alignment: .leading, spacing: 10) {
                content()
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color(nsColor: .controlBackgroundColor))
            )
        }
    }

    private func load() {
        do {
            configuration = try store.load()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func save(_ value: AppConfiguration) {
        do {
            try store.save(value)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func refreshDevices() {
        devices = driver.availability().devices
    }
}
