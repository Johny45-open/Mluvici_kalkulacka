const fs = require('fs');
const p = process.argv[1] || 'lib/dialogs/reading_order_dialog.dart';
let f = fs.readFileSync(p, 'utf8');
let s = f.split('\n');

// Find lines 885-917 (0-indexed: 884-916) and show with exact chars
for (let i = 882; i <= 920 && i < s.length; i++) {
    const raw = JSON.stringify(s[i]);
    console.log(`${i+1}: len=${s[i].length} ${raw}`);
}
