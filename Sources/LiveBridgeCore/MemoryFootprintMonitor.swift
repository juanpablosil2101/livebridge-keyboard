import Foundation
#if canImport(Darwin)
import Darwin
#endif

public enum MemoryFootprintMonitor {
    /// Strict Jetsam safety ceiling for LiveBridgeKeyboard (< 35 MB).
    public static let keyboardExtensionBudgetMB: Double = 35.0

    /// Returns the process physical memory footprint (`phys_footprint`) in MB as accounted by iOS Jetsam.
    public static func currentFootprintMB() -> Double {
        #if canImport(Darwin)
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(
            MemoryLayout<task_vm_info_data_t>.stride / MemoryLayout<natural_t>.stride
        )
        let result: kern_return_t = withUnsafeMutablePointer(to: &info) { infoPtr in
            infoPtr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), intPtr, &count)
            }
        }
        guard result == KERN_SUCCESS else { return 0.0 }
        return Double(info.phys_footprint) / (1024.0 * 1024.0)
        #else
        return 0.0
        #endif
    }

    public static func isWithinKeyboardBudget() -> Bool {
        let mb = currentFootprintMB()
        return mb == 0.0 || mb < keyboardExtensionBudgetMB
    }
}
