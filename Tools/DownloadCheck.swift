import Foundation

@main struct DownloadCheck {
    static func main() async throws {
        let files = ModelFiles(root: URL.currentDirectory().appending(path: ".build/TestModels"))
        try await files.install { _ in }
        precondition(files.installed)
        print("Verified \(files.root.path)")
    }
}
