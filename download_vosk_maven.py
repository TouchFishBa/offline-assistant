import urllib.request
import os

# 创建 libs 目录
libs_dir = r'd:\temp\pojie\mobile_app\android\app\libs'
os.makedirs(libs_dir, exist_ok=True)

# 尝试从 Maven Central 下载
# Vosk 的 groupId: com.alphacephei, artifactId: vosk-android
versions = ["0.3.39", "0.3.38", "0.3.37", "0.3.36", "0.3.32"]

for version in versions:
    url = f"https://repo1.maven.org/maven2/com/alphacephei/vosk-android/{version}/vosk-android-{version}.aar"
    output_path = os.path.join(libs_dir, "vosk-android.aar")
    
    print(f"\nTrying version {version}...")
    print(f"URL: {url}")
    
    try:
        headers = {
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'
        }
        
        req = urllib.request.Request(url, headers=headers)
        
        with urllib.request.urlopen(req, timeout=30) as response:
            if response.status == 200:
                total_size = int(response.headers.get('Content-Length', 0))
                print(f"Found! Size: {total_size / 1024 / 1024:.2f} MB")
                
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
                
                print(f"\n✓ Download complete: {output_path}")
                print(f"  File size: {os.path.getsize(output_path) / 1024 / 1024:.2f} MB")
                break
            else:
                print(f"  Status: {response.status}")
                
    except urllib.error.HTTPError as e:
        print(f"  HTTP Error: {e.code}")
        continue
    except Exception as e:
        print(f"  Error: {e}")
        continue
else:
    print("\n✗ Failed to download from Maven Central")
    print("  Trying alternative sources...")
    
    # 尝试 JitPack
    print("\nTrying JitPack...")
    jitpack_url = "https://jitpack.io/com/github/alphacep/vosk-api/v0.3.45/vosk-api-v0.3.45.aar"
    print(f"URL: {jitpack_url}")
    
    try:
        req = urllib.request.Request(jitpack_url, headers={'User-Agent': 'Mozilla/5.0'})
        with urllib.request.urlopen(req, timeout=30) as response:
            if response.status == 200:
                with open(output_path, 'wb') as f:
                    while True:
                        chunk = response.read(8192)
                        if not chunk:
                            break
                        f.write(chunk)
                print(f"✓ Downloaded from JitPack: {output_path}")
    except Exception as e:
        print(f"  JitPack failed: {e}")
