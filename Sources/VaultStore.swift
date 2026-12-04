import Foundation
import SwiftUI
import PhotosUI

struct VaultPhoto: Identifiable, Codable, Hashable {
    let id: UUID
    let fileName: String
    var title: String
    var album: String
    var isFavorite: Bool
    var note: String
    let createdAt: Date
}

@MainActor
final class VaultStore: ObservableObject {
    @Published var photos: [VaultPhoto] = []
    @Published var albums: [String] = ["All", "Favorites", "Personal"]

    private let fileManager = FileManager.default

    private var vaultDir: URL {
        let docs = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("VaultMedia", isDirectory: true)
        if !fileManager.fileExists(atPath: dir.path) {
            try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    private var indexURL: URL {
        vaultDir.appendingPathComponent("index.json")
    }

    init() {
        load()
    }

    func imageURL(for photo: VaultPhoto) -> URL {
        vaultDir.appendingPathComponent(photo.fileName)
    }

    func loadImage(for photo: VaultPhoto) -> UIImage? {
        let url = imageURL(for: photo)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    func importItems(_ items: [PhotosPickerItem], targetAlbum: String) async {
        let albumName = (targetAlbum == "All" || targetAlbum == "Favorites") ? "Personal" : targetAlbum
        for item in items {
            if let data = try? await item.loadTransferable(type: Data.self) {
                let id = UUID()
                let fileName = "\(id.uuidString).jpg"
                let dest = vaultDir.appendingPathComponent(fileName)
                if let uiImage = UIImage(data: data),
                   let jpegData = uiImage.jpegData(compressionQuality: 0.9) {
                    try? jpegData.write(to: dest, options: .atomic)
                } else {
                    try? data.write(to: dest, options: .atomic)
                }
                let entry = VaultPhoto(
                    id: id,
                    fileName: fileName,
                    title: "Photo \(photos.count + 1)",
                    album: albumName,
                    isFavorite: targetAlbum == "Favorites",
                    note: "",
                    createdAt: Date()
                )
                photos.insert(entry, at: 0)
            }
        }
        save()
    }

    func toggleFavorite(_ photo: VaultPhoto) {
        guard let idx = photos.firstIndex(where: { $0.id == photo.id }) else { return }
        photos[idx].isFavorite.toggle()
        save()
    }

    func update(_ photo: VaultPhoto, title: String, album: String, note: String) {
        guard let idx = photos.firstIndex(where: { $0.id == photo.id }) else { return }
        photos[idx].title = title
        photos[idx].album = album
        photos[idx].note = note
        save()
    }

    func delete(_ photo: VaultPhoto) {
        try? fileManager.removeItem(at: imageURL(for: photo))
        photos.removeAll { $0.id == photo.id }
        save()
    }

    func addAlbum(_ name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !albums.contains(trimmed) else { return }
        albums.append(trimmed)
        save()
    }

    private func load() {
        guard let data = try? Data(contentsOf: indexURL),
              let decoded = try? JSONDecoder().decode(VaultIndex.self, from: data) else {
            return
        }
        self.photos = decoded.photos
        if !decoded.albums.isEmpty {
            self.albums = decoded.albums
        }
    }

    private func save() {
        let payload = VaultIndex(photos: photos, albums: albums)
        if let data = try? JSONEncoder().encode(payload) {
            try? data.write(to: indexURL, options: .atomic)
        }
    }
}

private struct VaultIndex: Codable {
    let photos: [VaultPhoto]
    let albums: [String]
}
