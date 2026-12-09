// words <audio.wav>
// Prints "start end word" (seconds) for every word macOS's on-device transcriber hears. Uses a
// speech model that is already installed; it never downloads one. Needs macOS 26.
import AVFoundation
import Speech

@main struct Words {
    static func main() async {
        guard #available(macOS 26.0, *) else { fail("needs macOS 26") }
        guard CommandLine.arguments.count == 2 else { fail("usage: words audio.wav") }
        let installed = await SpeechTranscriber.installedLocales
        guard let locale = installed.first(where: { $0.identifier == "en_US" }) ?? installed.first(where: { $0.identifier.hasPrefix("en") }) else {
            fail("no English speech model is installed")
        }
        do {
            let t = SpeechTranscriber(locale: locale, transcriptionOptions: [], reportingOptions: [], attributeOptions: [.audioTimeRange])
            let file = try AVAudioFile(forReading: URL(fileURLWithPath: CommandLine.arguments[1]))
            let analyzer = SpeechAnalyzer(modules: [t])
            async let done: Void = {
                if let last = try await analyzer.analyzeSequence(from: file) { try await analyzer.finalizeAndFinish(through: last) }
            }()
            for try await r in t.results {
                for run in r.text.runs {
                    if let range = run.audioTimeRange {
                        print(String(format: "%.3f %.3f %@", range.start.seconds, range.end.seconds, String(r.text[run.range].characters)))
                    }
                }
            }
            try await done
        } catch { fail("\(error)") }
    }

    static func fail(_ m: String) -> Never {
        FileHandle.standardError.write((m + "\n").data(using: .utf8)!)
        exit(1)
    }
}
