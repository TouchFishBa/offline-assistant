import zipfile
import os

zip_path = r'd:\temp\pojie\models\vosk-model-small-cn-0.22.zip'
extract_path = r'd:\temp\pojie\mobile_app\assets\models'

print(f'Extracting {zip_path} to {extract_path}...')
with zipfile.ZipFile(zip_path, 'r') as zip_ref:
    zip_ref.extractall(extract_path)
print('Done!')
