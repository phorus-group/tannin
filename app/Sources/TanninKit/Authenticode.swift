import CryptoKit
import Foundation
import Security

public enum Authenticode {
    struct Node {
        let tag: UInt8
        let start: Int
        let valueStart: Int
        let end: Int
        var isConstructed: Bool { tag & 0x20 != 0 }
    }

    struct DER {
        let bytes: [UInt8]

        func node(at offset: Int) -> Node? {
            guard offset + 2 <= bytes.count else { return nil }
            var length = Int(bytes[offset + 1])
            var header = 2
            if length & 0x80 != 0 {
                let count = length & 0x7f
                guard count > 0, count <= 4, offset + 2 + count <= bytes.count else { return nil }
                length = 0
                for i in 0..<count { length = length << 8 | Int(bytes[offset + 2 + i]) }
                header += count
            }
            let end = offset + header + length
            guard end <= bytes.count else { return nil }
            return Node(tag: bytes[offset], start: offset, valueStart: offset + header, end: end)
        }

        func children(_ node: Node) -> [Node] {
            var result: [Node] = []
            var offset = node.valueStart
            while offset < node.end, let child = self.node(at: offset) {
                result.append(child)
                offset = child.end
            }
            return result
        }

        func value(_ node: Node) -> Data { Data(bytes[node.valueStart..<node.end]) }
        func whole(_ node: Node) -> Data { Data(bytes[node.start..<node.end]) }
    }

    static let oidSHA1: [UInt8] = [0x2b, 0x0e, 0x03, 0x02, 0x1a]
    static let oidSHA256: [UInt8] = [0x60, 0x86, 0x48, 0x01, 0x65, 0x03, 0x04, 0x02, 0x01]
    static let oidSHA384: [UInt8] = [0x60, 0x86, 0x48, 0x01, 0x65, 0x03, 0x04, 0x02, 0x02]
    static let oidSHA512: [UInt8] = [0x60, 0x86, 0x48, 0x01, 0x65, 0x03, 0x04, 0x02, 0x03]
    static let oidMessageDigest: [UInt8] = [0x2a, 0x86, 0x48, 0x86, 0xf7, 0x0d, 0x01, 0x09, 0x04]
    static let oidTimestampToken: [UInt8] = [0x2b, 0x06, 0x01, 0x04, 0x01, 0x82, 0x37, 0x03, 0x03, 0x01]

    enum Digest {
        case sha1, sha256, sha384, sha512

        init?(oid: [UInt8]) {
            switch oid {
            case Authenticode.oidSHA1: self = .sha1
            case Authenticode.oidSHA256: self = .sha256
            case Authenticode.oidSHA384: self = .sha384
            case Authenticode.oidSHA512: self = .sha512
            default: return nil
            }
        }

        func hash<D: DataProtocol>(_ parts: [D]) -> Data {
            func run<H: HashFunction>(_ h: inout H) -> Data {
                for part in parts { h.update(data: part) }
                return Data(h.finalize())
            }
            switch self {
            case .sha1: var h = Insecure.SHA1(); return run(&h)
            case .sha256: var h = SHA256(); return run(&h)
            case .sha384: var h = SHA384(); return run(&h)
            case .sha512: var h = SHA512(); return run(&h)
            }
        }

        var rsa: SecKeyAlgorithm {
            switch self {
            case .sha1: .rsaSignatureMessagePKCS1v15SHA1
            case .sha256: .rsaSignatureMessagePKCS1v15SHA256
            case .sha384: .rsaSignatureMessagePKCS1v15SHA384
            case .sha512: .rsaSignatureMessagePKCS1v15SHA512
            }
        }

        var ecdsa: SecKeyAlgorithm {
            switch self {
            case .sha1: .ecdsaSignatureMessageX962SHA1
            case .sha256: .ecdsaSignatureMessageX962SHA256
            case .sha384: .ecdsaSignatureMessageX962SHA384
            case .sha512: .ecdsaSignatureMessageX962SHA512
            }
        }
    }

    struct Signed {
        let content: Data
        let signer: SecCertificate
        let certificates: [SecCertificate]
        let signature: Data
        let timestamp: Date?
    }

    static let oidSigningTime: [UInt8] = [0x2a, 0x86, 0x48, 0x86, 0xf7, 0x0d, 0x01, 0x09, 0x05]
    static let oidCountersignature: [UInt8] = [0x2a, 0x86, 0x48, 0x86, 0xf7, 0x0d, 0x01, 0x09, 0x06]

    struct SignerCheck {
        let signer: SecCertificate
        let signature: Data
        let signingTime: Date?
        let unsigned: [(oid: [UInt8], value: Node)]
    }

    static func verifySigner(_ der: DER, _ signerInfo: Node, certificates: [SecCertificate], content: Data) -> SignerCheck? {
        let fields = der.children(signerInfo)
        guard fields.count >= 5,
              let issuerSerial = fields.dropFirst().first, let serialNode = der.children(issuerSerial).last,
              let digestOID = der.children(fields[2]).first, let digest = Digest(oid: [UInt8](der.value(digestOID))),
              let attributes = fields.first(where: { $0.tag == 0xa0 }),
              let signatureNode = fields.first(where: { $0.tag == 0x04 }) else { return nil }
        var messageDigest: Data?
        var signingTime: Date?
        for attribute in der.children(attributes) {
            let pair = der.children(attribute)
            guard pair.count == 2, let first = der.children(pair[1]).first else { continue }
            switch [UInt8](der.value(pair[0])) {
            case oidMessageDigest: messageDigest = der.value(first)
            case oidSigningTime: signingTime = time(der, first)
            default: break
            }
        }
        guard let messageDigest, digest.hash([content]) == messageDigest else { return nil }
        let serial = der.value(serialNode)
        guard let signer = certificates.first(where: { cert in
            (SecCertificateCopySerialNumberData(cert, nil) as Data?) == serial
        }), let key = SecCertificateCopyKey(signer) else { return nil }
        var signedAttributes = der.whole(attributes)
        signedAttributes[signedAttributes.startIndex] = 0x31
        let keyType = (SecKeyCopyAttributes(key) as? [CFString: Any])?[kSecAttrKeyType] as? String
        let algorithm = keyType == (kSecAttrKeyTypeECSECPrimeRandom as String) ? digest.ecdsa : digest.rsa
        let signature = der.value(signatureNode)
        guard SecKeyVerifySignature(key, algorithm, signedAttributes as CFData, signature as CFData, nil) else { return nil }
        var unsigned: [(oid: [UInt8], value: Node)] = []
        if let node = fields.first(where: { $0.tag == 0xa1 }) {
            for attribute in der.children(node) {
                let pair = der.children(attribute)
                guard pair.count == 2, let value = der.children(pair[1]).first else { continue }
                unsigned.append(([UInt8](der.value(pair[0])), value))
            }
        }
        return SignerCheck(signer: signer, signature: signature, signingTime: signingTime, unsigned: unsigned)
    }

    static func time(_ der: DER, _ node: Node) -> Date? {
        guard let text = String(data: der.value(node), encoding: .ascii) else { return nil }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        switch node.tag {
        case 0x17: formatter.dateFormat = "yyMMddHHmmss'Z'"
        case 0x18: formatter.dateFormat = text.contains(".") ? "yyyyMMddHHmmss.SSS'Z'" : "yyyyMMddHHmmss'Z'"
        default: return nil
        }
        return formatter.date(from: text)
    }

    static func verifySignedData(_ data: Data) -> Signed? {
        let der = DER(bytes: [UInt8](data))
        guard let contentInfo = der.node(at: 0), contentInfo.tag == 0x30,
              let explicit = der.children(contentInfo).dropFirst().first, explicit.tag == 0xa0,
              let signedData = der.children(explicit).first, signedData.tag == 0x30 else { return nil }
        let parts = der.children(signedData)
        guard parts.count >= 4, let encapsulated = parts.dropFirst(2).first, encapsulated.tag == 0x30,
              let contentWrapper = der.children(encapsulated).dropFirst().first, contentWrapper.tag == 0xa0,
              let content = der.children(contentWrapper).first,
              let certificateSet = parts.first(where: { $0.tag == 0xa0 }),
              let signerInfos = parts.last, signerInfos.tag == 0x31,
              let signerInfo = der.children(signerInfos).first else { return nil }
        let certificates = der.children(certificateSet).compactMap { SecCertificateCreateWithData(nil, der.whole($0) as CFData) }
        guard let check = verifySigner(der, signerInfo, certificates: certificates, content: der.value(content)) else { return nil }
        var date: Date?
        for (oid, value) in check.unsigned {
            if oid == oidTimestampToken {
                date = timestampDate(der.whole(value), of: check.signature)
            } else if oid == oidCountersignature, let counter = verifySigner(der, value, certificates: certificates, content: check.signature),
                      let at = counter.signingTime, trusted(counter.signer, certificates, at: at, usage: .timestamping) {
                date = at
            }
        }
        return Signed(content: der.value(content), signer: check.signer, certificates: certificates,
                      signature: check.signature, timestamp: date)
    }

    static func timestampDate(_ token: Data, of signature: Data) -> Date? {
        guard let signed = verifySignedData(token) else { return nil }
        let der = DER(bytes: [UInt8](signed.content))
        guard let info = der.node(at: 0) else { return nil }
        let fields = der.children(info)
        guard fields.count >= 5, let imprint = fields.first(where: { $0.tag == 0x30 }),
              let algorithm = der.children(imprint).first, let oid = der.children(algorithm).first,
              let digest = Digest(oid: [UInt8](der.value(oid))),
              let hashed = der.children(imprint).last, digest.hash([signature]) == der.value(hashed),
              let node = fields.first(where: { $0.tag == 0x18 }), let date = time(der, node),
              trusted(signed.signer, signed.certificates, at: date, usage: .timestamping) else { return nil }
        return date
    }

    enum CertificateUsage: UInt8 {
        case codeSigning = 3
        case timestamping = 8

        var objectIdentifier: Data { Data([0x2b, 0x06, 0x01, 0x05, 0x05, 0x07, 0x03, rawValue]) }
    }

    static func trusted(_ signer: SecCertificate, _ certificates: [SecCertificate], at date: Date, usage: CertificateUsage) -> Bool {
        let usageKey = kSecOIDExtendedKeyUsage as String
        guard let values = SecCertificateCopyValues(signer, [usageKey] as CFArray, nil) as? [String: [String: Any]],
              let usages = values[usageKey]?[kSecPropertyKeyValue as String] as? [Data],
              usages.contains(usage.objectIdentifier) else { return false }
        var trust: SecTrust?
        let chain = [signer] + certificates.filter { $0 != signer }
        guard SecTrustCreateWithCertificates(chain as CFArray, SecPolicyCreateBasicX509(), &trust) == errSecSuccess,
              let trust, SecTrustSetVerifyDate(trust, date as CFDate) == errSecSuccess else { return false }
        return SecTrustEvaluateWithError(trust, nil)
    }

    struct PEImage {
        let file: [UInt8]
        let checksum: Int
        let directory: Int
        let table: Range<Int>

        init?(_ file: [UInt8]) {
            func u16(_ o: Int) -> Int { Int(file[o]) | Int(file[o + 1]) << 8 }
            func u32(_ o: Int) -> Int { u16(o) | u16(o + 2) << 16 }
            guard file.count > 0x40 else { return nil }
            let pe = u32(0x3c), optional = pe + 24
            guard optional + 2 <= file.count, file[pe] == 0x50, file[pe + 1] == 0x45 else { return nil }
            let directory = optional + (u16(optional) == 0x20b ? 112 : 96) + 32
            guard directory + 8 <= file.count else { return nil }
            let tableStart = u32(directory), tableSize = u32(directory + 4)
            guard tableStart > directory + 8, tableStart + tableSize <= file.count else { return nil }
            self.file = file
            self.checksum = optional + 64
            self.directory = directory
            self.table = tableStart..<(tableStart + tableSize)
        }

        var certificate: Data? {
            let start = table.lowerBound
            func u16(_ o: Int) -> Int { Int(file[o]) | Int(file[o + 1]) << 8 }
            guard table.count > 8, u16(start + 6) == 2 else { return nil }
            let declared = u16(start) | u16(start + 2) << 16
            guard let length = Authenticode.certificateEntryLength(declared, tableSize: table.count),
                  let blob = Authenticode.signedDataEnvelope(Array(file[(start + 8)..<table.upperBound])),
                  blob.count <= length - 8 else { return nil }
            return blob
        }

        func hash(_ digest: Digest) -> Data {
            digest.hash([file[0..<checksum], file[(checksum + 4)..<directory],
                         file[(directory + 8)..<table.lowerBound], file[table.upperBound...]])
        }
    }

    static func certificateEntryLength(_ declared: Int, tableSize: Int) -> Int? {
        guard declared > 8, declared <= tableSize, tableSize.isMultiple(of: 8),
              tableSize - declared < 8 else { return nil }
        return declared
    }

    static func signedDataEnvelope(_ bytes: [UInt8]) -> Data? {
        let der = DER(bytes: bytes)
        guard let content = der.node(at: 0), content.tag == 0x30,
              bytes.count - content.end < 8, bytes[content.end...].allSatisfy({ $0 == 0 }) else { return nil }
        return der.whole(content)
    }

    public static func signerName(of url: URL) -> String? {
        guard let file = try? [UInt8](Data(contentsOf: url)), let image = PEImage(file),
              let blob = image.certificate, let signed = verifySignedData(blob) else { return nil }
        let der = DER(bytes: [UInt8](signed.content))
        guard let first = der.node(at: 0), let digestInfo = der.node(at: first.end),
              let algorithm = der.children(digestInfo).first, let oid = der.children(algorithm).first,
              let digest = Digest(oid: [UInt8](der.value(oid))), let hashed = der.children(digestInfo).last,
              image.hash(digest) == der.value(hashed) else { return nil }
        guard trusted(signed.signer, signed.certificates, at: signed.timestamp ?? Date(), usage: .codeSigning) else { return nil }
        var name: CFString?
        SecCertificateCopyCommonName(signed.signer, &name)
        return name as String?
    }
}
