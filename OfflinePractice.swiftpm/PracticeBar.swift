import SwiftUI

enum PracticeOption: String, CaseIterable, Identifiable {
    case mirror, counter, wide
    var id: String { rawValue }
    var title: String {
        switch self {
        case .mirror: return "镜像"
        case .counter: return "命中计数"
        case .wide: return "宽松判定"
        }
    }
    var icon: String {
        switch self {
        case .mirror: return "arrow.left.and.right"
        case .counter: return "number"
        case .wide: return "scope"
        }
    }
    var hint: String {
        switch self {
        case .mirror: return "将练习轨道移至左侧"
        case .counter: return "练习时显示已命中拍数"
        case .wide: return "命中窗口从 ±140 放宽至 ±240 毫秒"
        }
    }
}

struct PracticeBar: View {
    @Binding var enabled: Set<PracticeOption>
    @State private var page = 0
    @State private var detail: PracticeOption?
    private let pages: [[PracticeOption]] = [[.mirror, .counter], [.wide]]

    var body: some View {
        VStack(spacing: 6) {
            Text(detail == nil ? "左右滑动切页 · 长按查看说明" : "轻点收起说明").font(.caption).foregroundColor(.secondary)
            ZStack {
                if let option = detail {
                    Button { detail = nil } label: {
                        HStack {
                            icon(option)
                            Text(option.hint).font(.footnote).foregroundColor(.primary).multilineTextAlignment(.leading)
                            Spacer()
                        }.padding(.horizontal, 14).contentShape(Rectangle())
                    }
                } else {
                    TabView(selection: $page) {
                        ForEach(pages.indices, id: \.self) { index in
                            HStack(spacing: 22) {
                                ForEach(pages[index]) { option in
                                    icon(option)
                                        .gesture(LongPressGesture().exclusively(before: TapGesture()).onEnded { action in
                                            switch action {
                                            case .first: detail = option
                                            case .second:
                                                if enabled.contains(option) { enabled.remove(option) }
                                                else { enabled.insert(option) }
                                            }
                                        })
                                        .accessibilityLabel(option.title)
                                        .accessibilityValue(enabled.contains(option) ? "开启" : "关闭")
                                }
                            }.frame(maxWidth: .infinity).tag(index)
                        }
                    }.tabViewStyle(.page(indexDisplayMode: .never))
                }
            }.frame(height: 60).background(.white, in: Capsule()).clipShape(Capsule())
                .animation(.easeInOut(duration: 0.2), value: detail)
            HStack {
                ForEach(pages.indices, id: \.self) { i in
                    Circle().fill(page == i ? Color.cyan : Color.gray.opacity(0.3)).frame(width: 6, height: 6)
                }
            }
        }.padding(.horizontal, 22)
    }

    private func icon(_ option: PracticeOption) -> some View {
        Image(systemName: option.icon).font(.title3).foregroundColor(.white)
            .frame(width: 44, height: 44).background(enabled.contains(option) ? Color.cyan : Color.gray.opacity(0.62), in: Circle())
    }
}
