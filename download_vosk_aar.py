import urllib.request
import os

# 创建 libs 目录
libs_dir = r'd:\temp\pojie\mobile_app\android\app\libs'
os.makedirs(libs_dir, exist_ok=True)

# Vosk AAR 下载地址
url = "https://github.com/alphacep/vosk-api/releases/download/v0.3.45/vosk-android-0.3.45.aar"
output_path = os.path.join(libs_dir, "vosk-android.aar")

print(f"Downloading Vosk AAR from {url}...")
print(f"Saving to {output_path}")

try:
    # 设置 User-Agent
    headers = {
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'
    }
    
    req = urllib.request.Request(url, headers=headers)
    
    with urllib.request.urlopen(req, timeout=120) as response:
        total_size = int(response.headers.get('Content-Length', 0))
        print(f"Total size: {total_size / 1024 / 1024:.2f} MB")
        
        with open(output_path, 'wb') as f:
            downloaded = 0
            while True:
                chunk = response.read(8192)
                if not chunk:
                    break
                f.write(chunk)
                downloaded += len(chunk)
                if total_size > 0:
                    percent = (downloaded / total_size) * 100
                    print(f"\rProgress: {percent:.1f}%", end='')
    
    print(f"\nDownload complete: {output_path}")
    print(f"File size: {os.path.getsize(output_path) / 1024 / 1024:.2f} MB")
    
except Exception as e:
    print(f"Error downloading: {e}")
    # 清理不完整的文件
    if os.path.exists(output_path):
        os.remove(output_path)
