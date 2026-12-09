package app.classmeet

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // The app's home-screen widgets (13.7): the Dart side is
        // AndroidHomeScreenWidgets.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.classmeet/home_widgets")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "showStreak" -> {
                        StudyStreakWidget.save(
                            applicationContext,
                            title = call.argument<String>("title") ?: "",
                            today = call.argument<String>("today") ?: "",
                            letters = call.argument<List<String>>("letters") ?: emptyList(),
                            studied = call.argument<List<Boolean>>("studied") ?: emptyList(),
                        )
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
