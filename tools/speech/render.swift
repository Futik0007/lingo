import AVFoundation
// usage: render <text> <ipa|-> <out.caf> [spans-json]
//   ipa: IPA for the whole text, or "-" for plain text.
//   spans-json: [[start, length, "ipa"], ...] in UTF-16 units, as the app sends sentence spans.
let args = CommandLine.arguments
let text = args[1], ipa = args[2], out = URL(fileURLWithPath: args[3])
let s = NSMutableAttributedString(string: text)
let key = NSAttributedString.Key(AVSpeechSynthesisIPANotationAttribute)
if ipa != "-" { s.addAttribute(key, value: ipa, range: NSRange(location: 0, length: (text as NSString).length)) }
if args.count > 4, let data = args[4].data(using: .utf8), let spans = try? JSONSerialization.jsonObject(with: data) as? [[Any]] {
    for span in spans { if let a = span[0] as? Int, let l = span[1] as? Int, let v = span[2] as? String { s.addAttribute(key, value: v, range: NSRange(location: a, length: l)) } }
}
let u = AVSpeechUtterance(attributedString: s)
u.voice = AVSpeechSynthesisVoice.speechVoices().filter { $0.language.hasPrefix("ru") }.sorted { $0.quality.rawValue > $1.quality.rawValue }.first
FileHandle.standardError.write("voice: \(u.voice?.name ?? "nil") \(u.voice?.quality.rawValue ?? 0)\n".data(using: .utf8)!)
let synth = AVSpeechSynthesizer()
var file: AVAudioFile?
var done = false
synth.write(u) { buf in
    guard let pcm = buf as? AVAudioPCMBuffer else { return }
    if pcm.frameLength == 0 { done = true; return }
    if file == nil { file = try! AVAudioFile(forWriting: out, settings: pcm.format.settings, commonFormat: pcm.format.commonFormat, interleaved: false) }
    try! file!.write(from: pcm)
}
while !done { RunLoop.main.run(until: Date().addingTimeInterval(0.05)) }
