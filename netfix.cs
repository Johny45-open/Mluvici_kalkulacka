using System;
using System.IO;
using System.Text;

class Program {
    static void Main(string[] args) {
        string file = @"C:\Honza\Projekty_Android\Mluvici_kalkulacka\lib/dialogs/reading_order_dialog.dart";
        string content = File.ReadAllText(file, Encoding.UTF8);
        
        // Replace BOTH items button blocks (UP and DOWN) in one pass
        // Items UP: Semantics(button:true,label:'Posunout $label výře',...,enabled:!isFirst,...Out...)
        // Items DOWN: Semantics(button:true,label:'Posunout $label níže',...,enabled:!isLast,...Out...)
        
        // Replace UP button wrapper (lines 882-895 approximately)
        string oldUp = "                                      Semantics(\n                                        button: true,\n                                        label: p._s(\n                                          'Posunout $label výře',\n                                          'Move $label up',\n                                        ),\n                                        enabled: !isFirst,\n                                        child: OutlinedButton(\n                                          onPressed: isFirst\n                                              ? null\n                                              : () => _moveItem(i, -1),\n                                          child: Text(p._s('Výře', 'Up')),\n                                        ),\n                                      ),";
                                                        
        string newUp = "\t\t\t\t\t\t\t\t    // OutlinedButton vlastní plnou sémantiku.\n                                OutlinedButton(\n                                    onPressed: isFirst ? null : () => _moveItem(i, -1),\n                                         child: Text(p._s('Výře', 'Up')),\n                                   ),";
        
        if (content.Contains(oldUp)) {
            Console.WriteLine("UP block found!");
            content = content.Replace(oldUp, newUp);
        } else {
            Console.WriteLine("UP block NOT found with \\n separators - trying line-by-line approach");
            
            // Let's see what separator the file actually uses
            var lines = content.Split('\n');
            Console.WriteLine($"Lines split by \\n: {lines.Length}");
            
            // Check if lines use \r\n or just \n
            for (int i = 880; i < Math.Min(912, lines.Length); i++) {
                string line = lines[i];
                Console.WriteLine($"L{i+1}: [{line.Length}ch] {line.Trim()}");
            }
            
        }
        
        // Write back
        File.WriteAllText(file, content, Encoding.UTF8);
        Console.WriteLine("File written!");
    }
}
