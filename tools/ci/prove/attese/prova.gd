extends Node
# File di prova di tools/ci/controllo_attese.py (--prova): le righe segnate NON AMMESSA devono uscire, le altre no.

var _compito := -1
var _sem := Semaphore.new()
var _t := Thread.new()


func ammessa_a_fotogrammi() -> void:
	while not WorkerThreadPool.is_task_completed(_compito):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(_compito)


func bloccante() -> void:
	WorkerThreadPool.wait_for_task_completion(_compito)  # NON AMMESSA
	WorkerThreadPool.wait_for_group_task_completion(_compito)  # NON AMMESSA


func semaforo() -> void:
	_sem.wait()  # NON AMMESSA
	_sem.try_wait()
	_t.wait_to_finish()  # NON AMMESSA


func caricamento(p: String) -> void:
	var s := ResourceLoader.load_threaded_get_status(p)
	var r := ResourceLoader.load_threaded_get(p)  # NON AMMESSA
	# ResourceLoader.load_threaded_get(p) in un commento non conta
	print("load_threaded_get(p) in una stringa non conta", s, r)


class Interna:
	func aspetta(c: int) -> void:
		WorkerThreadPool.wait_for_task_completion(c)  # NON AMMESSA

	func ammessa(c: int) -> void:
		WorkerThreadPool.wait_for_task_completion(c)
