import re

file_path = r'C:\Honza\Projekty_Android\Mluvici_kalkulacka\lib/dialogs/reading_order_dialog.dart'

with open(file_path, 'r', encoding='utf-8') as f:
    content = f.read()

print(f"Before - length: {len(content)}")

# Count items button blocks remaining (should be exactly 2)  
button_blocks = re.findall(r'Semantics\(\s+\n\s+button: true,', content)
print(f"Remaining Sem(button:true blocks: {len(button_blocks)}'")

# The section area was already fixed (section buttons no longer have Semantics wrappers).  
# Only items list has 2 remaining blocks at approximately line 882-910.

# Replace BOTH UP and DOWN items button blocks using a single regex
# Pattern: starts with Semantics(button:true, ... contains '_moveItem(i' ends with OutlinedButton callback 

# Use a wide match pattern that captures from 'Semantics(' to the end of the second OutlinedButton call
# We need to be careful not to affect other Semantics nodes (like MergeSym or section buttons)

items_pattern = r"                                    Semantics\(\s+button: true,\s+label:\s+p\._s\(s+'Posunout \$l.*?výře',\s+'Move\s+\$l.*?up',\s*\),\s*enabled:\s+!isFirst,\s+child:\s+OutlinedButton\(\s+onPressed:\s+isFirst\s*\?\s*null\s*:.*?_moveItem\(i, *-1\).*?child:\s+Text\(p___.s\(\"Výře\", \"Up\"\)\),\s+\),\s+\),"

# This regex is getting too complex and error-prone. 
# Let me use the simplest possible approach: split into lines, replace specific line indexes, join back.
lines = content.split('\n')
print(f"Line count: {len(lines)}")

# Lines to remove: 881-907 (0-indexed) = lines 882-910 (1-indexed)  
# Replace with clean output buttons
old_lines = lines[881:910] # lines 882-910 (0-indexed array is [881..909])

print("\nOld block content:")
for i in range(881, 910):
    print(f"  Line {i+1}: [{len(lines[i])-len(lines[i].lstrip())}spc] {lines[i][:60]}")

new_replacement = [
    "                                    // OutlinedButton vlastní plnou sémantiku.",
    "                                OutlinedButton(",
    "                                    onPressed: isFirst ? null : () => _moveItem(i, -1),",
    "                                     child: Text(p._s('Výše', 'Up')),",
    "                                ),",
    "                            const SizedBox(width: 4)",
    "                             OutlinedButton(",
    "                                 onPressed: isLast ? null : () => _moveItem(i, 1),", 
    "                                     child: Text(p._s('Níže', 'Down')),",
    "                                ),"
]

print(f"\nReplacing {len(old_lines)} old lines with {len(new_replacement)} new lines")
lines[881:910] = new_replacement

new_content = '\n'.join(lines)
print(f"After - length: {len(new_content)}")

with open(file_path, 'w', encoding='utf-8') as f:
    f.write(new_content)
    
print("DONE! File written.")
