import SwiftUI

struct SettingsRootView: View {
    var body: some View {
        TabView {
            AudioSettingsView()
                .tabItem { Label("Audio", systemImage: "mic") }
            ProfilesSettingsView()
                .tabItem { Label("Perfiles", systemImage: "person.wave.2") }
            ProvidersSettingsView()
                .tabItem { Label("Proveedores", systemImage: "network") }
            TemplatesSettingsView()
                .tabItem { Label("Plantillas", systemImage: "doc.text") }
        }
        .frame(width: 620, height: 520)
    }
}

struct ProvidersSettingsView: View {
    @State private var configuration = ProviderConfiguration()
    @State private var selectedID: String?
    @State private var editing: ProviderConnection?
    @State private var editingSecret = ""
    @State private var errorMessage: String?
    @State private var testMessage: String?
    @State private var testing = false
    @State private var showingEditor = false

    private let store = ProviderConfigurationStore(fileURL: StorageLocations.production().providersFile)
    private let secrets: any SecretStore = FileSecretStore()

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Proveedores de modelos")
                .font(.title2.bold())
            Text("Las claves se guardan en proveedores.secretos.json, dentro de la configuración de ActaVoz: texto plano con permisos 600. OAuth de terceros no está disponible.")
                .font(.callout)
                .foregroundStyle(.secondary)

            HStack {
                Picker("Conexión activa", selection: activeBinding) {
                    Text("Sin proveedor").tag(String?.none)
                    ForEach(configuration.connections) { connection in
                        Text(connection.name).tag(Optional(connection.id))
                    }
                }
                .frame(maxWidth: 320)
                Button("Añadir conexión") {
                    editing = ProviderConnection(name: "", kind: .openAI)
                    editingSecret = ""
                    showingEditor = true
                }
            }

            if configuration.connections.isEmpty {
                ContentUnavailableView("Sin conexiones", systemImage: "network.slash", description: Text("Añade OpenAI, Claude, Ollama, OpenCode Go o un proveedor compatible."))
                    .frame(minHeight: 160)
            } else {
                List(selection: $selectedID) {
                    ForEach(configuration.connections) { connection in
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Text(connection.name).font(.headline)
                                Text(connection.kind.displayName).font(.caption).foregroundStyle(.secondary)
                                if connection.id == configuration.activeConnectionID {
                                    Text("Activa").font(.caption.bold()).foregroundStyle(.green)
                                }
                            }
                            Text("\(connection.baseURL) · \(connection.defaultModel)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .tag(connection.id)
                    }
                    .onDelete(perform: delete)
                }
                .frame(minHeight: 150)
                .scrollIndicators(.never)
            }

            HStack {
                Button("Editar") { beginEdit() }
                    .disabled(selectedID == nil)
                Button("Eliminar") {
                    if let selectedID { removeConnection(selectedID) }
                }
                .disabled(selectedID == nil)
                Button(testing ? "Comprobando…" : "Comprobar conexión") { Task { await testConnection() } }
                    .disabled(testing || configuration.activeConnection == nil)
                Spacer()
                Button("Actualizar") { load() }
            }

            if let testMessage {
                Text(testMessage).font(.callout).foregroundStyle(testMessage.hasPrefix("OK") ? .green : .orange)
            }

            Divider()
            Text("Modelos por función").font(.headline)
            Text("El principal se usa para nombres y como respaldo. Puedes asignar otro a preguntas y resúmenes.")
                .font(.caption)
                .foregroundStyle(.secondary)
            modelPicker("Preguntas", selection: $configuration.chatModel)
            modelPicker("Resúmenes", selection: $configuration.summaryModel)
        }
        .padding(22)
        .task { load() }
        .sheet(isPresented: $showingEditor) {
            ProviderEditor(
                connection: editing ?? ProviderConnection(name: "", kind: .openAI),
                secret: $editingSecret,
                isNew: editing?.name.isEmpty ?? true,
                onCancel: { showingEditor = false },
                onSave: { connection in save(connection) }
            )
        }
        .alert("No se pudo completar", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("Entendido", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var activeBinding: Binding<String?> {
        Binding(
            get: { configuration.activeConnectionID },
            set: { value in
                configuration.activeConnectionID = value
                persist()
            }
        )
    }

    private func modelPicker(_ title: String, selection: Binding<ModelSelection?>) -> some View {
        HStack {
            Picker(title, selection: selection) {
                Text("Principal").tag(ModelSelection?.none)
                ForEach(configuration.connections) { connection in
                    ForEach(connection.models.isEmpty ? [connection.defaultModel] : connection.models, id: \.self) { model in
                        Text("\(connection.name): \(model)")
                            .tag(Optional(ModelSelection(connectionID: connection.id, model: model)))
                    }
                }
            }
        }
    }

    private func load() {
        do {
            configuration = try store.load()
            selectedID = configuration.connections.first?.id
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func persist() {
        do { try store.save(configuration) }
        catch { errorMessage = error.localizedDescription }
    }

    private func beginEdit() {
        guard let selectedID,
              let connection = configuration.connections.first(where: { $0.id == selectedID }) else { return }
        editing = connection
        editingSecret = (try? secrets.secret(for: connection.id)) ?? ""
        showingEditor = true
    }

    private func save(_ connection: ProviderConnection) {
        if let index = configuration.connections.firstIndex(where: { $0.id == connection.id }) {
            configuration.connections[index] = connection
        } else {
            configuration.connections.append(connection)
            if configuration.activeConnectionID == nil { configuration.activeConnectionID = connection.id }
        }
        if !editingSecret.isEmpty {
            do { try secrets.set(editingSecret, for: connection.id) }
            catch { errorMessage = error.localizedDescription }
        } else if !connection.kind.requiresKey {
            try? secrets.delete(account: connection.id)
        } else {
            try? secrets.delete(account: connection.id)
        }
        persist()
        showingEditor = false
        selectedID = connection.id
    }

    private func delete(_ offsets: IndexSet) {
        for index in offsets {
            removeConnection(configuration.connections[index].id)
        }
    }

    private func removeConnection(_ id: String) {
        configuration.connections.removeAll { $0.id == id }
        if configuration.activeConnectionID == id { configuration.activeConnectionID = configuration.connections.first?.id }
        try? secrets.delete(account: id)
        persist()
        selectedID = configuration.connections.first?.id
    }

    private func testConnection() async {
        guard let connection = configuration.activeConnection else { return }
        testing = true
        defer { testing = false }
        do {
            let client = try ProviderFactory.make(connection: connection, store: secrets)
            try await client.check()
            testMessage = "OK: conexión correcta con \(connection.name)."
        } catch {
            testMessage = "Error: \(error.localizedDescription)"
        }
    }
}

private struct ProviderEditor: View {
    @State var connection: ProviderConnection
    @Binding var secret: String
    var isNew: Bool = false
    var onCancel: () -> Void
    var onSave: (ProviderConnection) -> Void

    @State private var detectedModels: [String] = []
    @State private var filter = ""
    @State private var isDetecting = false
    @State private var detectionError: String?
    @State private var didAttemptDetection = false
    @State private var detectionTask: Task<Void, Never>?

    private var allowsEditableURL: Bool { connection.kind == .generic || connection.kind == .ollama }
    private var isGeneric: Bool { connection.kind == .generic }
    private var requiresKey: Bool { connection.kind.requiresKey }

    private var filteredModels: [String] {
        let term = filter.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { return detectedModels }
        return detectedModels.filter { $0.localizedCaseInsensitiveContains(term) }
    }

    private var canSave: Bool {
        !connection.baseURL.trimmingCharacters(in: .whitespaces).isEmpty &&
        !connection.defaultModel.isEmpty &&
        (!requiresKey || !secret.isEmpty)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(isNew ? "Añadir proveedor" : "Editar proveedor")
                .font(.title3.bold())
            Text("Elige el proveedor. La URL se rellena automáticamente y los modelos se detectan al introducir la clave.")
                .font(.callout)
                .foregroundStyle(.secondary)

            Picker("Proveedor", selection: kindBinding) {
                ForEach(ProviderKind.allCases) { kind in
                    Text(kind.displayName).tag(kind)
                }
            }

            if allowsEditableURL {
                TextField("URL base", text: $connection.baseURL, prompt: Text(isGeneric ? "https://tu-servidor/v1" : "http://127.0.0.1:11434"))
                Text(isGeneric ? "El proveedor genérico necesita una URL compatible con OpenAI." : "Puedes cambiar la dirección o el puerto de tu Ollama.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                LabeledContent("URL") {
                    Text(connection.baseURL).foregroundStyle(.secondary).textSelection(.enabled)
                }
            }

            if requiresKey {
                SecureField("Clave API", text: $secret)
                    .textContentType(.password)
            } else {
                Text("Ollama local no requiere clave.").font(.caption).foregroundStyle(.secondary)
            }

            HStack(spacing: 10) {
                Button(isDetecting ? "Detectando…" : "Detectar modelos") {
                    Task { await detectModels() }
                }
                .disabled(isDetecting || (requiresKey && secret.isEmpty))
                if isDetecting { ProgressView().controlSize(.small) }
                Spacer()
            }

            if let detectionError {
                Text(detectionError).font(.callout).foregroundStyle(.orange)
            } else if didAttemptDetection && !isDetecting && detectedModels.isEmpty {
                Text("No se encontraron modelos. Revisa la clave y la conexión.").font(.callout).foregroundStyle(.orange)
            }

            if !detectedModels.isEmpty {
                TextField("Filtrar modelos", text: $filter)
                Picker("Modelo principal", selection: $connection.defaultModel) {
                    ForEach(filteredModels, id: \.self) { model in
                        Text(model).tag(model)
                    }
                    if !connection.defaultModel.isEmpty && !filteredModels.contains(connection.defaultModel) && filter.isEmpty {
                        Text(connection.defaultModel).tag(connection.defaultModel)
                    }
                }
                Text("Selecciona el modelo que se usará por defecto.").font(.caption).foregroundStyle(.secondary)
            }

            HStack {
                Spacer()
                Button("Cancelar", action: onCancel)
                Button("Guardar") {
                    if connection.name.trimmingCharacters(in: .whitespaces).isEmpty {
                        connection.name = connection.kind.displayName
                    }
                    if connection.models.isEmpty { connection.models = detectedModels }
                    onSave(connection)
                }
                .keyboardShortcut(.defaultAction)
                .disabled(!canSave)
            }
        }
        .padding(22)
        .frame(width: 520)
        .onAppear {
            if connection.name.isEmpty { connection.name = connection.kind.displayName }
            detectedModels = connection.models
            if detectedModels.isEmpty { scheduleDetection() }
        }
        .onChange(of: secret) { _, _ in scheduleDetection() }
        .onChange(of: connection.baseURL) { _, _ in
            if allowsEditableURL { scheduleDetection() }
        }
        .onDisappear { detectionTask?.cancel() }
    }

    private var kindBinding: Binding<ProviderKind> {
        Binding(
            get: { connection.kind },
            set: { newKind in
                let oldName = connection.kind.displayName
                connection.kind = newKind
                connection.baseURL = newKind.defaultBaseURL
                connection.models = []
                connection.defaultModel = ""
                detectedModels = []
                detectionError = nil
                didAttemptDetection = false
                if connection.name.isEmpty || connection.name == oldName {
                    connection.name = newKind.displayName
                }
                scheduleDetection()
            }
        )
    }

    private func scheduleDetection() {
        detectionTask?.cancel()
        guard !connection.baseURL.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        guard !isDetecting else { return }
        guard !requiresKey || !secret.isEmpty else { return }
        detectionTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 800_000_000)
            guard !Task.isCancelled else { return }
            await detectModels()
        }
    }

    private func detectModels() async {
        let baseURL = connection.baseURL.trimmingCharacters(in: .whitespaces)
        guard !baseURL.isEmpty else {
            detectionError = "Introduce una URL válida."
            return
        }
        guard !requiresKey || !secret.isEmpty else {
            detectionError = "Introduce la clave para detectar los modelos."
            return
        }
        isDetecting = true
        detectionError = nil
        didAttemptDetection = true
        defer { isDetecting = false }

        var candidate = connection
        candidate.baseURL = baseURL
        let client = ProviderHTTPClient(
            connection: candidate,
            secret: secret.isEmpty ? nil : secret,
            transport: URLSessionTransport()
        )
        do {
            let models = try await client.listModels()
            detectedModels = models
            connection.models = models
            if !models.contains(connection.defaultModel) {
                connection.defaultModel = models.first ?? ""
            }
            if models.isEmpty {
                detectionError = "El proveedor no devolvió modelos."
            }
        } catch {
            detectionError = error.localizedDescription
            if detectedModels.isEmpty { connection.defaultModel = "" }
        }
    }
}
