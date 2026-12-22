import Foundation
import CryptoKit

enum PigeonError: LocalizedError {
    case message(String)
    var errorDescription: String? { if case let .message(text) = self { return text }; return nil }
}

struct ModelFiles: Sendable {
    static let support = URL.applicationSupportDirectory.appending(path: "dev.yiaany.Wispr")
    static let current = ModelFiles(root: support.appending(path: "Rumble-8bit-v1"))
    let root: URL
    var detectorURL: URL { root.appending(path: "Silero.mlmodelc") }

    private struct Asset: Sendable {
        let name: String, size: Int, digest: String
        init(_ name: String, _ size: Int, _ digest: String) {
            self.name = name; self.size = size; self.digest = digest
        }
        var source: URL {
            let path = name.hasPrefix("Silero.")
                ? "FluidInference/silero-vad-coreml/resolve/b419383c55c110e2c9271fa6ee0ea83d03c70d96/silero-vad-unified-v6.0.0.mlmodelc/" + name.dropFirst("Silero.mlmodelc/".count)
                : "TypeWhisper/Rumble-2-Flash-8bit/resolve/feb7feb016e58ec3f39f961dfb78e4837325a0d1/" + name
            return URL(string: "https://huggingface.co/" + path)!
        }
    }
    private static let assets: [Asset] = [
        Asset("LICENSE", 11358, "cfc7749b96f63bd31c3c42b5c471bf756814053e847c10f3eb003417bc523d30"),
        Asset("config.json", 2797, "154fc6f35df3a361d6f7447006f9b6a416aa01718d88e12dc66d6d1b3897981f"),
        Asset("tokenizer_config.json", 13640, "aff598d797fad6076b5cae243cdec760d3502f20aa5754f3c7f55ae4877fc5cb"),
        Asset("tokenizer.json", 7422837, "60d63d6d615abcf61470a29a74b8c7434a96f87f2e97bca710cb767e076c0040"),
        Asset("Silero.mlmodelc/metadata.json", 3232, "282b1b788b5d4d66d6a70d468464a7ada71d2469a8705526b741fd9ab841295a"),
        Asset("Silero.mlmodelc/model.mil", 25126, "79eea23c368f3e7edf85af798a953f5b0910e4b08ff48e55fff8545dd05fd047"),
        Asset("Silero.mlmodelc/coremldata.bin", 593, "f460dcdf796b19c04bc38ab6e69601831f634e5e74d499487f0c8fe17ca12f0f"),
        Asset("Silero.mlmodelc/analytics/coremldata.bin", 243, "2141be60ea0adf7acb1232fbcfaffb2be308ae02e6672d3762aedf36611ea9fd"),
        Asset("Silero.mlmodelc/weights/weight.bin", 882304, "853cf34740d3f5061f977ebe2976f7c921b064261c9c4753b3a1196f2dba42b4"),
        Asset("model.safetensors", 715253108, "eb1582f83f8f3d1cf8c3b4cadb1d8923a91a57af5d2830d7a06d4bb65443aa4c")
    ]
    var installed: Bool {
        Self.assets.allSatisfy { asset in
            (try? root.appending(path: asset.name).resourceValues(forKeys: [.fileSizeKey]).fileSize) == asset.size
        }
    }
    private func verified(_ url: URL, _ asset: Asset) throws -> Bool {
        guard (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) == asset.size else { return false }
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        var hash = SHA256()
        while let block = try file.read(upToCount: 1 << 20) {
            try Task.checkCancellation()
            hash.update(data: block)
        }
        return hash.finalize().map { String(format: "%02x", $0) }.joined() == asset.digest
    }

    @concurrent func install(progress: @escaping @Sendable (Double) -> Void) async throws {
        let fm = FileManager.default
        let total = Double(Self.assets.reduce(0) { $0 + $1.size })
        let session = URLSession(configuration: .ephemeral)
        defer { session.invalidateAndCancel() }
        var done = 0
        // Only publish fully verified files. A retry reuses completed downloads.
        for asset in Self.assets {
            try Task.checkCancellation()
            let target = root.appending(path: asset.name)
            if try !verified(target, asset) {
                try fm.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
                let offset = done
                let delegate = DownloadProgress { progress(Double(offset + min(asset.size, $0)) / total) }
                let (url, response) = try await session.download(from: asset.source, delegate: delegate)
                guard (response as? HTTPURLResponse)?.statusCode == 200, try verified(url, asset) else {
                    throw PigeonError.message("Couldn’t verify \(asset.name). Check your connection and try again.")
                }
                if fm.fileExists(atPath: target.path) { try fm.removeItem(at: target) }
                try fm.moveItem(at: url, to: target)
            }
            done += asset.size
            progress(Double(done) / total)
        }
    }
}

private final class DownloadProgress: NSObject, URLSessionDownloadDelegate {
    let report: @Sendable (Int) -> Void
    init(_ report: @escaping @Sendable (Int) -> Void) { self.report = report }
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {}
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64,
                    totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        if totalBytesWritten / 1_000_000 != (totalBytesWritten - bytesWritten) / 1_000_000 {
            report(Int(totalBytesWritten))
        }
    }
}
