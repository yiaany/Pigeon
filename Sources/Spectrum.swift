import Accelerate
import Foundation

struct Spectrum {
    private let fft = vDSP.FFT(log2n: 9, radix: .radix2, ofType: DSPSplitComplex.self)!
    private let window = vDSP.window(ofType: Float.self, usingSequence: .hanningNormalized, count: 512, isHalfWindow: false)
    private let edges = [2, 4, 6, 9, 13, 19, 27, 38, 53, 74, 103, 144, 200, 255]

    func measure(_ frame: [Float]) -> [Double] {
        let samples = vDSP.multiply(frame, window)
        var real = [Float](repeating: 0, count: 256), imaginary = real, powers = real
        real.withUnsafeMutableBufferPointer { r in
            imaginary.withUnsafeMutableBufferPointer { i in
                var split = DSPSplitComplex(realp: r.baseAddress!, imagp: i.baseAddress!)
                samples.withUnsafeBytes { vDSP_ctoz($0.bindMemory(to: DSPComplex.self).baseAddress!, 2, &split, 1, 256) }
                fft.forward(input: split, output: &split)
                vDSP_zvmags(&split, 1, &powers, 1, 256)
            }
        }
        return zip(edges, edges.dropFirst()).map { low, high in
            let peak = Double(powers[low..<high].max() ?? 0)
            let db = 10 * log10(max(peak, 1e-10) / 65536)
            return min(1, max(0, (db + 68) / 49))
        }
    }
}
