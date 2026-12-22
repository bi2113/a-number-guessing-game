import SwiftUI

struct ContentView: View {
    @StateObject private var game = Game()
    @AppStorage("appearance") private var appearance = 0
    @AppStorage("sound") private var sound = false
    @AppStorage("range") private var range = ""
    @AppStorage("speed") private var speed = Game.defaultSpeed

    @State private var text = ""
    @State private var showSettings = false

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Button("Clear") { game.clear(); text = "" }
                    .buttonStyle(.bordered)
                Button { showSettings = true } label: { Image(systemName: "gearshape") }
                    .buttonStyle(.bordered)
                Spacer()
            }

            Text(game.big)
                .font(.system(size: 40, weight: .bold))
                .minimumScaleFactor(0.4)
                .lineLimit(1)
            Text(game.message)
                .font(.callout)
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
                .frame(minHeight: 40)

            TriesTable(game: game)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            HStack {
                TextField("Number", text: $text)
                    .keyboardType(.numberPad)
                    .textFieldStyle(.roundedBorder)
                Button(game.running ? "Stop" : "Find") {
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),
                                                    to: nil, from: nil, for: nil)
                    game.speed = speed
                    game.playSound = sound
                    game.toggle(text: text, range: Game.parse(range) ?? 0)
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding()
        .background(Color(.systemBackground).ignoresSafeArea())
        .onAppear {
            game.speed = speed
            game.playSound = sound
            applyAppearance(appearance)
        }
        .onChange(of: appearance) { value in applyAppearance(value) }
        .sheet(isPresented: $showSettings) {
            SettingsView(appearance: appearance, sound: sound, range: range, speed: speed) { a, s, r, sp in
                appearance = a; sound = s; range = r; speed = sp
                game.speed = sp; game.playSound = s
            }
        }
    }
}
