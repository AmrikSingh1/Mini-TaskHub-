import os
import re

def process_file(filepath):
    # skip models, services, providers
    if any(x in filepath for x in ['models/', 'services/', 'providers/', 'app/constants.dart', 'utils/validators.dart']):
        return
        
    with open(filepath, 'r') as f:
        content = f.read()

    original_content = content

    # Add import
    if 'flutter_screenutil.dart' not in content:
        lines = content.split('\n')
        import_idx = 0
        for i, line in enumerate(lines):
            if line.startswith('import '):
                import_idx = i
        lines.insert(import_idx + 1, "import 'package:flutter_screenutil/flutter_screenutil.dart';")
        content = '\n'.join(lines)

    # Remove generic consts that break when variables are used
    for word in ['SizedBox', 'EdgeInsets', 'BorderRadius', 'Padding', 'TextStyle', 'Icon', 'Text', 'Column', 'Row', 'Center', 'Align', 'CircleAvatar', 'BoxDecoration', 'RoundedRectangleBorder', 'BorderSide', 'Size', 'Expanded', 'Divider', 'RichText', 'TextSpan', 'CircularProgressIndicator', 'ThemeData']:
        content = content.replace(f'const {word}', word)

    # Replacements
    # height/width
    content = re.sub(r'(height:\s*)([0-9]+(?:.[0-9]+)?)(?!\.[hwrs])', r'\1\2.h', content)
    content = re.sub(r'(width:\s*)([0-9]+(?:.[0-9]+)?)(?!\.[hwrs])', r'\1\2.w', content)
    # fontSize
    content = re.sub(r'(fontSize:\s*)([0-9]+(?:.[0-9]+)?)(?!\.[hwrs])', r'\1\2.sp', content)
    # radius
    content = re.sub(r'(radius:\s*)([0-9]+(?:.[0-9]+)?)(?!\.[hwrs])', r'\1\2.r', content)
    # icon size
    content = re.sub(r'(size:\s*)([0-9]+(?:.[0-9]+)?)(?!\.[hwrs])', r'\1\2.sp', content)

    # EdgeInsets.all
    content = re.sub(r'(EdgeInsets(?:Geometry)?\.all\(\s*)([0-9]+(?:.[0-9]+)?)(?!\.[hwrs])(\s*\))', r'\1\2.w\3', content)

    # EdgeInsets.symmetric
    content = re.sub(r'(horizontal:\s*)([0-9]+(?:.[0-9]+)?)(?!\.[hwrs])', r'\1\2.w', content)
    content = re.sub(r'(vertical:\s*)([0-9]+(?:.[0-9]+)?)(?!\.[hwrs])', r'\1\2.h', content)

    # EdgeInsets.only
    content = re.sub(r'(top:\s*)([0-9]+(?:.[0-9]+)?)(?!\.[hwrs])', r'\1\2.h', content)
    content = re.sub(r'(bottom:\s*)([0-9]+(?:.[0-9]+)?)(?!\.[hwrs])', r'\1\2.h', content)
    content = re.sub(r'(left:\s*)([0-9]+(?:.[0-9]+)?)(?!\.[hwrs])', r'\1\2.w', content)
    content = re.sub(r'(right:\s*)([0-9]+(?:.[0-9]+)?)(?!\.[hwrs])', r'\1\2.w', content)

    # BorderRadius.circular
    content = re.sub(r'(BorderRadius\.circular\(\s*)([0-9]+(?:.[0-9]+)?)(?!\.[hwrs])(\s*\))', r'\1\2.r\3', content)

    with open(filepath, 'w') as f:
        f.write(content)

for root, dirs, files in os.walk('lib'):
    for file in files:
        if file.endswith('.dart'):
            process_file(os.path.join(root, file))

print("Done")
