const fs = require('fs');
const path = process.argv[1] || 'lib/dialogs/reading_order_dialog.dart';
const content = fs.readFileSync(path, 'utf8');
const lines = content.split('\n');

// Show lines around items list buttons (lines 880-920)
for (let i = 879; i < 920 && i < lines.length; i++) {
    const line = lines[i]; // 0-indexed: line 880 is index 879
    console.log(`${i+1}: |${line}| (${line.length} chars)`);
}
