import re

filepath = r"C:\Honza\Projekty_Android\Mluvici_kalkulacka\lib\dialogs\reading_order_dialog.dart"

with open(filepath, 'r', encoding='utf-8') as f:
    content = f.read()

print(f"File size before: {len(content)} chars")
print(f"Contains '_moveSection': {'_moveSection' in content}")
print(f"Contains '_moveItem(i, -1)': {'_moveItem(i, -1)' in content}")

# Pattern for section block (already replaced) - check if still present
hasSectionPattern = "'Move $label up'" in content and '_moveSection' in content

# Pattern for items block  
itemsPattern = r"Semantics\(\s*\n\s*button: true,"

count1 = len(re.findall(itemsPattern, content))
print(f"'Sem(button:true patterns: {count1}")
