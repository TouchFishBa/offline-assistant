package com.example.voice_assistant

import android.content.Context
import kotlinx.coroutines.*
import java.io.File

/**
 * LLM 推理桥接类
 * 使用 JNI 调用 llama.cpp，在后台线程执行推理
 */
class LLMBridge(private val context: Context) {

    private val scope = CoroutineScope(Dispatchers.IO + SupervisorJob())
    private var isModelLoaded = false

    init {
        // 在实例化时加载本地库
        loadNativeLibraries()
    }

    private fun loadNativeLibraries() {
        try {
            android.util.Log.i("LLMBridge", "Loading native libraries...")

            // 按顺序加载依赖库
            System.loadLibrary("ggml-base")
            android.util.Log.i("LLMBridge", "Loaded ggml-base")

            System.loadLibrary("ggml-cpu")
            android.util.Log.i("LLMBridge", "Loaded ggml-cpu")

            System.loadLibrary("ggml")
            android.util.Log.i("LLMBridge", "Loaded ggml")

            System.loadLibrary("llama")
            android.util.Log.i("LLMBridge", "Loaded llama")

            // 最后加载我们的桥接库
            System.loadLibrary("llm_bridge")
            android.util.Log.i("LLMBridge", "Loaded llm_bridge successfully")
        } catch (e: UnsatisfiedLinkError) {
            android.util.Log.e("LLMBridge", "Failed to load native library", e)
            throw e
        }
    }

    // 加载模型并设置系统提示词
    suspend fun loadModel(modelPath: String, systemPrompt: String): Boolean = withContext(Dispatchers.IO) {
        try {
            // 检查模型文件
            val modelFile = File(modelPath)
            if (!modelFile.exists()) {
                throw IllegalArgumentException("模型文件不存在: $modelPath")
            }

            android.util.Log.i("LLMBridge", "Loading model from: $modelPath")

            // 加载模型
            val result = nativeLoadModel(modelPath)
            if (result != 0) {
                android.util.Log.e("LLMBridge", "Failed to load model: $result")
                return@withContext false
            }

            // 设置系统提示词（在加载时一次性处理）
            if (systemPrompt.isNotEmpty()) {
                android.util.Log.i("LLMBridge", "Setting system prompt...")
                nativeSetSystemPrompt(systemPrompt)
                android.util.Log.i("LLMBridge", "System prompt set")
            }

            isModelLoaded = true
            android.util.Log.i("LLMBridge", "Model loaded successfully")
            true
        } catch (e: Exception) {
            android.util.Log.e("LLMBridge", "Failed to load model", e)
            e.printStackTrace()
            false
        }
    }

    // 生成回复
    suspend fun generate(userInput: String): String = withContext(Dispatchers.IO) {
        if (!isModelLoaded) {
            throw IllegalStateException("模型未加载")
        }

        try {
            android.util.Log.i("LLMBridge", "Generating response for: $userInput")

            // 设置用户输入
            nativeSetUserInput(userInput)

            // 生成回复
            val result = nativeGenerate()

            android.util.Log.i("LLMBridge", "Generated: $result")
            result
        } catch (e: Exception) {
            android.util.Log.e("LLMBridge", "Generation failed", e)
            e.printStackTrace()
            "[FIN] 15 | 餐饮 | 早餐 | _"
        }
    }

    // 释放资源
    fun destroy() {
        scope.cancel()
        try {
            nativeDestroy()
            android.util.Log.i("LLMBridge", "Resources destroyed")
        } catch (e: Exception) {
            android.util.Log.e("LLMBridge", "Failed to destroy resources", e)
        }
        isModelLoaded = false
    }

    // Native 方法
    external fun nativeLoadModel(modelPath: String): Int
    external fun nativeSetSystemPrompt(prompt: String)
    external fun nativeSetUserInput(input: String)
    external fun nativeGenerate(): String
    external fun nativeDestroy()
}
