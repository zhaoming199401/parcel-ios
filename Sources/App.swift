import SwiftUI

struct Parcel: Identifiable, Codable {
    var id = UUID()
    var code: String
    var platform: String
    var company: String
    var location: String
    var note: String
    var owner: String = "我"
    var picked: Bool = false
    var date: Date = Date()
}

@main
struct ParcelApp: App {
    var body: some Scene { WindowGroup { ContentView() } }
}

struct ContentView: View {
    @State private var parcels: [Parcel] = []
    @State private var pasteText = ""
    @State private var showPaste = false
    @State private var showAdd = false
    @State private var filter = "未取"
    @State private var search = ""

    var filtered: [Parcel] {
        parcels.filter { p in
            (filter == "全部" || (filter == "未取" && !p.picked) || (filter == "已取件" && p.picked)) &&
            (search.isEmpty || p.code.contains(search) || p.platform.contains(search) || p.note.contains(search))
        }
    }
    var pending: Int { parcels.filter { !$0.picked }.count }

    var body: some View {
        NavigationView {
            VStack(spacing: 12) {
                HStack {
                    VStack(alignment: .leading) {
                        Text("待取包裹").font(.headline)
                        Text("\(pending) / \(parcels.count)").font(.largeTitle).bold()
                    }
                    Spacer()
                    VStack(alignment: .trailing) {
                        Text("已取件 \(parcels.count - pending)").foregroundColor(.secondary)
                        Text(parcels.isEmpty ? "0%" : "\(Int(Double(parcels.count-pending)/Double(parcels.count)*100))%").bold()
                    }
                }.padding(.horizontal)
                ProgressView(value: parcels.isEmpty ? 0 : Double(parcels.count-pending)/Double(parcels.count)).padding(.horizontal)
                HStack {
                    Button("粘贴导入") { showPaste = true }.buttonStyle(.borderedProminent)
                    Button("添加包裹") { showAdd = true }.buttonStyle(.bordered)
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach([("淘宝","https://www.taobao.com"),("天猫","https://www.tmall.com"),("拼多多","https://mobile.yangkeduo.com"),("京东","https://www.jd.com"),("抖音","https://www.douyin.com"),("快手","https://www.kuaishou.com"),("闲鱼","https://www.goofish.com"),("唯品会","https://www.vip.com"),("得物","https://www.dewu.com"),("菜鸟","https://www.cainiao.com"),("丰巢","https://www.fcbox.com")], id: \.0) { item in
                            Link(item.0, destination: URL(string: item.1)!).buttonStyle(.bordered)
                        }
                    }.padding(.horizontal)
                }
                Picker("", selection: $filter) {
                    Text("未取").tag("未取"); Text("已取件").tag("已取件"); Text("全部").tag("全部")
                }.pickerStyle(.segmented).padding(.horizontal)
                TextField("搜索取件码/平台/备注", text: $search).textFieldStyle(.roundedBorder).padding(.horizontal)
                List {
                    ForEach(filtered) { p in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack { Text(p.code.isEmpty ? "无取件码" : p.code).font(.system(size: 40, weight: .bold)); Spacer(); Text(p.owner + " · " + p.platform).foregroundColor(.secondary) }
                            if !p.company.isEmpty { Text(p.company).font(.subheadline) }
                            if !p.location.isEmpty { Text(p.location).font(.subheadline).foregroundColor(.secondary) }
                            if !p.note.isEmpty { Text(p.note).font(.caption).foregroundColor(.secondary) }
                        }
                        .swipeActions(edge: .trailing) {
                            Button(p.picked ? "恢复未取" : "已取") { toggle(p) }.tint(.green)
                        }
                        .swipeActions(edge: .leading) {
                            Button("删除", role: .destructive) { parcels.removeAll { $0.id == p.id }; save() }
                        }
                    }
                }
            }
            .navigationTitle("包裹取件")
            .onAppear { load() }
            .sheet(isPresented: $showPaste) {
                VStack(spacing: 12) {
                    Text("粘贴快递短信").font(.headline)
                    TextEditor(text: $pasteText).frame(height: 180).border(Color.gray.opacity(0.3))
                    Button("导入") { importText(pasteText); pasteText=""; showPaste=false }.buttonStyle(.borderedProminent)
                }.padding()
            }
            .sheet(isPresented: $showAdd) { AddView { p in parcels.insert(p, at: 0); save() } }
        }
    }

    func toggle(_ p: Parcel) {
        if let i = parcels.firstIndex(where: { $0.id == p.id }) { parcels[i].picked.toggle(); save() }
    }
    func importText(_ t: String) {
        let code = firstMatch(t, pattern: "(?:取件码|提货码|取货码)[:：\\s]*([A-Za-z0-9\\-]{4,12})") ?? firstMatch(t, pattern: "\\b(\\d{1,2}-\\d{1,2}-\\d{3,6})\\b") ?? ""
        let platforms = ["淘宝","天猫","拼多多","京东","抖音","快手","闲鱼","唯品会","得物","苏宁","菜鸟","丰巢","妈妈驿站","兔喜","邮政","美团","饿了么","小红书","1688","阿里巴巴"]
        let companies = ["中通","圆通","申通","韵达","顺丰","极兔","邮政","菜鸟","京东快递","德邦","丰网","跨越","安能","百世","丹鸟","菜鸟速递"]
        let platform = platforms.first { t.contains($0) } ?? "其他"
        let company = companies.first { t.contains($0) } ?? ""
        parcels.insert(Parcel(code: code, platform: platform, company: company, location: "", note: String(t.prefix(120))), at: 0)
        save()
    }
    func firstMatch(_ t: String, pattern: String) -> String? {
        guard let r = try? NSRegularExpression(pattern: pattern),
              let m = r.firstMatch(in: t, range: NSRange(t.startIndex..., in: t)),
              m.numberOfRanges > 1, let range = Range(m.range(at: 1), in: t) else { return nil }
        return String(t[range])
    }
    func save() {
        if let d = try? JSONEncoder().encode(parcels) { UserDefaults.standard.set(d, forKey: "parcels") }
    }
    func load() {
        if let d = UserDefaults.standard.data(forKey: "parcels"),
           let v = try? JSONDecoder().decode([Parcel].self, from: d) { parcels = v }
    }
}

struct AddView: View {
    @Environment(\.dismiss) var dismiss
    @State private var code = ""; @State private var platform = "淘宝"
    @State private var company = ""; @State private var location = ""; @State private var note = ""
    var onAdd: (Parcel) -> Void
    var body: some View {
        Form {
            TextField("取件码", text: $code)
            Picker("平台", selection: $platform) {
                ForEach(["淘宝","天猫","拼多多","京东","抖音","快手","闲鱼","唯品会","得物","菜鸟","丰巢","其他"], id: \.self) { Text($0) }
            }
            TextField("快递公司", text: $company)
            TextField("取件地点", text: $location)
            TextField("备注", text: $note)
            Button("保存") {
                onAdd(Parcel(code: code, platform: platform, company: company, location: location, note: note))
                dismiss()
            }
        }
    }
}
