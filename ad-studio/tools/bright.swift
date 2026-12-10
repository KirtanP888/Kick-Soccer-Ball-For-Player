// bright <video>
// Prints "size W H", then "time brightness" (0-255, mean of the middle 9:16 strip) for every frame.
import AVFoundation

let asset = AVURLAsset(url: URL(fileURLWithPath: CommandLine.arguments[1]))
let sem = DispatchSemaphore(value: 0)
Task {
    do {
        let track = try await asset.loadTracks(withMediaType: .video).first!
        let reader = try AVAssetReader(asset: asset)
        let output = AVAssetReaderTrackOutput(track: track, outputSettings: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarFullRange
        ])
        reader.add(output)
        reader.startReading()
        var first = true
        while let sample = output.copyNextSampleBuffer() {
            guard let px = CMSampleBufferGetImageBuffer(sample) else { continue }
            CVPixelBufferLockBaseAddress(px, .readOnly)
            let w = CVPixelBufferGetWidth(px), h = CVPixelBufferGetHeight(px)
            let row = CVPixelBufferGetBytesPerRowOfPlane(px, 0)
            let y = CVPixelBufferGetBaseAddressOfPlane(px, 0)!.assumingMemoryBound(to: UInt8.self)
            if first { print("size \(w) \(h)"); first = false }
            let strip = min(w, h * 9 / 16), x0 = (w - strip) / 2
            var sum = 0, n = 0
            for j in stride(from: 0, to: h, by: 4) {
                for i in stride(from: x0, to: x0 + strip, by: 4) { sum += Int(y[j * row + i]); n += 1 }
            }
            CVPixelBufferUnlockBaseAddress(px, .readOnly)
            print(String(format: "%.4f %.2f", CMSampleBufferGetPresentationTimeStamp(sample).seconds, Double(sum) / Double(n)))
        }
    } catch {
        print("error: \(error)")
    }
    sem.signal()
}
sem.wait()
