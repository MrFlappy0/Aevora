import Foundation

nonisolated enum NotificationTone: String, CaseIterable, Identifiable, Sendable {
    case system, chime, bell
    var id: Self { self }
    var title: String {
        switch self {
        case .system: String(localized: "Son système")
        case .chime: String(localized: "Carillon doux")
        case .bell: String(localized: "Cloche")
        }
    }
    var fileName: String? {
        switch self {
        case .system: nil
        case .chime: "pomodoro-chime-v1.wav"
        case .bell: "pomodoro-bell-v1.wav"
        }
    }

    /// Original synthesized PCM sounds. No downloaded or platform-private sound names.
    func waveData() -> Data {
        let rate = 22_050
        let length = self == .chime ? 1.2 : 1.6
        let sampleCount = Int(Double(rate) * length)
        var data = Data()
        func string(_ value: String) { data.append(contentsOf: value.utf8) }
        func uint16(_ value: UInt16) {
            var little = value.littleEndian
            withUnsafeBytes(of: &little) { data.append(contentsOf: $0) }
        }
        func uint32(_ value: UInt32) {
            var little = value.littleEndian
            withUnsafeBytes(of: &little) { data.append(contentsOf: $0) }
        }
        string("RIFF"); uint32(UInt32(36 + sampleCount * 2)); string("WAVE")
        string("fmt "); uint32(16); uint16(1); uint16(1)
        uint32(UInt32(rate)); uint32(UInt32(rate * 2)); uint16(2); uint16(16)
        string("data"); uint32(UInt32(sampleCount * 2))
        for index in 0..<sampleCount {
            let t = Double(index) / Double(rate)
            let attack = min(1, t / 0.015)
            let envelope = attack * exp(-t * (self == .chime ? 4.5 : 3))
            let base = self == .chime ? 660.0 : 523.25
            let wave = sin(2 * .pi * base * t) + 0.3 * sin(2 * .pi * base * 2.01 * t)
            let sample = Int16(max(-1, min(1, wave * envelope * 0.25)) * Double(Int16.max))
            uint16(UInt16(bitPattern: sample))
        }
        return data
    }

    func prepare(in directory: URL) throws -> String? {
        guard let fileName else { return nil }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent(fileName)
        if !FileManager.default.fileExists(atPath: url.path) {
            try waveData().write(to: url, options: .atomic)
        }
        return fileName
    }
}
