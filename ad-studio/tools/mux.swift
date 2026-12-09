// mux <plan.json>
// Joins clips cut out of Studio recordings, crops and scales it to the output size, lays
// full-frame PNG overlays (captions, labels, banner) on top at their times, adds the audio
// track and writes an MP4. plan.json (made by tools/captions.py):
//   { "segments": [ { "video": path, "trim": s, "duration": s }, ... ],
//     "audio": path, "out": path, "duration": s,
//     "crop": [x, y, w, h] (source pixels, top-left origin), "size": [w, h],
//     "overlays": [ { "png": path, "start": s, "end": s }, ... ] }
// An overlay may also have "path": [ [s, x, y], ... ], where its centre is at each time (top-left origin).
import AVFoundation
import AppKit
import QuartzCore

struct Overlay: Decodable { let png: String; let start: Double; let end: Double; let path: [[Double]]? }
struct Segment: Decodable { let video: String; let trim: Double; let duration: Double }
struct Plan: Decodable {
    let segments: [Segment]; let audio: String; let out: String
    let duration: Double
    let crop: [Double]; let size: [Double]
    let overlays: [Overlay]
}

let plan = try! JSONDecoder().decode(Plan.self, from: Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1])))
let sem = DispatchSemaphore(value: 0)
var failed = false

Task {
    do {
        let audio = AVURLAsset(url: URL(fileURLWithPath: plan.audio))
        let comp = AVMutableComposition()
        let dur = CMTime(seconds: plan.duration, preferredTimescale: 600)
        let vTrack = comp.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)!
        var at = CMTime.zero
        for seg in plan.segments {
            let src = AVURLAsset(url: URL(fileURLWithPath: seg.video))
            let vSrc = try await src.loadTracks(withMediaType: .video).first!
            let range = CMTimeRange(start: CMTime(seconds: seg.trim, preferredTimescale: 600),
                                    duration: CMTime(seconds: seg.duration, preferredTimescale: 600))
            let srcDur = try await src.load(.duration)
            if CMTimeCompare(CMTimeRangeGetEnd(range), srcDur) > 0 {
                print("warning: \(seg.video) ends before trim + duration")
            }
            try vTrack.insertTimeRange(range, of: vSrc, at: at)
            at = CMTimeAdd(at, range.duration)
        }

        let aSrc = try await audio.loadTracks(withMediaType: .audio).first!
        let aTrack = comp.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)!
        let aDur = try await audio.load(.duration)
        try aTrack.insertTimeRange(CMTimeRange(start: .zero, duration: CMTimeMinimum(dur, aDur)), of: aSrc, at: .zero)

        let W = plan.size[0], H = plan.size[1]
        let (cx, cy, cw, ch) = (plan.crop[0], plan.crop[1], plan.crop[2], plan.crop[3])
        let layerInstr = AVMutableVideoCompositionLayerInstruction(assetTrack: vTrack)
        let t = CGAffineTransform(translationX: -cx, y: -cy).concatenating(CGAffineTransform(scaleX: W / cw, y: H / ch))
        layerInstr.setTransform(t, at: .zero)
        let instr = AVMutableVideoCompositionInstruction()
        instr.timeRange = CMTimeRange(start: .zero, duration: dur)
        instr.layerInstructions = [layerInstr]

        let parent = CALayer()
        parent.frame = CGRect(x: 0, y: 0, width: W, height: H)
        let videoLayer = CALayer()
        videoLayer.frame = parent.frame
        parent.addSublayer(videoLayer)
        for o in plan.overlays {
            guard let img = NSImage(contentsOfFile: o.png)?.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
                print("warning: could not read \(o.png)")
                continue
            }
            let l = CALayer()
            l.frame = parent.frame
            l.contents = img
            l.opacity = 0
            let a = CABasicAnimation(keyPath: "opacity")
            a.fromValue = 1
            a.toValue = 1
            a.beginTime = o.start <= 0 ? AVCoreAnimationBeginTimeAtZero : o.start
            a.duration = o.end - max(o.start, 0)
            a.isRemovedOnCompletion = true
            l.add(a, forKey: "show")
            if let path = o.path {
                let m = CAKeyframeAnimation(keyPath: "position")
                m.values = path.map { NSValue(point: NSPoint(x: $0[1], y: H - $0[2])) }
                m.keyTimes = path.map { NSNumber(value: ($0[0] - o.start) / (o.end - o.start)) }
                m.beginTime = a.beginTime
                m.duration = a.duration
                l.add(m, forKey: "move")
            }
            parent.addSublayer(l)
        }

        let vc = AVMutableVideoComposition()
        vc.renderSize = CGSize(width: W, height: H)
        vc.frameDuration = CMTime(value: 1, timescale: 30)
        vc.instructions = [instr]
        vc.animationTool = AVVideoCompositionCoreAnimationTool(postProcessingAsVideoLayer: videoLayer, in: parent)

        let outURL = URL(fileURLWithPath: plan.out)
        try? FileManager.default.removeItem(at: outURL)
        let ex = AVAssetExportSession(asset: comp, presetName: AVAssetExportPresetHighestQuality)!
        ex.videoComposition = vc
        ex.outputURL = outURL
        ex.outputFileType = .mp4
        await ex.export()
        if ex.status != .completed {
            print("export failed: \(String(describing: ex.error))")
            failed = true
        } else {
            print("wrote \(plan.out)")
        }
    } catch {
        print("error: \(error)")
        failed = true
    }
    sem.signal()
}
sem.wait()
exit(failed ? 1 : 0)
