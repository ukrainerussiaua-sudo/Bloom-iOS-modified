#if DEBUG
    import Foundation

    struct DebugMemory {
        let totalBytes: UInt64
        let goMemory: BloomRootMemory

        var processMB: Double {
            totalBytes.megabytes
        }

        var appMB: Double {
            appBytes.megabytes
        }

        var goUsedMB: Double {
            goUsedBytes.megabytes
        }

        var goReservedMB: Double {
            goReservedBytes.megabytes
        }

        private var goUsedBytes: UInt64 {
            let used = goMemory.heapInuse
                + goMemory.stackInuse
                + goMemory.mspanInuse
                + goMemory.mcacheInuse
                + goMemory.buckHashSys
                + goMemory.gcSys
                + goMemory.otherSys
            return min(used, goReservedBytes)
        }

        private var goReservedBytes: UInt64 {
            min(goMemory.sys, totalBytes)
        }

        private var appBytes: UInt64 {
            totalBytes > goUsedBytes ? totalBytes - goUsedBytes : 0
        }
    }

    private extension UInt64 {
        var megabytes: Double {
            Double(self) / 1_048_576
        }
    }
#endif
