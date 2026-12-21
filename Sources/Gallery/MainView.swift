// The app's home: TVs, Gallery, this device as a screen (Receive) and Settings. An iPhone has them in a tab bar; an
// iPad (or any regular width) in a sidebar, with the albums listed in it, as Photos does.
// SPDX-License-Identifier: GPL-3.0-or-later
import SwiftUI

/// The gallery's parts, made together: the remote needs the TVs.
@MainActor
@Observable
final class GalleryModel {
    let tvs = TVs()
    let library = PhotoLibrary()
    let remote: GalleryRemote

    init() { remote = GalleryRemote(tvs: tvs) }
}

struct MainView: View {
    let viewer: Viewer
    @State private var model = GalleryModel()
    @State private var tab = GalleryDebug.tab ?? "gallery"
    @State private var sidebar: String? = GalleryDebug.tab.map { $0 == "gallery" ? "album:recents" : $0 }
        ?? "album:recents"
    @State private var compactAlbum: Album?
    @State private var columnVisibility: NavigationSplitViewVisibility = .all
    @State private var foldActive = false
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        @Bindable var remote = model.remote
        Group {
            if sizeClass == .regular { split } else { tabs }
        }
        .readingHinge { _, folded in
            guard folded != foldActive else { return }
            foldActive = folded
            // Half folded, both columns belong to the two halves of the screen.
            if folded { columnVisibility = .all }
        }
        .tint(LuchStyle.accent)
        .fullScreenCover(isPresented: $remote.presented) {
            ControllerView(remote: model.remote)
        }
        .task {
            PairingWindow.shared.watch(model.remote)
            WebAskWindow.shared.watch(model.tvs.web)
            model.tvs.start()
        }
    }

    // MARK: - iPhone

    private var tabs: some View {
        TabView(selection: $tab) {
            Tab(tr("tvs.title"), systemImage: "tv", value: "tvs") {
                NavigationStack { TVsView(tvs: model.tvs, remote: model.remote) }
            }
            Tab(tr("gallery.tab"), systemImage: "photo.on.rectangle", value: "gallery") {
                NavigationStack {
                    GalleryGate(library: model.library) {
                        AlbumGrid(album: recents, library: model.library, remote: model.remote, tvs: model.tvs)
                            .toolbar {
                                ToolbarItem(placement: .topBarLeading) {
                                    NavigationLink {
                                        AlbumsList(library: model.library, remote: model.remote, tvs: model.tvs)
                                    } label: {
                                        Label(tr("gallery.albums"), systemImage: "rectangle.stack")
                                    }
                                }
                            }
                    }
                }
            }
            Tab(tr("home.receive-tab"), systemImage: "wifi", value: "receive") {
                HomeView(viewer: viewer, pageIndex: .constant(0), onSettings: { tab = "settings" }, receiveOnly: true)
            }
            Tab(tr("settings.title"), systemImage: "gearshape", value: "settings") {
                SettingsView(inTab: true, tvs: model.tvs)
            }
        }
    }


    private var recents: Album {
        model.library.albums.first { $0.id == Album.recentsID }
            ?? Album(id: Album.recentsID, title: tr("gallery.recent"), symbol: "photo.on.rectangle", collection: nil,
                     count: 0)
    }

    // MARK: - iPad

    private var split: some View {
        NavigationSplitView(columnVisibility: splitVisibility) {
            List(selection: $sidebar) {
                Section(tr("gallery.section-show")) {
                    Label(tr("tvs.title"), systemImage: "tv").tag("tvs")
                }
                Section(tr("gallery.tab")) {
                    if model.library.canRead {
                        ForEach(model.library.albums) { a in
                            Label {
                                HStack {
                                    Text(a.title)
                                    Spacer()
                                    Text("\(a.count)").foregroundStyle(LuchStyle.secondaryText).font(.caption)
                                }
                            } icon: {
                                Image(systemName: a.symbol)
                            }
                            .tag("album:" + a.id)
                        }
                    } else {
                        Label(tr("gallery.library"), systemImage: "photo.on.rectangle").tag("album:recents")
                    }
                }
                Section(tr("gallery.this-device")) {
                    Label(tr("home.receive-tab"), systemImage: "wifi").tag("receive")
                    Label(tr("settings.title"), systemImage: "gearshape").tag("settings")
                }
            }
            .navigationTitle("Luch")
            // On the sidebar's own toolbar: the system's toggle would hide it across the fold.
            .toolbar(removing: foldActive ? .sidebarToggle : nil)
        } detail: {
            NavigationStack { detail }
        }
        // The system's sidebar toggle would hide the leading column across the fold.
        .toolbar(removing: foldActive ? .sidebarToggle : nil)
        .task { await model.library.requestAccessIfAsked() }
    }

    /// While half folded the sidebar stays visible; flat, the person may collapse it as usual.
    private var splitVisibility: Binding<NavigationSplitViewVisibility> {
        Binding(
            get: { foldActive ? .all : columnVisibility },
            set: { next in
                guard !foldActive else { return }
                columnVisibility = next
            })
    }

    @ViewBuilder
    private var detail: some View {
        switch sidebar ?? "" {
        case "tvs":
            TVsView(tvs: model.tvs, remote: model.remote)
        case "receive":
            HomeView(viewer: viewer, pageIndex: .constant(0), onSettings: { sidebar = "settings" }, receiveOnly: true)
        case "settings":
            SettingsView(inTab: true, tvs: model.tvs)
        case let s where s.hasPrefix("album:"):
            GalleryGate(library: model.library) {
                let id = String(s.dropFirst(6))
                AlbumGrid(album: model.library.albums.first { $0.id == id } ?? recents, library: model.library,
                          remote: model.remote, tvs: model.tvs)
                    .id(id)
            }
        default:
            ContentUnavailableView(tr("gallery.choose-section"), systemImage: "sidebar.left")
        }
    }
}

/// The gallery when Luch may read the library; else what to do about it.
struct GalleryGate<Content: View>: View {
    let library: PhotoLibrary
    @ViewBuilder let content: () -> Content

    var body: some View {
        Group {
            if library.canRead {
                content()
            } else if library.status == .notDetermined {
                ContentUnavailableView {
                    Label(tr("gallery.library"), systemImage: "photo.on.rectangle")
                } description: {
                    Text(tr("gallery.access-hint"))
                } actions: {
                    Button(tr("gallery.open-access")) { Task { await library.requestAccess() } }
                        .buttonStyle(.borderedProminent)
                }
            } else {
                ContentUnavailableView {
                    Label(tr("gallery.no-access"), systemImage: "lock")
                } description: {
                    Text(tr("gallery.allow-in-settings"))
                } actions: {
                    Button(tr("gallery.open-settings")) {
                        if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) }
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .background(LuchStyle.background)
        .task { await library.requestAccessIfAsked() }
    }
}

/// The albums on an iPhone, pushed from the gallery's toolbar.
struct AlbumsList: View {
    let library: PhotoLibrary
    let remote: GalleryRemote
    let tvs: TVs

    var body: some View {
        List(library.albums) { a in
            NavigationLink {
                AlbumGrid(album: a, library: library, remote: remote, tvs: tvs)
            } label: {
                HStack {
                    Label(a.title, systemImage: a.symbol)
                    Spacer()
                    Text("\(a.count)").foregroundStyle(LuchStyle.secondaryText)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(LuchStyle.background)
        .navigationTitle(tr("gallery.albums"))
    }
}
