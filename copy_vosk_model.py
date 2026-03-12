import shutil
import os

src = r'd:\temp\pojie\models\vosk-model-small-cn-0.22\vosk-model-small-cn-0.22'
dst = r'd:\temp\pojie\mobile_app\assets\models\vosk-model-small-cn-0.22'

print(f'Copying from {src} to {dst}...')

if os.path.exists(dst):
    shutil.rmtree(dst)
    
shutil.copytree(src, dst)
print('Done!')

# 验证
for root, dirs, files in os.walk(dst):
    level = root.replace(dst, '').count(os.sep)
    indent = ' ' * 2 * level
    print(f'{indent}{os.path.basename(root)}/')
    subindent = ' ' * 2 * (level + 1)
    for file in files:
        print(f'{subindent}{file}')
