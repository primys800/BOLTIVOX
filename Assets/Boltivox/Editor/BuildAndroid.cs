#if UNITY_EDITOR
using UnityEditor;
using UnityEditor.Build;
using UnityEditor.SceneManagement;
using UnityEngine;
using System.IO;
namespace Boltivox.Editor {
 public static class BuildAndroid {
  [MenuItem("Boltivox/Build Android APK")] public static void Build(){
   PlayerSettings.productName="BOLTIVOX";PlayerSettings.companyName="Boltivox";
   PlayerSettings.SetApplicationIdentifier(BuildTargetGroup.Android,"com.boltivox.game");
   PlayerSettings.bundleVersion="0.2.0";PlayerSettings.Android.bundleVersionCode=2;
   PlayerSettings.Android.minSdkVersion=AndroidSdkVersions.AndroidApiLevel31;
   PlayerSettings.Android.targetArchitectures=AndroidArchitecture.ARM64;
   PlayerSettings.SetScriptingBackend(NamedBuildTarget.Android,ScriptingImplementation.IL2CPP);
   PlayerSettings.defaultInterfaceOrientation=UIOrientation.Portrait;
   PlayerSettings.allowedAutorotateToLandscapeLeft=false;PlayerSettings.allowedAutorotateToLandscapeRight=false;PlayerSettings.allowedAutorotateToPortraitUpsideDown=false;
   Directory.CreateDirectory("Assets/Scenes");var scene=EditorSceneManager.NewScene(NewSceneSetup.EmptyScene,NewSceneMode.Single);
   EditorSceneManager.SaveScene(scene,"Assets/Scenes/Game.unity");
   Directory.CreateDirectory("Builds");EditorUserBuildSettings.buildAppBundle=false;
   var report=BuildPipeline.BuildPlayer(new[]{"Assets/Scenes/Game.unity"},"Builds/BOLTIVOX-0.2.0.apk",BuildTarget.Android,BuildOptions.None);
   if(report.summary.result!=UnityEditor.Build.Reporting.BuildResult.Succeeded)throw new System.Exception("Android build failed: "+report.summary.result);
  }
 }
}
#endif