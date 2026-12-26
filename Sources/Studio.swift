import SwiftUI

private func pickerAccent(_ scheme: ColorScheme) -> Color {
    scheme == .dark ? Color(red:0.74,green:0.69,blue:1) : Color(red:0.31,green:0.22,blue:0.78)
}

private extension View {
    @ViewBuilder func tileGlass(_ shape:RoundedRectangle, tint:Color?, solid:Bool) -> some View {
        if solid {
            background(Color(nsColor:.controlBackgroundColor),in:shape)
        } else if #available(macOS 26.0, *) {
            glassEffect(.regular.tint(tint).interactive(),in:shape)
        } else {
            background(.thinMaterial,in:shape)
                .background(tint ?? .clear,in:shape)
        }
    }
}

private struct PalTile: View {
    let pal: Pal
    let selected: Bool
    let choose: () -> Void
    @State private var hovered = false
    @State private var start = Date()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var scheme
    private var accent: Color { pickerAccent(scheme) }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius:15,style:.continuous)
        let tint:Color? = selected ? accent.opacity(0.22) : scheme == .dark ? Color.white.opacity(0.055):nil
        Button(action:choose) {
            VStack(spacing:0) {
                TimelineView(.animation(minimumInterval:1/30,paused:!hovered || reduceMotion)) { context in
                    let t = hovered && !reduceMotion ? max(0,context.date.timeIntervalSince(start)) : 0
                    Canvas { canvas,size in
                        canvas.withCGContext { c in
                            let p = Pen(c)
                            let angle = 0.48 + 0.28*sin(t*2.3)
                            let pose = Pose.sample(.idle,(0.2+t/3).truncatingRemainder(dividingBy:1),angle:angle)
                            let scale = 0.69
                            p.group(Double(size.width)/2,Double(size.height)/2+6,0,scale,scale) { pal.draw(p,pose) }
                        }
                    }
                }.frame(height:63)
                Text(pal.name)
                    .font(.system(size:11,weight:.semibold,design:.rounded))
                    .foregroundStyle(selected ? accent:Color.primary)
                    .lineLimit(1).minimumScaleFactor(0.78)
                    .padding(.bottom,8)
            }
            .frame(maxWidth:.infinity)
            .background(shape.fill(Color.white.opacity(scheme == .dark ? 0.07:0.045)))
            .overlay(shape.strokeBorder(selected ? accent : hovered ? accent.opacity(0.45):.clear,lineWidth:1.6))
            .overlay(alignment:.topTrailing) {
                if selected {
                    Image(systemName:"checkmark.circle.fill")
                        .font(.system(size:12,weight:.semibold)).foregroundStyle(accent)
                        .padding(5)
                }
            }
            .tileGlass(shape,tint:tint,solid:reduceTransparency)
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .onHover { inside in
            if inside { start = Date() }
            hovered = inside
        }
        .accessibilityLabel(pal.name)
        .accessibilityAddTraits(selected ? .isSelected:[])
    }
}

struct PalPicker: View {
    static let size = NSSize(width:374,height:436)
    @ObservedObject var desktop: Desktop
    @State private var copied = false
    @State private var copyFailed = false
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    private var accent: Color { pickerAccent(scheme) }

    private var tiles: some View {
        LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:8),count:3),spacing:8) {
            ForEach(desktop.pets.indices,id:\.self) { i in
                PalTile(pal:desktop.pets[i],selected:i==desktop.index) {
                    if i != desktop.index { desktop.index = i }
                }
            }
        }
    }

    @ViewBuilder private var grid: some View {
        if #available(macOS 26.0, *) {
            GlassEffectContainer(spacing:3) { tiles }
        } else { tiles }
    }

    var body: some View {
        VStack(spacing:0) {
            HStack(spacing:7) {
                Image(systemName:"pawprint.fill").foregroundStyle(accent).font(.system(size:16))
                Text("Pawsy").font(.system(size:17,weight:.bold,design:.rounded))
                Spacer()
                Button {
                    copied = CustomPals.copyPrompt()
                    copyFailed = !copied
                } label: {
                    Label(copied ? "Prompt copied" : copyFailed ? "Retry" : "Add",
                          systemImage:copied ? "checkmark" : "plus")
                        .font(.system(size:12,weight:.semibold,design:.rounded))
                        .padding(.horizontal,4)
                }
                .buttonStyle(.bordered).buttonBorderShape(.capsule)
                .help("Copy a prompt for your coding agent to create a custom pal")
                .accessibilityLabel(copied ? "Prompt copied" : "Add a pal by copying an agent prompt")
                .task(id:copied) {
                    guard copied else { return }
                    try? await Task.sleep(for:.seconds(2))
                    if !Task.isCancelled { copied = false }
                }
            }.frame(height:24).padding(.top,12).padding(.bottom,10)
            if desktop.pets.count > 9 {
                ScrollView { grid.padding(.vertical,2) }
            } else { grid }
            Spacer(minLength:10)
            Divider()
            HStack(spacing:8) {
                Text("Size")
                Slider(value:Binding(get:{ desktop.size },set:{ desktop.size = $0.rounded() }),in:28...100)
                    .frame(maxWidth:.infinity)
                    .accessibilityLabel("Pal size")
                    .accessibilityValue("\(Int(desktop.size)) points")
                Text("\(Int(desktop.size)) pt")
                    .monospacedDigit().foregroundStyle(.secondary)
                    .lineLimit(1).frame(width:49,alignment:.leading)
                Spacer()
            }.frame(height:40)
            HStack(spacing:8) {
                Toggle("Click feedback",isOn:$desktop.clickFeedback)
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .help("Show a tiny spark where your pal taps.")
                Spacer()
                Text("Pointer")
                Picker("Pointer",selection:$desktop.pointerMode) {
                    Text("Disabled").tag(PointerMode.disabled)
                    Text("Normal").tag(PointerMode.normal)
                    Text("Dot").tag(PointerMode.dot)
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .controlSize(.regular)
                .frame(width:112)
                .help("Disabled shows the pal alone. Normal keeps the Mac cursor. Dot marks the click point.")
            }.frame(height:52)
        }
        .font(.system(size:13,weight:.semibold,design:.rounded))
        .controlSize(.small)
        .padding(.horizontal,16)
        .frame(width:Self.size.width,height:Self.size.height)
        .background {
            // Keep the popover's native backdrop visible through the controls.
            if reduceTransparency {
                Color(nsColor:.windowBackgroundColor)
            } else {
                LinearGradient(colors:[accent.opacity(0.10),.clear,.cyan.opacity(0.055)],
                               startPoint:.topLeading,endPoint:.bottomTrailing)
            }
        }
        .ignoresSafeArea()
        .onExitCommand { desktop.closePicker() }
        .tint(accent)
    }
}
