package com.example.doandidong_nhom4

import io.flutter.app.FlutterApplication
import android.util.Log

class Application : FlutterApplication() {
    
    override fun onCreate() {
        super.onCreate()
        
        Log.d("Application", "🚀 Application.onCreate() STARTED")
        Log.d("Application", "🎯 DoAnDiDong_Nhom4 Application fully started")
        Log.d("Application", "🎵 ESC-50 ResNet50 Standard TensorFlow Lite ready (no Flex)")
    }
}