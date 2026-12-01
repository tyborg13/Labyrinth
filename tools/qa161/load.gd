extends SceneTree

const WORKERS := 3
const ITERATIONS_PER_BATCH := 65536
const CHECKSUM_MULTIPLIER := 1664525
const CHECKSUM_MASK := 0x7fffffff

var _mutex := Mutex.new()
var _started := 0
var _stopping := false
var _checksum := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or FileAccess.file_exists(args[0]):
		printerr("QA161 LOAD needs the path to an absent stop file")
		quit(1)
		return
	var task := WorkerThreadPool.add_group_task(_burn_cpu, WORKERS, WORKERS)
	while _started_count() < WORKERS: await process_frame
	print("QA161 LOAD READY workers=%d" % WORKERS)
	while not FileAccess.file_exists(args[0]): await process_frame
	_mutex.lock()
	_stopping = true
	_mutex.unlock()
	WorkerThreadPool.wait_for_group_task_completion(task)
	print("QA161 LOAD DONE workers=%d checksum=%d" % [WORKERS, _checksum])
	quit()

func _started_count() -> int:
	_mutex.lock()
	var count := _started
	_mutex.unlock()
	return count

func _burn_cpu(index: int) -> void:
	_mutex.lock()
	_started += 1
	_mutex.unlock()
	var value := index + 1
	while true:
		for step: int in ITERATIONS_PER_BATCH:
			value = (value * CHECKSUM_MULTIPLIER + step) & CHECKSUM_MASK
		_mutex.lock()
		if _stopping:
			_checksum ^= value
			_mutex.unlock()
			return
		_mutex.unlock()
