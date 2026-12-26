import Foundation
import Combine

final class CooldownTimer: ObservableObject {
    @Published var remaining: Int = 0
    private var timer: Timer?

    func start(seconds: Int) {
        timer?.invalidate()
        remaining = max(0, seconds)
        guard remaining > 0 else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self else { return }
            if self.remaining > 0 {
                self.remaining -= 1
            }
            if self.remaining <= 0 {
                self.timer?.invalidate()
                self.timer = nil
            }
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        remaining = 0
    }

    deinit {
        timer?.invalidate()
    }
}
