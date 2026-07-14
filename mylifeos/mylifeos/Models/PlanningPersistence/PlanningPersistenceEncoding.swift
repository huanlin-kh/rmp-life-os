import CryptoKit
import Foundation

nonisolated enum PlanningPersistenceEncoding {
    static let maximumCommitVersion = 99_999_999
    private static let hexadecimal = Array("0123456789ABCDEF".utf8)

    static func encodeAggregate(_ aggregate: PlanningContractAggregate) throws -> Data {
        try encodeJSON(aggregate)
    }

    static func encodeEventDelta(_ events: [PlanningJSONValue]) throws -> Data {
        guard !events.isEmpty else { throw persistenceError(.encodingFailed) }
        do {
            var result = Data()
            for event in events {
                result.append(try encodeJSON(event))
                result.append(0x0A)
            }
            return result
        } catch let persistenceError as PlanningPersistenceError {
            throw persistenceError
        } catch {
            throw persistenceError(.encodingFailed)
        }
    }

    static func encodeJSON<T: Encodable>(_ value: T) throws -> Data {
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys]
            return try encoder.encode(value)
        } catch {
            throw persistenceError(.encodingFailed)
        }
    }

    static func sha256Hex(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    static func encodeGoalPathComponent(_ goalId: String) throws -> String {
        guard !goalId.isEmpty else { throw persistenceError(.encodingFailed) }
        var bytes: [UInt8] = []
        bytes.reserveCapacity(goalId.utf8.count)
        for byte in goalId.utf8 {
            if isSafe(byte) {
                bytes.append(byte)
            } else {
                bytes.append(0x25)
                bytes.append(hexadecimal[Int(byte >> 4)])
                bytes.append(hexadecimal[Int(byte & 0x0F)])
            }
        }
        guard bytes.count <= 255, let encoded = String(bytes: bytes, encoding: .utf8) else {
            throw persistenceError(.encodingFailed)
        }
        return encoded
    }

    static func decodeGoalPathComponent(_ encoded: String) throws -> String {
        guard !encoded.isEmpty, encoded.utf8.count <= 255 else { throw persistenceError(.encodingFailed) }
        let input = Array(encoded.utf8)
        var decoded: [UInt8] = []
        var offset = 0
        while offset < input.count {
            let byte = input[offset]
            if isSafe(byte) {
                decoded.append(byte)
                offset += 1
                continue
            }
            guard byte == 0x25, offset + 2 < input.count,
                  let high = hexValue(input[offset + 1]), let low = hexValue(input[offset + 2]) else {
                throw persistenceError(.encodingFailed)
            }
            decoded.append((high << 4) | low)
            offset += 3
        }
        guard let goalId = String(bytes: decoded, encoding: .utf8),
              try encodeGoalPathComponent(goalId) == encoded else {
            throw persistenceError(.encodingFailed)
        }
        return goalId
    }

    static func commitDirectory(for version: Int) throws -> String {
        guard (1...maximumCommitVersion).contains(version) else { throw persistenceError(.encodingFailed) }
        return String(format: "v%08d", version)
    }

    private static func isSafe(_ byte: UInt8) -> Bool {
        (0x30...0x39).contains(byte) || (0x41...0x5A).contains(byte)
            || (0x61...0x7A).contains(byte) || byte == 0x2D || byte == 0x5F || byte == 0x7E
    }

    private static func hexValue(_ byte: UInt8) -> UInt8? {
        switch byte {
        case 0x30...0x39: return byte - 0x30
        case 0x41...0x46: return byte - 0x41 + 10
        default: return nil
        }
    }

    private static func persistenceError(_ code: PlanningPersistenceErrorCode) -> PlanningPersistenceError {
        PlanningPersistenceError(code: code, context: nil)
    }
}
