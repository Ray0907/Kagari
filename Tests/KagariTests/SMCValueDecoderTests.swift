import Testing
@testable import Kagari

@Suite("SMC value decoder")
struct SMCValueDecoderTests {
	@Test("Fixed-point temperature values decode from big-endian bytes")
	func decodesTemperature() {
		let value_temperature = SMCValueDecoder.decode(
			[0x32, 0x80],
			type_data: 0x7370_3738
		)

		#expect(value_temperature == 50.5)
	}

	@Test("Fan speeds decode from fpe2 values")
	func decodesFanSpeed() {
		let value_fan = SMCValueDecoder.decode(
			[0x0f, 0xa0],
			type_data: 0x6670_6532
		)

		#expect(value_fan == 1_000)
	}

	@Test("Unknown and truncated values remain unavailable")
	func rejectsUnsupportedValues() {
		#expect(
			SMCValueDecoder.decode(
				[0x01],
				type_data: 0x7370_3738
			) == nil
		)
		#expect(
			SMCValueDecoder.decode(
				[0x01, 0x02],
				type_data: 0x7878_7878
			) == nil
		)
	}
}
