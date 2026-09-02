import os

replacements = {
    '0xFFFF6B00': '0xFF5D3EBC',
    '0xFFFFECE0': '0xFFEBE6F8',
    'Colors.orange': 'Colors.deepPurple'
}

lib_dir = r'C:\Users\dell\mugut_restoran_flutter\lib'

for root, dirs, files in os.walk(lib_dir):
    for file in files:
        if file.endswith('.dart'):
            filepath = os.path.join(root, file)
            with open(filepath, 'r', encoding='utf-8') as f:
                content = f.read()
            
            new_content = content
            for old, new in replacements.items():
                new_content = new_content.replace(old, new)
                
            if new_content != content:
                with open(filepath, 'w', encoding='utf-8') as f:
                    f.write(new_content)
                print(f'Updated {filepath}')
