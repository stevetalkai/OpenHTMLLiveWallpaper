import SwiftUI

struct Preview: NSViewControllerRepresentable {
    let item: Wallpaper
    let studio: Studio
    func makeNSViewController(context: Context) -> PlayerController {
        let controller = PlayerController(item)
        controller.onResult = { [weak studio] ok in studio?.previewed(item, success: ok) }
        studio.preview = controller
        return controller
    }
    func updateNSViewController(_ controller: PlayerController, context: Context) {}
    static func dismantleNSViewController(_ controller: PlayerController, coordinator: ()) { controller.shutDown() }
}

struct StudioView: View {
    @ObservedObject var studio: Studio
    private let mint = Color(red: 0.44, green: 0.91, blue: 0.81)
    private let background = Color(red: 0.043, green: 0.067, blue: 0.125)

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 46, height: 46)
                VStack(alignment: .leading, spacing: 3) {
                    Text(text("title")).font(.system(size: 20, weight: .semibold))
                    Text(text("tagline")).foregroundStyle(.secondary)
                }
                Spacer()
                Button { studio.choose() } label: {
                    Label(text("choose"), systemImage: "folder").padding(.vertical, 4)
                }.controlSize(.large).keyboardShortcut("o").disabled(studio.busy)
            }
            ZStack {
                Color.black
                if let item = studio.selection {
                    Preview(item: item, studio: studio).id(item.id)
                }
                if !studio.ready && studio.issue == nil { ProgressView().controlSize(.small) }
            }
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(.white.opacity(0.13)))
            .frame(maxWidth: .infinity, minHeight: 190, maxHeight: .infinity)
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(studio.selection?.name ?? "").font(.title3.bold()).lineLimit(1).truncationMode(.middle)
                    HStack(spacing: 6) {
                        Circle().fill(studio.active == nil ? Color.gray : mint).frame(width: 7, height: 7)
                        Text(studio.active.map { String(format: text("playing"), $0.name) } ?? text("preview"))
                            .font(.callout).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
                    }
                }
                Spacer()
                if studio.active != nil && studio.selection != studio.active {
                    Button(text("cancel")) { studio.cancel() }.disabled(studio.busy)
                }
                if studio.active != nil {
                    Button(text("stop")) { studio.stop() }.disabled(studio.busy)
                }
                Button { studio.apply() } label: {
                    Text(text("apply")).fontWeight(.semibold).foregroundStyle(background)
                        .padding(.horizontal, 18).padding(.vertical, 10)
                        .background(mint, in: RoundedRectangle(cornerRadius: 10))
                }.buttonStyle(.plain)
                    .opacity(canApply ? 1 : 0.48).disabled(!canApply)
            }
            Divider()
            HStack {
                Button { studio.sample() } label: { Label(text("sample.button"), systemImage: "moon.stars") }
                    .disabled(studio.busy || studio.selection?.isSample == true)
                if studio.hasImport {
                    Button { studio.previous() } label: { Label(text("previous"), systemImage: "clock") }
                        .disabled(studio.busy)
                }
                Spacer()
                Button { studio.copyPrompt() } label: {
                    Label(text(studio.copied ? "copied" : "prompt"), systemImage: studio.copied ? "checkmark" : "doc.on.doc")
                }.foregroundStyle(mint)
            }.buttonStyle(.borderless)
            Text(text("privacy")).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .padding(24).frame(minWidth: 570, minHeight: 482)
        .background(background).preferredColorScheme(.dark)
        .alert(text("error.title"), isPresented: Binding(get: { studio.issue != nil }, set: { if !$0 { studio.issue = nil } })) {
            Button(text("ok")) { studio.issue = nil; if !studio.ready { studio.cancel() } }
        } message: { Text(studio.issue ?? "") }
    }
    private var canApply: Bool { studio.ready && !studio.busy && studio.selection != studio.active }
}
