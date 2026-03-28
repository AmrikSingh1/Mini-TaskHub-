import re

def fix_errors(error_file):
    with open(error_file, 'r') as f:
        lines = f.readlines()
        
    fixes = {}
    for line in lines:
        if 'error' in line and ('invalid_constant' in line or 'non_constant_list_element' in line or 'const_with_non_constant_argument' in line):
            parts = line.split('•')
            if len(parts) >= 3:
                file_info = parts[2].strip()
                if ':' in file_info:
                    sp = file_info.split(':')
                    file_path = sp[0].strip()
                    line_num = int(sp[1]) - 1 # 0 index
                    
                    if file_path not in fixes:
                        fixes[file_path] = set()
                    fixes[file_path].add(line_num)
                    
    for file_path, lines_to_fix in fixes.items():
        with open(file_path, 'r') as f:
            content_lines = f.readlines()
            
        for ln in lines_to_fix:
            if ln < len(content_lines):
                # Remove exact 'const' keyword 
                content_lines[ln] = re.sub(r'\bconst\b\s*', '', content_lines[ln])
                # We might need to look at previous lines if the error refers to a trailing brace!
                # Because Flutter analyze line numbers point to the start of the expression or the error token.
                # Let's also remove 'const' from the previous 2 lines just in case! 
                for offset in [0, -1, -2]:
                    target = ln + offset
                    if 0 <= target < len(content_lines):
                        content_lines[target] = re.sub(r'\bconst\b\s*', '', content_lines[target])
        
        with open(file_path, 'w') as f:
            f.writelines(content_lines)
            print(f"Fixed {len(lines_to_fix)} lines in {file_path}")

fix_errors('errors_const.txt')
