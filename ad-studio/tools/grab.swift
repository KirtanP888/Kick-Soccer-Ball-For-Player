// grab <video> <out-prefix> [t1 t2 ...]
// Prints the video's size, duration and frame rate, then saves a PNG of the frame at each
// time (seconds) as <out-prefix>_<t>.png.
import AVFoundation
import AppKit

let args = CommandLine.arguments
guard args.count >= 3 else {
    FileHandle.standardError.write("usage: grab video out-prefix [t ...]\n".data(using: .utf8)!)
    exit(2)
}
let asset = AVURLAsset(url: URL(fileURLWithPath: args[1]))
let sem = DispatchSemaphore(value: 0)
Task {
    do {
        let track = try await asset.loadTracks(withMediaType: .video).first!
        let size = try await track.load(.naturalSize)
        let fps = try await track.load(.nominalFrameRate)
        let dur = try await asset.load(.duration).seconds
        print(String(format: "size %.0fx%.0f duration %.2fs fps %.1f", size.width, size.height, dur, fps))
        let gen = AVAssetImageGenerator(asset: asset)
        gen.requestedTimeToleranceBefore = .zero
        gen.requestedTimeToleranceAfter = .zero
        for s in args.dropFirst(3) {
            let t = CMTime(seconds: Double(s)!, preferredTimescale: 600)
            let (img, _) = try await gen.image(at: t)
            let rep = NSBitmapImageRep(cgImage: img)
            let path = "\(args[2])_\(s).png"
            try rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
            print(path)
        }
    } catch {
        print("error: \(error)")
    }
    sem.signal()
}
sem.wait()
