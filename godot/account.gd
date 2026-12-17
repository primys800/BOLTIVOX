extends Node
class_name BoltAccount

var base_url := ""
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
var status := "ONLINE SERVICE NOT CONNECTED"

func configure():
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://online_config.json"))
	if not data is Dictionary:return
	var url:String=String(data.get("base_url","")).trim_suffix("/")
	var key:String=String(data.get("api_key",""))
	if valid_config(url,key):
		base_url=url
		api_key=key
		status="SIGN IN WITH GOOGLE"

static func valid_config(url: String,key: String) -> bool:
	var pattern:=RegEx.new()
	pattern.compile("^https://[a-z0-9][a-z0-9-]{3,62}\\.(web\\.app|firebaseapp\\.com)$")
	var key_pattern:=RegEx.new()
	key_pattern.compile("^[A-Za-z0-9_-]{20,128}$")
	return pattern.search(url)!=null and key_pattern.search(key)!=null

func configured() -> bool:
	return base_url!="" and api_key!=""

func signed_in() -> bool:
	return uid!="" and refresh_token!=""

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
	return {"ok":response[0]==HTTPRequest.RESULT_SUCCESS and result_code>=200 and result_code<300 and parsed is Dictionary,"code":result_code,"data":parsed if parsed is Dictionary else {}}

func begin_pair() -> bool:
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

func refresh_session() -> bool:
	if not signed_in():return false
	if int(Time.get_unix_time_from_system())<expires_at:return true
	var epoch:=generation
	# Secure Token API expects form-urlencoded data.
	var req:=HTTPRequest.new()
	add_child(req)
	req.timeout=12.0
	req.max_redirects=0
	var error:=req.request("https://securetoken.googleapis.com/v1/token?key="+api_key,PackedStringArray(["Content-Type: application/x-www-form-urlencoded"]),HTTPClient.METHOD_POST,"grant_type=refresh_token&refresh_token="+refresh_token.uri_encode())
	if error!=OK:
		req.queue_free()
		return false
	var response: Array=await req.request_completed
	req.queue_free()
	if epoch!=generation:return false
	var parsed=JSON.parse_string(response[3].get_string_from_utf8())
	if response[0]!=HTTPRequest.RESULT_SUCCESS or response[1]!=200 or not parsed is Dictionary:return false
	if String(parsed.get("user_id",""))!=uid:return false
	id_token=String(parsed.get("id_token",""))
	refresh_token=String(parsed.get("refresh_token",""))
	expires_at=int(Time.get_unix_time_from_system())+int(parsed.get("expires_in",3600))-60
	return id_token!=""

func api(route: String, method: int=HTTPClient.METHOD_GET, data: Dictionary={}, private_request: bool=true) -> Dictionary:
	if not configured():return {"ok":false,"code":0,"data":{}}
	var epoch:=generation
	if private_request and not await refresh_session():return {"ok":false,"code":401,"data":{}}
	if epoch!=generation:return {"ok":false,"code":0,"data":{}}
	var result:=await request(base_url+route,method,data,id_token if private_request else "")
	if epoch!=generation:return {"ok":false,"code":0,"data":{}}
	return result

func sign_out():
	cancel_pair()
	id_token=""
	refresh_token=""
	uid=""
	expires_at=0
