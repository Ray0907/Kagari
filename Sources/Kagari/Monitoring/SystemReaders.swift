import Darwin
import Foundation
import IOKit
import IOKit.ps

struct CPUReader {
	private var ticks_previous: [UInt64]?

	mutating func sample() -> Double {
		var count_cpu: natural_t = 0
		var info_cpu: processor_info_array_t?
		var count_info: mach_msg_type_number_t = 0
		let result = host_processor_info(
			mach_host_self(),
			PROCESSOR_CPU_LOAD_INFO,
			&count_cpu,
			&info_cpu,
			&count_info
		)
		guard result == KERN_SUCCESS, let info_cpu else {
			return 0
		}
		defer {
			let address_info = vm_address_t(UInt(bitPattern: info_cpu))
			let size_info = vm_size_t(count_info)
				* vm_size_t(MemoryLayout<integer_t>.stride)
			vm_deallocate(mach_task_self_, address_info, size_info)
		}

		let buffer_info = UnsafeBufferPointer(start: info_cpu, count: Int(count_info))
		var ticks_current = [UInt64](repeating: 0, count: Int(CPU_STATE_MAX))
		for index_cpu in 0..<Int(count_cpu) {
			let offset_cpu = index_cpu * Int(CPU_STATE_MAX)
			for index_state in 0..<Int(CPU_STATE_MAX) {
				ticks_current[index_state] += UInt64(
					max(0, buffer_info[offset_cpu + index_state])
				)
			}
		}

		guard let ticks_previous else {
			self.ticks_previous = ticks_current
			return 0
		}
		self.ticks_previous = ticks_current

		let deltas_tick = zip(ticks_current, ticks_previous).map { current, previous in
			current >= previous ? current - previous : 0
		}
		let idle_tick = deltas_tick[Int(CPU_STATE_IDLE)]
		let total_tick = deltas_tick.reduce(0, +)
		guard total_tick > 0 else {
			return 0
		}
		return Double(total_tick - idle_tick) / Double(total_tick) * 100
	}
}

enum MemoryReader {
	static func sample() -> (
		percent: Double,
		used_bytes: UInt64,
		total_bytes: UInt64
	) {
		var statistics_vm = vm_statistics64_data_t()
		var count_statistics = mach_msg_type_number_t(
			MemoryLayout<vm_statistics64_data_t>.stride
				/ MemoryLayout<integer_t>.stride
		)
		let result = withUnsafeMutablePointer(to: &statistics_vm) { pointer_statistics in
			pointer_statistics.withMemoryRebound(
				to: integer_t.self,
				capacity: Int(count_statistics)
			) { pointer_rebound in
				host_statistics64(
					mach_host_self(),
					HOST_VM_INFO64,
					pointer_rebound,
					&count_statistics
				)
			}
		}

		let total_bytes = ProcessInfo.processInfo.physicalMemory
		guard result == KERN_SUCCESS, total_bytes > 0 else {
			return (0, 0, total_bytes)
		}
		let page_bytes = UInt64(getpagesize())
		let used_pages = UInt64(statistics_vm.active_count)
			+ UInt64(statistics_vm.wire_count)
			+ UInt64(statistics_vm.compressor_page_count)
		let used_bytes = min(total_bytes, used_pages * page_bytes)
		return (
			Double(used_bytes) / Double(total_bytes) * 100,
			used_bytes,
			total_bytes
		)
	}
}

enum DiskReader {
	static func sample() -> (free_bytes: UInt64, total_bytes: UInt64) {
		guard let attributes_disk = try? FileManager.default.attributesOfFileSystem(
			forPath: NSHomeDirectory()
		) else {
			return (0, 0)
		}
		let total_bytes = (attributes_disk[.systemSize] as? NSNumber)?.uint64Value ?? 0
		let free_bytes = (
			attributes_disk[.systemFreeSize] as? NSNumber
		)?.uint64Value ?? 0
		return (free_bytes, total_bytes)
	}
}

struct NetworkReader {
	private var received_previous: UInt64?
	private var sent_previous: UInt64?
	private var time_previous: Date?

	mutating func sample(
		at time_current: Date
	) -> (download_per_second: Double, upload_per_second: Double) {
		let counters_current = readCounters()
		guard let received_previous,
			let sent_previous,
			let time_previous else {
			self.received_previous = counters_current.received
			self.sent_previous = counters_current.sent
			self.time_previous = time_current
			return (0, 0)
		}

		self.received_previous = counters_current.received
		self.sent_previous = counters_current.sent
		self.time_previous = time_current

		let interval_seconds = max(0.001, time_current.timeIntervalSince(time_previous))
		let received_delta = counters_current.received >= received_previous
			? counters_current.received - received_previous
			: 0
		let sent_delta = counters_current.sent >= sent_previous
			? counters_current.sent - sent_previous
			: 0
		return (
			Double(received_delta) / interval_seconds,
			Double(sent_delta) / interval_seconds
		)
	}

	private func readCounters() -> (received: UInt64, sent: UInt64) {
		var addresses_head: UnsafeMutablePointer<ifaddrs>?
		guard getifaddrs(&addresses_head) == 0, let addresses_head else {
			return (0, 0)
		}
		defer { freeifaddrs(addresses_head) }

		var received_total: UInt64 = 0
		var sent_total: UInt64 = 0
		var address_current: UnsafeMutablePointer<ifaddrs>? = addresses_head
		while let address = address_current {
			let interface = address.pointee
			let flags_interface = Int32(interface.ifa_flags)
			let is_up = flags_interface & IFF_UP != 0
			let is_loopback = flags_interface & IFF_LOOPBACK != 0
			if is_up,
				!is_loopback,
				interface.ifa_addr?.pointee.sa_family == UInt8(AF_LINK),
				let data_interface = interface.ifa_data {
				let data = data_interface.assumingMemoryBound(to: if_data.self).pointee
				received_total += UInt64(data.ifi_ibytes)
				sent_total += UInt64(data.ifi_obytes)
			}
			address_current = interface.ifa_next
		}
		return (received_total, sent_total)
	}
}

struct BatteryReading {
	let percent: Double?
	let is_charging: Bool
}

enum PowerReader {
	static func sample() -> BatteryReading {
		guard let info_blob = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
			let source_list = IOPSCopyPowerSourcesList(info_blob)?.takeRetainedValue()
				as? [CFTypeRef] else {
			return BatteryReading(percent: nil, is_charging: false)
		}

		for source in source_list {
			guard let description = IOPSGetPowerSourceDescription(
				info_blob,
				source
			)?.takeUnretainedValue() as? [String: Any] else {
				continue
			}
			let capacity_current = (
				description[kIOPSCurrentCapacityKey as String] as? NSNumber
			)?.doubleValue
			let capacity_maximum = (
				description[kIOPSMaxCapacityKey as String] as? NSNumber
			)?.doubleValue
			let is_charging = (
				description[kIOPSIsChargingKey as String] as? NSNumber
			)?.boolValue ?? false
			guard let capacity_current,
				let capacity_maximum,
				capacity_maximum > 0 else {
				continue
			}
			return BatteryReading(
				percent: capacity_current / capacity_maximum * 100,
				is_charging: is_charging
			)
		}
		return BatteryReading(percent: nil, is_charging: false)
	}
}

enum GPUReader {
	static func sample() -> Double? {
		var iterator_service: io_iterator_t = 0
		guard let matching_service = IOServiceMatching("IOAccelerator"),
			IOServiceGetMatchingServices(
				kIOMainPortDefault,
				matching_service,
				&iterator_service
			) == KERN_SUCCESS else {
			return nil
		}
		defer { IOObjectRelease(iterator_service) }

		let keys_utilization = [
			"Device Utilization %",
			"GPU Core Utilization",
			"GPU Activity(%)"
		]
		var values_utilization: [Double] = []
		var service_current = IOIteratorNext(iterator_service)
		while service_current != 0 {
			defer { IOObjectRelease(service_current) }
			if let property = IORegistryEntryCreateCFProperty(
				service_current,
				"PerformanceStatistics" as CFString,
				kCFAllocatorDefault,
				0
			)?.takeRetainedValue() as? [String: Any] {
				for key in keys_utilization {
					if let number_value = property[key] as? NSNumber {
						let value_raw = number_value.doubleValue
						let value_percent = value_raw <= 1 ? value_raw * 100 : value_raw
						values_utilization.append(min(100, max(0, value_percent)))
						break
					}
				}
			}
			service_current = IOIteratorNext(iterator_service)
		}
		return values_utilization.max()
	}
}
