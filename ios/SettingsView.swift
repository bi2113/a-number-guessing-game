import SwiftUI

struct SettingsView: View {
    let onSave: (Bool, Bool, String, Int) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var dark: Bool
    @State private var sound: Bool
    @State private var range: String
    @State private var speed: Double
    @State private var invalid = false

    init(dark: Bool, sound: Bool, range: String, speed: Int,
         onSave: @escaping (Bool, Bool, String, Int) -> Void) {
        _dark = State(initialValue: dark)
        _sound = State(initialValue: sound)
        _range = State(initialValue: range)
        _speed = State(initialValue: Double(speed))
        self.onSave = onSave
    }

    var body: some View {
        NavigationView {
            Form {
                Toggle("Dark mode", isOn: $dark)
                Toggle("Sound when found", isOn: $sound)

                Section(footer: Text("Any size. Higher = longer wait. Leave empty for automatic.")) {
                    HStack {
                        Text("Range: 0 -")
                        TextField("auto", text: $range)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                    }
                }

                Section(header: Text("Speed: slow to instant")) {
                    HStack {
                        Slider(value: $speed, in: 0...9, step: 1)
                        Button("Reset") { speed = Double(Game.defaultSpeed) }
                            .buttonStyle(.borderless)
                    }
                }

                if invalid {
                    Text("Range must be a whole number, or empty for automatic.")
                        .foregroundColor(.red)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Back") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { save() } }
            }
        }
    }

    private func save() {
        let trimmed = range.trimmingCharacters(in: .whitespaces)
        var stored = ""
        if !trimmed.isEmpty {
            guard let value = Game.parse(trimmed), value >= 1 else { invalid = true; return }
            stored = String(value)
        }
        onSave(dark, sound, stored, Int(speed))
        dismiss()
    }
}
