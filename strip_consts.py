import os
import re

directory = 'lib/'
for root, _, files in os.walk(directory):
    for file in files:
        if file.endswith('.dart'):
            with open(os.path.join(root, file), 'r') as f:
                content = f.read()

            # We replace 'const ' followed by anything containing AppColors
            # Actually, doing it via brute-force regex for known specific issues might be risky.
            
            # The easiest way: remove all 'const ' from elements that contain 'AppColors' anywhere on the line
            lines = content.split('\n')
            for i, line in enumerate(lines):
                if 'AppColors.' in line or 'AppTextStyles.' in line:
                    lines[i] = re.sub(r'\bconst\s+', '', line)
            
            # Also, if there are things like `const [` where the array contains AppColors
            # Let's just run dart fix!
            
            with open(os.path.join(root, file), 'w') as f:
                f.write('\n'.join(lines))
