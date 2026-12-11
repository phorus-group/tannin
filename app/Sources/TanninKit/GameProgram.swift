import Foundation

public enum PEBits: Sendable, Equatable {
    case bits32, bits64

    public static func of(_ url: URL) -> PEBits? {
        guard let h = try? FileHandle(forReadingFrom: url), let d = try? h.read(upToCount: 4096) else { return nil }
        try? h.close()
        guard d.count > 0x40, d[0] == 0x4D, d[1] == 0x5A else { return nil }
        let pe = Int(u32(d, 0x3c))
        guard pe + 26 <= d.count, d[pe] == 0x50, d[pe + 1] == 0x45, d[pe + 2] == 0, d[pe + 3] == 0 else { return nil }
        switch u16(d, pe + 24) {
        case 0x10b: return .bits32
        case 0x20b: return .bits64
        default: return nil
        }
    }

    private static func u16(_ d: Data, _ o: Int) -> UInt16 { o + 2 <= d.count ? UInt16(d[o]) | UInt16(d[o + 1]) << 8 : 0 }
    private static func u32(_ d: Data, _ o: Int) -> UInt32 {
        o + 4 <= d.count ? UInt32(d[o]) | UInt32(d[o + 1]) << 8 | UInt32(d[o + 2]) << 16 | UInt32(d[o + 3]) << 24 : 0
    }
}

public enum GameProgram {
    public enum Bits: Sendable, Equatable {
        case bits32, bits64
        case unknown(String)
    }

    public static func bits(installFolder: URL?, executables: [String]) -> Bits {
        guard !executables.isEmpty else { return .unknown("Steam's appinfo has no Windows launch entry for the game") }
        guard let installFolder else { return .unknown("the game's install folder is not known") }
        var read: [PEBits] = []
        var unread: [String] = []
        for executable in executables {
            let path = executable.replacingOccurrences(of: "\\", with: "/").trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            let url = installFolder.appending(path: path)
            guard FileManager.default.fileExists(atPath: url.path) else { unread.append(executable); continue }
            guard let bits = PEBits.of(url) else { return .unknown("\(executable) is not a Windows program Tannin can read") }
            read.append(bits)
        }
        if read.contains(.bits64) { return .bits64 }
        if read.contains(.bits32) { return .bits32 }
        return .unknown("no launch program of the game is installed: \(unread.joined(separator: ", "))")
    }
}
