package com.example.doandidong_nhom4

import io.flutter.embedding.android.FlutterActivity
import android.util.Log

class MainActivity: FlutterActivity() {
    override fun onResume() {
        super.onResume()
        Log.d("MainActivity", "🎙️ Ready for real-time audio recording and AI classification")
        Log.d("MainActivity", "🤖 TensorFlow Lite with Select TF Ops initialized")
    }
}