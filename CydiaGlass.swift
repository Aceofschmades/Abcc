// Cydia-style interface mock-up. Nothing is really installed. Requires iOS 26+.
import SwiftUI

struct Package: Identifiable, Hashable {
    let id = UUID()
    let name: String, author: String, section: String, info: String, symbol: String
    let color: Color
}

let packages = [
    Package(name: "Activator", author: "Ryan Petrich", section: "System", info: "Assign gestures and buttons to actions.", symbol: "hand.tap.fill", color: .blue),
    Package(name: "Filza File Manager", author: "TIGI Software", section: "Utilities", info: "Browse and edit the file system.", symbol: "folder.fill", color: .orange),
    Package(name: "SnowBoard", author: "SparkDev", section: "Themes", info: "Apply custom themes to your device.", symbol: "snowflake", color: .cyan),
    Package(name: "OpenSSH", author: "OpenBSD", section: "Networking", info: "Secure remote access from a computer.", symbol: "terminal.fill", color: .gray),
    Package(name: "PreferenceLoader", author: "Dustin Howett", section: "System", info: "Adds tweak settings to the Settings app.", symbol: "slider.horizontal.3", color: .purple)
]

@Observable final class Store { var installed: Set<Package> = [] }

@main struct CydiaGlassApp: App {
    @State private var store = Store()
    var body: some Scene { WindowGroup { RootView().environment(store).tint(.brown) } }
}

struct RootView: View {
    @Environment(Store.self) private var store
    @State private var query = ""
    var body: some View {
        TabView {
            Tab("Cydia", systemImage: "shippingbox.fill") { HomeView() }
            Tab("Sources", systemImage: "globe") { SourcesView() }
            Tab("Changes", systemImage: "clock.fill") {
                PackageList(title: "Changes", items: packages)
            }
            Tab("Installed", systemImage: "square.and.arrow.down.fill") {
                PackageList(title: "Installed", items: packages.filter(store.installed.contains))
            }
            Tab(role: .search) {
                PackageList(title: "Search", items: query.isEmpty ? packages :
                    packages.filter { $0.name.localizedCaseInsensitiveContains(query) })
                    .searchable(text: $query)
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
    }
}

struct Backdrop: View {
    var body: some View {
        LinearGradient(colors: [.brown.opacity(0.55), .orange.opacity(0.25), .blue.opacity(0.2)],
                       startPoint: .top, endPoint: .bottom).ignoresSafeArea()
    }
}

struct Icon: View {
    let package: Package
    var size: CGFloat = 44
    var body: some View {
        Image(systemName: package.symbol)
            .font(.system(size: size * 0.45))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(package.color.gradient, in: .rect(cornerRadius: size * 0.25))
    }
}

struct HomeView: View {
    let shortcuts = [("Featured", "star.fill"), ("Themes", "paintbrush.fill"),
                     ("Manage", "person.crop.circle"), ("Support", "questionmark.circle")]
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    VStack(spacing: 8) {
                        Image(systemName: "shippingbox.fill").font(.system(size: 56))
                        Text("Welcome to Cydia™").font(.title2.bold())
                        Text("by Jay Freeman (saurik)").foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(28)
                    .glassEffect(.regular, in: .rect(cornerRadius: 32))

                    GlassEffectContainer(spacing: 12) {
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                            ForEach(shortcuts, id: \.0) { item in
                                Button {} label: {
                                    Label(item.0, systemImage: item.1)
                                        .frame(maxWidth: .infinity, minHeight: 44)
                                }
                                .buttonStyle(.glass)
                            }
                        }
                    }
                }
                .padding()
            }
            .background(Backdrop())
            .navigationTitle("Home")
        }
    }
}

struct SourcesView: View {
    let sources = [("BigBoss", "apt.thebigboss.org"), ("Chariz", "repo.chariz.com"),
                   ("Havoc", "havoc.app"), ("Procursus", "apt.procurs.us")]
    var body: some View {
        NavigationStack {
            List(sources, id: \.0) { source in
                VStack(alignment: .leading) {
                    Text(source.0).font(.headline)
                    Text(source.1).font(.caption).foregroundStyle(.secondary)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Backdrop())
            .navigationTitle("Sources")
            .toolbar { Button("Add", systemImage: "plus") {} }
        }
    }
}

struct PackageList: View {
    let title: String
    let items: [Package]
    var body: some View {
        NavigationStack {
            List(items) { package in
                NavigationLink(value: package) {
                    HStack(spacing: 12) {
                        Icon(package: package)
                        VStack(alignment: .leading) {
                            Text(package.name).font(.headline)
                            Text(package.info).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Backdrop())
            .overlay {
                if items.isEmpty { ContentUnavailableView("No packages", systemImage: "shippingbox") }
            }
            .navigationTitle(title)
            .navigationDestination(for: Package.self) { DetailView(package: $0) }
        }
    }
}

struct DetailView: View {
    @Environment(Store.self) private var store
    let package: Package
    @State private var confirming = false
    var isInstalled: Bool { store.installed.contains(package) }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Icon(package: package, size: 96)
                Text(package.name).font(.title.bold())
                Text("\(package.author), \(package.section)").foregroundStyle(.secondary)
                Text(package.info)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .glassEffect(.regular, in: .rect(cornerRadius: 24))
            }
            .padding()
        }
        .background(Backdrop())
        .toolbar {
            Button(isInstalled ? "Remove" : "Install") { confirming = true }
                .buttonStyle(.glassProminent)
        }
        .sheet(isPresented: $confirming) { ConfirmView(package: package) }
    }
}

struct ConfirmView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let package: Package
    @State private var log: [String] = []
    @State private var running = false

    var body: some View {
        VStack(spacing: 20) {
            Text(running ? "Running" : "Confirm").font(.title2.bold())
            Text(log.isEmpty ? package.name : log.joined(separator: "\n"))
                .font(.system(.callout, design: .monospaced))
                .frame(maxWidth: .infinity, minHeight: 120, alignment: .topLeading)
            Button(log.count == 4 ? "Return to Cydia" : "Confirm") {
                if log.count == 4 { dismiss() } else { Task { await run() } }
            }
            .buttonStyle(.glassProminent)
            .controlSize(.large)
            .disabled(running && log.count < 4)
        }
        .padding(24)
        .presentationDetents([.medium])
    }

    func run() async {
        running = true
        let removing = store.installed.contains(package)
        for line in ["Reading database...", removing ? "Removing \(package.name)..." : "Unpacking \(package.name)...",
                     "Running triggers...", "Done."] {
            try? await Task.sleep(for: .seconds(0.6))
            log.append(line)
        }
        if removing { store.installed.remove(package) } else { store.installed.insert(package) }
    }
}
