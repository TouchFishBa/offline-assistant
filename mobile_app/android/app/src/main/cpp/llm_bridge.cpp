#include <jni.h>
#include <string>
#include <vector>
#include <memory>
#include <android/log.h>

// llama.cpp headers
#include "llama.h"

#define LOG_TAG "LLMBridge"
#define LOGI(...) __android_log_print(ANDROID_LOG_INFO, LOG_TAG, __VA_ARGS__)
#define LOGE(...) __android_log_print(ANDROID_LOG_ERROR, LOG_TAG, __VA_ARGS__)

// 全局变量
static llama_model* g_model = nullptr;
static llama_context* g_ctx = nullptr;
static llama_sampler* g_sampler = nullptr;
static const llama_vocab* g_vocab = nullptr;
static int g_n_past = 0;
static bool g_system_prompt_set = false;  // 标记系统提示词是否已设置

// 前向声明
extern "C" {
    JNIEXPORT jint JNICALL JNI_OnLoad(JavaVM* vm, void* reserved);
    JNIEXPORT void JNICALL JNI_OnUnload(JavaVM* vm, void* reserved);
}

// Native 方法实现
static jint nativeLoadModel(JNIEnv* env, jobject thiz, jstring modelPath) {
    const char* path = env->GetStringUTFChars(modelPath, nullptr);
    LOGI("Loading model: %s", path);
    
    llama_backend_init();
    
    llama_model_params model_params = llama_model_default_params();
    model_params.use_mmap = true;
    
    g_model = llama_model_load_from_file(path, model_params);
    env->ReleaseStringUTFChars(modelPath, path);
    
    if (g_model == nullptr) {
        LOGE("Failed to load model");
        return -1;
    }
    
    llama_context_params ctx_params = llama_context_default_params();
    ctx_params.n_ctx = 2048;
    ctx_params.n_batch = 2048;
    ctx_params.n_threads = 6;
    ctx_params.n_threads_batch = 6;
    
    g_ctx = llama_init_from_model(g_model, ctx_params);
    if (g_ctx == nullptr) {
        LOGE("Failed to create context");
        llama_model_free(g_model);
        g_model = nullptr;
        return -1;
    }
    
    g_vocab = llama_model_get_vocab(g_model);
    
    llama_sampler_chain_params sampler_params = llama_sampler_chain_default_params();
    g_sampler = llama_sampler_chain_init(sampler_params);
    llama_sampler_chain_add(g_sampler, llama_sampler_init_greedy());
    
    // 重置状态
    g_n_past = 0;
    g_system_prompt_set = false;
    
    LOGI("Model loaded successfully");
    return 0;
}

static void nativeSetSystemPrompt(JNIEnv* env, jobject thiz, jstring prompt) {
    if (g_ctx == nullptr || g_model == nullptr) {
        LOGE("Model not loaded");
        return;
    }
    
    // 如果系统提示词已经设置过，跳过
    if (g_system_prompt_set) {
        LOGI("System prompt already set, skipping");
        return;
    }
    
    const char* prompt_str = env->GetStringUTFChars(prompt, nullptr);
    LOGI("Setting system prompt");
    
    std::string full_prompt = "<|im_start|>system\n";
    full_prompt += prompt_str;
    full_prompt += "<|im_end|>\n";
    
    env->ReleaseStringUTFChars(prompt, prompt_str);
    
    std::vector<llama_token> tokens(4096);
    int n_tokens = llama_tokenize(
        g_vocab,
        full_prompt.c_str(),
        full_prompt.length(),
        tokens.data(),
        tokens.size(),
        true,
        true
    );
    
    if (n_tokens < 0) {
        LOGE("Tokenization failed");
        return;
    }
    
    tokens.resize(n_tokens);
    
    llama_batch batch = llama_batch_init(tokens.size(), 0, 1);
    batch.n_tokens = tokens.size();
    for (size_t i = 0; i < tokens.size(); i++) {
        batch.token[i] = tokens[i];
        batch.pos[i] = g_n_past + i;
        batch.n_seq_id[i] = 1;
        batch.seq_id[i][0] = 0;
        batch.logits[i] = 0;
    }
    batch.logits[tokens.size() - 1] = 1;
    
    int result = llama_decode(g_ctx, batch);
    llama_batch_free(batch);
    
    if (result != 0) {
        LOGE("Decode failed: %d", result);
    } else {
        g_n_past += tokens.size();
        g_system_prompt_set = true;  // 标记已设置
        LOGI("System prompt processed, n_past: %d", g_n_past);
    }
}

static void nativeSetUserInput(JNIEnv* env, jobject thiz, jstring input) {
    if (g_ctx == nullptr || g_model == nullptr) {
        LOGE("Model not loaded");
        return;
    }
    
    const char* input_str = env->GetStringUTFChars(input, nullptr);
    LOGI("Setting user input: %s", input_str);
    
    std::string user_prompt = "<|im_start|>user\n";
    user_prompt += input_str;
    user_prompt += "<|im_end|>\n";
    user_prompt += "<|im_start|>assistant\n";
    
    env->ReleaseStringUTFChars(input, input_str);
    
    std::vector<llama_token> tokens(4096);
    int n_tokens = llama_tokenize(
        g_vocab,
        user_prompt.c_str(),
        user_prompt.length(),
        tokens.data(),
        tokens.size(),
        true,
        true
    );
    
    if (n_tokens < 0) {
        LOGE("Tokenization failed");
        return;
    }
    
    tokens.resize(n_tokens);
    
    llama_batch batch = llama_batch_init(tokens.size(), 0, 1);
    batch.n_tokens = tokens.size();
    for (size_t i = 0; i < tokens.size(); i++) {
        batch.token[i] = tokens[i];
        batch.pos[i] = g_n_past + i;
        batch.n_seq_id[i] = 1;
        batch.seq_id[i][0] = 0;
        batch.logits[i] = 0;
    }
    batch.logits[tokens.size() - 1] = 1;
    
    int result = llama_decode(g_ctx, batch);
    llama_batch_free(batch);
    
    if (result != 0) {
        LOGE("Decode failed: %d", result);
    } else {
        g_n_past += tokens.size();
        LOGI("User input processed, n_past: %d", g_n_past);
    }
}

static jstring nativeGenerate(JNIEnv* env, jobject thiz) {
    if (g_ctx == nullptr || g_sampler == nullptr) {
        LOGE("Model not loaded");
        return env->NewStringUTF("[FIN] 15 | 餐饮 | 早餐 | _");
    }
    
    LOGI("Generating response");
    
    // 记录生成开始前的 n_past（系统提示词 + 用户输入）
    int n_past_before_gen = g_n_past;
    
    std::string response;
    std::vector<char> buf(64);
    const int max_tokens = 128;
    
    // 预分配 batch
    llama_batch batch = llama_batch_init(1, 0, 1);
    batch.n_tokens = 1;
    batch.n_seq_id[0] = 1;
    batch.seq_id[0][0] = 0;
    batch.logits[0] = 1;
    
    for (int i = 0; i < max_tokens; i++) {
        llama_token new_token = llama_sampler_sample(g_sampler, g_ctx, -1);
        
        if (new_token < 0 || llama_vocab_is_eog(g_vocab, new_token)) {
            LOGI("End of generation");
            break;
        }
        
        int n = llama_token_to_piece(g_vocab, new_token, buf.data(), buf.size(), 0, true);
        if (n > 0) {
            response.append(buf.data(), n);
        }
        
        llama_sampler_accept(g_sampler, new_token);
        
        // 重用 batch
        batch.token[0] = new_token;
        batch.pos[0] = g_n_past;
        
        int result = llama_decode(g_ctx, batch);
        if (result != 0) {
            LOGE("Decode failed: %d", result);
            break;
        }
        
        g_n_past++;
    }
    
    llama_batch_free(batch);
    
    // 清理 KV cache，只保留系统提示词部分
    // 系统提示词是前 173 个 token
    const int SYSTEM_PROMPT_TOKENS = 173;
    if (n_past_before_gen > SYSTEM_PROMPT_TOKENS) {
        LOGI("Clearing KV cache, keeping system prompt (173 tokens)");
        // 获取 memory 对象
        llama_memory_t mem = llama_get_memory(g_ctx);
        if (mem != nullptr) {
            // 删除系统提示词之后的所有 token (seq_id=0, 从 173 开始到结尾)
            llama_memory_seq_rm(mem, 0, SYSTEM_PROMPT_TOKENS, -1);
        }
        g_n_past = SYSTEM_PROMPT_TOKENS;
        LOGI("KV cache cleared, n_past reset to: %d", g_n_past);
    }
    
    LOGI("Generated: %s", response.c_str());
    return env->NewStringUTF(response.c_str());
}

static void nativeDestroy(JNIEnv* env, jobject thiz) {
    LOGI("Destroying resources");
    
    if (g_sampler != nullptr) {
        llama_sampler_free(g_sampler);
        g_sampler = nullptr;
    }
    
    if (g_ctx != nullptr) {
        llama_free(g_ctx);
        g_ctx = nullptr;
    }
    
    if (g_model != nullptr) {
        llama_model_free(g_model);
        g_model = nullptr;
    }
    
    llama_backend_free();
    g_n_past = 0;
    g_system_prompt_set = false;
    
    LOGI("Resources destroyed");
}

// 方法映射表
static JNINativeMethod methods[] = {
    {"nativeLoadModel", "(Ljava/lang/String;)I", (void*)nativeLoadModel},
    {"nativeSetSystemPrompt", "(Ljava/lang/String;)V", (void*)nativeSetSystemPrompt},
    {"nativeSetUserInput", "(Ljava/lang/String;)V", (void*)nativeSetUserInput},
    {"nativeGenerate", "()Ljava/lang/String;", (void*)nativeGenerate},
    {"nativeDestroy", "()V", (void*)nativeDestroy},
};

// JNI_OnLoad - 动态注册方法
JNIEXPORT jint JNICALL JNI_OnLoad(JavaVM* vm, void* reserved) {
    LOGI("JNI_OnLoad called");
    
    JNIEnv* env;
    if (vm->GetEnv(reinterpret_cast<void**>(&env), JNI_VERSION_1_6) != JNI_OK) {
        LOGE("Failed to get JNIEnv");
        return JNI_ERR;
    }
    
    // 查找类
    jclass clazz = env->FindClass("com/example/voice_assistant/LLMBridge");
    if (clazz == nullptr) {
        LOGE("Failed to find LLMBridge class");
        return JNI_ERR;
    }
    
    // 注册方法
    jint result = env->RegisterNatives(clazz, methods, sizeof(methods) / sizeof(methods[0]));
    if (result < 0) {
        LOGE("Failed to register natives: %d", result);
        return JNI_ERR;
    }
    
    LOGI("Native methods registered successfully");
    return JNI_VERSION_1_6;
}

// JNI_OnUnload
JNIEXPORT void JNICALL JNI_OnUnload(JavaVM* vm, void* reserved) {
    LOGI("JNI_OnUnload called");
}
