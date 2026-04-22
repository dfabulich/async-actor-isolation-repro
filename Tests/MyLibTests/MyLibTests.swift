import Testing
import OSLog
import Foundation
@testable import MyLib

let logger: Logger = Logger(subsystem: "MyLib", category: "Tests")

@Suite struct MyLibTests {


  @Test func actorOrdering_call2BetweenPerformAsyncAndAlwaysSwitch() async throws {
    ConcurrencyOrderLog.reset()
    print("actorOrdering_call2BetweenPerformAsyncAndAlwaysSwitch test start")
    let actor = MyActor(s: S())

    let callTask = Task {
      await actor.call()
    }
    try? await Task.sleep(for: .milliseconds(10))
    await actor.call2()
    await callTask.value

    let events = ConcurrencyOrderLog.snapshot()

    guard
      let performAsyncEnd = events.firstIndex(of: "performAsync_end"),
      let call2Index = events.firstIndex(of: "call2"),
      let alwaysSwitchEnd = events.firstIndex(of: "alwaysSwitch_end")
    else {
      #expect(false, "expected performAsync_end, call2, alwaysSwitch_end in log; got: \(events)")
      return
    }

    #expect(
      performAsyncEnd < call2Index,
      "call2 should run strictly after performAsync completes (Swift actor isolation); got: \(events)"
    )
    #expect(
      call2Index < alwaysSwitchEnd,
      "call2 should run before alwaysSwitch finishes; got: \(events)"
    )
  }
}
