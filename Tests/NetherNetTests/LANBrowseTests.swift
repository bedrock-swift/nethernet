@testable import NetherNet
import Dispatch
import Testing

@Test(.timeLimit(.minutes(1))) func browseRepeatsDiscoveryAndEndsOnClose() async throws {
    let address = LANAddress(address: 0x7f00_0001, port: 0)
    let receiver = try LANSocket(bindTo: address, receiveTimeout: 1_000)
    let client = try NetherNetLAN(on: address, networkID: 1) { throw ConnectionError.invalidSignal }
    let browsing = Task { try await client.browse(at: receiver.localAddress, every: .milliseconds(20)) }
    defer { browsing.cancel() }

    let packets: [[UInt8]] = try await withCheckedThrowingContinuation { continuation in
        DispatchQueue.global().async {
            continuation.resume(with: Result {
                var buffer = [UInt8](repeating: 0, count: 128)
                return try (0..<2).compactMap { _ in try receiver.receive(into: &buffer)?.bytes }
            })
        }
    }
    let expected = DiscoveryPacket(sender: 1, body: .request)
    #expect(try packets.map { try DiscoveryPacket(decoding: $0) } == [expected, expected])
    await client.close()
    try await browsing.value
}
