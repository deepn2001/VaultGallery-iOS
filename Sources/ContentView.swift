import SwiftUI
import PhotosUI

struct ContentView: View {
    @ObservedObject var store: VaultStore
    let onLock: () -> Void

    @State private var selectedItems: [PhotosPickerItem] = []
    @State private var activeAlbum = "All"
    @State private var searchText = ""
    @State private var selectedPhoto: VaultPhoto?
    @State private var showNewAlbumAlert = false
    @State private var newAlbumName = ""

    private let columns = [
        GridItem(.flexible(), spacing: 4),
        GridItem(.flexible(), spacing: 4),
        GridItem(.flexible(), spacing: 4)
    ]

    private var filteredPhotos: [VaultPhoto] {
        store.photos.filter { photo in
            let matchesAlbum: Bool
            if activeAlbum == "All" {
                matchesAlbum = true
            } else if activeAlbum == "Favorites" {
                matchesAlbum = photo.isFavorite
            } else {
                matchesAlbum = photo.album == activeAlbum
            }
            let matchesSearch = searchText.isEmpty ||
                photo.title.localizedCaseInsensitiveContains(searchText) ||
                photo.note.localizedCaseInsensitiveContains(searchText)
            return matchesAlbum && matchesSearch
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(store.albums, id: \.self) { album in
                            Button {
                                activeAlbum = album
                            } label: {
                                Text(album)
                                    .font(.subheadline.weight(.medium))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 7)
                                    .background(activeAlbum == album ? Color.white : Color(.systemGray6))
                                    .foregroundStyle(activeAlbum == album ? Color.black : Color.white)
                                    .clipShape(Capsule())
                            }
                        }
                        Button {
                            newAlbumName = ""
                            showNewAlbumAlert = true
                        } label: {
                            Label("New", systemImage: "plus")
                                .font(.subheadline.weight(.medium))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(Color(.systemGray6))
                                .foregroundStyle(.indigo)
                                .clipShape(Capsule())
                        }
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 10)
                }

                if filteredPhotos.isEmpty {
                    ContentUnavailableView {
                        Label("No Photos Yet", systemImage: "photo.on.rectangle.angled")
                    } description: {
                        Text("Tap Import to copy photos into this private vault, separate from Apple Photos.")
                    }
                    .frame(maxHeight: .infinity)
                } else {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 4) {
                            ForEach(filteredPhotos) { photo in
                                Button {
                                    selectedPhoto = photo
                                } label: {
                                    VaultThumbnailView(image: store.loadImage(for: photo), isFavorite: photo.isFavorite)
                                }
                            }
                        }
                        .padding(.horizontal, 4)
                    }
                }
            }
            .navigationTitle("Vault Gallery")
            .searchable(text: $searchText, prompt: "Search titles or notes")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: onLock) {
                        Image(systemName: "lock.fill")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    PhotosPicker(selection: $selectedItems, matching: .images) {
                        Label("Import", systemImage: "plus.circle.fill")
                    }
                }
            }
            .onChange(of: selectedItems) { _, newItems in
                guard !newItems.isEmpty else { return }
                Task {
                    await store.importItems(newItems, targetAlbum: activeAlbum)
                    selectedItems = []
                }
            }
            .sheet(item: $selectedPhoto) { photo in
                PhotoDetailSheet(store: store, photo: photo)
            }
            .alert("New Private Album", isPresented: $showNewAlbumAlert) {
                TextField("Album name", text: $newAlbumName)
                Button("Create") {
                    store.addAlbum(newAlbumName)
                    if !newAlbumName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        activeAlbum = newAlbumName.trimmingCharacters(in: .whitespacesAndNewlines)
                    }
                }
                Button("Cancel", role: .cancel) {}
            }
        }
    }
}

struct VaultThumbnailView: View {
    let image: UIImage?
    let isFavorite: Bool

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(minWidth: 0, maxWidth: .infinity, minHeight: 115, maxHeight: 115)
                    .clipped()
            } else {
                Color(.systemGray5)
                    .frame(height: 115)
            }
            if isFavorite {
                Image(systemName: "heart.fill")
                    .font(.caption2)
                    .foregroundStyle(.pink)
                    .padding(6)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}

struct PhotoDetailSheet: View {
    @ObservedObject var store: VaultStore
    @Environment(\.dismiss) private var dismiss
    let photo: VaultPhoto

    @State private var title: String
    @State private var album: String
    @State private var note: String

    init(store: VaultStore, photo: VaultPhoto) {
        self.store = store
        self.photo = photo
        _title = State(initialValue: photo.title)
        _album = State(initialValue: photo.album)
        _note = State(initialValue: photo.note)
    }

    var body: some View {
        NavigationStack {
            Form {
                if let img = store.loadImage(for: photo) {
                    Section {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 320)
                            .frame(maxWidth: .infinity)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                }
                Section("Details") {
                    TextField("Title", text: $title)
                    Picker("Album", selection: $album) {
                        ForEach(store.albums.filter { $0 != "All" && $0 != "Favorites" }, id: \.self) { alb in
                            Text(alb).tag(alb)
                        }
                    }
                    TextField("Private note", text: $note, axis: .vertical)
                }
                Section {
                    Button(role: .destructive) {
                        store.delete(photo)
                        dismiss()
                    } label: {
                        Label("Delete from Vault", systemImage: "trash")
                    }
                }
            }
            .navigationTitle("Photo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        store.toggleFavorite(photo)
                    } label: {
                        Image(systemName: store.photos.first(where: { $0.id == photo.id })?.isFavorite == true ? "heart.fill" : "heart")
                            .foregroundStyle(.pink)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        store.update(photo, title: title, album: album, note: note)
                        dismiss()
                    }
                    .bold()
                }
            }
        }
    }
}
