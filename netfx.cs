using System;
using System.IO;
using System.Text.RegularExpressions;

class Program {
    static void Main() {
        string file = @"C:\Honza\Projekty_Android\Mluvici_kalkulacka\lib/dialogs/reading_order_dialog.dart";
        string content = File.ReadAllText(file, System.Text.Encoding.UTF8);

        // Use regex to find and replace Semantics(button:true,...child:OutlinedButton) blocks
        // around MoveUp/MoveDown buttons in items list area (which contains _moveItem)
        
        int countBefore = Regex.Matches(content, "Semantics\\(\\s*button:\\s*true").Count;
        Console.WriteLine($"Before fix - Sem(button:true count: {countBefore}");

        // Pattern for UP button block in items list
        string upBtnPattern = @"                                        Semantics\(\s+button:\s+true,\s+label:\s+p\._s\(\s+'Posunout \$label výře',\s+'Move \$label up',\s+\),\s+enabled:\s+!isFirst,\s+child:\s+OutlinedButton\(\s+onPressed:\s+isFirst\s*\?\s*null\s*:.*?_moveItem\(i, *-1\).*?child:\s+Text\(p\._s\('Výře', 'Up'\)\),\s+\),\s+\)";
        
        if (Regex.IsMatch(content, upBtnPattern, RegexOptions.Singleline | RegexOptions.CultureInvariant)) {
            Console.WriteLine("UP button pattern MATCHED!");
        } else {
            Console.WriteLine("UP button pattern NOT matched - trying different approach");
            
            // Simplest possible: just find the exact text anchors and replace
            string anchor = "enabled:!isFirst,"; // This is unique to items UP block since section was fixed
            
            // Actually let's use a simpler approach
            Console.WriteLine("Content length: " + content.Length);
            
            int idx1 = content.IndexOf("'Posunout $label výše'");
            int idx2 = content.IndexOf("Movedown", StringComparison.OrdinalIgnoreCase);
            
            if (idx1 >= 0) {
                Console.WriteLine($"Found 'Posunout $label výře' at pos: " + idx1);
                
                // Print context around this position
                int startCtxt = Math.Max(0, idx1 - 80);
                int lenCtxt = Math.Min(300, content.Length - startCtxt);
                Console.WriteLine("Context after anchor:");
                Console.WriteLine(content.Substring(startCtxt, lenCtxt));
            }
        }

Console.WriteLine("\nDone!");}
