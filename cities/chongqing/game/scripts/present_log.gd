extends Logger
## Rendering errors can arrive from the render thread. Do not call the scene
## tree, the window server, or any logging routine here. Only hand off a count.
var lock:=Mutex.new()
var lost:=0
func _log_error(_function:String,_file:String,_line:int,code:String,rationale:String,_notify:bool,_type:int,_traces:Array[ScriptBacktrace])->void:
	if "VK_ERROR_SURFACE_LOST_KHR" in code or "VK_ERROR_SURFACE_LOST_KHR" in rationale:
		lock.lock()
		lost+=1
		lock.unlock()

func take_count()->int:
	lock.lock()
	var n:=lost
	lost=0
	lock.unlock()
	return n
