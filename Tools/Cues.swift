// Run with swift Tools/Cues.swift from the project root to rebuild the two original cues.
import AVFoundation

let rate = 48_000.0
for start in [true, false] {
    let duration = start ? 0.105 : 0.140
    let count = AVAudioFrameCount(duration * rate)
    let format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1)!
    let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: count)!
    buffer.frameLength = count
    let samples = buffer.floatChannelData![0]
    for i in 0..<Int(count) {
        let t = Double(i) / rate
        let f = start ? 820.0 : 510.0
        let bend = start ? -340.0 : 240.0
        let phase = 2 * Double.pi * (f * t + bend * 0.012 * (1 - exp(-t / 0.012)))
        let body = sin(phase) + 0.23 * sin(phase * 2.04) * exp(-t / 0.012)
        let envelope = (1 - exp(-t / 0.002)) * exp(-5.2 * t / duration) * min(1, (duration - t) / 0.01)
        samples[i] = Float(0.18 * envelope * body)
    }
    let path = start ? "Sources/Listen.wav" : "Sources/Stop.wav"
    let output = try AVAudioFile(forWriting: URL(filePath: path), settings: [
        AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: rate,
        AVNumberOfChannelsKey: 1, AVLinearPCMBitDepthKey: 16
    ])
    try output.write(from: buffer)
}
