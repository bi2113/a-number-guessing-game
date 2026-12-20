import SwiftUI

struct ContentView: View {
    @StateObject private var game = Game()
    @AppStorage("dark") private var dark = false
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

            ScrollViewReader { proxy in
                List(0..<game.rows, id: \.self) { index in
                    let item = game.row(index)
                    HStack {
                        Text(Game.format(item.number)).foregroundColor(.secondary)
                        Spacer()
                        Text(Game.format(item.guess))
                    }
                    .font(.system(.footnote, design: .monospaced))
                    .listRowBackground(item.guess == game.targetValue && !game.running
                                       ? Color.green.opacity(0.4) : Color.clear)
                }
                .listStyle(.plain)
                .onChange(of: game.rows) { rows in
                    if rows > 0 { proxy.scrollTo(rows - 1, anchor: .bottom) }
                }
            }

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
        .preferredColorScheme(dark ? .dark : nil)
        .onAppear { game.speed = speed; game.playSound = sound }
        .sheet(isPresented: $showSettings) {
            SettingsView(dark: dark, sound: sound, range: range, speed: speed) { d, s, r, sp in
                dark = d; sound = s; range = r; speed = sp
                game.speed = sp; game.playSound = s
            }
            .preferredColorScheme(dark ? .dark : nil)
        }
    }
}
