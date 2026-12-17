@tool
extends EditorPlugin

var exporter: EditorExportPlugin

func _enter_tree():
	exporter=GoogleExport.new()
	add_export_plugin(exporter)

func _exit_tree():
	if exporter!=null:remove_export_plugin(exporter)
	exporter=null

class GoogleExport extends EditorExportPlugin:
	func _get_name() -> String:
		return "BoltGoogleSignIn"
	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid
	func _get_android_libraries(platform: EditorExportPlatform, debug: bool) -> PackedStringArray:
		return PackedStringArray(["bolt_google/bolt-google-release.aar"])
	func _get_android_dependencies(platform: EditorExportPlatform, debug: bool) -> PackedStringArray:
		return PackedStringArray(["androidx.credentials:credentials:1.3.0","androidx.credentials:credentials-play-services-auth:1.3.0","com.google.android.libraries.identity.googleid:googleid:1.1.1"])
