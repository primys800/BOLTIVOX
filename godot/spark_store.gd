extends RefCounted
class_name BoltSparkStore

var account: Node
var root_url: String
var backup_update_time := ""
var backup_revision := -1

func _init(client: Node, project: String):
	account=client
	root_url="https://firestore.googleapis.com/v1/projects/"+project+"/databases/(default)/documents"

static func value_text(value: String) -> Dictionary:
	return {"stringValue":value}

static func value_int(value: int) -> Dictionary:
	return {"integerValue":str(value)}

static func backup_fields(snapshot: Dictionary, revision: int) -> Dictionary:
	var copy:=snapshot.duplicate(true)
	for key in ["rank_proofs","economy_history","session"]:copy.erase(key)
	var payload:=JSON.stringify(copy)
	if payload.length()>120000 or payload.to_utf8_buffer().size()>480000:return {}
	return {"revision":value_int(revision),"payload":value_text(payload)}

static func read_backup(document: Dictionary) -> Dictionary:
	var fields= document.get("fields",{})
	if not fields is Dictionary:return {}
	var revision_field=fields.get("revision",{})
	var payload_field=fields.get("payload",{})
	if not revision_field is Dictionary or not payload_field is Dictionary:return {}
	var revision_text:=String(revision_field.get("integerValue",""))
	if not revision_text.is_valid_int() or int(revision_text)<1:return {}
	var payload:=String(payload_field.get("stringValue",""))
	if payload.length()>120000 or payload.to_utf8_buffer().size()>480000:return {}
	var snapshot=JSON.parse_string(payload)
	if not snapshot is Dictionary or int(snapshot.get("campaign_revision",0))!=3:return {}
	var level=int(snapshot.get("level",0))
	if level<1 or level>11:return {}
	for key in ["rank_proofs","economy_history","session"]:snapshot.erase(key)
	return {"revision":int(revision_text),"state":snapshot}

func read_cloud() -> Dictionary:
	backup_update_time=""
	backup_revision=-1
	var result: Dictionary=await account.request(root_url+"/sparkBackups/"+account.uid.uri_encode(),HTTPClient.METHOD_GET,{},account.id_token)
	if result.code==404 and result.data is Dictionary and result.data.get("error") is Dictionary and result.data.error.get("status","")=="NOT_FOUND":
		backup_revision=0
		return {"ok":true,"code":200,"data":{"revision":0,"state":null}}
	if not result.ok:return result
	var decoded:=read_backup(result.data)
	if decoded.is_empty():return {"ok":false,"code":400,"data":{}}
	backup_update_time=String(result.data.get("updateTime",""))
	if backup_update_time=="":return {"ok":false,"code":400,"data":{}}
	backup_revision=int(decoded.revision)
	return {"ok":true,"code":200,"data":decoded}

func write_cloud(snapshot: Dictionary, expected: int) -> Dictionary:
	if expected!=backup_revision or expected<0:return {"ok":false,"code":409,"data":{}}
	var fields:=backup_fields(snapshot,expected+1)
	if fields.is_empty():return {"ok":false,"code":400,"data":{}}
	var condition: String="?currentDocument.exists=false" if expected==0 else "?currentDocument.updateTime="+backup_update_time.uri_encode()
	var result: Dictionary=await account.request(root_url+"/sparkBackups/"+account.uid.uri_encode()+condition,HTTPClient.METHOD_PATCH,{"fields":fields},account.id_token)
	if not result.ok:
		backup_revision=-1
		backup_update_time=""
		if int(result.code) in [400,409,412]:result.code=409
		return result
	backup_update_time=String(result.data.get("updateTime",""))
	if backup_update_time.is_empty():
		backup_revision=-1
		return {"ok":false,"code":409,"data":{}}
	backup_revision=expected+1
	return {"ok":true,"code":200,"data":{"revision":backup_revision}}

func publish_score(profile: Dictionary, level: int) -> Dictionary:
	var fields: Dictionary={"nickname":value_text(String(profile.get("nickname","Guest"))),"avatar":value_int(int(profile.get("avatar",0))),"level":value_int(clampi(level,0,10))}
	return await account.request(root_url+"/sparkScores/"+account.uid.uri_encode(),HTTPClient.METHOD_PATCH,{"fields":fields},account.id_token)

static func decode_score(document: Dictionary) -> Dictionary:
	var fields=document.get("fields",{})
	if not fields is Dictionary:return {}
	var name_field=fields.get("nickname",{})
	var avatar_field=fields.get("avatar",{})
	var level_field=fields.get("level",{})
	if not name_field is Dictionary or not avatar_field is Dictionary or not level_field is Dictionary:return {}
	var name:=String(name_field.get("stringValue",""))
	var avatar:=int(avatar_field.get("integerValue","-1"))
	var level:=int(level_field.get("integerValue","-1"))
	if name.length()<3 or name.length()>16 or avatar<0 or avatar>7 or level<0 or level>10:return {}
	return {"nickname":name,"avatar":avatar,"level":level}

func ranking() -> Dictionary:
	var query: Dictionary={"structuredQuery":{"from":[{"collectionId":"sparkScores"}],"where":{"fieldFilter":{"field":{"fieldPath":"level"},"op":"GREATER_THAN","value":value_int(0)}},"orderBy":[{"field":{"fieldPath":"level"},"direction":"DESCENDING"}],"limit":100}}
	var response: Dictionary=await account.request(root_url+":runQuery",HTTPClient.METHOD_POST,query,account.id_token)
	if not response.ok or not response.data is Array:return {"ok":false,"code":response.code,"data":{}}
	var rows: Array=[]
	var own_rank:=0
	var own_level:=0
	for result in response.data:
		if not result is Dictionary or not result.get("document") is Dictionary:continue
		var doc: Dictionary=result.document
		var row:=decode_score(doc)
		if row.is_empty():continue
		row.rank=rows.size()+1
		rows.append(row)
		if account.uid!="" and String(doc.get("name","")).get_file()==account.uid:
			own_rank=int(row.rank)
			own_level=int(row.level)
	return {"ok":true,"code":200,"data":{"rows":rows,"ownRank":own_rank,"ownLevel":own_level}}
