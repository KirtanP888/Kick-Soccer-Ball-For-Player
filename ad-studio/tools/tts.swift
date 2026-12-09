// tts <voiceName> <rate 0..1> <text> <out.wav> <out.json>
// Speaks text with AVSpeechSynthesizer into a 16-bit mono WAV and writes the start time of
// every word (from the synthesizer's range callbacks, timed by the audio written so far).
import AVFoundation
import Foundation

let args = CommandLine.arguments
guard args.count == 6 else {
    FileHandle.standardError.write("usage: tts voice rate text out.wav out.json\n".data(using: .utf8)!)
    exit(2)
}
let voiceName = args[1], rate = Float(args[2])!, text = args[3]
let wavURL = URL(fileURLWithPath: args[4]), jsonURL = URL(fileURLWithPath: args[5])

final class Runner: NSObject, AVSpeechSynthesizerDelegate {
    let synth = AVSpeechSynthesizer()
    var file: AVAudioFile?
    var framesWritten: AVAudioFramePosition = 0
    var sampleRate: Double = 22050
    var words: [[String: Any]] = []
    var done = false

    func run() {
        synth.delegate = self
        let u = AVSpeechUtterance(string: text)
        let v = AVSpeechSynthesisVoice.speechVoices().first { $0.name == voiceName && $0.language.hasPrefix("en") }
        u.voice = v ?? AVSpeechSynthesisVoice(language: "en-US")
        u.rate = rate
        u.preUtteranceDelay = 0
        u.postUtteranceDelay = 0
        synth.write(u) { buffer in
            guard let pcm = buffer as? AVAudioPCMBuffer else { return }
            if pcm.frameLength == 0 { self.done = true; return }
            if self.file == nil {
                self.sampleRate = pcm.format.sampleRate
                let settings: [String: Any] = [
                    AVFormatIDKey: kAudioFormatLinearPCM,
                    AVSampleRateKey: pcm.format.sampleRate,
                    AVNumberOfChannelsKey: 1,
                    AVLinearPCMBitDepthKey: 16,
                    AVLinearPCMIsFloatKey: false,
                    AVLinearPCMIsBigEndianKey: false,
                ]
                self.file = try? AVAudioFile(forWriting: wavURL, settings: settings,
                                             commonFormat: pcm.format.commonFormat, interleaved: pcm.format.isInterleaved)
            }
            try? self.file?.write(from: pcm)
            self.framesWritten += AVAudioFramePosition(pcm.frameLength)
        }
    }

    func speechSynthesizer(_ s: AVSpeechSynthesizer, willSpeakRangeOfSpeechString r: NSRange, utterance: AVSpeechUtterance) {
        let w = (text as NSString).substring(with: r)
        words.append(["word": w, "t": Double(framesWritten) / sampleRate])
    }

    func speechSynthesizer(_ s: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        done = true
    }
}

let r = Runner()
r.run()
let deadline = Date().addingTimeInterval(60)
while !r.done && Date() < deadline {
    RunLoop.main.run(until: Date().addingTimeInterval(0.05))
}
RunLoop.main.run(until: Date().addingTimeInterval(0.3))
r.file = nil
let out: [String: Any] = ["sampleRate": r.sampleRate, "duration": Double(r.framesWritten) / r.sampleRate, "words": r.words]
let data = try! JSONSerialization.data(withJSONObject: out, options: [.prettyPrinted])
try! data.write(to: jsonURL)
