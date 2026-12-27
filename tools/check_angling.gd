extends SceneTree
## Run from game/ via --headless --script ../tools/check_angling.gd.
const Book=preload("res://scripts/angling_notes.gd")
var failed:=0

func check(ok:bool,label:String)->void:
	if not ok:
		failed+=1
		push_error(label)

func _initialize()->void:
	var path:=OS.get_cache_dir().path_join("haidian-check-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()])
	var book:=Book.new()
	book.open(path)
	check(book.rows.is_empty() and book.readable,"fresh book")
	for id in 9:
		check(book.record(id,14.+id)=="首次钓获","first capture")
	check(book.record(6,13.)=="第 2 尾","shorter")
	check(book.record(6,21.6)=="刷新纪录","better")
	book=Book.new()
	book.open(path)
	check(book.total()==11 and book.rows.size()==9,"reloaded counts")
	check(book.rows.get("6",[])==[3,216],"millimetres")
	for item in ["partial","{}",'{"v":1,"entries":{"10":[1,120]}}','{"v":1,"entries":{"8":[1,0]}}','{"v":1,"entries":{"6":[1.1,220]}}']:
		var f:=FileAccess.open(path,FileAccess.WRITE)
		f.store_string(item)
		f.close()
		book.open(path)
		check(not book.readable and book.rows.is_empty(),"invalid data")
		check(book.record(2,26.)=="本次临时记录" and book.total()==1,"temporary entry")
		check(FileAccess.get_file_as_string(path)==item,"preserve invalid file")
	DirAccess.remove_absolute(path)
	book.open("")
	check(book.record(-1,11.)=="" and book.record(0,NAN)=="" and book.total()==0,"reject invalid")
	print("[Angling] disk tests, failures ",failed)
	quit(0 if failed==0 else 1)
