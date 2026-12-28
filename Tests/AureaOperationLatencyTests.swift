import Foundation

var fast = AureaOperationLatency()
fast.frame = 0.4
fast.model = 6.0
fast.pointer = 0.8
fast.settle = 1.5
expectEqual((fast.total * 10).rounded(), 87)
expect(fast.withinTarget)
expectEqual(fast.slowestStage, "model")
expectEqual(fast.line(),
            "op-latency frame=400 model=6000 pointer=800 settle=1500 total=8700 target=1 slowest=model")

var slow = AureaOperationLatency()
slow.frame = 2.0
slow.model = 12.0
slow.pointer = 1.0
slow.settle = 1.2
expect(!slow.withinTarget)
expect(slow.line().contains("target=0"))
expectEqual(AureaOperationLatency.targetSeconds, 10.2)
finish("AureaOperationLatencyTests")
