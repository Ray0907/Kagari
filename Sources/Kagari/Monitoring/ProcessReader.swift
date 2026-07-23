import Darwin
import Foundation

struct ProcessReader {
	private var cpu_times_previous: [pid_t: UInt64] = [:]
	private var time_previous: Date?

	mutating func sample(at time_current: Date) -> [ProcessSnapshot] {
		let pids_process = readProcessIdentifiers()
		let interval_nanoseconds = max(
			1,
			time_previous.map {
				time_current.timeIntervalSince($0) * 1_000_000_000
			} ?? 1
		)
		time_previous = time_current

		var cpu_times_current: [pid_t: UInt64] = [:]
		var processes_current: [ProcessSnapshot] = []
		for id_process in pids_process where id_process > 0 {
			guard let info_process = readTaskInfo(for: id_process) else {
				continue
			}
			let time_cpu = info_process.pti_total_user + info_process.pti_total_system
			cpu_times_current[id_process] = time_cpu
			let time_previous = cpu_times_previous[id_process] ?? time_cpu
			let time_delta = time_cpu >= time_previous ? time_cpu - time_previous : 0
			let percent_cpu = Double(time_delta) / interval_nanoseconds * 100
			let name_process = readName(for: id_process)
			guard !name_process.isEmpty else {
				continue
			}
			processes_current.append(
				ProcessSnapshot(
					id: id_process,
					name: name_process,
					cpu_percent: min(999, max(0, percent_cpu)),
					memory_bytes: info_process.pti_resident_size,
					thread_count: Int(info_process.pti_threadnum)
				)
			)
		}
		cpu_times_previous = cpu_times_current
		return processes_current
			.sorted { process_left, process_right in
				if process_left.cpu_percent == process_right.cpu_percent {
					return process_left.memory_bytes > process_right.memory_bytes
				}
				return process_left.cpu_percent > process_right.cpu_percent
			}
			.prefix(12)
			.map { $0 }
	}

	private func readProcessIdentifiers() -> [pid_t] {
		var pids_process = [pid_t](repeating: 0, count: 4_096)
		let size_buffer = Int32(pids_process.count * MemoryLayout<pid_t>.stride)
		let bytes_written = pids_process.withUnsafeMutableBytes { buffer_pids in
			proc_listpids(
				UInt32(PROC_ALL_PIDS),
				0,
				buffer_pids.baseAddress,
				size_buffer
			)
		}
		guard bytes_written > 0 else {
			return []
		}
		return Array(pids_process.prefix(Int(bytes_written) / MemoryLayout<pid_t>.stride))
	}

	private func readTaskInfo(for id_process: pid_t) -> proc_taskinfo? {
		var info_process = proc_taskinfo()
		let size_info = Int32(MemoryLayout<proc_taskinfo>.stride)
		let bytes_read = withUnsafeMutablePointer(to: &info_process) { pointer_info in
			proc_pidinfo(
				id_process,
				PROC_PIDTASKINFO,
				0,
				pointer_info,
				size_info
			)
		}
		return bytes_read == size_info ? info_process : nil
	}

	private func readName(for id_process: pid_t) -> String {
		var name_buffer = [CChar](repeating: 0, count: Int(MAXPATHLEN))
		let bytes_read = proc_name(
			id_process,
			&name_buffer,
			UInt32(name_buffer.count)
		)
		guard bytes_read > 0 else {
			return ""
		}
		let bytes_name = name_buffer
			.prefix { $0 != 0 }
			.map { UInt8(bitPattern: $0) }
		return String(decoding: bytes_name, as: UTF8.self)
	}
}
