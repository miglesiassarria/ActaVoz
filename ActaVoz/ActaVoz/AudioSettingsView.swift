import SwiftUI

struct AudioSettingsView: View {
    @State private var configuration = AppConfiguration.current
    @State private var devices: [AudioDevice] = []
    @State private var errorMessage: String?

    private let store = SettingsStore(fileURL: StorageLocations.production().settingsFile)
    private let driver = SystemCaptureDriver()

    var body: some View {
        Form {
            Section("Micrófono por defecto") {
                Toggle("Usar micrófono al iniciar una nota", isOn: $configuration.microphoneEnabledByDefault)
                Picker("Micrófono", selection: $configuration.defaultMicrophoneDeviceID) {
                    Text("Predeterminado del sistema").tag(String?.none)
                    ForEach(devices) { device in
                        Text(device.name).tag(Optional(device.id))
                    }
                    if let selected = configuration.defaultMicrophoneDeviceID,
                       !devices.contains(where: { $0.id == selected }) {
                        Text("Dispositivo no disponible").tag(Optional(selected))
                    }
                }
                .disabled(!configuration.microphoneEnabledByDefault)
                Button("Actualizar dispositivos") { refreshDevices() }
                Text("Se usará este micrófono al abrir Nueva nota; puedes cambiarlo en cada sesión.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Fuentes y sesión") {
                Toggle("Incluir audio del sistema al iniciar", isOn: $configuration.systemAudioEnabledByDefault)
                Picker("Idioma por defecto", selection: $configuration.defaultLanguage) {
                    ForEach(SessionLanguage.allCases, id: \.self) { language in
                        Text(language.displayName).tag(language)
                    }
                }
                Toggle("Etiquetar el micrófono como «Yo»", isOn: $configuration.labelsMicrophoneAsMeByDefault)
                Toggle("Guardar perfiles de voz al confirmar nombres", isOn: $configuration.savesVoiceProfilesByDefault)
            }

            Section("Audio conservado") {
                Picker("Conservación", selection: $configuration.audioRetentionPolicy) {
                    ForEach(AudioRetentionPolicy.allCases, id: \.self) { policy in
                        Text(policy.displayName).tag(policy)
                    }
                }
                Text("Estos valores se aplican a las nuevas notas; la sesión puede cambiarlos antes de empezar.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if let errorMessage {
                Section {
                    Text(errorMessage).foregroundStyle(.orange)
                }
            }
        }
        .formStyle(.grouped)
        .task {
            load()
            refreshDevices()
        }
        .onChange(of: configuration) { _, newValue in
            save(newValue)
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
