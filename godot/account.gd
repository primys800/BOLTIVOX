extends Node
class_name BoltAccount

var base_url := ""
var spark_mode := false
var project_id := ""
var web_client_id := ""
var spark_store: BoltSparkStore
var api_key := ""
var id_token := ""
var refresh_token := ""
var uid := ""
var expires_at := 0
var code := ""
var pair_id := ""
var pair_secret := ""
var pair_until := 0
var generation := 0
var busy := false
var refreshing := false
var session_persisted := false
signal refresh_finished
var status := "ONLINE SERVICE NOT CONNECTED"

func configure():
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://online_config.json"))
	if not data is Dictionary:return
	spark_mode=String(data.get("mode",""))=="spark"
	project_id=String(data.get("project_id",""))
	web_client_id=String(data.get("web_client_id",""))
	var url:String=String(data.get("base_url","")).trim_suffix("/")
	var key:String=String(data.get("api_key",""))
	if valid_config(url,key):
		base_url=url
		api_key=key
		status="SIGN IN WITH GOOGLE"
		if spark_mode and project_id==url.trim_prefix("https://").get_slice(".",0):
			spark_store=BoltSparkStore.new(self,project_id)
			status="SIGN IN WITH GOOGLE" if configured() else "GOOGLE ANDROID SETUP REQUIRED"
			if configured():restore_native_session()
	elif spark_mode:status="GOOGLE ANDROID SETUP REQUIRED"

static func valid_config(url: String,key: String) -> bool:
	var pattern:=RegEx.new()
	pattern.compile("^https://[a-z0-9][a-z0-9-]{3,62}\\.(web\\.app|firebaseapp\\.com)$")
	var key_pattern:=RegEx.new()
	key_pattern.compile("^[A-Za-z0-9_-]{20,128}$")
	return pattern.search(url)!=null and key_pattern.search(key)!=null

func configured() -> bool:
	return base_url!="" and api_key!="" and (not spark_mode or (spark_store!=null and web_client_id!="" and Engine.has_singleton("BoltGoogleSignIn")))

func signed_in() -> bool:
	# A persisted refresh token identifies a remembered account even offline.
	return uid!="" and refresh_token!=""

static func valid_saved_session(value, project: String) -> bool:
	if not value is Dictionary:return false
	return value.get("project","")==project and value.get("uid") is String and value.get("refresh") is String and not String(value.uid).is_empty() and String(value.uid).length()<=128 and not String(value.refresh).is_empty() and String(value.refresh).length()<=12000

static func terminal_refresh_error(value) -> bool:
	if not value is Dictionary or not value.get("error") is Dictionary:return false
	return String(value.error.get("message","")) in ["TOKEN_EXPIRED","USER_DISABLED","USER_NOT_FOUND","INVALID_REFRESH_TOKEN","INVALID_GRANT","PROJECT_NUMBER_MISMATCH"]

func restore_native_session():
	var plugin=Engine.get_singleton("BoltGoogleSignIn")
	if plugin==null or not plugin.has_method("loadSession"):return
	var raw: String=plugin.loadSession()
	if raw.is_empty():return
	var value=JSON.parse_string(raw)
	if not valid_saved_session(value,project_id):
		plugin.clearSession()
		return
	uid=String(value.uid)
	refresh_token=String(value.refresh)
	id_token=""
	expires_at=0
	session_persisted=true
	status="ACCOUNT REMEMBERED"

func persist_native_session():
	if not spark_mode:return
	var plugin=Engine.get_singleton("BoltGoogleSignIn")
	session_persisted=plugin!=null and plugin.has_method("saveSession") and plugin.saveSession(JSON.stringify({"project":project_id,"uid":uid,"refresh":refresh_token}))
	if not session_persisted:status="SESSION NOT SAVED"

func refresh_session() -> bool:
	if not signed_in():return false
	if id_token!="" and int(Time.get_unix_time_from_system())<expires_at:return true
	var epoch:=generation
	if refreshing:
		await refresh_finished
		return epoch==generation and signed_in() and id_token!="" and int(Time.get_unix_time_from_system())<expires_at
	refreshing=true
	var ok:=await exchange_refresh()
	refreshing=false
	refresh_finished.emit()
	return ok

func request(url: String, method: int, data: Dictionary={}, token: String="") -> Dictionary:
	var request_node:=HTTPRequest.new()
	add_child(request_node)
	request_node.timeout=12.0
	request_node.max_redirects=0
	request_node.body_size_limit=2000000
	var headers:=PackedStringArray(["Accept: application/json","Content-Type: application/json"])
	if token!="":headers.append("Authorization: Bearer "+token)
	var err:=request_node.request(url,headers,method,JSON.stringify(data) if method!=HTTPClient.METHOD_GET else "")
	if err!=OK:
		request_node.queue_free()
		return {"ok":false,"code":0,"data":{}}
	var response: Array=await request_node.request_completed
	request_node.queue_free()
	var parsed=JSON.parse_string(response[3].get_string_from_utf8())
	var result_code:=int(response[1])
	return {"ok":response[0]==HTTPRequest.RESULT_SUCCESS and result_code>=200 and result_code<300 and (parsed is Dictionary or parsed is Array),"code":result_code,"data":parsed if parsed is Dictionary or parsed is Array else {}}

func native_google_sign_in() -> bool:
	if not spark_mode or not configured() or busy or signed_in():return false
	var plugin=Engine.get_singleton("BoltGoogleSignIn")
	busy=true
	generation+=1
	var epoch:=generation
	if not plugin.beginSignIn(web_client_id):
		busy=false
		status="SIGN-IN FAILED"
		return false
	var deadline:=Time.get_ticks_msec()+120000
	while Time.get_ticks_msec()<deadline:
		await get_tree().process_frame
		if generation!=epoch:return false
		var raw: String=plugin.takeResult()
		if raw.is_empty():continue
		var result=JSON.parse_string(raw)
		if not result is Dictionary or not bool(result.get("ok",false)):
			busy=false
			status="SIGN-IN CANCELLED OR FAILED"
			return false
		var ok:=await sign_in_google_token(String(result.get("token","")))
		if generation!=epoch:return false
		busy=false
		if not ok:status="SIGN-IN FAILED"
		return ok
	plugin.cancelSignIn()
	busy=false
	status="CODE EXPIRED"
	return false

func begin_pair() -> bool:
	if spark_mode:return false
	if not configured() or busy or signed_in():return false
	busy=true
	generation+=1
	var epoch:=generation
	var crypto:=Crypto.new()
	pair_secret=crypto.generate_random_bytes(32).hex_encode()
	var result:=await request(base_url+"/api/pair/start",HTTPClient.METHOD_POST,{"secretHash":pair_secret.sha256_text()})
	if epoch!=generation:return false
	busy=false
	if not result.ok:
		status="CONNECTION FAILED"
		pair_secret=""
		return false
	pair_id=String(result.data.get("id",""))
	code=String(result.data.get("code",""))
	if pair_id.length()!=32 or code.length()!=6:
		cancel_pair()
		status="CONNECTION FAILED"
		return false
	pair_until=int(Time.get_ticks_msec()/1000)+300
	status="ENTER CODE IN BROWSER"
	return true

func browser_link() -> String:
	return base_url+"/pair.html?id="+pair_id if pair_id!="" else ""

func cancel_pair():
	generation+=1
	busy=false
	code=""
	pair_id=""
	pair_secret=""
	pair_until=0
	status="SIGN IN WITH GOOGLE" if configured() else "ONLINE SERVICE NOT CONNECTED"

func poll_pair() -> bool:
	if busy or pair_id=="":return false
	if int(Time.get_ticks_msec()/1000)>=pair_until:
		cancel_pair()
		status="CODE EXPIRED"
		return false
	busy=true
	var epoch:=generation
	var result:=await request(base_url+"/api/pair/poll",HTTPClient.METHOD_POST,{"id":pair_id,"secret":pair_secret})
	if epoch!=generation:return false
	if result.ok and result.data.get("status","")=="approved":
		var custom:=String(result.data.get("customToken",""))
		var auth_result:=await request("https://identitytoolkit.googleapis.com/v1/accounts:signInWithCustomToken?key="+api_key,HTTPClient.METHOD_POST,{"token":custom,"returnSecureToken":true})
		if epoch!=generation:return false
		cancel_pair()
		if auth_result.ok:
			id_token=String(auth_result.data.get("idToken",""))
			refresh_token=String(auth_result.data.get("refreshToken",""))
			uid=String(auth_result.data.get("localId",""))
			expires_at=int(Time.get_unix_time_from_system())+int(auth_result.data.get("expiresIn",3600))-60
			status="CONNECTED" if signed_in() else "CONNECTION FAILED"
			return signed_in()
		status="CONNECTION FAILED"
		return false
	busy=false
	status="ENTER CODE IN BROWSER" if result.ok else "CONNECTION FAILED"
	return false

func exchange_refresh() -> bool:
	if not signed_in():return false
	var epoch:=generation
	# Secure Token API expects form-urlencoded data.
	var req:=HTTPRequest.new()
	add_child(req)
	req.timeout=12.0
	req.max_redirects=0
	req.body_size_limit=2000000
	var error:=req.request("https://securetoken.googleapis.com/v1/token?key="+api_key,PackedStringArray(["Content-Type: application/x-www-form-urlencoded"]),HTTPClient.METHOD_POST,"grant_type=refresh_token&refresh_token="+refresh_token.uri_encode())
	if error!=OK:
		req.queue_free()
		status="ACCOUNT OFFLINE"
		return false
	var response: Array=await req.request_completed
	req.queue_free()
	if epoch!=generation:return false
	var parsed=JSON.parse_string(response[3].get_string_from_utf8())
	if response[0]!=HTTPRequest.RESULT_SUCCESS or response[1]!=200 or not parsed is Dictionary:
		if response[0]==HTTPRequest.RESULT_SUCCESS and int(response[1]) in [400,401,403] and terminal_refresh_error(parsed):
			sign_out()
			status="SIGN IN AGAIN"
		else:status="ACCOUNT OFFLINE"
		return false
	if String(parsed.get("user_id",""))!=uid or String(parsed.get("id_token","")).is_empty() or String(parsed.get("refresh_token","")).is_empty():return false
	id_token=String(parsed.get("id_token",""))
	refresh_token=String(parsed.get("refresh_token",""))
	expires_at=int(Time.get_unix_time_from_system())+int(parsed.get("expires_in",3600))-60
	status="CONNECTED"
	persist_native_session()
	return id_token!=""

# Native Android Google sign-in obtains an ID token from Credential Manager.
# Exchange it only with Firebase Auth over HTTPS; never put tokens in Firestore.
func sign_in_google_token(google_token: String) -> bool:
	if not spark_mode or spark_store==null or google_token.is_empty():return false
	var epoch:=generation
	var result:=await request("https://identitytoolkit.googleapis.com/v1/accounts:signInWithIdp?key="+api_key,HTTPClient.METHOD_POST,{"postBody":"id_token="+google_token.uri_encode()+"&providerId=google.com","requestUri":base_url,"returnSecureToken":true,"returnIdpCredential":false})
	if epoch!=generation or not result.ok or not result.data is Dictionary:return false
	var value: Dictionary=result.data
	if String(value.get("localId","")).is_empty() or String(value.get("idToken","")).is_empty() or String(value.get("refreshToken","")).is_empty():return false
	id_token=String(value.idToken)
	refresh_token=String(value.refreshToken)
	uid=String(value.localId)
	expires_at=int(Time.get_unix_time_from_system())+int(value.get("expiresIn",3600))-60
	status="CONNECTED"
	persist_native_session()
	return true

func api(route: String, method: int=HTTPClient.METHOD_GET, data: Dictionary={}, private_request: bool=true) -> Dictionary:
	if not configured():return {"ok":false,"code":0,"data":{}}
	var epoch:=generation
	if private_request and not await refresh_session():return {"ok":false,"code":0 if signed_in() else 401,"data":{}}
	if epoch!=generation:return {"ok":false,"code":0,"data":{}}
	var result: Dictionary
	if spark_mode:
		if route=="/api/backup" and method==HTTPClient.METHOD_GET:result=await spark_store.read_cloud()
		elif route=="/api/backup" and method==HTTPClient.METHOD_POST:result=await spark_store.write_cloud(data.get("state",{}),int(data.get("expectedRevision",-1)))
		elif route=="/api/ranking" and method==HTTPClient.METHOD_GET:result=await spark_store.ranking()
		elif route=="/api/profile" and method==HTTPClient.METHOD_POST:result=await spark_store.publish_score(data,int(data.get("level",0)))
		elif route=="/api/profile" and method==HTTPClient.METHOD_GET:result={"ok":true,"code":200,"data":{"verifiedLevel":0}}
		else:result={"ok":false,"code":403,"data":{}}
	else:result=await request(base_url+route,method,data,id_token if private_request else "")
	if epoch!=generation:return {"ok":false,"code":0,"data":{}}
	return result

func sign_out():
	if spark_mode and Engine.has_singleton("BoltGoogleSignIn"):
		var plugin=Engine.get_singleton("BoltGoogleSignIn")
		plugin.cancelSignIn()
		if plugin.has_method("clearSession"):plugin.clearSession()
	session_persisted=false
	cancel_pair()
	if spark_store!=null:
		spark_store.backup_revision=-1
		spark_store.backup_update_time=""
	id_token=""
	refresh_token=""
	uid=""
	expires_at=0
