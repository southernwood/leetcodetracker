import Foundation
import Network
import Combine

final class NetworkMonitor: ObservableObject {

    static let shared = NetworkMonitor()

    @Published var isConnected: Bool = true

    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "dev.leetcodetracker.network")

    private init() { 
        startMonitoring()
    }

    private func startMonitoring() {
        monitor.pathUpdateHandler = { [weak self] path in
            let connected = (path.status == .satisfied)

            DispatchQueue.main.async {
                self?.isConnected = connected
            }
        }

        monitor.start(queue: queue)
    }
}