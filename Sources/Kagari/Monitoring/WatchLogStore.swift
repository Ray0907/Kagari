import Foundation

actor WatchLogStore {
	static var default_file_url: URL {
		FileManager.default.urls(
			for: .applicationSupportDirectory,
			in: .userDomainMask
		)[0]
			.appendingPathComponent("Kagari", isDirectory: true)
			.appendingPathComponent("watch-log.json")
	}

	private let file_url: URL
	private let duration_retention: TimeInterval
	private var archive_log = WatchLogArchive.empty
	private var error_message: String?
	private var is_loaded = false

	init(
		file_url: URL = WatchLogStore.default_file_url,
		duration_retention: TimeInterval = 24 * 60 * 60
	) {
		self.file_url = file_url
		self.duration_retention = duration_retention
	}

	func load(at time_current: Date = .now) -> WatchLogState {
		guard !is_loaded else {
			_ = prune(at: time_current)
			return makeState()
		}
		is_loaded = true
		guard FileManager.default.fileExists(atPath: file_url.path) else {
			return makeState()
		}
		do {
			let data_archive = try Data(contentsOf: file_url)
			archive_log = try JSONDecoder().decode(
				WatchLogArchive.self,
				from: data_archive
			)
			let closed_interrupted = closeInterruptedIncident()
			if closed_interrupted || prune(at: time_current) {
				persist()
			}
		} catch {
			archive_log = .empty
			error_message = "Watch Log could not read its local history."
		}
		return makeState()
	}

	func record(
		snapshot snapshot_new: SystemSnapshot,
		reaction reaction_new: KagariReaction
	) -> WatchLogState {
		if !is_loaded {
			_ = load(at: snapshot_new.time_sampled)
		}
		let changed_persisted_sample = updateSamples(with: snapshot_new)
		let changed_status = updateIncidents(
			snapshot: snapshot_new,
			reaction: reaction_new
		)
		let removed_expired = prune(at: snapshot_new.time_sampled)
		if changed_persisted_sample || changed_status || removed_expired {
			persist()
		}
		return makeState()
	}

	func pause(at time_current: Date = .now) -> WatchLogState {
		if !is_loaded {
			_ = load(at: time_current)
		}
		guard archive_log.status_current != .healthy else {
			return makeState()
		}
		closeActiveIncident(at: time_current)
		archive_log.status_current = .healthy
		persist()
		return makeState()
	}

	func clear() -> WatchLogState {
		archive_log = .empty
		error_message = nil
		do {
			if FileManager.default.fileExists(atPath: file_url.path) {
				try FileManager.default.removeItem(at: file_url)
			}
		} catch {
			error_message = "Watch Log could not clear its local history."
		}
		return makeState()
	}

	private func updateSamples(with snapshot_new: SystemSnapshot) -> Bool {
		let sample_new = WatchLogSample(snapshot: snapshot_new)
		guard let index_last = archive_log.samples.indices.last else {
			archive_log.samples.append(sample_new)
			return true
		}
		if archive_log.samples[index_last].time_bucket == sample_new.time_bucket {
			let thermal_previous = archive_log.samples[index_last].thermal_peak
			archive_log.samples[index_last].add(snapshot_new)
			return archive_log.samples[index_last].thermal_peak != thermal_previous
		}
		archive_log.samples.append(sample_new)
		return true
	}

	private func updateIncidents(
		snapshot snapshot_new: SystemSnapshot,
		reaction reaction_new: KagariReaction
	) -> Bool {
		let status_new = WatchLogStatus.make(
			snapshot: snapshot_new,
			reaction: reaction_new
		)
		guard status_new != archive_log.status_current else {
			updateActiveIncident(with: snapshot_new)
			return false
		}
		closeActiveIncident(at: snapshot_new.time_sampled)
		if status_new != .healthy {
			archive_log.incidents.append(
				WatchLogIncident(status: status_new, snapshot: snapshot_new)
			)
		}
		archive_log.status_current = status_new
		return true
	}

	private func updateActiveIncident(with snapshot_new: SystemSnapshot) {
		guard archive_log.status_current != .healthy,
			let index_active = archive_log.incidents.lastIndex(
				where: { $0.time_ended == nil }
			) else {
			return
		}
		archive_log.incidents[index_active].update(with: snapshot_new)
	}

	private func closeActiveIncident(at time_ended: Date) {
		guard let index_active = archive_log.incidents.lastIndex(
			where: { $0.time_ended == nil }
		) else {
			return
		}
		archive_log.incidents[index_active].end(at: time_ended)
	}

	private func closeInterruptedIncident() -> Bool {
		guard let index_active = archive_log.incidents.lastIndex(
			where: { $0.time_ended == nil }
		) else {
			archive_log.status_current = .healthy
			return false
		}
		let time_last_sample = archive_log.samples.last?.time_bucket
			?? archive_log.incidents[index_active].time_started
		archive_log.incidents[index_active].end(at: time_last_sample)
		archive_log.status_current = .healthy
		return true
	}

	@discardableResult
	private func prune(at time_current: Date) -> Bool {
		let time_cutoff = time_current.addingTimeInterval(-duration_retention)
		let count_samples = archive_log.samples.count
		let count_incidents = archive_log.incidents.count
		archive_log.samples.removeAll {
			$0.time_bucket < time_cutoff
		}
		archive_log.incidents.removeAll { incident_log in
			guard let time_ended = incident_log.time_ended else {
				return false
			}
			return time_ended < time_cutoff
		}
		return count_samples != archive_log.samples.count
			|| count_incidents != archive_log.incidents.count
	}

	private func persist() {
		do {
			let directory_log = file_url.deletingLastPathComponent()
			try FileManager.default.createDirectory(
				at: directory_log,
				withIntermediateDirectories: true
			)
			let encoder_archive = JSONEncoder()
			encoder_archive.outputFormatting = [.sortedKeys]
			let data_archive = try encoder_archive.encode(archive_log)
			try data_archive.write(to: file_url, options: .atomic)
			error_message = nil
		} catch {
			error_message = "Watch Log could not save its local history."
		}
	}

	private func makeState() -> WatchLogState {
		WatchLogState(
			samples: archive_log.samples,
			incidents: archive_log.incidents,
			error_message: error_message
		)
	}
}
