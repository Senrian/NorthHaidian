extends RefCounted
## Catch-and-release observations stay independent from the village wallet.
## Old builds may save that wallet with their original schema.
const FILE:="user://angling-v1.json"
var rows:Dictionary={}
var filename:=""
var readable:=true
var synced:=true

func open(path:String)->void:
	filename=path
	rows.clear()
	readable=true
	synced=true
	if filename.is_empty() or not FileAccess.file_exists(filename):return
	var reader:=JSON.new()
	if reader.parse(FileAccess.get_file_as_string(filename))!=OK or not _valid(reader.data):
		readable=false
		synced=false
		return
	for key in reader.data.entries:
		var data:Array=reader.data.entries[key]
		rows[key]=[int(data[0]),int(data[1])]

func _whole(value:Variant,cap:int)->bool:
	return (value is float or value is int) and is_finite(value) and value>0 and floor(value)==value and value<=cap

func _valid(payload:Variant)->bool:
	if not payload is Dictionary or payload.get("v")!=1 or not payload.get("entries") is Dictionary:return false
	for key in payload.entries:
		if key not in ["0","1","2","3","4","5","6","7","8"]:return false
		var data=payload.entries[key]
		if not data is Array or data.size()!=2 or not _whole(data[0],2000000000) or not _whole(data[1],2000):return false
	return true

func record(species:int,cm:float)->String:
	if species<0 or species>=9 or not is_finite(cm) or cm<.1 or cm>200.:return ""
	var key:=str(species)
	var row:Array=rows.get(key,[0,0])
	var mm:=roundi(cm*10.)
	var tag:="首次钓获" if row[0]==0 else ("刷新纪录" if mm>row[1] else "第 %d 尾"%(row[0]+1))
	rows[key]=[mini(row[0]+1,2000000000),maxi(row[1],mm)]
	synced=readable and (filename.is_empty() or _save())
	return tag if synced else "本次临时记录"

func _save()->bool:
	var temp:=filename+".tmp"
	var file:=FileAccess.open(temp,FileAccess.WRITE)
	if not file:return false
	var text:=JSON.stringify({"v":1,"entries":rows})
	file.store_string(text)
	file.close()
	return FileAccess.get_file_as_string(temp)==text and DirAccess.rename_absolute(temp,filename)==OK

func total()->int:
	var count:=0
	for key in rows:count+=rows[key][0]
	return count
