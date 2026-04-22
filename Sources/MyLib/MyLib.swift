import Foundation

/// Records named events in order so tests can synchronously assert scheduling without relying on `print` parsing.
public enum ConcurrencyOrderLog {
  private final class Backend: @unchecked Sendable {
    let lock = NSLock()
    var events: [String] = []
  }

  private static let backend = Backend()

  static func reset() {
    backend.lock.withLock { backend.events.removeAll(keepingCapacity: false) }
  }

  static func record(_ event: String) {
    backend.lock.withLock {
      print(event)
      backend.events.append(event)
    }
  }

  /// Snapshot of events recorded so far (newest appends last).
  static func snapshot() -> [String] {
    backend.lock.withLock { Array(backend.events) }
  }
}

func busySpin(duration: TimeInterval = 0.15) {
  let deadline = Date().timeIntervalSinceReferenceDate + duration
  while Date().timeIntervalSinceReferenceDate < deadline {}
}

public struct S: Sendable {

  nonisolated(nonsending)
  func performAsync() async {
    ConcurrencyOrderLog.record("performAsync_start")
    busySpin()
    ConcurrencyOrderLog.record("performAsync_end")
  }

  @concurrent
  func alwaysSwitch() async {
    ConcurrencyOrderLog.record("alwaysSwitch_start")
    busySpin()
    ConcurrencyOrderLog.record("alwaysSwitch_end")
  }
}

public actor MyActor {
  let s: S
  init(s: S) {
    self.s = s
  }

  public func call() async {
    ConcurrencyOrderLog.record("call_start")
    await s.performAsync() // runs on actor's executor until spin completes

    await s.alwaysSwitch() // switches to global generic executor; suspends here so `call2` can run
    ConcurrencyOrderLog.record("call_end")
  }

  public func call2() async {
    ConcurrencyOrderLog.record("call2")
  }
}
