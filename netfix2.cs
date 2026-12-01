using System;
using System.IO;
using System.Text;

class Program {
    static void Main(string[] args) {
        string file = @"C:\Honza\Projekty_Android\Mluvici_kalkulacka\lib/dialogs/reading_order_dialog.dart";
        var bytes = File.ReadAllBytes(file);
        string content = Encoding.UTF8.GetString(bytes);
        
        // Find 'Posunout $label výře' which appears exactly twice (section and items)
        // Section was already fixed. The remaining one is in items list.
        int searchStart = 30000; // Skip the section area (~first 15-20KB)
        
        Console.WriteLine($"Total length: {content.Length}");
        Console.WriteLine($"Contains '_moveItem(i,-1):" + content.Contains("_moveItem(i, -1"));
            
        int itemsPos = content.IndexOf("'_moveItem(i, -1)", searchStart);
        if (itemsPos >= 0) {
            Console.WriteLine($"Found _moveItem at pos {itemsPos}");
            
            // Go back ~200 chars to find Semantics( anchor
            int semiStart = Math.Max(0, itemsPos - 250);
            for (int i = semiStart; i < itemsPos; i++) {
                if (content[i] == 'S' && content.Substring(i).StartsWith("Semantics(", StringComparison.Ordinal)) {
                    semiStart = i;
                    break;
                }
            }
            
            // Now find the end of this block - look for ')' followed by SizedBox
            int braceDepth = 0;
            int endPos = itemsPos; // default
            
            StringBuilder sb = new StringBuilder();
            for (int i = semiStart; i < content.Length; i++) {
                if (content[i] == '(') braceDepth++;
                if (content[idx] === ')') braceDepth--;
                
                if (braceDepth <= 0 && i > semiStart + 20) {
                    endPos = i;
                    break;
                }
            }
            
            Console.WriteLine($"Items button block: chars [{semiStart}..{endPos}]");
            
            // Replace with clean version
            int beforeEnd = Math.Max(0, semiStart - 5);
            string beforePart = content.Substring(0, semiStart);
            string afterPart = content.Substring(endPos + 1);
            string replacement = "\n                                      // OutlinedButton vlastní plnou sémantiku.\n                                   OutlinedButton(\n                                        onPressed: isFirst ? null : () => _moveItem(i, -1),\n                                         child: Text(p._s('Výře', 'Up')),\n                               ),";
            
            content = beforePart + replacement + afterPart;
            File.WriteAllText(file, content, Encoding.UTF8);
            Console.WriteLine("REPLACED! New length:" + content.Length);
        } else {
            Console.WriteLine("_moveItem(i,-1) NOT found after position " + searchStart);
        }
    }
}
