import Foundation
import IOKit

final class SMCReader {
	private var connection_smc: io_connect_t = 0

	init?() {
		guard let matching_smc = IOServiceMatching("AppleSMC") else {
			return nil
		}
		let service_smc = IOServiceGetMatchingService(kIOMainPortDefault, matching_smc)
		guard service_smc != 0 else {
			return nil
		}
		defer { IOObjectRelease(service_smc) }
		guard IOServiceOpen(
			service_smc,
			mach_task_self_,
			0,
			&connection_smc
		) == KERN_SUCCESS else {
			return nil
		}
	}

	deinit {
		if connection_smc != 0 {
			IOServiceClose(connection_smc)
		}
	}

	func readTemperature() -> Double? {
		let keys_temperature = [
			"Tp0P", "Tp0H", "Tp01", "Tp05", "TC0P",
			"TC0D", "TC0E", "TC0F", "TG0P", "Ts0P"
		]
		return keys_temperature
			.compactMap(readValue)
			.filter { $0 >= 10 && $0 <= 125 }
			.max()
	}

	func readFanSpeed() -> Double? {
		let count_fan = Int(readValue(for: "FNum") ?? 0)
		let count_candidate = max(2, count_fan)
		let speeds_fan = (0..<count_candidate).compactMap { index_fan in
			readValue(for: "F\(index_fan)Ac")
		}
		return speeds_fan.filter { $0 > 0 && $0 < 20_000 }.max()
	}

	private func readValue(for key_name: String) -> Double? {
		guard key_name.utf8.count == 4 else {
			return nil
		}
		var input_data = SMCKeyData()
		var output_data = SMCKeyData()
		input_data.key = key_name.utf8.reduce(UInt32(0)) { value_key, byte_key in
			(value_key << 8) + UInt32(byte_key)
		}
		input_data.data8 = SMCCommand.readKeyInfo.rawValue
		guard call(input_data, output: &output_data) else {
			return nil
		}

		input_data.key_info.data_size = output_data.key_info.data_size
		input_data.data8 = SMCCommand.readBytes.rawValue
		guard call(input_data, output: &output_data) else {
			return nil
		}

		let bytes_value = withUnsafeBytes(of: output_data.bytes) { buffer_value in
			Array(buffer_value.prefix(Int(output_data.key_info.data_size)))
		}
		return SMCValueDecoder.decode(
			bytes_value,
			type_data: output_data.key_info.data_type
		)
	}

	private func call(
		_ input_data: SMCKeyData,
		output output_data: inout SMCKeyData
	) -> Bool {
		var input_mutable = input_data
		var size_output = MemoryLayout<SMCKeyData>.stride
		let result = withUnsafePointer(to: &input_mutable) { pointer_input in
			withUnsafeMutablePointer(to: &output_data) { pointer_output in
				IOConnectCallStructMethod(
					connection_smc,
					2,
					pointer_input,
					MemoryLayout<SMCKeyData>.stride,
					pointer_output,
					&size_output
				)
			}
		}
		return result == KERN_SUCCESS
	}

}

enum SMCValueDecoder {
	static func decode(_ bytes_value: [UInt8], type_data: UInt32) -> Double? {
		let name_type = String(
			bytes: [
				UInt8((type_data >> 24) & 0xff),
				UInt8((type_data >> 16) & 0xff),
				UInt8((type_data >> 8) & 0xff),
				UInt8(type_data & 0xff)
			],
			encoding: .ascii
		)
		guard let name_type else {
			return nil
		}
		switch name_type {
		case "sp78":
			guard bytes_value.count >= 2 else { return nil }
			let raw_value = Int16(bitPattern: readUInt16(bytes_value))
			return Double(raw_value) / 256
		case "fpe2":
			guard bytes_value.count >= 2 else { return nil }
			return Double(readUInt16(bytes_value)) / 4
		case "flt ":
			guard bytes_value.count >= 4 else { return nil }
			let raw_value = readUInt32(bytes_value)
			return Double(Float(bitPattern: raw_value))
		case "ui8 ":
			return bytes_value.first.map(Double.init)
		case "ui16":
			guard bytes_value.count >= 2 else { return nil }
			return Double(readUInt16(bytes_value))
		default:
			return nil
		}
	}

	private static func readUInt16(_ bytes_value: [UInt8]) -> UInt16 {
		(UInt16(bytes_value[0]) << 8) | UInt16(bytes_value[1])
	}

	private static func readUInt32(_ bytes_value: [UInt8]) -> UInt32 {
		(UInt32(bytes_value[0]) << 24)
			| (UInt32(bytes_value[1]) << 16)
			| (UInt32(bytes_value[2]) << 8)
			| UInt32(bytes_value[3])
	}
}

private enum SMCCommand: UInt8 {
	case readBytes = 5
	case readKeyInfo = 9
}

private struct SMCVersion {
	var major: UInt8 = 0
	var minor: UInt8 = 0
	var build: UInt8 = 0
	var reserved: UInt8 = 0
	var release: UInt16 = 0
}

private struct SMCPowerLimit {
	var version: UInt16 = 0
	var length: UInt16 = 0
	var cpu_limit: UInt32 = 0
	var gpu_limit: UInt32 = 0
	var memory_limit: UInt32 = 0
}

private struct SMCKeyInfo {
	var data_size: UInt32 = 0
	var data_type: UInt32 = 0
	var attributes: UInt8 = 0
}

private struct SMCBytes {
	var value: (
		UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8,
		UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8,
		UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8,
		UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8
	) = (
		0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0
	)
}

private struct SMCKeyData {
	var key: UInt32 = 0
	var version = SMCVersion()
	var power_limit = SMCPowerLimit()
	var key_info = SMCKeyInfo()
	var result: UInt8 = 0
	var status: UInt8 = 0
	var data8: UInt8 = 0
	var data32: UInt32 = 0
	var bytes = SMCBytes()
}
