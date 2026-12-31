import SwiftUI
import AVFoundation
import Combine

@main
struct PracticeApp: App {
    var body: some Scene { WindowGroup { PracticeScreen() } }
}

private struct Round {
    let start = ProcessInfo.processInfo.systemUptime + 1.5
    var hits = Set<Int>()
    var points = 0
    func beat(at time: Double) -> Double { (time - start) / 0.6 }
}

private struct PracticeScreen: View {
    @Environment(\.scenePhase) private var phase
    @State private var expanded = false
    @State private var speed = 6
    @State private var volume = 80
    @State private var offset = 0
    @State private var enabled: Set<PracticeOption> = []
    @State private var round: Round?
    @State private var lastScore: Int?
    @State private var sound: AVAudioPlayer?
    private let clock = Timer.publish(every: 1.0 / 60, on: .main, in: .common).autoconnect()
    @State private var now = ProcessInfo.processInfo.systemUptime
    private let blue = Color(red: 0, green: 0.69, blue: 0.88)

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 14) {
                HStack(spacing: 6) {
                    dial("流速", $speed, 1...12, 1, "")
                    dial("音量", $volume, 0...100, 5, "%")
                    dial("偏移", $offset, -200...200, 5, "ms")
                    VStack(spacing: 10) {
                        Text("离线练习").font(.headline)
                        Text("100 BPM · 8 拍").font(.caption)
                        Button(round == nil ? "开始" : "停止") {
                            withAnimation(.easeInOut(duration: 0.28)) { expanded = false }
                            now = ProcessInfo.processInfo.systemUptime
                            round = round == nil ? Round() : nil
                        }.buttonStyle(.borderedProminent).buttonBorderShape(.capsule)
                    }.frame(maxWidth: .infinity)
                }
                Divider()
                Button {
                    withAnimation(.easeInOut(duration: 0.28)) { expanded.toggle() }
                } label: {
                    HStack {
                        Text("Mod 设置").bold()
                        Image(systemName: "chevron.down").rotationEffect(.degrees(expanded ? 180 : 0))
                    }.frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
                }.disabled(round != nil)
            }.padding(.horizontal, 12).padding(.top, 8)
            if expanded {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        Text("练习选项").font(.headline)
                        ForEach(PracticeOption.allCases) { option in
                            Toggle(isOn: Binding(get: { enabled.contains(option) }, set: { on in
                                if on { enabled.insert(option) } else { enabled.remove(option) }
                            })) {
                                VStack(alignment: .leading) {
                                    Text(option.title)
                                    Text(option.hint).font(.caption).foregroundColor(.secondary)
                                }
                            }
                        }
                        Divider()
                        result
                        Text("只保留本次运行中最近一次完成的练习。中途停止不覆盖记录。")
                            .font(.footnote).foregroundColor(.secondary)
                    }.padding(22)
                }.transition(.move(edge: .top).combined(with: .opacity))
            }
            if !expanded {
                VStack(spacing: 10) {
                    if round == nil {
                        PracticeBar(enabled: $enabled)
                        result
                    }
                    GeometryReader { geo in
                        let beat = round?.beat(at: now) ?? 0
                        let target = geo.size.height * 0.78
                        let x = geo.size.width * (enabled.contains(.mirror) ? 0.35 : 0.65)
                        ZStack {
                            Rectangle().fill(.gray.opacity(0.45)).frame(width: 2).position(x: x, y: geo.size.height / 2)
                            Circle().stroke(.gray, lineWidth: 3).frame(width: 46, height: 46).position(x: x, y: target)
                            ForEach(0..<8, id: \.self) { index in
                                if let active = round, !active.hits.contains(index) {
                                    Circle().fill(blue).frame(width: 32, height: 32)
                                        .position(x: x, y: target + CGFloat(beat - Double(index)) * CGFloat(speed) * 22)
                                }
                            }
                            if enabled.contains(.counter), let active = round {
                                Text("命中 \(active.hits.count) / 8").frame(maxHeight: .infinity, alignment: .top)
                            }
                        }.frame(width: geo.size.width, height: geo.size.height).clipped()
                    }
                    Text(round == nil ? "开始后，音符到达圆圈时轻点蓝色区域" : "轻点任意蓝色区域").font(.footnote)
                }.padding(.vertical).frame(maxWidth: .infinity).background(blue.opacity(0.10))
                    .contentShape(Rectangle()).onTapGesture { tap() }.transition(.move(edge: .bottom))
            }
        }.background(Color.white.ignoresSafeArea()).preferredColorScheme(.light).tint(blue)
        .onReceive(clock) { _ in
            guard let active = round else { return }
            now = ProcessInfo.processInfo.systemUptime
            if active.beat(at: now) >= 8 {
                lastScore = active.points
                round = nil
            }
        }.onChange(of: phase) { if $0 != .active { round = nil } }
        .onAppear { sound = Self.clickSound() }
    }

    private var result: some View {
        Text("最近结算：" + (lastScore.map { "\($0) / 800" } ?? "暂无")).monospacedDigit()
    }

    private func dial(_ title: String, _ value: Binding<Int>, _ range: ClosedRange<Int>, _ step: Int, _ suffix: String) -> some View {
        VStack(spacing: 4) {
            VStack {
                Button { value.wrappedValue = min(range.upperBound, value.wrappedValue + step) } label: {
                    Image(systemName: "plus").frame(width: 44, height: 40)
                }.accessibilityLabel("增加" + title)
                Text("\(value.wrappedValue)" + suffix).font(.headline).lineLimit(1).minimumScaleFactor(0.65)
                Button { value.wrappedValue = max(range.lowerBound, value.wrappedValue - step) } label: {
                    Image(systemName: "minus").frame(width: 44, height: 40)
                }.accessibilityLabel("减少" + title)
            }.frame(maxWidth: .infinity).background(blue.opacity(0.08), in: RoundedRectangle(cornerRadius: 18))
            Text(title).font(.caption)
        }.frame(maxWidth: 76).disabled(round != nil)
    }

    private func tap() {
        guard var active = round else { return }
        let beat = active.beat(at: ProcessInfo.processInfo.systemUptime - Double(offset) / 1000)
        let index = Int(beat.rounded())
        let error = abs(beat - Double(index)) * 600
        guard (0..<8).contains(index), error <= (enabled.contains(.wide) ? 240 : 140), active.hits.insert(index).inserted else { return }
        active.points += error <= 65 ? 100 : 50
        round = active
        sound?.volume = Float(volume) / 100
        sound?.currentTime = 0
        sound?.play()
    }

    private static func clickSound() -> AVAudioPlayer? {
        // 短促衰减噪声作为触击反馈，无需外部音频资源。
        var data = Data([82,73,70,70,36,2,0,0,87,65,86,69,102,109,116,32,16,0,0,0,1,0,1,0,128,62,0,0,128,62,0,0,1,0,8,0,100,97,116,97,0,2,0,0])
        for i in 0..<512 { data.append(UInt8(128 + Int.random(in: -96...96) * (512 - i) / 512)) }
        return try? AVAudioPlayer(data: data)
    }
}
